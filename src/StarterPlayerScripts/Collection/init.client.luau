--!strict
-- This player's eggs, creatures and Shells: hotbar, bag, placing, hatching, collecting, and the creatures in every base.
-- It shows what the server sends and asks for changes; it decides nothing of value.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local remotes = shared:WaitForChild("Remotes")
local inventory = remotes:WaitForChild("Inventory") :: RemoteEvent
local shellEvents = remotes:WaitForChild("Shells") :: RemoteEvent
local eggEvents = remotes:WaitForChild("EggEvent") :: RemoteEvent
local eggClient = script.Parent:WaitForChild("EggClient")
local EggEffects = require(eggClient:WaitForChild("EggEffects"))
local EggHud = require(eggClient:WaitForChild("EggHud"))
local CollectEffects = require(script.CollectEffects)
local CollectRings = require(script.CollectRings)
local CreatureView = require(script.CreatureView)
local GuideView = require(script.GuideView)
local HatchView = require(script.HatchView)
local Hotbar = require(script.Hotbar)
local IndexView = require(script.IndexView)
local MutationFx = require(script.MutationFx)
local Placement = require(script.Placement)
local PromptView = require(script.PromptView)
local ShellHud = require(script.ShellHud)
local Shells = require(script.Shells)
local UpgradePanel = require(script.UpgradePanel)
local WelcomeBack = require(script.WelcomeBack)

Hotbar.onSelect = function(id)
	if Players.LocalPlayer:GetAttribute("CarriedEgg") then
		EggHud.note("Your hands are full. Get the egg to safety first")
	else
		inventory:FireServer(id)
	end
end
Hotbar.onArranged = function(slots)
	inventory:FireServer("Arrange", slots)
end
Placement.onRefused = EggHud.note
Placement.onCancel = function() -- the hands are empty again
	inventory:FireServer(nil)
end
CreatureView.onMove = Placement.move
Placement.onPlaced = function(item, at)
	if item.kind == "Creature" then
		EggEffects.burst(at + Vector3.yAxis * 3, 1.4, "Place")
	end
end
Placement.onStored = function(at)
	EggEffects.burst(at, 1.2, "Pickup")
end

-- The loading screen goes away once both have really arrived.
local gotItems, gotShells = false, false
local function arrived()
	if gotItems and gotShells then
		Players.LocalPlayer:SetAttribute("ScreenReady", true)
	end
end
inventory.OnClientEvent:Connect(function(state)
	Hotbar.update(state)
	gotItems = true
	arrived()
end)
shellEvents.OnClientEvent:Connect(function(kind: string, detail: any)
	Shells.update(kind, detail)
	if kind == "Income" then
		ShellHud.setIncome(detail.rate)
	elseif kind == "Collect" then
		CollectEffects.collect(detail)
	end
	ShellHud.setBalance(detail.balance)
	if kind == "Welcome" then
		WelcomeBack.show(detail)
	end
	gotShells = true
	arrived()
end)
eggEvents.OnClientEvent:Connect(function(kind: string, detail: any)
	if kind == "Hatch" then
		CreatureView.hush(detail.at.Position, 4.5)
		HatchView.play(detail)
	end
end)

MutationFx.start()
HatchView.start()
CreatureView.start()
CollectRings.start()
PromptView.start()
UpgradePanel.start()
GuideView.start()
local counted = 0
RunService:BindToRenderStep("SeaEggPlacement", Enum.RenderPriority.Camera.Value + 3, function(dt)
	Placement.update(dt)
	CreatureView.placing = Placement.showing()
	CreatureView.atStation = UpgradePanel.near
	CreatureView.update(dt)
	CollectRings.update(dt)
	CollectEffects.update(dt)
	PromptView.update()
	UpgradePanel.update()
	GuideView.update(CreatureView.atStation)
	WelcomeBack.update(dt)
	counted += dt
	if counted > 0.25 then
		counted = 0
		ShellHud.setWaiting(Shells.waiting())
	end
	ShellHud.setVisible(not HatchView.filming())
	ShellHud.update(dt)
end)
local index = remotes:WaitForChild("Index") :: RemoteEvent
index.OnClientEvent:Connect(IndexView.update)
index:FireServer()
inventory:FireServer("Ready")
shellEvents:FireServer("Ready")
