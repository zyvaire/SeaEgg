--!strict
-- Shows this player's theft: escape display, effects, and the busy sign over a guarded nest. It only reads
-- what the server decided (Player attributes, guardian Body attributes, EggEvent) and can ask to drop.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("EggConfig"))
local Layout = require(shared:WaitForChild("BaseLayout"))
local EggEffects = require(script.EggEffects)
local EggHud = require(script.EggHud)

local player = Players.LocalPlayer
local remotes = shared:WaitForChild("Remotes")
local events = remotes:WaitForChild("EggEvent") :: RemoteEvent
local dropRemote = remotes:WaitForChild("DropEgg") :: RemoteEvent

local WARN_WITHIN = 45 -- studs from the guardian when the edges start to glow
local GATE_HALF = 21 -- the open width of the shell arch, each side of the middle
local GATE_AT = Vector3.new(0, 84, Config.SafeZ)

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
	body:GetAttributeChangedSignal("State"):Connect(function()
		local state = body:GetAttribute("State")
		if state == "Waking" then
			EggEffects.play("Wake", body)
		elseif state == "Lunging" then
			EggEffects.play("Lunge", body)
		end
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

------------------------------------------------------------------ clams
-- The server opens a clam's prompt for its owner. Everyone else hides it on their own screen.
local function ownClamOnly(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local function check()
		local plot = prompt:FindFirstAncestorWhichIsA("Model")
		if prompt.Enabled and plot and plot:GetAttribute("OwnerUserId") ~= player.UserId then
			prompt.Enabled = false
		end
	end
	prompt:GetPropertyChangedSignal("Enabled"):Connect(check)
	check()
end
CollectionService:GetInstanceAddedSignal("SeaEggClamPrompt"):Connect(ownClamOnly)
for _, prompt in CollectionService:GetTagged("SeaEggClamPrompt") do
	ownClamOnly(prompt)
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
		EggEffects.burst(detail.at, detail.size, detail.sound)
	elseif kind == "Stolen" then
		EggHud.shout("SWIM HOME!", EggHud.Coral)
		if detail then
			EggHud.note(detail)
		end
	elseif kind == "Safe" then
		EggHud.shout("SAFE!")
		EggEffects.play("Safe")
	elseif kind == "Delivered" then
		EggHud.note("Your egg is safe in the clam")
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
local function clamAt(): Vector3?
	local marker = player:GetAttribute("BaseMarkerAt")
	if typeof(marker) ~= "Vector3" then
		return nil
	end
	-- Bases left of the lane face the other way. This works out the clam from the marker alone, so it is
	-- right even when the base is not streamed in.
	local side = if marker.X > 0 then 1 else -1
	local step = Layout.Stations.Incubator.at - Layout.Marker
	return marker + Vector3.new(side * step.Z, step.Y + 8, side * step.X)
end

RunService:BindToRenderStep("SeaEggEscape", Enum.RenderPriority.Camera.Value + 2, function()
	local egg = player:GetAttribute("CarriedEgg") :: string?
	local safe = player:GetAttribute("CarrySafe") == true
	context.Enabled = egg ~= nil
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?

	for _, w in watched do
		local state = w.body:GetAttribute("State")
		local busy = state ~= "Sleeping" and w.body:GetAttribute("TargetUserId") ~= player.UserId
		local spot = workspace.CurrentCamera:WorldToViewportPoint(w.at)
		w.sign.Visible = busy and spot.Z > 0 and spot.Z < SIGN_WITHIN
		if w.sign.Visible then
			w.sign.Position = UDim2.fromOffset(spot.X, spot.Y)
			local name = w.body:GetAttribute("GuardianName") or "The guardian"
			w.sub.Text = if state == "Returning" then `{name} is going back to sleep` else `{name} is chasing someone`
		end
	end

	if not egg or not root then
		EggHud.show(nil, "", false)
		EggHud.point(nil, nil)
		EggHud.setDanger(0, false)
		return
	end
	local at = root.Position
	if safe then
		local clam = clamAt()
		EggHud.setDanger(0, false)
		EggHud.show(egg, if clam then `{math.round((clam - at).Magnitude)} studs to your clam` else "Take it to your clam", true)
		EggHud.point("YOUR CLAM", clam)
		return
	end
	local gate = Vector3.new(math.clamp(at.X, -GATE_HALF, GATE_HALF), at.Y, Config.SafeZ)
	EggHud.show(egg, `{math.max(0, math.round((gate - at).Magnitude))} studs to safety`, false)
	EggHud.point("SANCTUARY", GATE_AT)
	local danger, lunging = 0, false
	for _, w in watched do
		if w.body:GetAttribute("TargetUserId") == player.UserId then
			local guardian = Config.Nests.CoralReef.guardian
			local gap = (w.body.Position - at).Magnitude - guardian.CatchRadius
			danger = math.clamp(1 - gap / (WARN_WITHIN - guardian.CatchRadius), 0, 1)
			lunging = w.body:GetAttribute("State") == "Lunging"
		end
	end
	EggHud.setDanger(danger, lunging)
end)
