--!strict
-- Tuning for the look and sound of the water. Cosmetic only: ReefLife and ReefSound read it on each client.
local rgb, V, V2 = Color3.fromRGB, Vector3.new, Vector2.new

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
	-- Their loops. Checked against the reef with Tidegarden in place: the middle line stays 4 studs or more off everything, 22
	-- off every egg and 17 off the spots from where eggs are picked up. Phones and low graphics keep half of each school.
	Loops = {
		-- Over the lane behind the gate
		{ species = "FlashDart", count = 12, points = { V(-30, 92, 566), V(0, 97, 578), V(32, 92, 584), V(55, 93, 605), V(46, 99, 635), V(9, 100, 641), V(-16, 90, 623), V(-43, 81, 609), V(-55, 82, 590), V(-48, 86, 570) } },
		-- Table corals on the way to King Puffer
		{ species = "ReefTang", count = 8, points = { V(-48, 72, 640), V(-64, 76, 634), V(-82, 82, 638), V(-98, 86, 649), V(-94, 85, 666), V(-82, 80, 680), V(-64, 75, 676), V(-52, 71, 660) } },
		-- Round King Puffer's golden crown
		{ species = "SunAngel", count = 7, points = { V(-65.6, 79.7, 700.2), V(-77.7, 85.8, 692.1), V(-98, 85.9, 692), V(-103, 86.8, 708.1), V(-97.8, 88.4, 725.2), V(-93.6, 90.5, 746.8), V(-80, 89.7, 748.7), V(-74.8, 89.9, 734.5), V(-72.8, 83.1, 716.7) } },
		-- Over the lane between King Puffer and Moon Manta
		{ species = "FlashDart", count = 10, points = { V(-61, 84, 773), V(-40, 87, 783), V(-12, 93, 777), V(16, 95, 764), V(34, 93, 748), V(24, 93, 732), V(0, 93, 728), V(-22, 90, 736), V(-40, 85, 748), V(-59, 83, 757) } },
		-- Spires behind Ember Lion
		{ species = "FlashDart", count = 9, points = { V(47.6, 78.9, 688.4), V(39.8, 80.5, 705.3), V(59.7, 86, 715.1), V(77.8, 88.7, 712), V(92, 92.3, 702.6), V(93.2, 89.3, 691.5), V(83, 86.2, 685.8), V(69.8, 85.5, 697.6) } },
		-- Table corals on the way to Ember Lion
		{ species = "SunAngel", count = 5, points = { V(53.9, 74, 621.9), V(66.4, 76, 617.9), V(82, 80, 628.1), V(96.5, 84.1, 641.6), V(91.6, 84, 659.4), V(77, 81.1, 655.1), V(63.6, 77.4, 644.3), V(53.9, 72.9, 634.2) } },
		-- Moon Manta's crystals
		{ species = "ReefTang", count = 8, points = { V(58, 83, 809), V(59, 83, 824), V(74, 88, 834), V(92, 86, 832), V(109, 82, 816), V(105, 83, 804), V(95, 84, 803), V(88, 90, 812), V(70, 88, 805) } },
		-- First coral on the left behind the gate
		{ species = "ReefTang", count = 6, points = { V(34, 72, 555), V(50, 75, 542), V(72, 80, 554), V(86, 87, 566), V(62, 83, 587), V(47, 78, 592), V(36, 75, 578) } },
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
			points = { V(-70, 159, 865), V(-150, 158, 870), V(-214, 156, 908), V(-234, 154, 978), V(-202, 152, 1048), V(-112, 150, 1084), V(0, 149, 1090), V(112, 150, 1084), V(202, 152, 1048), V(234, 154, 978), V(214, 156, 908), V(150, 158, 870), V(70, 159, 865), V(0, 159, 865) },
		},
		-- In over the cliff on the right, once across the lane high up, and out again. 58 studs or more from every egg.
		{
			species = "ReefShark", size = 1.4, start = 78, pace = 12, every = 21, hold = 0.25, rest = 0.3, stride = 21, push = 0, upright = true,
			body = 0.06, tail = 0.34, lag = 1.25, hang = 0, pivot = 5, heave = 1, lean = 0.45, tight = 32, soft = 9, sight = V2(300, 390),
			points = { V(-214, 138, 768), V(-170, 134, 786), V(-132, 130, 793), V(-96, 124, 782), V(-58, 118, 764), V(-20, 115, 749), V(14, 115, 747), V(38, 117, 764), V(42, 118, 795), V(24, 120, 825), V(-10, 121, 841), V(-52, 122, 844), V(-96, 126, 841), V(-138, 131, 839), V(-182, 134, 848), V(-226, 138, 862), V(-268, 141, 850), V(-284, 141, 812), V(-258, 140, 778) },
		},
	},
	-- The plain old fish shape stands in for a model that never arrives.
	StandIn = {
		BlueWhale = { long = 60, colour = rgb(30, 96, 136) }, ReefShark = { long = 24, colour = rgb(30, 96, 136) },
		SunAngel = { long = 2, colour = rgb(255, 196, 60) }, ReefTang = { long = 1.9, colour = rgb(60, 140, 235) }, FlashDart = { long = 2, colour = rgb(60, 214, 214) },
	},
	-- Rocks that let go of a few bubbles now and then.
	BubbleRocks = { V(-31, 62, 543), V(33, 63, 556), V(-47, 65, 590), V(34, 63, 612), V(-46, 65, 676), V(61, 68, 647), V(-41, 64, 747), V(27, 63, 640), V(100, 73, 813), V(-88, 72, 741), V(66, 77, 714), V(-28, 62, 828) },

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
