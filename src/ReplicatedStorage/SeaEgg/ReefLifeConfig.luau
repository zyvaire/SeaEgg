--!strict
-- Tuning for the look and sound of the water. Cosmetic only: ReefLife and ReefSound read it on each client.
local rgb, V = Color3.fromRGB, Vector3.new

export type Mood = { air: Color3, decay: Color3, density: number, ambient: Color3, outdoor: Color3, tint: Color3, bright: number, water: Color3 }
local home: Mood = { air = rgb(104, 212, 220), decay = rgb(34, 128, 172), density = 0.27, ambient = rgb(84, 118, 132), outdoor = rgb(108, 138, 148), tint = rgb(248, 255, 254), bright = 2.6, water = rgb(52, 178, 196) }
local reef: Mood = { air = rgb(70, 176, 206), decay = rgb(18, 86, 144), density = 0.34, ambient = rgb(70, 104, 126), outdoor = rgb(92, 124, 142), tint = rgb(246, 254, 255), bright = 2.5, water = rgb(38, 150, 182) }
local deep: Mood = { air = rgb(40, 128, 176), decay = rgb(8, 52, 112), density = 0.4, ambient = rgb(50, 84, 118), outdoor = rgb(70, 104, 136), tint = rgb(234, 246, 255), bright = 2.1, water = rgb(18, 92, 146) }

return {
	-- Along the route. The mood between two rows is a blend of both.
	Route = { { z = 380, mood = home }, { z = 600, mood = reef }, { z = 900, mood = deep } } :: { { z: number, mood: Mood } },
	-- Around the nests: full inside `inner`, gone at `outer`.
	Nests = {
		{ at = V(-60, 68, 726), inner = 18, outer = 62, mood = { air = rgb(98, 196, 196), decay = rgb(38, 104, 136), density = 0.31, ambient = rgb(98, 108, 112), outdoor = rgb(126, 132, 130), tint = rgb(255, 250, 238), bright = 2.7, water = rgb(52, 168, 180) } },
		{ at = V(68, 70, 684), inner = 18, outer = 58, mood = { air = rgb(92, 118, 152), decay = rgb(66, 40, 84), density = 0.36, ambient = rgb(94, 78, 100), outdoor = rgb(118, 98, 112), tint = rgb(255, 240, 234), bright = 2.35, water = rgb(58, 92, 136) } },
		{ at = V(80, 70, 796), inner = 18, outer = 60, mood = { air = rgb(74, 118, 206), decay = rgb(28, 32, 118), density = 0.4, ambient = rgb(60, 78, 138), outdoor = rgb(80, 98, 158), tint = rgb(234, 240, 255), bright = 1.75, water = rgb(44, 84, 178) } },
	} :: { { at: Vector3, inner: number, outer: number, mood: Mood } },
	MoodSeconds = 1.1, -- how long the water takes to turn

	-- Fish that thread through the coral. Loops of points about two studs above the ground at each place.
	Loops = {
		{ colour = rgb(255, 196, 60), count = 5, size = 0.34, speed = 5.5, points = { V(-40, 67, 712), V(-34, 69, 727), V(-42, 68, 741), V(-57, 74, 750), V(-78, 80, 748), V(-86, 76, 728), V(-78, 71, 712), V(-60, 68, 704) } },
		{ colour = rgb(60, 214, 214), count = 4, size = 0.28, speed = 4.2, points = { V(-33, 65, 738), V(-39, 68, 750), V(-52, 72, 766), V(-68, 84, 772), V(-60, 82, 758), V(-45, 70, 744) } },
		{ colour = rgb(255, 108, 48), count = 5, size = 0.32, speed = 7.5, points = { V(44, 65, 682), V(47, 67, 698), V(60, 75, 707), V(78, 82, 703), V(90, 84, 692), V(86, 80, 676), V(80, 84, 700), V(56, 71, 700) } },
		{ colour = rgb(150, 164, 255), count = 6, size = 0.3, speed = 3.4, points = { V(54, 67, 776), V(52, 69, 794), V(60, 72, 810), V(76, 78, 822), V(94, 82, 816), V(102, 78, 798), V(96, 76, 780), V(76, 75, 774) } },
		{ colour = rgb(250, 140, 110), count = 5, size = 0.3, speed = 5, points = { V(-34, 65, 632), V(-52, 70, 628), V(-68, 78, 640), V(-88, 80, 652), V(-84, 76, 672), V(-62, 69, 674), V(-42, 66, 654) } },
		{ colour = rgb(240, 214, 110), count = 4, size = 0.28, speed = 4.6, points = { V(34, 66, 558), V(52, 71, 556), V(68, 76, 566), V(72, 78, 584), V(52, 70, 590), V(36, 66, 576) } },
	},
	-- Large animals that only ever show as shapes in the haze, outside the walls.
	Shapes = {
		{ size = V(5, 7, 17), count = 1, speed = 9, points = { V(-215, 118, 560), V(-190, 126, 680), V(-205, 116, 800), V(-255, 122, 700) } },
		{ size = V(2.6, 3.8, 8), count = 6, speed = 13, points = { V(200, 128, 600), V(186, 134, 720), V(205, 126, 850), V(262, 130, 730) } },
		{ size = V(4.5, 6, 15), count = 2, speed = 8, points = { V(-120, 120, 905), V(0, 126, 925), V(120, 118, 900), V(0, 122, 985) } },
	},
	-- Rocks that let go of a few bubbles now and then.
	BubbleRocks = { V(-31, 62, 543), V(33, 63, 556), V(-47, 65, 590), V(34, 63, 612), V(-46, 65, 676), V(48, 65, 656), V(-41, 64, 747), V(27, 63, 640), V(98, 74, 806), V(-88, 72, 741), V(66, 74, 713), V(-28, 62, 828) },

	-- Sounds are from Roblox's own licensed library (ProSoundEffects). Everything stays far below the guardians and eggs.
	Sound = {
		Volume = 1, -- turns the whole reef up or down
		Beds = {
			{ id = 9112889917, volume = 0.16, speed = 0.92, where = "all" },
			{ id = 9112889907, volume = 0.1, speed = 0.72, where = "all" },
			{ id = 9119413760, volume = 0.05, speed = 0.5, where = "deep", lowpass = 320 },
		},
		Bubbles = { ids = { 9125409816, 9125409853, 9125409840, 9120311209 }, volume = 0.22, every = NumberRange.new(5, 13) },
		Swells = { ids = { 9113604777, 9113604980 }, volume = 0.07, every = NumberRange.new(14, 30) },
		Calls = { ids = { 9125927601, 9125894305 }, volume = 0.05, speed = NumberRange.new(0.22, 0.34), every = NumberRange.new(45, 100), lowpass = 650 },
		-- One low bed for each nest, heard only close by.
		Nests = {
			{ at = V(-60, 68, 726), reach = 62, id = 9120304951, volume = 0.05, speed = 0.8 },
			{ at = V(68, 70, 684), reach = 58, id = 9119413402, volume = 0.075, speed = 0.62, lowpass = 420 },
			{ at = V(80, 70, 796), reach = 60, id = 9125927601, volume = 0.045, speed = 0.4, lowpass = 900 },
		},
	},
}
