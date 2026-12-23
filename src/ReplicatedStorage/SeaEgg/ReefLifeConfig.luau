--!strict
-- Tuning for the look and sound of the water. Cosmetic only: ReefLife and ReefSound read it on each client.
local rgb, V, V2 = Color3.fromRGB, Vector3.new, Vector2.new

export type Mood = { air: Color3, decay: Color3, density: number, ambient: Color3, outdoor: Color3, tint: Color3, bright: number, water: Color3 }
-- water: the surface seen from below. It is Neon, so it shows brighter than it is written here.
local home: Mood = { air = rgb(22, 113, 167), decay = rgb(7, 53, 119), density = 0.335, ambient = rgb(83, 96, 132), outdoor = rgb(111, 122, 153), tint = rgb(244, 249, 255), bright = 2.45, water = rgb(10, 73, 104) }
local reef: Mood = { air = rgb(26, 123, 177), decay = rgb(9, 65, 134), density = 0.35, ambient = rgb(84, 97, 135), outdoor = rgb(111, 120, 155), tint = rgb(245, 250, 255), bright = 2.5, water = rgb(12, 85, 113) }
local deep: Mood = { air = rgb(20, 92, 158), decay = rgb(7, 39, 105), density = 0.38, ambient = rgb(79, 93, 135), outdoor = rgb(103, 116, 153), tint = rgb(232, 243, 255), bright = 2.4, water = rgb(10, 61, 99) }

