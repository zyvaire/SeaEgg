--!strict
-- How Tidecrown moves, sounds and glows. Its sizes, egg and value are in ExoticConfig, EggConfig and CreatureConfig.
-- Sizes marked "x" are in studs for the supplied model, 18.975 long, and grow with it.
local rgb = Color3.fromRGB
local V = Vector3.new

-- The colours of the energy, for each mutation. Gold and Hot are the lightning.
export type Look = { Core: Color3, Energy: Color3, Deep: Color3, Eye: Color3, Gold: Color3, Hot: Color3, Water: Color3, Light: Color3 }
local Looks: { [string]: Look } = {
	Normal = {
		Core = rgb(205, 255, 255), Energy = rgb(0, 225, 255), Deep = rgb(0, 120, 255), Eye = rgb(60, 255, 224),
		Gold = rgb(255, 176, 16), Hot = rgb(255, 244, 196), Water = rgb(196, 240, 255), Light = rgb(60, 214, 255),
	},
	Silver = {
		Core = rgb(255, 255, 255), Energy = rgb(176, 212, 246), Deep = rgb(104, 142, 190), Eye = rgb(210, 240, 255),
		Gold = rgb(150, 196, 246), Hot = rgb(255, 255, 255), Water = rgb(220, 236, 250), Light = rgb(206, 226, 250),
	},
	Golden = {
		Core = rgb(255, 250, 214), Energy = rgb(255, 178, 20), Deep = rgb(255, 106, 0), Eye = rgb(255, 236, 120),
		Gold = rgb(255, 210, 90), Hot = rgb(255, 255, 240), Water = rgb(255, 232, 180), Light = rgb(255, 184, 70),
	},
	Diamond = {
		Core = rgb(255, 255, 255), Energy = rgb(140, 236, 255), Deep = rgb(96, 170, 255), Eye = rgb(220, 255, 255),
		Gold = rgb(160, 220, 255), Hot = rgb(255, 255, 255), Water = rgb(222, 250, 255), Light = rgb(160, 236, 255),
	},
	Rainbow = {
		Core = rgb(255, 246, 180), Energy = rgb(255, 84, 176), Deep = rgb(90, 96, 255), Eye = rgb(90, 255, 170),
		Gold = rgb(255, 150, 30), Hot = rgb(255, 250, 200), Water = rgb(190, 240, 255), Light = rgb(255, 150, 220),
	},
	Abyssal = {
		Core = rgb(255, 206, 255), Energy = rgb(206, 50, 255), Deep = rgb(84, 24, 214), Eye = rgb(255, 60, 170),
		Gold = rgb(196, 70, 255), Hot = rgb(255, 226, 255), Water = rgb(196, 150, 255), Light = rgb(168, 66, 255),
	},
}

return table.freeze({
	Swim = "rbxassetid://116667190374595", -- the supplied clip, turned to match the imported bones
	Mesh = 18.975, -- length of the supplied model
	Middle = V(0.5102, -0.0143, 0.5741), -- middle of its box, in the Blender file's axes

	Lean = 0.34, Hard = 2.26, -- lean in a hard turn, and how much bend in one body length makes a turn hard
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

	Looks = Looks,
	-- Drawn for Lunara in Task 11B: white, with the shape in the alpha. A beam or trail runs up a picture, not across it.
	Pictures = {
		Flow = "rbxassetid://140464009145940", Star = "rbxassetid://82610478246309",
		Bubble = "rbxassetid://134027147052804", Ripple = "rbxassetid://136860995726828",
	},
	Bolts = { Nodes = 8, Rate = 13, Every = 2.6, Lasts = 0.75 }, -- pieces, shapes a second, seconds between bursts and their length
	Trail = { Tail = 3.6, Whisker = 1.6 }, -- seconds
	Surge = { Every = 20, Jitter = 7, Lasts = 3.4 }, -- a shockwave each 13 to 27 seconds
	Wave = 20, -- how often widths and colours change each second


	-- Pro Sound Effects, from Roblox's own library. A bamboo flute an octave and more down, in a long echo, is its voice.
	Sound = {
		Voice = { "rbxassetid://9125927601", "rbxassetid://9125927369" }, VoiceSpeed = 0.42, VoiceVolume = 0.9,
		Hum = "rbxassetid://9116389698", HumSpeed = 0.7, HumVolume = 0.22,
		Wave = "rbxassetid://9113605893", WaveSpeed = 0.55, WaveVolume = 0.5,
	},
})
