--!strict
-- This player's eggs and creatures: hotbar, bag, placing, hatching, and the creatures living in every base.
-- It shows what the server sends and asks for changes; it decides nothing of value.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local remotes = shared:WaitForChild("Remotes")
local inventory = remotes:WaitForChild("Inventory") :: RemoteEvent
local eggEvents = remotes:WaitForChild("EggEvent") :: RemoteEvent
local eggClient = script.Parent:WaitForChild("EggClient")
local EggEffects = require(eggClient:WaitForChild("EggEffects"))
local EggHud = require(eggClient:WaitForChild("EggHud"))
local CreatureView = require(script.CreatureView)
local HatchView = require(script.HatchView)
local Hotbar = require(script.Hotbar)
local MutationFx = require(script.MutationFx)
local Placement = require(script.Placement)

Hotbar.onSelect = function(id)
	if Players.LocalPlayer:GetAttribute("CarriedEgg") then
		EggHud.note("Your hands are full. Get the egg to safety first")
	else
		inventory:FireServer(id)
	end
end
Placement.onRefused = EggHud.note
CreatureView.onRefused = EggHud.note
Placement.onPlaced = function(item, at)
	if item.kind == "Creature" then
		EggEffects.burst(at + Vector3.yAxis * 3, 1.4, "Place")
	end
end
CreatureView.onPickedUp = function(at)
	EggEffects.burst(at, 1.2, "Pickup")
end

inventory.OnClientEvent:Connect(Hotbar.update)
eggEvents.OnClientEvent:Connect(function(kind: string, detail: any)
	if kind == "Hatch" then
		HatchView.play(detail)
	end
end)

MutationFx.start()
HatchView.start()
CreatureView.start()
RunService:BindToRenderStep("SeaEggPlacement", Enum.RenderPriority.Camera.Value + 3, function(dt)
	Placement.update()
	CreatureView.update(dt)
end)
inventory:FireServer("Ready")
