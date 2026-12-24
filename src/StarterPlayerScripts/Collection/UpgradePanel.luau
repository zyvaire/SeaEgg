--!strict
-- The panel at an upgrade station. One prompt opens it; it shows one upgrade at a time and closes by itself when the diver
-- swims away. It decides nothing: prices come from the same table as the server's, and the server answers every purchase.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("UpgradeConfig"))
local Format = require(shared:WaitForChild("CurrencyFormatter"))
local Layout = require(shared:WaitForChild("BaseLayout"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local FilmSet = require(script.Parent:WaitForChild("FilmSet"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))
local IndexView = require(script.Parent:WaitForChild("IndexView"))
local ShellIcon = require(script.Parent:WaitForChild("ShellIcon"))
local Shells = require(script.Parent:WaitForChild("Shells"))

local WIDTH, HEIGHT = 330, 322
local LEAVE = 4 -- studs past the station's reach at which the panel closes
local PROMPT_AT = 5 -- studs over the sand
local GOLD = Color3.fromRGB(255, 214, 92)
local WHITE = Color3.new(1, 1, 1)
local PINK = Color3.fromRGB(255, 138, 140)
local DIM = Color3.fromRGB(40, 74, 108)
-- What the server may answer, in words. "Short" is written from the amount it sends along.
local WHY: { [string]: string } = {
	Closed = "Not open right now",
	Wait = "One moment",
	Changed = "One moment",
	Hands = "Your hands are full",
	Far = "Swim closer to the station",
	Max = "Already at the highest level",
	Locked = "Not unlocked yet",
}

local player = Players.LocalPlayer
local remotes = shared:WaitForChild("Remotes")
local UpgradePanel = {}

local order: { [string]: { string } } = {} -- the upgrades of each station, in order
for id, upgrade in Config.Upgrades do
	order[upgrade.station] = order[upgrade.station] or {}
	table.insert(order[upgrade.station], id)
end
for _, ids in order do
	table.sort(ids, function(a, b)
		return Config.Upgrades[a].order < Config.Upgrades[b].order
	end)
end

function UpgradePanel.levels(): Config.Levels
	local levels = {}
	for id in Config.Upgrades do
		levels[id] = player:GetAttribute("Upgrade" .. id) :: number? or 0
	end
	return levels
end

-- What a level gives: a large word and a small one under it.
local function benefit(id: string, level: number): (string, string)
	local value = Config.value(id, level)
	if id == "Capacity" then
		return tostring(value), "creatures"
	elseif id == "Swim" then
		return `+{math.round(value * 100)}%`, "swim speed"
	end
	return `−{math.floor(SizeConfig.ById.Titanic.penalty * (1 - value) * 1000 + 0.5) / 10}%`, "speed with a Titanic egg"
end

------------------------------------------------------------------ the panel
local screen = UiKit.screen("Upgrades", Enum.ScreenInsets.CoreUISafeInsets, 6)
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Enabled = false
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(WIDTH, HEIGHT)
panel.BackgroundColor3 = WHITE
panel.BackgroundTransparency = 0.06
panel.Active = true -- a click on the panel is not a click on the sand
panel.Parent = screen
UiKit.round(panel, UDim.new(0, 22), UiKit.Teal, 1.5).Transparency = 0.2
UiKit.keepClear(panel)
local depth = Instance.new("UIGradient")
depth.Color = ColorSequence.new(Color3.fromRGB(28, 64, 106), UiKit.Deep)
depth.Rotation = 90
depth.Parent = panel
local fold = Instance.new("UIScale")
fold.Parent = panel

local function write(parent: Instance, name: string, at: UDim2, size: UDim2, letters: number, colour: Color3, align: Enum.TextXAlignment?): TextLabel
	local label = UiKit.text(parent, letters, colour)
	label.Name = name
	label.Position = at
	label.Size = size
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	return label
end
local function box(name: string, at: UDim2, size: UDim2, edge: Color3): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.Position = at
	new.Size = size
	new.BackgroundColor3 = UiKit.Deep
	new.BackgroundTransparency = 0.35
	new.Parent = panel
	UiKit.round(new, UDim.new(0, 14), edge, 1.5).Transparency = 0.45
	return new
end

local title = write(panel, "Title", UDim2.fromOffset(20, 14), UDim2.new(1, -76, 0, 28), 24, WHITE, Enum.TextXAlignment.Left)
local about = write(panel, "About", UDim2.fromOffset(20, 42), UDim2.new(1, -40, 0, 18), 14, UiKit.Teal, Enum.TextXAlignment.Left)
local close = UiKit.button(panel, "Close", "X", UDim2.fromOffset(44, 44))
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 8)
close.BackgroundTransparency = 0.4
UiKit.round(close, UDim.new(0.5, 0), UiKit.Teal, 1.5)

-- Two choices at the trainer; one line of pips for the level.
local tabs: { TextButton } = {}
for i = 1, 2 do
	local tab = UiKit.button(panel, "Choice" .. i, "", UDim2.new(0.5, -24, 0, 34))
	tab.Position = UDim2.new((i - 1) * 0.5, if i == 1 then 20 else 4, 0, 68)
	tab.TextSize = 15
	UiKit.round(tab, UDim.new(0.5, 0), UiKit.Teal, 1.5)
	tabs[i] = tab
end
local lower = Instance.new("Frame") -- everything under the choices
lower.Name = "Lower"
lower.BackgroundTransparency = 1
lower.Size = UDim2.new(1, 0, 0, 212)
lower.Parent = panel
local levelText = write(lower, "Level", UDim2.fromOffset(20, 0), UDim2.fromOffset(110, 18), 15, UiKit.Cream, Enum.TextXAlignment.Left)
local pips: { Frame } = {}
local pipRow = Instance.new("Frame")
pipRow.Name = "Pips"
pipRow.BackgroundTransparency = 1
pipRow.Position = UDim2.fromOffset(132, 5)
pipRow.Size = UDim2.new(1, -152, 0, 9)
pipRow.Parent = lower
for i = 1, 10 do
	local pip = Instance.new("Frame")
	pip.Name = "Pip" .. i
	pip.BorderSizePixel = 0
	pip.Parent = pipRow
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pip
	pips[i] = pip
end
local nowBox = box("Now", UDim2.fromOffset(20, 26), UDim2.new(0.5, -36, 0, 74), UiKit.Teal)
local nextBox = box("Next", UDim2.new(0.5, 16, 0, 26), UDim2.new(0.5, -36, 0, 74), UiKit.Green)
nowBox.Parent, nextBox.Parent = lower, lower
local arrow = write(lower, "Arrow", UDim2.new(0.5, -16, 0, 26), UDim2.fromOffset(32, 74), 22, UiKit.Green)
arrow.Text = "▶"
local function half(parent: Frame, head: string, colour: Color3): (TextLabel, TextLabel, TextLabel)
	local top = write(parent, "Head", UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 14), 12, UiKit.Teal)
	top.Text = head
	local value = write(parent, "Value", UDim2.fromOffset(0, 20), UDim2.new(1, 0, 0, 30), 27, colour)
	local unit = write(parent, "Unit", UDim2.fromOffset(4, 52), UDim2.new(1, -8, 0, 14), 11, UiKit.Cream)
	return top, value, unit
