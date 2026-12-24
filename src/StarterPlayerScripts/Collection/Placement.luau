--!strict
-- The preview for putting an egg or creature down, or for moving a creature that lives here: a see-through copy of the real
-- thing over the space it takes, green or red, with an arrow at its front. It follows the mouse, a finger, or the middle of
-- the view on a gamepad. The server has the last word.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local CreatureView = require(script.Parent.CreatureView)
local ExoticView = require(script.Parent:WaitForChild("Exotics"):WaitForChild("ExoticView"))
local HatchView = require(script.Parent.HatchView)
local Hotbar = require(script.Parent.Hotbar)

local player = Players.LocalPlayer
local remotes = shared:WaitForChild("Remotes")
local placeRemote = remotes:WaitForChild("PlaceItem") :: RemoteFunction
local moveRemote = remotes:WaitForChild("MoveCreature") :: RemoteFunction
local pickRemote = remotes:WaitForChild("PickUpCreature") :: RemoteFunction

local Placement = {}
Placement.onRefused = nil :: ((message: string) -> ())?
Placement.onPlaced = nil :: ((item: Items.Item, at: Vector3) -> ())?
Placement.onStored = nil :: ((at: Vector3) -> ())?
Placement.onCancel = nil :: (() -> ())? -- the item in hand was put away

------------------------------------------------------------------ the player's plot
local plot: Model? = nil
local ground: PlacementRules.Ground? = nil

local function ownPlot(): Model?
	if plot and plot:GetAttribute("OwnerUserId") == player.UserId then
		return plot
	end
	plot, ground = nil, nil
	local index = player:GetAttribute("BaseIndex") :: number?
	local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
	local plots = sanctuary and sanctuary:FindFirstChild("Plots")
	if index and index > 0 and plots then
		for _, candidate in plots:GetChildren() do
			if candidate:GetAttribute("OwnerUserId") == player.UserId and candidate:FindFirstChild("Origin") then
				plot = candidate :: Model
				ground = PlacementRules.survey(candidate)
			end
		end
	end
	return plot
end

-- The space the creatures of this reef take, without the one being moved.
local function others(home: Model, except: string?): { PlacementRules.Circle }
	local list = {}
	local contents = home:FindFirstChild("Contents")
	for _, part in if contents then contents:GetChildren() else {} do
		local species, size = part:GetAttribute("Species") :: string?, part:GetAttribute("Size") :: string?
		local x, z, turned = part:GetAttribute("X") :: number?, part:GetAttribute("Z") :: number?, part:GetAttribute("Yaw") :: number?
		if species and size and x and z and turned and part:GetAttribute("ItemId") ~= except then
			table.insert(list, PlacementRules.body("Creature", species, size, x, z, turned))
		end
	end
	return list
end

-- Where a giant would find open water, if anywhere. Worked out again only when the reef or the item in hand changes.
local asked, answer = "", nil :: number?
local function water(home: Model, item: Items.Creature): number?
	local swimmers = {}
	local contents = home:FindFirstChild("Contents")
	local key = item.id
	for _, part in if contents then contents:GetChildren() else {} do
		local berth = part:GetAttribute("Berth") :: number?
		if berth then
			table.insert(swimmers, { species = part:GetAttribute("Species") :: string, size = part:GetAttribute("Size") :: string, berth = berth })
			key ..= part:GetAttribute("ItemId") :: string
		end
	end
	if key ~= asked then
		asked, answer = key, ExoticRoute.find(item.species, item.size, swimmers)
	end
	return answer
end

------------------------------------------------------------------ the preview
local ghost: Model? = nil
local ghostId: string? = nil
local swimmer: ExoticView.Preview? = nil -- a giant at its true size
local swimmerKey = ""
local PIXELS, MARGIN = 40, 2 -- to a stud; studs of room round the footprint for the arrow
local anchor = Instance.new("Part")
anchor.Name = "PlacementRing"
anchor.Transparency = 1
anchor.Anchored = true
anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow = false, false, false, false
local mat = Instance.new("SurfaceGui")
mat.Face = Enum.NormalId.Top
mat.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
mat.LightInfluence = 0
mat.Parent = anchor
local function frame(parent: Instance, name: string): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position = UDim2.fromScale(0.5, 0.5)
	new.BorderSizePixel = 0
	new.Parent = parent
	return new
