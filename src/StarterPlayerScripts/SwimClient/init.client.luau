--!strict
-- Entry point. Input and pose start once per session; the mover is rebuilt per character.
local Players = game:GetService("Players")

local SwimInput = require(script.SwimInput)
local SwimMover = require(script.SwimMover)
local SwimPose = require(script.SwimPose)

local player = Players.LocalPlayer
local input = SwimInput.start()
SwimPose.start()

local activeMover: SwimMover.SwimMover? = nil

local function onCharacter(character: Model)
	if activeMover then
		activeMover:destroy()
		activeMover = nil
	end

	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not root or player.Character ~= character then
		return
	end

	activeMover = SwimMover.new(character, humanoid, root, input)

	-- One-time nudge so "forward" matches the spawn direction. The stock camera keeps control.
	local camera = workspace.CurrentCamera
	if camera then
		local look = root.CFrame.LookVector
		local focus = root.Position + Vector3.new(0, 1.5, 0)
		camera.CFrame = CFrame.lookAt(focus - look * 12 + Vector3.new(0, 4, 0), focus)
	end
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
