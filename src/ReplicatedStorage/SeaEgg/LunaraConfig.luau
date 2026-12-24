--!strict
-- Every number and colour of the Lunara showcase (Task 11B). Display only: no egg, odds, income or save uses this.
-- Studs are written for a creature 30 studs wide and grow with it.
local rgb = Color3.fromRGB
local V = Vector3.new

export type Look = {
	shine: number, -- how strongly the bright edges of the armour glow. The colours are in tools/MakeLunaraTextures.pl
	rainbow: boolean?,
	halo: Color3, haloGlow: number, -- halo colour and how visible the light round it is
	strands: { Color3 }, thick: number, -- energy currents round the body
	second: boolean?, -- a second, tilted set of currents
	haze: number, -- soft light round the currents, 0 to 1
	crystals: number, crystalSize: number, crystalTall: number,
	wake: { Color3 }, wakeLength: number,
	stars: { Color3 }, starRate: number,
	bubbles: number,
	ripple: Color3, rippleStrength: number,
	vortex: number, -- 0 none, otherwise how visible
	light: Color3, lightStrength: number,
	surge: number, -- how hard the occasional surge hits
}

local Looks: { [string]: Look } = {
	Normal = {
		shine = 0.35,
		halo = rgb(255, 243, 208), haloGlow = 0.55,
		strands = { rgb(214, 236, 255) }, thick = 0.75, haze = 0.3,
		crystals = 0, crystalSize = 1, crystalTall = 1,
		wake = { rgb(190, 236, 255) }, wakeLength = 1,
		stars = { rgb(255, 250, 225), rgb(196, 226, 255) }, starRate = 4, bubbles = 2,
		ripple = rgb(190, 228, 255), rippleStrength = 0.45, vortex = 0,
		light = rgb(205, 225, 255), lightStrength = 0.6, surge = 0.5,
	},
	Silver = {
		shine = 0.6,
		halo = rgb(232, 244, 255), haloGlow = 0.6,
		strands = { rgb(255, 255, 255), rgb(150, 180, 212) }, thick = 0.9, haze = 0.25,
		crystals = 4, crystalSize = 1.1, crystalTall = 1.3,
		wake = { rgb(238, 247, 255), rgb(142, 172, 206) }, wakeLength = 1,
		stars = { rgb(255, 255, 255), rgb(196, 214, 236) }, starRate = 7, bubbles = 2,
		ripple = rgb(226, 240, 255), rippleStrength = 0.5, vortex = 0,
		light = rgb(222, 236, 255), lightStrength = 0.9, surge = 0.7,
	},
	Golden = {
		shine = 0.7,
		halo = rgb(255, 196, 46), haloGlow = 0.7,
		strands = { rgb(255, 232, 140), rgb(255, 176, 26), rgb(255, 140, 20) }, thick = 1.05, second = true, haze = 0.45,
		crystals = 6, crystalSize = 1.05, crystalTall = 1,
		wake = { rgb(255, 226, 120), rgb(255, 156, 24) }, wakeLength = 1.1,
		stars = { rgb(255, 224, 120), rgb(255, 246, 206) }, starRate = 9, bubbles = 2,
		ripple = rgb(255, 208, 90), rippleStrength = 0.6, vortex = 0,
		light = rgb(255, 196, 90), lightStrength = 1.2, surge = 0.9,
	},
	Diamond = {
		shine = 0.8,
		halo = rgb(150, 238, 255), haloGlow = 0.75,
		strands = { rgb(228, 252, 255), rgb(96, 214, 255) }, thick = 0.6, haze = 0.3,
		crystals = 12, crystalSize = 1.35, crystalTall = 2.1,
		wake = { rgb(225, 252, 255), rgb(110, 218, 255) }, wakeLength = 0.9,
		stars = { rgb(255, 255, 255), rgb(150, 236, 255) }, starRate = 14, bubbles = 3,
		ripple = rgb(170, 240, 255), rippleStrength = 0.6, vortex = 0,
		light = rgb(150, 232, 255), lightStrength = 1.2, surge = 1,
	},
	Rainbow = {
		shine = 0.7, rainbow = true,
		halo = rgb(255, 150, 226), haloGlow = 0.75,
		strands = { rgb(255, 80, 90), rgb(255, 170, 40), rgb(250, 236, 70), rgb(70, 230, 130), rgb(70, 180, 255), rgb(190, 100, 255) }, thick = 1.15, haze = 0.2,
		crystals = 6, crystalSize = 1.1, crystalTall = 1,
		wake = { rgb(255, 255, 255), rgb(255, 120, 200) }, wakeLength = 1.4,
		stars = { rgb(255, 170, 190), rgb(170, 230, 255) }, starRate = 11, bubbles = 3,
		ripple = rgb(255, 190, 240), rippleStrength = 0.6, vortex = 0,
		light = rgb(255, 190, 240), lightStrength = 1.1, surge = 1,
	},
	Abyssal = {
		shine = 0.6,
		halo = rgb(226, 74, 255), haloGlow = 1,
		strands = { rgb(60, 236, 255), rgb(214, 62, 255), rgb(255, 190, 255) }, thick = 1.6, haze = 1,
		crystals = 6, crystalSize = 1.6, crystalTall = 1.15,
		wake = { rgb(80, 240, 255), rgb(170, 60, 255) }, wakeLength = 1.5,
		stars = { rgb(232, 150, 255), rgb(120, 240, 255) }, starRate = 14, bubbles = 4,
		ripple = rgb(178, 84, 255), rippleStrength = 0.85, vortex = 0.75,
		light = rgb(176, 70, 255), lightStrength = 2, surge = 1.3,
	},
}