end
local disc = frame(mat, "Footprint")
disc.BackgroundTransparency = 0.72
local rim = UiKit.round(disc, UDim.new(0.5, 0), UiKit.Green, 9)
rim.Transparency = 0.1
-- On a part's upper side the picture's right is the part's front.
local arrow = { frame(mat, "ArrowLeft"), frame(mat, "ArrowRight") }
for i, bar in arrow do
	local side = if i == 1 then -1 else 1
	bar.Size = UDim2.fromOffset(46, 11)
	bar.Position = UDim2.new(1, -0.8 * PIXELS, 0.5, side * 14)
	bar.Rotation = -side * 40
	bar.BackgroundTransparency = 0.05
end
-- The space the item takes, drawn on the sand.
local function layMat(item: Items.Item)
	local across, along = Items.body(item.kind, item.species, item.size)
	anchor.Size = Vector3.new(2 * (across + MARGIN), 0.05, 2 * (along + MARGIN))
	mat.CanvasSize = Vector2.new(anchor.Size.Z, anchor.Size.X) * PIXELS
	disc.Size = UDim2.fromOffset(2 * along * PIXELS, 2 * across * PIXELS)
end

local function clearGhost()
	if ghost then
		ghost:Destroy()
	end
	if swimmer then
		swimmer.destroy()
	end
	ghost, ghostId = nil, nil
	swimmer, swimmerKey = nil, ""
	anchor.Parent = nil
end

local function makeGhost(item: Items.Item)
	clearGhost()
	local model = ItemModels.build(item)
	if item.kind == "Creature" then
		ItemModels.fit(model, item.species, "ghost")
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = math.max(part.Transparency, 0.4)
			part.CastShadow = false
		end
	end
	layMat(item)
	ghost, ghostId = model, item.id
	model.Parent = workspace
	anchor.Parent = workspace
end

------------------------------------------------------------------ aiming
local yaw = 180 -- faces the gate, where visitors come from
local shownAt: Vector3?, shownYaw = nil, 180 -- the picture follows a moment behind, so it glides
local turning, turnFrom = 0, 0 -- -1 or 1 while a turn key is held, and since when
local tapped: Vector3? = nil
local busy = false
local spot: { x: number, z: number, ok: boolean, why: string?, at: Vector3 }? = nil

local function onSand(ray: Ray, level: number): Vector3?
	if ray.Direction.Y > -0.02 then
		return nil
	end
	return ray.Origin + ray.Direction * ((level - ray.Origin.Y) / ray.Direction.Y)
end