end
local _, nowValue, nowUnit = half(nowBox, "NOW", WHITE)
local nextHead, nextValue, nextUnit = half(nextBox, "NEXT", UiKit.Green)

local costIcon = ShellIcon.new(lower, 26)
costIcon.AnchorPoint = Vector2.new(0, 0.5)
costIcon.Position = UDim2.fromOffset(20, 124)
local cost = write(lower, "Cost", UDim2.fromOffset(52, 110), UDim2.fromOffset(110, 28), 24, GOLD, Enum.TextXAlignment.Left)
local have = write(lower, "Have", UDim2.new(1, -170, 0, 110), UDim2.fromOffset(150, 28), 14, UiKit.Cream, Enum.TextXAlignment.Right)
local buy = UiKit.button(lower, "Buy", "", UDim2.new(1, -40, 0, 54))
buy.Position = UDim2.fromOffset(20, 146)
buy.BackgroundTransparency = 0
buy.TextSize = 20
buy.AutoButtonColor = true
local buyEdge = UiKit.round(buy, UDim.new(0, 18), WHITE, 1.5)
local buyScale = Instance.new("UIScale")
buyScale.Parent = buy

------------------------------------------------------------------ state
type Station = { prompt: ProximityPrompt, at: Attachment, reach: number }
local plot: Instance? = nil
local stations: { [string]: Station } = {}
local open: string? = nil -- the station
local chosen = "" -- the upgrade
local picked: { [string]: string } = {} -- the last one looked at, by station
local busy = false
local said, sayUntil, saidGood = "", 0, false
local painted = ""
UpgradePanel.near = false -- a station is in reach; creatures nearby then give up their own prompt

local function place()
	-- Not the size of this screen: while it is switched off that can be an old one.
	local view = workspace.CurrentCamera.ViewportSize - GuiService:GetGuiInset()
	local compact = UiKit.compact()
	local tall = if open and #order[open] > 1 then HEIGHT else HEIGHT - 40
	panel.Size = UDim2.fromOffset(WIDTH, tall)
	if compact then -- between the thumbs
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		panel.Position = UDim2.fromScale(0.5, 0.5)
	else
		panel.AnchorPoint = Vector2.new(1, 0.5)
		panel.Position = UDim2.new(1, -28, 0.5, 0)
	end
	return math.clamp(math.min((view.Y - 16) / tall, (view.X - 24) / WIDTH), 0.5, 1)
