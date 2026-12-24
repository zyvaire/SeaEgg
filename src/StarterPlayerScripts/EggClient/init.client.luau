--!strict
-- Shows this player's theft: escape display, effects, wild egg labels, and the busy sign over a guarded nest. It
-- only reads what the server decided (Player attributes, guardian Body attributes, EggEvent) and can ask to drop.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("EggConfig"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local EggEffects = require(script.EggEffects)
local EggHud = require(script.EggHud)
local VeilEgg = require(script.VeilEgg)
local WildEggView = require(script.WildEggView)
local FilmSet = require(script.Parent:WaitForChild("Collection"):WaitForChild("FilmSet"))

local player = Players.LocalPlayer
local remotes = shared:WaitForChild("Remotes")
local events = remotes:WaitForChild("EggEvent") :: RemoteEvent
local dropRemote = remotes:WaitForChild("DropEgg") :: RemoteEvent

local CATCHES: { [string]: number } = {} -- how near each guardian has to come
for _, nest in Config.Nests do
	CATCHES[nest.guardian.name] = nest.guardian.CatchRadius
end
local WARN_WITHIN = 45 -- studs from the guardian when the edges start to glow
local GATE_HALF = 21 -- the open width of the shell arch, each side of the middle
local GATE_AT = Vector3.new(0, 84, Config.SafeZ)

VeilEgg.start()

------------------------------------------------------------------ dropping
local context = Instance.new("InputContext")
context.Name = "EggContext"
context.Priority = 2100
context.Enabled = false
local dropAction = Instance.new("InputAction")
dropAction.Name = "Drop"
dropAction.Type = Enum.InputActionType.Bool
for _, key in { Config.DropKey, Config.DropButton } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = dropAction
end
dropAction.Parent = context
context.Parent = ReplicatedStorage

local function requestDrop()
	if player:GetAttribute("CarriedEgg") and UserInputService:GetFocusedTextBox() == nil then
		dropRemote:FireServer()
	end
end
dropAction.Pressed:Connect(requestDrop)
EggHud.DropButton.Activated:Connect(requestDrop)

local function labelDrop()
	local input = UserInputService.PreferredInput
	EggHud.DropButton.Text = if input == Enum.PreferredInput.Gamepad
		then "B · Drop"
		elseif input == Enum.PreferredInput.Touch then "Drop Egg"
		else "Q · Drop"
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(labelDrop)
labelDrop()

------------------------------------------------------------------ guardians
-- The busy sign is screen UI that follows the nest, like the base marker, so it keeps one size.
type Watch = { body: BasePart, sign: Frame, sub: TextLabel, at: Vector3 }
local watched: { [Instance]: Watch } = {}
local SIGN_WITHIN = 150

local signs = Instance.new("ScreenGui")
signs.Name = "NestSigns"
signs.ResetOnSpawn = false
signs.ScreenInsets = Enum.ScreenInsets.None
signs.DisplayOrder = -1
signs.Parent = player:WaitForChild("PlayerGui")

local function busySign(): (Frame, TextLabel)
	local sign = Instance.new("Frame")
	sign.Name = "NestBusy"
	sign.AnchorPoint = Vector2.new(0.5, 1)
	sign.Size = UDim2.fromOffset(224, 50)
	sign.BackgroundColor3 = Color3.fromRGB(18, 44, 78)
	sign.BackgroundTransparency = 0.2
	sign.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = sign
	local edge = Instance.new("UIStroke")
	edge.Color = EggHud.Coral
	edge.Thickness = 2
	edge.Parent = sign
	local function line(y: number, size: number, colour: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, 20)
		label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		label.TextSize = size
		label.TextColor3 = colour
		label.Parent = sign
		return label
	end
	line(5, 18, Color3.fromRGB(255, 244, 222)).Text = "NEST BUSY"
	local sub = line(25, 14, Color3.fromRGB(255, 190, 84))
	sign.Parent = signs
	return sign, sub
end

local function watch(body: Instance)
	if not body:IsA("BasePart") or watched[body] then
		return
	end
	local at = (body:GetAttribute("NestAt") or body.Position) :: Vector3 + Vector3.new(0, 8, 0)
	local sign, sub = busySign()
	watched[body] = { body = body, sign = sign, sub = sub, at = at }
	local before: string? = nil
	body:GetAttributeChangedSignal("State"):Connect(function()
		local state = body:GetAttribute("State") :: string
		local mine = body:GetAttribute("TargetUserId") == player.UserId
		if state == "Waking" then
			EggEffects.play("Wake", body)
			if mine then
				EggHud.note(`{body:GetAttribute("GuardianName") or "The guardian"} is waking up!`)
			end
		elseif state == "Lunging" then
			EggEffects.play("Lunge", body)
			if mine then
				EggHud.shout("DODGE!", EggHud.Coral, 0.7)
			end
		elseif state == "Recovering" and before == "Lunging" and mine then
			EggHud.shout("DODGED!", nil, 0.8)
		end
		before = state
	end)
end
local function unwatch(body: Instance)
	local w = watched[body]
	if w then
		watched[body] = nil
		w.sign:Destroy()
	end
end
CollectionService:GetInstanceAddedSignal("SeaEggGuardianBody"):Connect(watch)
CollectionService:GetInstanceRemovedSignal("SeaEggGuardianBody"):Connect(unwatch)
for _, body in CollectionService:GetTagged("SeaEggGuardianBody") do
	watch(body)
end

------------------------------------------------------------------ messages
local LOST = {
	Dropped = "You let the egg go. It floated back to its nest",
	Caught = "The egg went back to its nest. Try again!",
	Lost = "The egg floated back to its nest",
	TooFast = "The egg slipped away",
}
events.OnClientEvent:Connect(function(kind: string, detail: any)
	if kind == "Burst" then
		-- A theft has its own sand and bubbles at the nest, so it only needs a small burst.
		EggEffects.burst(detail.at, if detail.sound == "Pickup" then 0.6 else detail.size, detail.sound)
	elseif kind == "Stolen" then
		EggHud.shout("SWIM HOME!", EggHud.Coral)
		if detail then
			EggHud.note(detail)
		end
	elseif kind == "Secured" then
		EggHud.shout("EGG SECURED!")
		EggHud.note(`{detail.name} is in your bag. Place it in your reef to hatch it`)
		EggEffects.play("Safe")
	elseif kind == "Announce" then
		while FilmSet.filming() do -- not over the face of what is hatching
			task.wait(0.1)
		end
		EggHud.announce(detail.who, detail.what, MutationConfig.ById[detail.mutation].colour)
	elseif kind == "Refused" then
		EggHud.note(detail)
	elseif LOST[kind] then
		if kind == "Caught" then
			EggHud.shout("CAUGHT!", EggHud.Coral)
		end
		EggHud.note(LOST[kind])
	end
end)

------------------------------------------------------------------ every frame
RunService:BindToRenderStep("SeaEggEscape", Enum.RenderPriority.Camera.Value + 2, function()
	local egg = player:GetAttribute("CarriedEgg") :: string?
	local size = player:GetAttribute("CarriedSize") :: string?
	context.Enabled = egg ~= nil
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?

	local anyBusy = false
	for _, w in watched do
		local state = w.body:GetAttribute("State")
		local busy = state ~= "Sleeping" and w.body:GetAttribute("TargetUserId") ~= player.UserId
		local spot = workspace.CurrentCamera:WorldToViewportPoint(w.at)
		w.sign.Visible = busy and spot.Z > 0 and spot.Z < SIGN_WITHIN
		if busy then
			anyBusy = true
		end
		if w.sign.Visible then
			w.sign.Position = UDim2.fromOffset(spot.X, spot.Y)
			local name = w.body:GetAttribute("GuardianName") or "The guardian"
			w.sub.Text = if state == "Returning" then `{name} is going back to sleep` else `{name} is chasing someone`
		end
	end

	WildEggView.update(root, egg == nil and not anyBusy)
	if not egg or not root then
		EggHud.show(nil, "")
		EggHud.point(nil, nil)
		EggHud.setDanger(0, false)
		return
	end
	local at = root.Position
	local gate = Vector3.new(math.clamp(at.X, -GATE_HALF, GATE_HALF), at.Y, Config.SafeZ)
	EggHud.show(if size == "Normal" then egg else `{size} {egg}`, `{math.max(0, math.round((gate - at).Magnitude))} studs to safety`)
	EggHud.point("SANCTUARY", GATE_AT)
	local danger, lunging = 0, false
	for _, w in watched do
		if w.body:GetAttribute("TargetUserId") == player.UserId then
			local reach = CATCHES[w.body:GetAttribute("GuardianName") :: string] or 10
			local gap = (w.body.Position - at).Magnitude - reach
			danger = math.clamp(1 - gap / (WARN_WITHIN - reach), 0, 1)
			lunging = w.body:GetAttribute("State") == "Lunging"
		end
	end
	EggHud.setDanger(danger, lunging)
end)