local function aim(root: BasePart, level: number): Vector3
	local camera = workspace.CurrentCamera
	local point: Vector3? = nil
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		point = onSand(camera:ViewportPointToRay(mouse.X, mouse.Y), level)
		if not point then -- the mouse is above the horizon: as far that way as the diver can reach
			local way = camera:ViewportPointToRay(mouse.X, mouse.Y).Direction * Vector3.new(1, 0, 1)
			point = root.Position + way.Unit * ReefConfig.PlaceReach
		end
	elseif tapped and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		point = tapped
	else
		-- Where the middle of the view meets the sand, but never under the diver.
		local ahead = (camera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
		local met = onSand(Ray.new(camera.CFrame.Position, camera.CFrame.LookVector), level)
		local far = if met then (met - root.Position):Dot(ahead) else ReefConfig.PlaceReach
		point = root.Position + ahead * math.clamp(far, 8, ReefConfig.PlaceReach)
	end
	local from = Vector3.new(root.Position.X, level, root.Position.Z)
	local offset = (point :: Vector3) * Vector3.new(1, 0, 1) + Vector3.yAxis * level - from
	if offset.Magnitude > ReefConfig.PlaceReach then
		offset = offset.Unit * ReefConfig.PlaceReach
	end
	return from + offset
end

------------------------------------------------------------------ actions
local moving: { id: string, part: BasePart, held: string?, yaw: number }? = nil -- the creature being moved

local function subject(): Items.Item?
	return if moving then Hotbar.find(moving.id) else Hotbar.held()
end

local function endMove()
	if moving then
		yaw = moving.yaw
		moving = nil
		tapped = nil
		CreatureView.lift(nil)
	end
end

-- Lets its owner look for another spot. Nothing changes until they choose one.
function Placement.move(part: BasePart)
	local id = part:GetAttribute("ItemId") :: string
	local held = Hotbar.held()
	endMove()
	moving = { id = id, part = part, held = held and held.id, yaw = yaw }
	yaw = part:GetAttribute("Yaw") :: number? or yaw
	tapped = part.Position -- a finger starts from where it is
	shownAt, shownYaw = nil, yaw
	CreatureView.lift(id)
end

-- A preview is out.
function Placement.showing(): boolean
	return ghost ~= nil
end

function Placement.moving(): string?
	return moving and moving.id
end

local function refuse(why: string?)
	if Placement.onRefused and why then
		Placement.onRefused(if why == "Bag" then "Your bag is full" else PlacementRules.Reasons[why])
	end
end

local function confirm()
	local item = subject()
	local target = spot
	if busy or not item or not target or not ghost then
		return
	elseif not target.ok then
		refuse(target.why)
		return
	end
	busy = true
	local move, turned = moving, yaw
	local called, ok, why = pcall(function()
		if move then
			return moveRemote:InvokeServer(item.id, target.x, target.z, turned)
		end
		return placeRemote:InvokeServer(item.id, target.x, target.z, turned)
	end)
	clearGhost() -- it stays until the real one is there
	tapped = nil
	endMove()
	if called and ok then
		if Placement.onPlaced then
			Placement.onPlaced(item, target.at)
		end
		task.wait(0.15) -- the updated inventory arrives before the preview could flash back
	else
		refuse(why)
	end
	busy = false
end

-- Leaves a creature being moved where it was, or puts what is in hand back in the bag.
local function cancel()
	if busy then
		return
	elseif moving then
		endMove()
	elseif Placement.onCancel then
		Placement.onCancel()
	end
end

-- The creature being moved goes into the bag.
local function store()
	local move = moving
	if busy or not move then
		return
	end
	busy = true
	local at = move.part.Position + Vector3.yAxis * 4
	local called, ok, why = pcall(function()
		return pickRemote:InvokeServer(move.id, true)
	end)
	clearGhost()
	endMove()
	if called and ok then
		if Placement.onStored then
			Placement.onStored(at)
		end
	else
		refuse(why)
	end
	busy = false
end

-- A tap turns by an eighth; holding on turns smoothly to any angle.
local function turn(way: number)
	yaw = (yaw + 45 * way) % 360
	turning, turnFrom = way, os.clock()
end
local function stopTurn()
	turning = 0
end

UserInputService.InputBegan:Connect(function(input, taken)
	if not taken and input.UserInputType == Enum.UserInputType.MouseButton1 and ghost then
		confirm()
	end
end)
UserInputService.TouchTapInWorld:Connect(function(position, taken)
	local home = plot
	if taken or not ghost or not home then
		return
	end
	local level = (home:FindFirstChild("Origin") :: BasePart).Position.Y
	local point = onSand(workspace.CurrentCamera:ScreenPointToRay(position.X, position.Y), level)
	tapped = point
end)

local context = Instance.new("InputContext")
context.Name = "PlacementContext"
context.Priority = 2050
context.Sink = true
context.Enabled = false
for name, info in {
	Turn = { keys = { Enum.KeyCode.R, Enum.KeyCode.DPadRight }, run = function()
		turn(1)
	end, stop = stopTurn },
	TurnBack = { keys = { Enum.KeyCode.DPadLeft }, run = function()
		turn(-1)
	end, stop = stopTurn },
	Place = { keys = { Enum.KeyCode.ButtonA }, run = confirm },
	Cancel = { keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB }, run = cancel },
	Store = { keys = { Enum.KeyCode.F, Enum.KeyCode.ButtonY }, run = store },
} :: { [string]: { keys: { Enum.KeyCode }, run: () -> (), stop: (() -> ())? } } do
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in info.keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Pressed:Connect(info.run)
	if info.stop then
		action.Released:Connect(info.stop)
	end
	action.Parent = context
end
context.Parent = ReplicatedStorage

