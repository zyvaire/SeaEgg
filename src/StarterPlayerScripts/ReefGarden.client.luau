--!strict
-- Cosmetic only, on this client: slow shafts of light over the Ember Garden and Moon Basin nests while the camera is near.
-- The plants and shelves this script used to build are now placed parts (tools/PlaceTidegarden.luau). ReefLife sways
-- them with the fans and ReefDetail stops drawing them far away, so nothing here runs every frame.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

local TAG = "SeaEggReef09Nest"
local REACH, DROP = 184, 200 -- studs from the camera: made within the first, gone past the second, so they never flicker
local CHECK = 0.5 -- seconds
local WARM, COOL = Color3.fromRGB(255, 223, 148), Color3.fromRGB(133, 226, 255)
local FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.946),
	NumberSequenceKeypoint.new(0.84, 0.965),
	NumberSequenceKeypoint.new(1, 1),
})

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
if not shared:GetAttribute("CoralReef09Ready") then
	return
end

type Shafts = { folder: Folder, few: boolean }
local live: { [Instance]: Shafts } = {}

-- Phones and low graphics get one shaft instead of two.
local function lite(): boolean
	local level = settings.SavedQualityLevel.Value
	return UserInputService.TouchEnabled or (level > 0 and level <= 3)
end

local function clear(site: Instance)
	local shafts = live[site]
	if shafts then
		shafts.folder:Destroy()
		live[site] = nil
	end
end

local function make(site: Instance, origin: BasePart, few: boolean)
	local folder = Instance.new("Folder")
	folder.Name = "Local" .. site.Name
	for i = 1, if few then 1 else 2 do
		local pin = Instance.new("Part")
		pin.Anchored, pin.CanCollide, pin.CanTouch, pin.CanQuery = true, false, false, false
		pin.Transparency, pin.CastShadow = 1, false
		pin.CFrame = origin.CFrame * CFrame.new(if i == 1 then -14 else 14, 1, 6)
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		high.Position = Vector3.new(12, 78, 9)
		low.Parent, high.Parent = pin, pin
		local beam = Instance.new("Beam")
		beam.FaceCamera = true
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Width0, beam.Width1 = 14, 4
		-- The middle of a soft mask, so a shaft has no hard edges.
		beam.Texture = "rbxasset://textures/shadowblurmask.png"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 0.02
		beam.TextureSpeed = 0
		beam:SetTextureOffset(0.5)
		beam.LightEmission = 1
		beam.Color = ColorSequence.new(if site.Name == "MoonBasin" then COOL else WARM)
		beam.Transparency = FADE
		beam.Parent = pin
		pin.Parent = folder
	end
	folder.Parent = workspace
	live[site] = { folder = folder, few = few }
end

local function check(site: Instance, eye: Vector3, few: boolean)
	local origin, shafts = site:FindFirstChild("Origin"), live[site]
	local reach = if shafts then DROP else REACH
	if not (origin and origin:IsA("BasePart") and site:IsDescendantOf(workspace) and (eye - origin.Position).Magnitude < reach) then
		clear(site)
		return
	end
	if shafts and shafts.few ~= few then
		clear(site)
	end
	-- The anchor streams in with the nest.
	if not live[site] and origin:FindFirstChild("GuardianAnchor") then
		make(site, origin, few)
	end
end

CollectionService:GetInstanceRemovedSignal(TAG):Connect(clear)
while true do
	local camera = workspace.CurrentCamera
	if camera then
		local eye, few = camera.CFrame.Position, lite()
		for _, site in CollectionService:GetTagged(TAG) do
			check(site, eye, few)
		end
	end
	task.wait(CHECK)
end
