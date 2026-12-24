--!strict
-- What Riftfang's aura and voice are made of. How big it is, how it swims and its colours are in ExoticConfig; the colours
-- of its magma are in Collection.Exotics.Riftfang, as its artist supplied them.
return table.freeze({
	Pictures = { -- drawn for Lunara and Tidecrown
		Flow = "rbxassetid://140464009145940", Bubble = "rbxassetid://134027147052804",
		Ember = "rbxasset://textures/whiteCircle.png", Steam = "rbxasset://textures/particles/smoke_main.dds",
	},
	Embers = 9, -- a second from each of its five vents
	Steam = 4, -- bubbles a second from each side of the gills
	Heat = { Count = 4, Seen = 0.2 }, -- ribbons of hot water over its back, and how much of them shows
	Growl = 22, -- seconds from one to the next
	Settle = 3, -- how long after its hatch the magma takes to calm down
	Gape = 0.62, -- radians its jaw opens beyond its swim as it leaves the egg

	-- Pro Sound Effects, from Roblox's own library, slowed far down.
	Sound = {
		Voice = { "rbxassetid://9125842137", "rbxassetid://9114630281" }, VoiceSpeed = 0.5, VoiceVolume = 1,
		Hum = "rbxassetid://9112823552", HumSpeed = 0.55, HumVolume = 0.14,
		Wave = "rbxassetid://9113605893", WaveSpeed = 0.45, WaveVolume = 0.35,
	},
	Hatch = { Rumble = "rbxassetid://9112823563", Boom = "rbxassetid://9113220485" },
})