-- Touch players get buttons, left of the swim buttons and clear of the hotbar.
local buttons = UiKit.screen("PlaceButtons", Enum.ScreenInsets.DeviceSafeInsets, 5)
buttons.Enabled = false
local function button(name: string, text: string, column: number, up: number, height: number, colour: Color3): TextButton
	local new = UiKit.button(buttons, name, text, UDim2.fromOffset(92, height))
	new.AnchorPoint = Vector2.new(1, 1)
	new.Position = UDim2.new(1, -98 - 100 * column, 1, -up)
	UiKit.round(new, UDim.new(0.5, 0), colour, if name == "Place" then 3 else 2)
	UiKit.keepClear(new)
	return new
end
local placeButton = button("Place", "PLACE", 0, 96, 48, UiKit.Green)
local turnButton = button("Turn", "TURN", 0, 152, 40, UiKit.Teal)
local cancelButton = button("Cancel", "CANCEL", 1, 96, 48, UiKit.Coral)
local storeButton = button("Store", "STORE", 1, 152, 40, UiKit.Amber)
placeButton.Activated:Connect(confirm)
cancelButton.Activated:Connect(cancel)
storeButton.Activated:Connect(store)

local function isPress(input: InputObject): boolean
	return input.UserInputState == Enum.UserInputState.Begin
		and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1)
end
local turnedBy: InputObject? = nil
turnButton.InputBegan:Connect(function(input)
	if isPress(input) then
		turnedBy = input
		turn(1)
	end
end)

-- A finger on the preview drags it without turning the camera. Lifted without dragging, it puts it down.
local HANDLE, STILL = 96, 10 -- pixels
local handle = Instance.new("TextButton")
handle.Name = "Handle"
handle.Text = ""
handle.BackgroundTransparency = 1
handle.AnchorPoint = Vector2.new(0.5, 0.5)
handle.Size = UDim2.fromOffset(HANDLE, HANDLE)
handle.ZIndex = 0
handle.Parent = buttons
local dragging: { input: InputObject, from: Vector3, gap: Vector2, moved: boolean }? = nil
handle.InputBegan:Connect(function(input)
	if isPress(input) and not dragging then
		local middle = handle.AbsolutePosition + handle.AbsoluteSize / 2
		dragging = { input = input, from = input.Position, gap = middle - Vector2.new(input.Position.X, input.Position.Y), moved = false }
	end
end)
UserInputService.InputChanged:Connect(function(input)
	local drag, home = dragging, plot
	local same = drag and (input == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement))
	if drag and same and home then
		drag.moved = drag.moved or (input.Position - drag.from).Magnitude > STILL
		if drag.moved then
			local level = (home:FindFirstChild("Origin") :: BasePart).Position.Y
			local at = Vector2.new(input.Position.X, input.Position.Y) + drag.gap
			tapped = onSand(workspace.CurrentCamera:ScreenPointToRay(at.X, at.Y), level) or tapped
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == turnedBy then
		turnedBy = nil
		stopTurn()
	end
	local drag = dragging
	if drag and input == drag.input then
		dragging = nil
		if not drag.moved then
			confirm()
		end
	end
end)

