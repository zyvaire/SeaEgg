--!strict
-- What Riftfang's aura and voice are made of. How big it is, how it swims and its colours are in ExoticConfig; the colours
-- of its magma are in Collection.Exotics.Riftfang, as its artist supplied them.
return table.freeze({
	Pictures = { -- drawn for Lunara and Tidecrown
		Flow = "rbxassetid://140464009145940", Bubble = "rbxassetid://134027147052804",
		Ember = "rbxasset://textures/whiteCircle.png", Steam = "rbxasset://textures/particles/smoke_main.dds",
	},
	Embers = 9, -- a second from each of its five vents
	EmberDraw = -1.1, -- how long and thin an ember is
	Steam = 4, -- bubbles a second from each side of the gills
	Heat = { Count = 4, Seen = 0.2 }, -- ribbons of hot water over its back, and how much of them shows
	Growl = 22, -- seconds from one to the next
	Settle = 3, -- how long after its hatch the magma takes to calm down
	Gape = 0.48, -- radians its jaw opens beyond its swim as it roars
	Roar = { From = 0.3, Open = 0.35, Shut = 1.65, Close = 0.3 }, -- seconds after it bursts out: jaw and sound together

	-- Pro Sound Effects, from Roblox's own library, slowed far down.
	Sound = {
		Voice = { "rbxassetid://9125842137", "rbxassetid://9114630281" }, VoiceSpeed = 0.5, VoiceVolume = 1,
		Hum = "rbxassetid://9112823552", HumSpeed = 0.55, HumVolume = 0.14,
		Wave = "rbxassetid://9113605893", WaveSpeed = 0.45, WaveVolume = 0.35,
	},
	Hatch = {
		Loud = 0.42, -- all of it together; at 1 the burst and the roar overload the speakers
		Rumble = "rbxassetid://9112823563", Boom = "rbxassetid://9113220485", Wave = "rbxassetid://9113605893",
		-- Two voices at once, one under the other, so that it is a bigger roar than its growl.
		Roar = { { id = "rbxassetid://9114630281", speed = 0.46, volume = 1.5 }, { id = "rbxassetid://9125842137", speed = 0.36, volume = 1.2 } },
	},
})