return {
	-- Along the route. The mood between two rows is a blend of both.
	Route = { { z = 380, mood = home }, { z = 600, mood = reef }, { z = 900, mood = deep } } :: { { z: number, mood: Mood } },
	-- Around the nests: full inside `inner`, gone at `outer`.
	Nests = {
		{ at = V(-60, 68, 726), inner = 18, outer = 62, mood = { air = rgb(18, 104, 142), decay = rgb(6, 50, 104), density = 0.34, ambient = rgb(92, 96, 118), outdoor = rgb(120, 118, 132), tint = rgb(255, 249, 234), bright = 2.6, water = rgb(10, 72, 92) } },
		{ at = V(68, 70, 684), inner = 18, outer = 58, mood = { air = rgb(24, 66, 128), decay = rgb(16, 20, 72), density = 0.36, ambient = rgb(92, 76, 104), outdoor = rgb(118, 98, 122), tint = rgb(255, 243, 232), bright = 2.25, water = rgb(10, 44, 82) } },
		{ at = V(80, 70, 796), inner = 18, outer = 60, mood = { air = rgb(24, 54, 138), decay = rgb(14, 14, 78), density = 0.39, ambient = rgb(64, 68, 130), outdoor = rgb(80, 86, 148), tint = rgb(238, 238, 255), bright = 1.65, water = rgb(8, 40, 86) } },
	} :: { { at: Vector3, inner: number, outer: number, mood: Mood } },
	MoodSeconds = 1.1, -- how long the water takes to turn
	Heart = V(-252, 180, 254), -- the golden heart of the big tree at home: motes and a soft hum

	-- Where the sun comes through the surface. ReefSunlight draws a group of shafts at each place, and ReefAmbience makes the light
	-- on the sand stronger there. x, z: where the shaft touches the sand. foot: height of its lower end. far: seen from so far away.
	SunSpots = {
		-- Home: between the plots and the cliffs, over the lane, and a pool of light on the Heartbloom
		{ x = -236, z = 356, wide = 58, power = 0.8, foot = 70, far = 620, colour = "gold" }, { x = -268, z = 182, wide = 48, power = 0.65, foot = 80, far = 620, colour = "gold" }, { x = -206, z = 292, wide = 34, power = 0.4, foot = 64, far = 620, colour = "gold" },
		{ x = -96, z = 128, wide = 22, power = 0.8 }, { x = 14, z = 236, wide = 30, power = 0.9 }, { x = 146, z = 176, wide = 24, power = 0.8 }, { x = -34, z = 392, wide = 26, power = 0.9 },
		{ x = 128, z = 402, wide = 30, power = 0.9 }, { x = -150, z = 452, wide = 24, power = 0.8 }, { x = 214, z = 268, wide = 34, power = 0.9 }, { x = 34, z = 74, wide = 20, power = 0.7 },
		-- The way out: beside the gate, through both sides of the arch, then the clearing behind it
		{ x = -48, z = 552, wide = 22, power = 1.1 }, { x = 30, z = 586, wide = 16, power = 1.1 }, { x = -22, z = 648, wide = 24, power = 1.3 }, { x = 22, z = 704, wide = 26, power = 1 }, { x = -10, z = 752, wide = 34, power = 1.1, colour = "gold" },
		-- The nests: gold, amber, moonlight
		{ x = -66, z = 730, wide = 32, power = 1.3, colour = "gold" }, { x = 84, z = 702, wide = 22, power = 0.7 }, { x = 80, z = 804, wide = 34, power = 1.2, colour = "moon" }, { x = -34, z = 826, wide = 30, power = 0.8 },
	} :: { { x: number, z: number, wide: number, power: number, foot: number?, far: number?, colour: string? } },

	-- Wildlife. The animals are models in ReplicatedStorage.SeaEgg.Tidegarden, ReefLife moves them.
	Settle = 2.5, -- seconds to come to rest when Reduce Motion goes on, and to wake up again
	StillAt = 64, -- starting with Reduce Motion on shows the animals as they are after this many seconds
	Sight = { full = 160, few = 105, fade = 30 }, -- studs at which small fish are gone, and the last stretch in which they fade

	-- How each kind of small fish swims. Angles are in radians.
	-- pace: usual studs a second. every, hold: seconds from push to push, and how much it slows in between: 0 not at all, 0.7
	-- nearly stops. stride, beat: studs to a tail beat, and beats a second it makes even standing still. sway: how far the body
	-- swings, always and on top at full pace. lean, tight: how far it leans into a turn of `tight` studs. crew, gap: how many keep
	-- together and the studs between them, 0 for one cloud. wide: room to the side, up and along. roam: studs it drifts about
	-- its place. gaze: how far it turns to look round while it hovers. graze: how steeply it noses down to feed.
	Fish = {
		-- Hovers, looks about and drifts on. Stays upright.
		SunAngel = { size = 1.15, pace = 1.7, every = 11, hold = 0.55, stride = 1.7, beat = 1.2, sway = V2(0.04, 0.07), lean = 0.12, tight = 8, crew = 1, gap = 6, wide = V(1.7, 1.2, 0), roam = 0.5, gaze = 0.5, graze = 0 },
		-- Pairs that stop to pick at the coral, then hurry on.
		ReefTang = { size = 1.15, pace = 2.8, every = 8, hold = 0.6, stride = 2, beat = 0.9, sway = V2(0.03, 0.09), lean = 0.35, tight = 8, crew = 2, gap = 9, wide = V(1.2, 0.9, 0), roam = 0.35, gaze = 0.12, graze = 0.75 },
		-- One quick cloud. A push starts at the front and runs back through it.
		FlashDart = { size = 1.5, pace = 6.5, every = 4.8, hold = 0.48, stride = 5, beat = 1.5, sway = V2(0.05, 0.05), lean = 0.6, tight = 12, crew = 0, gap = 0, wide = V(2.5, 1.7, 7), roam = 0.3, gaze = 0, graze = 0 },
	},
	-- Their loops. Checked against the official reef art: the middle line stays 4 studs or more off everything, 22
	-- off every egg and 17 off the spots from where eggs are picked up. Phones and low graphics keep half of each school.
	Loops = {
		-- Over the lane behind the gate, round the stone arch and home through it
		{ species = "FlashDart", count = 12, points = { V(-24, 92, 564), V(0, 97, 578), V(32, 92, 584), V(55, 93, 605), V(49, 97, 635), V(24, 86, 652), V(0, 79, 640), V(-2, 79, 612), V(-18, 83, 594), V(-31, 93, 578) } },
		-- Table corals on the way to King Puffer
		{ species = "ReefTang", count = 8, points = { V(-45.6, 80.6, 636.1), V(-58.6, 95.7, 632.5), V(-82.1, 99.2, 635.6), V(-99, 102, 647), V(-90.2, 111.5, 667.3), V(-78.4, 90.8, 681.6), V(-64, 80, 676), V(-49, 79, 660) } },
		-- Round King Puffer's golden crown
		{ species = "SunAngel", count = 7, points = { V(-65.6, 79.7, 700.2), V(-77.7, 85.8, 692.1), V(-91, 85.9, 693), V(-94, 86.8, 708), V(-93, 88.4, 725), V(-90, 90.5, 744), V(-80, 89.7, 748.7), V(-74.8, 89.9, 734.5), V(-72.8, 83.1, 716.7) } },
		-- Over the lane between King Puffer and Moon Manta
		{ species = "FlashDart", count = 10, points = { V(-60, 97, 751), V(-40, 90, 752), V(-12, 93, 738), V(16, 95, 735), V(34, 93, 724), V(24, 93, 708), V(0, 93, 704), V(-22, 90, 712), V(-40, 89, 726), V(-58, 95, 735) } },
		-- Spires behind Ember Lion
		{ species = "FlashDart", count = 9, points = { V(47.6, 78.9, 688.4), V(39.8, 80.5, 705.3), V(59.7, 86, 715.1), V(77.8, 88.7, 712), V(92, 92.3, 702.6), V(93.2, 89.3, 691.5), V(83, 86.2, 685.8), V(69.8, 85.5, 697.6) } },
		-- Sponges at the edge of the lane, on the way to Ember Lion
		{ species = "SunAngel", count = 5, points = { V(20, 74, 646), V(34, 82, 643), V(43, 85, 650), V(44, 86, 660), V(35, 82, 668), V(22, 77, 666), V(15, 73, 656) } },
		-- Moon Manta's crystals
		{ species = "ReefTang", count = 8, points = { V(58, 83, 809), V(59, 83, 824), V(74, 88, 827), V(91, 87, 826), V(103, 85, 815), V(101, 87, 804), V(95, 85.7, 800.5), V(87.9, 93.5, 810.6), V(69.9, 88.2, 805) } },
		-- First coral on the left behind the gate
		{ species = "ReefTang", count = 6, points = { V(20, 73, 548), V(26, 81, 541), V(22, 85, 562), V(22, 81, 580), V(22, 77, 594), V(15, 73, 590), V(13, 72, 570) } },
	},
	-- The whale and the shark, each on its own loop. size: times the model. start: studs along it at the beginning. The whale first passes the deep
	-- end after 55 seconds, about when a new player gets to the reef. rest: tail beat left over while it glides. push: studs
	-- of surge after a downstroke. upright: the tail beats sideways. body, tail, lag: swing of both and how far the tail
	-- trails. hang: how much lower the tail is held than in the model, where the whale's points up. pivot: studs before the
	-- middle where the body turns. heave: studs of slow rise and fall. soft: studs over which a turn is evened out. sight:
	-- solid up to, gone at.
	Shapes = {
		-- Comes round out of the haze on the left, passes over the deep end, leaves on the right. Never over the swimming space.
		{
			species = "BlueWhale", size = 1.5, start = 565, pace = 9, every = 27, hold = 0.08, rest = 0.45, stride = 54, push = 0.6, upright = false,
			body = 0.068, tail = 0.38, lag = 1.57, hang = 0.42, pivot = 13, heave = 1.2, lean = 0.28, tight = 85, soft = 30, sight = V2(480, 620),
			points = { V(-70, 159, 865), V(-150, 158, 870), V(-214, 156, 908), V(-234, 158, 978), V(-202, 159, 1048), V(-112, 154, 1084), V(0, 149, 1090), V(112, 150, 1084), V(202, 152, 1048), V(234, 154, 978), V(214, 156, 908), V(150, 158, 870), V(70, 159, 865), V(0, 159, 865) },
		},
		-- In over the cliff on the right, once across the lane high up, and out again. 58 studs or more from every egg.
		{
			species = "ReefShark", size = 1.4, start = 78, pace = 12, every = 21, hold = 0.25, rest = 0.3, stride = 21, push = 0, upright = true,
			body = 0.06, tail = 0.34, lag = 1.25, hang = 0, pivot = 5, heave = 1, lean = 0.45, tight = 32, soft = 9, sight = V2(300, 390),
			points = { V(-214, 112, 768), V(-170, 112, 786), V(-132, 112, 793), V(-96, 112, 782), V(-61.5, 112, 756.5), V(-21.9, 112, 741.6), V(16.3, 112, 739.5), V(53.4, 112, 753.9), V(47.8, 112, 796.1), V(24.1, 112, 825.1), V(-10, 112, 841), V(-52, 112, 844), V(-96, 112, 841), V(-138, 112, 839), V(-182, 112, 848), V(-226, 112, 862), V(-268, 112, 850), V(-284, 112, 812), V(-258, 112, 778) },
		},
	},
	-- The plain old fish shape stands in for a model that never arrives.
	StandIn = {
		BlueWhale = { long = 60, colour = rgb(30, 96, 136) }, ReefShark = { long = 24, colour = rgb(30, 96, 136) },
		SunAngel = { long = 2, colour = rgb(255, 196, 60) }, ReefTang = { long = 1.9, colour = rgb(60, 140, 235) }, FlashDart = { long = 2, colour = rgb(60, 214, 214) },
	},
	-- Rocks that let go of a few bubbles now and then.
	BubbleRocks = { V(-31, 62, 543), V(33, 63, 556), V(-47, 65, 590), V(34, 63, 612), V(-46, 65, 676), V(61, 68, 647), V(-41, 64, 747), V(27, 63, 640), V(100, 73, 813), V(-88, 72, 741), V(66, 77, 714), V(-28, 62, 828), V(-203, 62, 150), V(-206, 63, 262), V(-204, 62, 350), V(203, 62, 90), V(204, 62, 240), V(204, 62, 410), V(-43, 64, 149), V(43, 64, 267), V(-43, 64, 385), V(44, 64, 506) },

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
			-- The Heartbloom at home. The same licensed recording, lower and softer.
			{ at = V(-250, 100, 290), reach = 190, id = 9120304951, volume = 0.035, speed = 0.55, lowpass = 700 },
		},
	},
}