------------------------------------------------------------------ every frame
function Placement.update(dt: number)
	if busy then -- the preview waits where it is for the server's answer
		context.Enabled, buttons.Enabled = false, false
		stopTurn()
		return
	end
	if moving then
		local held = Hotbar.held()
		if not moving.part:IsDescendantOf(workspace) or (held and held.id ~= moving.held) then
			endMove() -- it has gone, or the player reached for something else
		end
	end
	local item = subject()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local home = if item and root then ownPlot() else nil
	local origin = if home then (home:FindFirstChild("Origin") :: BasePart).CFrame else nil
	local active = false
	local filming = HatchView.filming() -- the cinematic camera points elsewhere, so a click then must only skip it
	if item and root and home and origin and ground and not filming and not Hotbar.isBagOpen() and not player:GetAttribute("CarriedEgg") then
		local x, z = PlacementRules.toLocal(origin, root.Position)
		active = math.abs(x) <= 58 and z >= -4 and z <= 148
		if active then
			local at = aim(root, origin.Y)
			local px, pz = PlacementRules.toLocal(origin, at)
			if turning ~= 0 and os.clock() - turnFrom > 0.3 then
				yaw = (yaw + turning * 130 * dt) % 360
			end
			local circles = others(home, moving and moving.id)
			local body = PlacementRules.body(item.kind, item.species, item.size, px, pz, yaw)
			local free, why: string? = PlacementRules.clearance(ground, px, pz, circles, body.dx, body.dz)
			local ok = free >= body.r
			-- What another spot cannot mend comes first.
			local giant = item.kind == "Creature" and ExoticConfig.Kinds[item.species] or nil
			local berth = if giant and item.kind == "Creature" and not moving then water(home, item) else nil
			if item.kind == "Creature" and not moving and #circles >= Hotbar.capacity() then
				ok, why = false, "Full"
			elseif giant and not moving and not berth then
				ok, why = false, "Water"
			end
			spot = { x = px, z = pz, ok = ok, why = if ok then nil else why, at = at }
			if ghostId ~= item.id then
				makeGhost(item)
			end
			local wanted = if berth and why ~= "Full" then item.id .. berth else ""
			if swimmerKey ~= wanted then
				if swimmer then
					swimmer.destroy()
				end
				swimmer, swimmerKey = nil, wanted
				if berth and wanted ~= "" and item.kind == "Creature" then
					swimmer = ExoticView.preview(item.species, item.size, item.mutation, origin, berth)
				end
			end
			if swimmer then
				swimmer.draw()
			end
			local follow = if shownAt then 1 - math.exp(-28 * dt) else 1
			local shown = (shownAt or at):Lerp(at, follow)
			shownAt = shown
			shownYaw += ((yaw - shownYaw + 180) % 360 - 180) * (if follow == 1 then 1 else 1 - math.exp(-20 * dt))
			local sx, sz = PlacementRules.toLocal(origin, shown)
			local model = ghost :: Model
			local height = if item.kind == "Creature" then ItemModels.hover(item.species, model) else 0
			local bob = if item.kind == "Creature" and not GuiService.ReducedMotionEnabled then math.sin(os.clock() * 2) * 0.25 else 0
			model:PivotTo(PlacementRules.toWorld(origin, sx, sz, shownYaw, height + bob))
			local hidden = HatchView.covers(at, Items.radius(item)) -- only the ring shows during a reveal; placing still works
			model.Parent = if hidden then nil else workspace
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = if ok then 0 else 0.45
				end
			end
			disc.BackgroundTransparency = if hidden then 1 else 0.72
			anchor.CFrame = PlacementRules.toWorld(origin, sx, sz, shownYaw, 0.16)
			local colour = if ok then UiKit.Green else UiKit.Coral
			rim.Color, disc.BackgroundColor3 = colour, colour
			for _, bar in arrow do -- it is missing where there is no room, so colour is never the only sign
				bar.BackgroundColor3 = colour
				bar.Visible = ok
			end
			local seen = workspace.CurrentCamera:WorldToScreenPoint(shown + Vector3.yAxis * math.min(height, 6))
			if not dragging then
				handle.Position = UDim2.fromOffset(seen.X - buttons.AbsolutePosition.X, seen.Y - buttons.AbsolutePosition.Y)
			end
			handle.Visible = seen.Z > 0
			local input = UserInputService.PreferredInput
			local how = if input == Enum.PreferredInput.Gamepad
				then "A to place · D-pad to turn · B to cancel"
				elseif input == Enum.PreferredInput.Touch then "Drag it, or tap the sand"
				else "Click to place · R to turn · Q to cancel"
			if moving then
				how ..= if input == Enum.PreferredInput.Gamepad then " · Y to store" elseif input == Enum.PreferredInput.Touch then "" else " · F to store"
			elseif giant then
				how ..= ` · {giant.studs[item.size]} studs, it swims round your whole reef`
			end
			Hotbar.setHint(if ok then (if item.kind == "Egg" then how .. " · It hatches at once" else how) else PlacementRules.Reasons[why :: string], if ok then nil else UiKit.Coral)
		end
	end
	if not active then
		spot = nil
		tapped = nil
		shownAt, dragging = nil, nil
		stopTurn()
		endMove()
		if ghost then
			clearGhost()
		end
		Hotbar.setHint(if item and not filming then (if item.kind == "Egg" then "Take it to your reef to hatch it" else "Take it to your reef to let it swim") else "")
	end
	context.Enabled = active
	buttons.Enabled = active and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	storeButton.Visible = moving ~= nil
	placeButton.BackgroundTransparency = if spot and spot.ok then 0.1 else 0.55
end

return Placement
