--!strict
-- Every number and colour of the Tidecrown showcase (Task 11E). Display only: no egg, odds, income or save uses this.
-- Sizes marked "x" are in studs for the supplied model, 18.975 long, and grow with it.
local rgb = Color3.fromRGB
local V = Vector3.new

return table.freeze({
	Tag = "TidecrownStage",
	Swim = "rbxassetid://116667190374595", -- the supplied clip, turned to match the imported bones
	Mesh = 18.975, -- length of the supplied model
	Middle = V(0.5102, -0.0143, 0.5741), -- middle of its box, in the Blender file's axes

	Stage = V(0, 108, 215), -- above the shared lane, between the plots
	-- Quality: "Auto" follows the device and the player's own graphics setting; "Full" and "Phone" are for the review.
	StageAttributes = { Length = 96, Aura = true, Path = "Swim", Quality = "Auto" },
	Sizes = { 32, 64, 96 },
	Panel = V(16, 65, 44), -- where the two test prompts are

	-- The route is a figure of eight whose heading swings like a pendulum, so every turn eases in and out. 2.4048 is the
	-- swing at which such a line closes.
	Route = {
		Swing = 2.4048, Span = 6.7, -- length of the route, in dragon lengths
		Speed = 0.13, -- dragon lengths a second
		Bank = 0.34, Rise = 0.045, -- lean into a turn, and how far it climbs and sinks, in lengths
	},
	Stroke = function(length: number): number -- speed of the clip: the bigger, the slower
		return math.clamp(math.sqrt(32 / length), 0.5, 1.2)
	end,

	-- Spots on the model, in the Blender file's axes, and the bone each one rides on.
	Marks = {
		EyeL = { "Skull", V(-7.05, -1.14, 1.6) }, EyeR = { "Skull", V(-7.05, 1.14, 1.6) },
		BrowL = { "Skull", V(-5.2, -1.9, 2.3) }, BrowR = { "Skull", V(-5.2, 1.9, 2.3) },
		AntlerL1 = { "Skull", V(-3.09, -1.69, 4) }, AntlerR1 = { "Skull", V(-4.32, 1.69, 5.03) },
		AntlerL2 = { "Skull", V(-4.58, -1.48, 3.61) }, AntlerR2 = { "Skull", V(-5.57, 1.48, 4.43) },
		AntlerL3 = { "Skull", V(-5.53, -1.22, 3.26) }, AntlerR3 = { "Skull", V(-6.31, 1.22, 3.91) },
		WhiskerL = { "Skull", V(-4.02, -2.8, -0.05) }, WhiskerR = { "Skull", V(-4.02, 2.8, -0.05) },
		TailL = { "Spine15", V(4.45, 0.6, -2.6) }, TailR = { "Spine15", V(9.9, 0.6, -2.6) }, TailM = { "Spine15", V(7.2, 0.6, -3.9) },
	} :: { [string]: { any } },

	Colour = {
		Core = rgb(205, 255, 255), Energy = rgb(0, 225, 255), Deep = rgb(0, 120, 255),
		Eye = rgb(60, 255, 224), Gold = rgb(255, 176, 16), Hot = rgb(255, 244, 196),
		Water = rgb(196, 240, 255), Light = rgb(60, 214, 255),
	},
	-- Drawn for Lunara in Task 11B: white, with the shape in the alpha. A beam or trail runs up a picture, not across it.
	Pictures = {
		Flow = "rbxassetid://140464009145940", Star = "rbxassetid://82610478246309",
		Bubble = "rbxassetid://134027147052804", Ripple = "rbxassetid://136860995726828",
	},
	Bolts = { Nodes = 8, Rate = 13, Every = 2.6, Lasts = 0.75 }, -- pieces, shapes a second, seconds between bursts and their length
	Trail = { Tail = 3.6, Whisker = 1.6 }, -- seconds
	Surge = { Every = 20, Jitter = 7, Lasts = 3.4 }, -- a shockwave each 13 to 27 seconds
	Wave = 20, -- how often widths and colours change each second
	Detail = { Near = 4.5, Far = 10, Rich = 1 }, -- distance in dragon lengths; how many may have everything

	-- Pro Sound Effects, from Roblox's own library. A bamboo flute an octave and more down, in a long echo, is its voice.
	Sound = {
		Voice = { "rbxassetid://9125927601", "rbxassetid://9125927369" }, VoiceSpeed = 0.42, VoiceVolume = 0.9,
		Hum = "rbxassetid://9116389698", HumSpeed = 0.7, HumVolume = 0.22,
		Wave = "rbxassetid://9113605893", WaveSpeed = 0.55, WaveVolume = 0.5,
	},
})
