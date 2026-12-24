--!strict
-- What Veilwing's Celestial Veil and voice are made of. How big it is, how it swims and the colours of its hatch are in
-- ExoticConfig; its body's own colours are its artist's pictures (tools/PlaceVeilwing.luau).
local rgb = Color3.fromRGB

export type Look = { main: Color3, second: Color3, bright: Color3, cycle: boolean? } -- of its light, for each mutation
local Looks: { [string]: Look } = {
	Normal = { main = rgb(150, 112, 255), second = rgb(104, 214, 255), bright = rgb(226, 232, 255) },
	Silver = { main = rgb(198, 214, 236), second = rgb(150, 192, 238), bright = rgb(255, 255, 255) },
	Golden = { main = rgb(255, 190, 60), second = rgb(255, 228, 140), bright = rgb(255, 248, 222) },
	Diamond = { main = rgb(120, 228, 255), second = rgb(170, 255, 240), bright = rgb(240, 255, 255) },
	Rainbow = { main = rgb(255, 130, 220), second = rgb(110, 230, 255), bright = rgb(255, 246, 200), cycle = true },
	Abyssal = { main = rgb(168, 60, 255), second = rgb(255, 70, 196), bright = rgb(236, 206, 255) },
}

return table.freeze({
	Looks = Looks,
	Pictures = { -- drawn for Lunara and Tidecrown, or shipped with Roblox
		Star = "rbxassetid://82610478246309", Bubble = "rbxassetid://134027147052804",
		Glow = "rbxasset://textures/whiteCircle.png", Cloud = "rbxasset://textures/particles/smoke_main.dds",
	},
	Crystals = 6, -- that go round it
	Dust = 3, -- star dust a second from each of three places along its body
	Edge = 2.2, -- the same from each of the six points of its wings' edges
	Trail = 0.85, -- seconds the light behind its star lasts at its usual pace
	WingTrail = 0.4, -- the same behind the tips of its wings
	Sway = 0.085, -- radians each of the last three bones of its tail swings out in a bend, a moment after the rest of it
	Wave = 11, -- seconds from one wave of light, gem to wingtips, to the next
	Ripple = 26, -- seconds from one ring in the water to the next
	Call = 31, -- the same for its voice
	Fade = 0.7, -- seconds it takes to change from one of its movements to another

	-- Pro Sound Effects, from Roblox's own library: a bull's cry slowed far down in a long echo, over a humming cave.
	Sound = {
		Voice = { "rbxassetid://9119635848", "rbxassetid://9125927348" }, VoiceSpeed = 0.42, VoiceVolume = 0.9,
		Hum = "rbxassetid://9113731775", HumSpeed = 0.6, HumVolume = 0.16,
		Wave = "rbxassetid://9113605893", WaveSpeed = 0.5, WaveVolume = 0.35,
	},
	Hatch = {
		Loud = 0.5, -- all of it together
		Hum = "rbxassetid://9113731775", Rise = "rbxassetid://9117169229", Chimes = "rbxassetid://9120751110",
		Open = "rbxassetid://9126111846", Rush = "rbxassetid://9119418342",
		-- Its call, three voices at once. `from`: where in the recording it begins.
		Call = {
			{ id = "rbxassetid://9119635848", speed = 0.5, volume = 1.3, from = 1 },
			{ id = "rbxassetid://9114296792", speed = 0.45, volume = 0.8, from = 1.2 },
			{ id = "rbxassetid://9125894305", speed = 0.6, volume = 0.5, from = 3 },
		},
	},
})
