--!strict
-- What collecting looks like: the ring closes and bursts, Shells pop out, swing up to the counter and are counted in.
-- One pool of Shells serves everything. When it runs low, each one carries more, so sweeping a reef stays readable.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("CurrencyConfig"))
local Format = require(shared:WaitForChild("CurrencyFormatter"))
local UiKit = require(shared:WaitForChild("UiKit"))
local CollectRings = require(script.Parent.CollectRings)
local CollectSound = require(script.Parent.CollectSound)
local CreatureView = require(script.Parent.CreatureView)
local ShellHud = require(script.Parent.ShellHud)
local ShellIcon = require(script.Parent.ShellIcon)
local Shells = require(script.Parent.Shells)

local POOL = 18
local TEXTS = 3
local MERGE = 0.8 -- seconds in which the next amount is added to the number already shown
local POP_FOR = 0.24
local GOLD = Color3.fromRGB(255, 214, 92)

type Flight = {
	frame: Frame, scale: UIScale, busy: boolean, start: number, flight: number, from: Vector2, scatter: Vector2, bend: Vector2,
	spin: number, size: number, worth: number, order: number,
}
type Text = { label: TextLabel, edge: UIStroke, scale: UIScale, start: number, at: Vector2, big: number, sum: number }

local CollectEffects = {}
local player = Players.LocalPlayer
local random = Random.new()
local screen = UiKit.screen("ShellFlight", Enum.ScreenInsets.None, 7)
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local flights: { Flight } = {}
for i = 1, POOL do
	local frame = ShellIcon.new(screen, 34)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	flights[i] = {
		frame = frame, scale = scale, busy = false, start = 0, flight = 0.6, from = Vector2.zero, scatter = Vector2.zero, bend = Vector2.zero,
		spin = 0, size = 1, worth = 0, order = 0,
	}