return table.freeze({
	Tag = "LunaraStage", -- a stage part: the creature floats above it, facing its -Z
	Order = { "Normal", "Silver", "Golden", "Diamond", "Rainbow", "Abyssal" },
	Looks = Looks,
	Mesh = 30, -- how wide the supplied mesh is

	-- Middle of each mesh's box from its hinge, read from the GLBs. Roblox turned every mesh half a turn on import.
	Rest = {
		Body = V(0, -0.2218, -0.2295),
		LWing = V(-3.985134, 1.074479, -0.125682), RWing = V(3.985134, 1.074479, -0.125682),
		LTip = V(-2.942035, 2.811064, -0.216225), RTip = V(2.942035, 2.811064, -0.216225),
		Tail1 = V(0, 0.21725, -2.21437), Tail2 = V(0, 0.314804, -2.2348), Tail3 = V(0, 0.699193, -2.756056),
		MoonHalo = V(0, -1.00098, 0), Satellite = V(-0.000133, 0, 0),
	} :: { [string]: Vector3 },
	WakeAt = V(6.12, 4.66304, -2.00787), -- wingtip from the wrist hinge, right side

	HaloScale = 1.08,
	Float = function(width: number): number -- height of its middle above the stage
		return 2 + 0.28 * width
	end,
	Fit = function(width: number): number -- keeps the orbit of the largest one inside a plot
		return if width > 75 then 0.85 else 1
	end,

	Motion = {
		Turn = 0.3, TurnSpeed = 0.16, -- hovering: how far it looks round, and how fast
		Glide = 0.2, -- gliding: widths a second
		Every = 22, Jitter = 7, -- a wing flare and surge each 15 to 29 seconds
	},
	-- Distance in creature widths. Beyond Far it is only the body, the halo and one bold current.
	Detail = { Near = 5, Far = 13, Rich = 2 }, -- Rich: this many of the nearest may have full effects
	Ribbon = { Nodes = 14, Wave = 20 }, -- arcs round the orbit, and how often their widths change each second
	Wake = { Nodes = 5, Step = 0.34 }, -- seconds between the points of a wingtip wake
})