end

local function say(text: string, good: boolean, seconds: number)
	said, saidGood, sayUntil = text, good, os.clock() + seconds
end

local function refresh(force: boolean?)
	local station = open
	if not station then
		return
	end
	local levels = UpgradePanel.levels()
	local level, most = levels[chosen], Config.max(chosen)
	local upgrade = Config.Upgrades[chosen]
	local price = Config.price(chosen, level)
	local balance = Shells.balance
	local lacking = if price then Config.lacking(chosen, levels, IndexView.kinds()) else nil
	local talking = os.clock() < sayUntil
	local key = `{chosen} {level} {balance} {lacking} {busy} {if talking then said else ""} {UserInputService.PreferredInput.Name}`
	if key == painted and not force then
		return
	end
	painted = key
	title.Text = upgrade.name:upper()
	about.Text = upgrade.about
	local ids = order[station]
	for i, tab in tabs do
		tab.Visible = #ids > 1
		if ids[i] then
			local on = ids[i] == chosen
			tab.Text = Config.Upgrades[ids[i]].name
			tab.BackgroundColor3 = if on then UiKit.Teal else UiKit.Navy
			tab.BackgroundTransparency = if on then 0 else 0.4
			tab.TextColor3 = if on then UiKit.Deep else UiKit.Cream
		end
	end
	lower.Position = UDim2.fromOffset(0, if #ids > 1 then 112 else 72)
	levelText.Text = if price then `LEVEL {level + upgrade.from}` else `LEVEL {level + upgrade.from} · MAX`
	for i, pip in pips do
		pip.Visible = i <= most
		pip.Size = UDim2.new(1 / most, -4, 1, 0)
		pip.Position = UDim2.fromScale((i - 1) / most, 0)
		pip.BackgroundColor3 = if i <= level then GOLD else DIM
	end
	nowValue.Text, nowUnit.Text = benefit(chosen, level)
	if price then
		nextValue.Text, nextUnit.Text = benefit(chosen, level + 1)
		nextHead.Text = if upgrade.trialFrom and level + 1 >= upgrade.trialFrom then "NEXT · EXPERIMENTAL" else "NEXT"
	else
		nextHead.Text, nextValue.Text, nextUnit.Text = "NEXT", "MAX", "nothing left to buy"
	end
	costIcon.Visible, cost.Visible = price ~= nil, price ~= nil
	cost.Text = if price then Format.price(price) else ""
	have.Text = `You have {Format.short(balance)}`

	local can = price ~= nil and not lacking and balance >= price and not busy
	local face, letters, edge = DIM, UiKit.Cream, UiKit.Teal
	if talking then
		buy.Text = said
		face = if saidGood then UiKit.Green else DIM
		letters = if saidGood then UiKit.Deep else PINK
		edge = if saidGood then WHITE else PINK
	elseif not price then
		buy.Text = "HIGHEST LEVEL"
		letters, edge = GOLD, GOLD
	elseif lacking then
		buy.Text = lacking
		letters, edge = PINK, PINK
	elseif balance < price then
		buy.Text = `{Format.exact(price - balance)} more Shells needed`
		letters, edge = PINK, PINK
	else
		buy.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "A · BUY" else "BUY"
		face, letters, edge = UiKit.Green, UiKit.Deep, WHITE
	end
	buy.TextSize = if #buy.Text > 14 then 17 else 22
	buy.BackgroundColor3, buy.TextColor3, buyEdge.Color = face, letters, edge
	buy.Active, buy.AutoButtonColor = can, can
	buyEdge.Transparency = if can then 0.1 else 0.5
end

local function shut()
	if open then
		open = nil
		screen.Enabled = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(screen) then
			GuiService.SelectedObject = nil
		end
	end
end
UpgradePanel.close = shut

local function choose(id: string)
	if open then
		chosen, picked[open] = id, id
		sayUntil = 0
		refresh(true)
	end
end

local function show(station: string)
	open = station
	chosen = picked[station] or order[station][1]
	sayUntil = 0
	local fit = place()
	refresh(true)
	screen.Enabled = true
	fold.Scale = fit
	if not GuiService.ReducedMotionEnabled then
		fold.Scale = fit * 0.85
		TweenService:Create(fold, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = buy
	end
	(remotes:WaitForChild("VisitStation") :: RemoteEvent):FireServer(station)
end

local function purchase()
	local station, id = open, chosen
	local level = UpgradePanel.levels()[id]
	local price = Config.price(id, level)
	if busy or not station or not price or Shells.balance < price or os.clock() < sayUntil then
		return
	end
	busy = true
	refresh()
	local ok, done, answer, missing = pcall(function()
		return (remotes:WaitForChild("BuyUpgrade") :: RemoteFunction):InvokeServer(id, level)
	end)
	busy = false
	if ok and done then
		say(`LEVEL {(answer :: number) + Config.Upgrades[id].from}!`, true, 0.9)
		EggEffects.play("Safe")
		local spot = stations[station]
		if spot then
			EggEffects.burst(spot.at.WorldPosition, 1.6, nil, GOLD)
		end
		if not GuiService.ReducedMotionEnabled then
			buyScale.Scale = 1.07
			TweenService:Create(buyScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	elseif ok and answer == "Short" then
		say(`{Format.exact(missing or 0)} more Shells needed`, false, 1.6)
	else
		say(WHY[tostring(answer)] or "Try again", false, 1.6)
	end
	refresh()
end

------------------------------------------------------------------ stations
local function clear()
	for _, station in stations do
		station.at:Destroy()
	end
	table.clear(stations)
	plot = nil
end

-- The own plot is only there once it has streamed in, and may go and come back.
local function find()
	if plot and plot.Parent and plot:GetAttribute("OwnerUserId") == player.UserId and next(stations) then
		for _, station in stations do
			if not station.at:IsDescendantOf(workspace) then
				clear()
				return
			end
		end
		return
	end
	clear()
	local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
	local plots = sanctuary and sanctuary:FindFirstChild("Plots")
	for _, candidate in if plots then plots:GetChildren() else {} do
		local origin = candidate:FindFirstChild("Origin")
		if origin and candidate:GetAttribute("OwnerUserId") == player.UserId then
			plot = candidate
			for id, ids in order do
				local anchor = origin:FindFirstChild(id .. "Anchor")
				if anchor and anchor:IsA("Attachment") then
					local at = Instance.new("Attachment")
					at.Name = id .. "Prompt"
					at.CFrame = anchor.CFrame + Vector3.yAxis * PROMPT_AT
					local prompt = Instance.new("ProximityPrompt")
					prompt.Name = "Station"
					prompt.ActionText = if #ids > 1 then "Train" else "Upgrade"
					prompt.ObjectText = if #ids > 1 then "Speed and strength" else Config.Upgrades[ids[1]].name
					prompt.HoldDuration = 0
					prompt.MaxActivationDistance = Layout.Stations[id].reach -- the server measures flat, so this is never farther
					prompt.RequiresLineOfSight = false
					prompt.Style = Enum.ProximityPromptStyle.Custom
					prompt.KeyboardKeyCode = Enum.KeyCode.E
					prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
					prompt.Triggered:Connect(function()
						show(id)
					end)
					prompt.Parent = at
					at.Parent = origin
					stations[id] = { prompt = prompt, at = at, reach = Layout.Stations[id].reach }
				end
			end
		end
	end
end

local looked = 0
function UpgradePanel.update()
	local now = os.clock()
	if now - looked < 0.1 then
		return
	end
	looked = now
	if not Config.on() or player:GetAttribute("UpgradeCapacity") == nil then
		shut()
		clear()
		UpgradePanel.near = false
		return
	end
	find()
	local character = player.Character
	local at = character and character:GetPivot().Position
	local hidden = FilmSet.filming() or Hotbar.isBagOpen() or player:GetAttribute("CarriedEgg") ~= nil
	local near = false
	for id, station in stations do
		local away = if at then (station.at.WorldPosition - at).Magnitude else math.huge
		near = near or away <= station.reach
		station.prompt.Enabled = not open and not hidden
		if id == open and away > station.reach + LEAVE then
			shut()
		end
	end
	UpgradePanel.near = near and not hidden
	if open and (hidden or not stations[open]) then
		shut()
	end
	refresh()
end

function UpgradePanel.start()
	close.Activated:Connect(shut)
	buy.Activated:Connect(purchase)
	for i, tab in tabs do
		tab.Activated:Connect(function()
			if open and order[open][i] then
				choose(order[open][i])
			end
		end)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fold.Scale = place()
	end)
	local context = Instance.new("InputContext")
	context.Name = "UpgradeContext"
	context.Priority = 2200
	context.Enabled = false
	local back = Instance.new("InputAction")
	back.Name = "Close"
	back.Type = Enum.InputActionType.Bool
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.ButtonB
	binding.Parent = back
	back.Parent = context
	context.Parent = ReplicatedStorage
	back.Pressed:Connect(shut)
	screen:GetPropertyChangedSignal("Enabled"):Connect(function()
		context.Enabled = screen.Enabled
	end)
end

return UpgradePanel