end
local texts: { Text } = {}
for i = 1, TEXTS do
	local label = UiKit.text(screen, 26, GOLD, 2.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(200, 34)
	label.ZIndex = 2
	label.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = label
	texts[i] = { label = label, edge = label:FindFirstChildOfClass("UIStroke") :: UIStroke, scale = scale, start = -10, at = Vector2.zero, big = 0, sum = 0 }
	UiKit.keepClear(label) -- no name is written through it
end

local function rootAt(): Vector3
	local character = player.Character
	return if character then character:GetPivot().Position else workspace.CurrentCamera.Focus.Position
end

-- Where Shells from a creature appear: at the creature, drawn a little toward the diver. Measured once, so the show stays
-- in view while the player swims past. A creature out of view counts as at the diver, who never is.
local function onScreen(at: Vector3): Vector2
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local spot = camera:WorldToViewportPoint(at)
	local diver = camera:WorldToViewportPoint(rootAt())
	local middle = Vector2.new(diver.X, diver.Y)
	local inView = spot.Z > 0 and math.abs(spot.X / view.X - 0.5) < 0.45 and math.abs(spot.Y / view.Y - 0.5) < 0.4
	return if inView then Vector2.new(spot.X, spot.Y):Lerp(middle, 0.3) else middle
end

local function write(amount: number, at: Vector2, big: number)
	local oldest, latest = texts[1], texts[1]
	for _, text in texts do
		oldest = if text.start < oldest.start then text else oldest
		latest = if text.start > latest.start then text else latest
	end
	local now = os.clock()
	if now - latest.start < MERGE then -- a sweep past many creatures is one growing number, not a cloud of them
		latest.sum += amount
		latest.start, latest.big = now - 0.14, math.max(latest.big, big)
		latest.label.Text = `+{Format.short(latest.sum)}`
		return
	end
	oldest.start, oldest.at, oldest.big, oldest.sum = now, at, big, amount
	oldest.label.Text = `+{Format.short(amount)}`
end

local function send(amount: number, at: Vector2, big: number, late: number, held: boolean?)
	local free = {}
	for _, flight in flights do
		if not flight.busy then
			table.insert(free, flight)
		end
	end
	ShellHud.expect(amount, held)
	-- Never more than half of what is left, so the next creature in a sweep still gets some.
	local count = if held then math.min(#free, 14, amount) else math.min(math.round(3 + 5 * big), math.ceil(#free / 2), amount)
	if count == 0 or GuiService.ReducedMotionEnabled then
		ShellHud.land(amount)
		CollectSound.land(1)
		return
	end
	local side = if random:NextNumber() < 0.5 then -1 else 1
	for i = 1, count do
		local flight = free[i]
		local angle = (i / count + random:NextNumber(-0.08, 0.08)) * math.pi * 2
		flight.busy = true
		flight.start = os.clock() + late + (i - 1) * 0.045
		flight.flight = 0.5 + random:NextNumber(0, 0.1) + 0.12 * big
		flight.from = at
		flight.scatter = Vector2.new(math.cos(angle), math.sin(angle) * 0.75 - 0.25) * random:NextNumber(34, 52) * (1 + 0.5 * big)
		flight.bend = Vector2.new(side * random:NextNumber(60, 130), random:NextNumber(30, 90))
		flight.spin = random:NextNumber(-70, 70)
		flight.size = random:NextNumber(0.8, 1) * (1 + 0.25 * big) * (if UiKit.compact() then 0.75 else 1)
		-- Whole Shells each; the last one brings whatever is left.
		flight.worth = if i == count then amount - math.floor(amount / count) * (count - 1) else math.floor(amount / count)
		flight.order = i / count
	end
end

-- One message from the server, for one creature or several collected at the same moment.
function CollectEffects.collect(receipt: Shells.Receipt)
	local total, middle, many = 0, Vector2.zero, #receipt.from > 2
	local best = 0
	for i, source in receipt.from do
		local spot, body = CreatureView.find(source.id)
		local at = onScreen(body or rootAt())
		local rate = Shells.rateOf(source.id)
		local big = if rate > 0 then math.clamp(source.amount / rate / Config.LargeAfter, 0, 1) ^ 1.5 else 0
		total += source.amount
		middle += at / #receipt.from
		best = math.max(best, big)
		if spot then
			CollectRings.collect(spot, big)
			CreatureView.cheer(spot)
		end
		send(source.amount, at, big, 0.05 + (i - 1) * 0.06)
		if not many then
			write(source.amount, at, big)
		end
	end
	if many then -- one clear number instead of a heap of them
		write(total, middle, math.max(best, 0.5))
	end
	CollectSound.collect(best >= 1)
end

-- Shells the player already has, kept back by ShellHud.hold, fly from a place on the screen to the counter.
function CollectEffects.pour(amount: number, at: Vector2)
	if amount > 0 then
		send(amount, at, 1, 0, true)
		CollectSound.collect(true)
	end
end

function CollectEffects.update(_dt: number)
	local now = os.clock()
	local goal: Vector2? = nil
	for _, flight in flights do
		local age = now - flight.start
		if flight.busy and age >= 0 then
			local out = math.min(1, age / POP_FOR)
			local eased = 1 - (1 - out) ^ 3
			local at = flight.from + flight.scatter * eased
			local size = flight.size * eased
			local travel = (age - POP_FOR) / flight.flight
			if travel >= 1 then
				flight.busy = false
				flight.frame.Visible = false
				ShellHud.land(flight.worth)
				CollectSound.land(flight.order)
				continue
			elseif travel > 0 then
				local finish = goal or ShellHud.iconAt()
				goal = finish
				local t = travel ^ 2 * (1.6 - 0.6 * travel) -- hangs for a moment, then rushes in
				local control = (at + finish) / 2 + flight.bend
				at = at * (1 - t) ^ 2 + control * 2 * t * (1 - t) + finish * t ^ 2
				size *= 1 - 0.3 * t
			end
			flight.frame.Position = UDim2.fromOffset(at.X, at.Y)
			flight.frame.Rotation = flight.spin * (1 - math.clamp(travel, 0, 1)) * eased
			flight.scale.Scale = math.max(0.05, size)
			flight.frame.Visible = true
		end
	end
	local calm = GuiService.ReducedMotionEnabled
	for _, text in texts do
		local age = (now - text.start) / (1 + 0.35 * text.big)
		local live = age < 1
		text.label.Visible = live
		if live then
			local fade = math.clamp((age - 0.62) / 0.38, 0, 1)
			local rise = if calm then 0 else 54 * (1 - (1 - age) ^ 2.4)
			local grow = math.min(1, age / 0.14)
			text.label.Position = UDim2.fromOffset(text.at.X, text.at.Y - 40 - rise)
			text.label.TextTransparency, text.edge.Transparency = fade, fade
			text.scale.Scale = (1 + 0.35 * text.big) * (if calm then 1 else 0.6 + 0.4 * grow + 0.18 * math.sin(grow * math.pi))
		end
	end
end

return CollectEffects
