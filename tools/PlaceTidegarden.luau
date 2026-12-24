--!strict
-- Edit-mode tool for Task 09C. require(a clone of this module)() places the Tidegarden scenery, hides the 09B pieces it
-- replaces and gives the old egg-shaped fish Tidegarden meshes. require(another clone)("remove") puts the 09B reef back
-- exactly. Both are safe to run again: "apply" always starts from the restored reef, so edited tables take full effect.
-- Run it after InstallTidegarden. Before running any 09B tool again: "remove" first, "apply" afterwards.
-- Everything new is in SeaEggCoralReef.Tidegarden09C. Hidden, moved and recoloured parts stay where they are in the tree
-- and carry their old values in Was09C attributes. Solid rock is never hidden or moved: guardians find their way by it.
local RunService = game:GetService("RunService")
local rgb, V = Color3.fromRGB, Vector3.new

type Piece = {
	area: string,
	name: string,
	kit: string?, -- folder in ReplicatedStorage.SeaEgg, Tidegarden unless given
	x: number,
	z: number,
	tall: number, -- height in studs, the rest follows
	turn: number, -- degrees
	sink: number, -- studs below the lowest ground under its foot
	lean: number?,
	roll: number?,
	far: number?, -- studs at which it stops being drawn, 14 times its largest side unless given
	shadow: boolean?, -- landmarks only
	sway: boolean?, -- ReefLife moves it about its foot like the fans
	tint: Vector3?, -- multiplies the colours of the model's texture, red green blue
}

------------------------------------------------------------------ what 09B pieces make way
-- { kind, x, z }: that coral and its simple far twin.
local HIDE: { { any } } = {
	-- Every stacked disc. TableCoral is the only table coral now.
	{ "PlateCoral", 68, 640 },
	{ "PlateCoral", 79.5, 654.2 },
	{ "PlateCoral", 86, 648 },
	{ "PlateCoral", 89.4, 656.5 },
	{ "PlateCoral", 100.6, 667.6 },
	{ "PlateCoral", 81.6, 717.6 },
	{ "PlateCoral", 58.7, 551.2 },
	{ "PlateCoral", 50, 696 },
	{ "PlateCoral", 97, 797 },
	{ "PlateCoral", -84, 664 },
	{ "PlateCoral", -89.2, 651 },
	{ "PlateCoral", -132, 698 },
	{ "PlateCoral", -135.2, 690 },
	{ "PlateCoral", -121.5, 574 },
	{ "PlateCoral", -61.5, 614.8 },
	{ "PlateCoral", -62.8, 608.1 },
	{ "PlateCoral", -58.3, 701.1 },
	{ "PlateCoral", -33.1, 727.9 },
	{ "PlateCoral", -88, 709 },
	-- King Puffer: thick tubes, pale columns, cyan domes and lilac columns that fought the golden crown.
	{ "TreeCoral", -82, 759 },
	{ "TreeCoral", -101, 738 },
	{ "TreeCoral", -66.5, 752.2 },
	{ "PillarCoral", -96, 757 },
	{ "PillarCoral", -86.2, 719.5 },
	{ "PillarCoral", -82.7, 675.7 },
	{ "PillarCoral", -74, 786 },
	{ "PillarCoral", -81.1, 776.5 },
	{ "PillarCoral", -114, 682 },
	{ "PillarCoral", -116, 676.4 },
	{ "TubeSponge", -83.4, 739.5 },
	{ "FanCoral1", -83.2, 729.6 },
	{ "BrainCoral", -80, 749 },
	{ "BrainCoral", -91, 731 },
	{ "BrainCoral", -57, 752 },
	-- Ember Lion: violet columns behind him and the red pipes and tubes that hid his outline.
	{ "PillarCoral", 55, 742 },
	{ "PillarCoral", 56.8, 754.5 },
	{ "PillarCoral", 61.9, 625.9 },
	{ "PillarCoral", 85.2, 640.3 },
	{ "TreeCoral", 58, 722 },
	{ "TreeCoral", 61.2, 708.4 },
	{ "TubeSponge", 78, 732 },
	{ "TubeSponge", 83.4, 745.5 },
	{ "TubeSponge", 59, 730.7 },
	{ "TubeSponge", 58, 709 },
	{ "TubeSponge", 82, 703 },
	{ "TubeSponge", 99, 674 },
	{ "TubeSponge", 101.4, 680 },
	{ "BrainCoral", 62.8, 734 },
	{ "BrainCoral", 46.3, 704.4 },
	{ "BrainCoral", 84.1, 640.4 },
	{ "FanCoral1", 71, 706 },
	{ "FanCoral1", 47.3, 737 },
	{ "FanCoral2", 65.9, 711.6 },
	{ "PillarCoral", 129, 668 },
	{ "PillarCoral", 131.2, 674.3 },
	{ "PillarCoral", 116, 734 },
	{ "PillarCoral", 118.2, 740.3 },
	{ "Staghorn", 84, 697 },
	{ "BrainCoral", 88, 684 },
	{ "BrainCoral", 46, 710 },
	{ "FanCoral2", 50.8, 728.4 },
	-- Moon Manta: five fans stood in one pile; domes and stubs cluttered the approach.
	{ "FanCoral1", 73, 820 },
	{ "FanCoral2", 80.4, 831.8 },
	{ "FanCoral2", 70, 815 },
	{ "TreeCoral", 105, 789 },
	{ "PillarCoral", 104, 809 },
	{ "PillarCoral", 95, 808 },
	{ "BrainCoral", 79.6, 812.6 },
	{ "BrainCoral", 62, 812 },
	{ "BrainCoral", 54, 801 },
	{ "BrainCoral", 60, 772 },
	-- Pale shells, stars and a dome that sat in the closest views of the eggs.
	{ "Scallop", 52, 648 },
	{ "Scallop", 49, 652 },
	{ "Starfish", 60, 664 },
	{ "Starfish", -33, 694 },
	{ "BrainCoral", -30.1, 723.9 },
	{ "Staghorn", 85.2, 818.2 },
	{ "Staghorn", 58, 796 },
	{ "Staghorn", 99, 796 },
}

-- { folder in the reef, x, z, reach, names or "" for all }: everything there within reach.
local HIDE_GROUPS: { { any } } = {
	-- The pale 09B glacier spires. One crystal cluster says it better.
	{ "Polish09B.Moon", 98, 818, 12, "Rock" },
	{ "Polish09B.Moon", 110, 800, 7, "Rock" },
	{ "Polish09B.Moon", 64, 824, 7, "Rock" },
	{ "Polish09B.Moon", 99, 779, 5, "Rock" },
	{ "Polish09B.Moon", 56, 806, 4, "Rock" },
	{ "Polish09B.Moon", 52, 777, 3.5, "Rock" },
	-- A black boulder in the middle of the way to the Ember eggs.
	{ "Polish09B.Ember", 48.5, 655, 4, "Rock" },
}

-- { kind, x, z, by x, by z, turned by degrees }: keeps its height above the ground.
local MOVE: { { any } } = {
	-- Black basalt right behind the lion, tallest at his head and falling towards his tail. These spires stood further
	-- back, hidden by red fans.
	{ "Rock", 71.3, 722.5, 12.5, -24.5, 0 },
	{ "Rock", 81, 712.1, -1, -8.1, 0 },
	{ "Rock", 89.6, 701.3, -1.1, -2.8, 0 },
	{ "Rock", 86.1, 718.1, -10.6, -11.1, 0 },
	{ "Rock", 93.1, 707, -22.1, 2.5, 0 },
	{ "Rock", 59.7, 719.2, 6.3, -5.2, 0 },
	-- The red fans step aside, so nothing red touches his outline.
	{ "FanCoral1", 79.2, 705.7, -33.2, 12.3, 0 },
	{ "FanCoral1", 91, 688, 5, -6, 0 },
	-- Moon Manta: dark sails left and right of the pale crystals.
	{ "FanCoral2", 86, 821, 18, -13, 40 },
	{ "FanCoral1", 74, 823, 3, 11, -43 },
	-- Calm sand in front of the moon eggs. The grass now hides the feet of the tall kelp.
	{ "SeaGrass", 63, 770, -13.4, 44.6, 0 },
	{ "SeaGrass", 65, 779, -11.5, 36.5, 90 },
}

-- { kind, x, z }: hung in the water next to a cliff. Comes down until its foot is in the ground, or stays if it already is.
local SETTLE: { { any } } = {
	{ "FanCoral1", -110, 683.6 },
	{ "TubeSponge", -114.8, 687.6 },
	{ "SeaGrass", -119.2, 678.8 },
	{ "FanCoral1", 111.5, 732.2 },
	{ "FanCoral1", 124.5, 666.2 },
	{ "FanCoral2", 127.2, 571.4 },
}

-- { from x, to x, by x, by z, down }: the kelp past the deep end, always whole blades. Lower, so the whale shows above it and
-- the cut feet are in the ground. The two curtains were mirror images: now they part, and not in the exact middle.
local FOREST: { { number } } = {
	{ -130, -57, 0, 0, 35 },
	{ -57, -42, -18, 12, 34 },
	{ -42, -29.5, -14, 4, 42 },
	{ -29.5, 0, -16, 14, 50 },
	{ 0, 26, 34, 4, 50 },
	{ 26, 40, 20, -8, 40 },
	{ 40, 57, 10, -4, 38 },
	{ 57, 130, 0, 0, 35 },
}

-- { old school, Tidegarden fish, middle of its round }: as many fish as before, each as long as the one it replaces.
-- ReefLife has the livelier schools close to the route, so these go higher and further out: clear of them, of the shark, of
-- the eggs and of anyone picking one up.
local SCHOOLS: { { any } } = {
	{ "School1", "FlashDart", V(66, 95, 572) },
	{ "School2", "SunAngel", V(-92, 94, 576) },
	{ "School3", "FlashDart", V(-8, 105, 662) },
	{ "School4", "FlashDart", V(72, 96, 668) },
	{ "School5", "SunAngel", V(-84, 101, 730) },
	{ "School6", "FlashDart", V(8, 136, 738) },
	{ "School7", "ReefTang", V(112, 89, 786) },
}
-- The same for the schools of the sanctuary. They keep their rounds.
local HOME_SCHOOLS: { { any } } = {
	{ "School1", "FlashDart" },
	{ "School2", "FlashDart" },
	{ "School3", "SunAngel" },
	{ "School4", "FlashDart" },
	{ "School5", "ReefTang" },
	{ "School6", "SunAngel" }, -- at the gate
}

-- { folder in the reef, x, z, reach, names, by x, by z, down }: moves together, keeps the height above the ground in its middle.
local MOVE_GROUPS: { { any } } = {
	-- The tall kelp stood in front of the crystals from the lane and from the approach. It now closes the right side.
	{ "Gardens", 56, 800, 7, "Section1 Section2 Section3", -6, 22, 2.5 },
	-- Its blades ended square, just above the sand.
	{ "Gardens", 95.7, 767.4, 7, "Section1 Section2 Section3", 0, 0, 2.5 },
}

-- { kind, x, z, colour }
local TINT: { { any } } = {
	-- Near-white shells and stars next to the eggs drew the eye away from them.
	{ "Starfish", 70, 777, rgb(160, 184, 232) },
	{ "Starfish", 53, 782, rgb(160, 184, 232) },
	{ "Scallop", 61, 784, rgb(160, 184, 232) },
	{ "Scallop", 49, 785, rgb(160, 184, 232) },
	{ "Starfish", 47.5, 670, rgb(198, 104, 74) },
	{ "GuardianBed", 79, 803, rgb(164, 176, 206) }, -- paler than Moon Manta, so that he stands out on it
	{ "BrainCoral", -54.3, 696.6, rgb(236, 158, 104) },
	{ "BrainCoral", -38, 731, rgb(246, 190, 112) },
	{ "BrainCoral", -27, 762, rgb(238, 178, 108) },
	{ "BrainCoral", -47, 590, rgb(216, 142, 122) },
	{ "BrainCoral", 27, 640, rgb(206, 104, 72) },
	{ "BrainCoral", 30, 832, rgb(122, 134, 208) },
	{ "BrainCoral", 43.9, 607.9, rgb(226, 142, 122) },
	{ "BrainCoral", -91.1, 587.1, rgb(216, 146, 128) },
	{ "Staghorn", 24, 641.4, rgb(200, 74, 50) },
	{ "FanCoral2", 33.8, 729.9, rgb(222, 88, 62) },
	{ "Staghorn", 45.7, 715.6, rgb(168, 40, 36) },
	{ "FanCoral1", 91, 688, rgb(128, 26, 32) },
	{ "FanCoral1", 79.2, 705.7, rgb(138, 28, 34) },
	{ "Rock", 81, 712.1, rgb(42, 38, 39) },
	{ "Rock", 89.6, 701.3, rgb(54, 48, 46) },
	{ "Rock", 93.1, 707, rgb(46, 42, 42) },
	{ "Limestone", 93, 708, rgb(66, 58, 56) }, -- blue-grey boulder behind the lion
	-- The ledge above Ember Lion, violet and pink until now.
	{ "FanCoral1", 114, 650, rgb(150, 50, 40) },
	{ "FanCoral2", 117.8, 655.2, rgb(196, 86, 54) },
	{ "FanCoral1", 124.5, 666.2, rgb(178, 60, 46) },
	{ "BrainCoral", 117.3, 643.8, rgb(206, 122, 76) },
	{ "Staghorn", 120.7, 647.2, rgb(196, 86, 54) },
	{ "TreeCoral", 141, 660, rgb(150, 50, 40) },
	{ "FanCoral2", 136.9, 663.6, rgb(150, 50, 40) },
	{ "BrainCoral", 143.7, 666.8, rgb(206, 122, 76) },
	{ "FanCoral1", 111.5, 732.2, rgb(178, 60, 46) },
	-- Darker sails behind the white eggs and the pale crystals.
	{ "FanCoral2", 86, 821, rgb(94, 74, 196) },
	{ "FanCoral1", 74, 823, rgb(74, 64, 180) },
}

-- { folder, kind, 09B colour, colour }: the basalt around Ember Lion leaned violet. Now it is charcoal and warm brown.
local RECOLOUR: { { any } } = {
	{ "Polish09B.Ember", "Rock", rgb(54, 38, 52), rgb(46, 41, 40) },
	{ "Polish09B.Ember", "Rock", rgb(74, 46, 58), rgb(66, 55, 50) },
	{ "Polish09B.Ember", "Rock", rgb(98, 56, 62), rgb(90, 66, 56) },
	{ "EmberGarden.Dressing", "NestRim", rgb(112, 64, 79), rgb(92, 64, 54) },
	{ "EmberGarden.Dressing", "NestRim", rgb(136, 75, 77), rgb(108, 78, 64) },
	{ "EmberGarden.Dressing", "NestRim", rgb(155, 97, 85), rgb(128, 96, 80) },
	{ "EmberGarden.Dressing", "Limestone", rgb(103, 76, 91), rgb(78, 66, 62) },
	{ "EmberGarden.Dressing", "Limestone", rgb(121, 87, 94), rgb(92, 76, 68) },
	{ "EmberGarden.Dressing", "Limestone", rgb(114, 81, 93), rgb(86, 71, 64) },
	{ "Vents", "Limestone", rgb(84, 54, 62), rgb(84, 68, 60) },
}

-- { slot, material, 09B colour, colour }: the ground's own rock round Ember Lion, which was mauve. Colour only, the shape stays.
local GROUND: { { any } } = {
	{ 27, Enum.Material.Sand, rgb(88, 108, 156), rgb(116, 132, 172) }, -- the sand of the moon basin, paler for the same reason
	{ 32, Enum.Material.Slate, rgb(110, 62, 66), rgb(98, 70, 58) },
	{ 33, Enum.Material.Basalt, rgb(66, 42, 58), rgb(56, 48, 46) },
}

-- Takes the purple out of the shelf's texture and leaves its orange edge.
local CHARCOAL = V(0.95, 1.2, 0.5)

------------------------------------------------------------------ what comes in
-- One row, one piece. Each cluster is one dominant shape, two supporting ones, few accents.
local PIECES: { Piece } = {
	-- King Puffer: the crown stands beside him on the outer side, never behind his head.
	{ area = "king", name = "GoldenCrown", x = -88, z = 712, tall = 19, turn = 130, sink = 1.4, shadow = true, far = 320 },
	{ area = "king", name = "GoldenCrown", x = -89, z = 702, tall = 12, turn = 75, sink = 0.9 },
	-- West bank, on the way to the King.
	{ area = "west tables", name = "TableCoral", x = -86, z = 661, tall = 11, turn = 10, lean = -3, roll = -8, sink = 1.6, shadow = true, far = 300 },
	{ area = "west tables", name = "TableCoral", x = -94, z = 649, tall = 7.5, turn = -40, lean = -11, roll = -4, sink = 1.2 },
	{ area = "west tables", name = "TableCoral", x = -78, z = 672, tall = 5.5, turn = 70, lean = 5, roll = -6, sink = 0.85 },
	-- East bank, where the red discs were.
	{ area = "east tables", name = "TableCoral", x = 80, z = 638, tall = 8, turn = 185, lean = 5, roll = -18, sink = 1.6, shadow = true, far = 300 },
	{ area = "east tables", name = "TableCoral", x = 86, z = 651, tall = 7.5, turn = 130, lean = -4, roll = -11, sink = 1.2 },
	{ area = "east tables", name = "TableCoral", x = 65, z = 632, tall = 5.5, turn = 240, lean = 8, roll = 0, sink = 0.85 },
	-- Ember Lion: shelves frame the eggs left and right. The kelp is the brightest thing here, so there is one clump only,
	-- on the side without eggs. 15 studs or more stay free on both sides of the way in.
	{ area = "ember", name = "EmberShelf", x = 48, z = 704, tall = 10, turn = 140, sink = 0.8, shadow = true, far = 240, tint = CHARCOAL },
	{ area = "ember", name = "EmberShelf", x = 88, z = 664, tall = 8, turn = 230, sink = 0.6, tint = CHARCOAL },
	{ area = "ember", name = "EmberShelf", x = 37, z = 684, tall = 5, turn = 60, sink = 1.5, tint = CHARCOAL },
	{ area = "ember", name = "EmberKelp", x = 43, z = 710, tall = 15, turn = 10, sink = 0.3, sway = true },
	{ area = "ember", name = "EmberKelp", x = 47, z = 712, tall = 12, turn = 100, sink = 0.3, sway = true },
	{ area = "ember", name = "EmberKelp", x = 41, z = 705, tall = 9, turn = 200, sink = 0.3, sway = true },
	-- Moon Manta: one pale cluster right behind the dark manta, past the reach of its wings.
	{ area = "moon", name = "MoonCrystal", x = 91, z = 816, tall = 25, turn = 0, sink = 1.2, shadow = true, far = 320 },
	{ area = "moon", name = "MoonCrystal", x = 97, z = 807, tall = 13, turn = 110, sink = 0.8 },
	{ area = "moon", name = "MoonCrystal", x = 84.5, z = 821.5, tall = 9, turn = 215, sink = 0.6 },
	{ area = "moon", name = "MoonShelf", kit = "Reef09Garden", x = 62, z = 814, tall = 5.5, turn = 60, sink = 0.6 },
	{ area = "moon", name = "MoonShelf", kit = "Reef09Garden", x = 102, z = 781, tall = 6, turn = 200, sink = 0.6 },
	-- The end of the route: one great blue table coral between the towers, with two smaller ones.
	{ area = "deep", name = "TableCoral", x = -23, z = 857, tall = 15, turn = 0, lean = -13, roll = 4, sink = 2, shadow = true, far = 320, tint = V(0.35, 0.95, 1.6) },
	{ area = "deep", name = "TableCoral", x = -37, z = 854, tall = 9, turn = 130, lean = 9, roll = -6, sink = 1.3, tint = V(0.35, 0.95, 1.6) },
	{ area = "deep", name = "TableCoral", x = -12, z = 851, tall = 5.5, turn = 60, lean = -10, roll = 0, sink = 0.8, tint = V(0.35, 0.95, 1.6) },
}

-- Radius of each model's foot, as a part of its height.
local FOOT: { [string]: number } = { GoldenCrown = 0.26, MoonCrystal = 0.3, TableCoral = 0.3, EmberShelf = 0.5, EmberKelp = 0.07, MoonShelf = 0.45 }
local DETAIL_TAGS = { "SeaEggNear", "SeaEggFar", "SeaEggSway" }

------------------------------------------------------------------ remember and restore
local function remember(part: BasePart)
	if part:GetAttribute("Was09C") then
		return
	end
	part:SetAttribute("Was09C", true)
	part:SetAttribute("Was09CFrame", part.CFrame)
	part:SetAttribute("Was09CColor", part.Color)
	part:SetAttribute("Was09CClear", part.Transparency)
	part:SetAttribute("Was09CShadow", part.CastShadow)
	local tags = {}
	for _, tag in DETAIL_TAGS do
		if part:HasTag(tag) then
			table.insert(tags, tag)
		end
	end
	part:SetAttribute("Was09CTags", table.concat(tags, " "))
end

local function restore(reef: Instance): number
	local count = 0
	for _, part in reef:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("Was09C") then
			part.CFrame = part:GetAttribute("Was09CFrame") :: CFrame
			part.Color = part:GetAttribute("Was09CColor") :: Color3
			part.Transparency = part:GetAttribute("Was09CClear") :: number
			part.CastShadow = part:GetAttribute("Was09CShadow") :: boolean
			for _, tag in string.split(part:GetAttribute("Was09CTags") :: string, " ") do
				if tag ~= "" then
					part:AddTag(tag)
				end
			end
			for name in part:GetAttributes() do
				if string.sub(name, 1, 6) == "Was09C" then
					part:SetAttribute(name, nil)
				end
			end
			count += 1
		elseif part:GetAttribute("Was09CSchool") then
			part:AddTag("SeaEggSchool")
			part:SetAttribute("Was09CSchool", nil)
		end
	end
	return count
end

local function isSolid(part: BasePart): boolean
	return part.CanCollide or part.CanQuery
end

local function hide(part: BasePart)
	assert(not isSolid(part), `{part:GetFullName()} is solid, guardians need it`)
	remember(part)
	for _, tag in DETAIL_TAGS do
		part:RemoveTag(tag) -- ReefDetail would show it again
	end
	part.Transparency, part.CastShadow = 1, false
end

-- The lowest point of a part's box, whichever way it leans.
local function bottomOf(part: BasePart): number
	local at, half = part.CFrame, part.Size / 2
	return at.Y - math.abs(at.RightVector.Y) * half.X - math.abs(at.UpVector.Y) * half.Y - math.abs(at.LookVector.Y) * half.Z
end

local function same(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
end

-- A textured MeshPart ignores its Color. The same mesh as a SpecialMesh can be tinted.
local function tinted(from: MeshPart, colour: Vector3): BasePart
	local part, mesh = Instance.new("Part"), Instance.new("SpecialMesh")
	part.Size, part.CFrame, part.Material = from.Size, from.CFrame, from.Material
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId, mesh.TextureId = from.MeshId, from.TextureID
	mesh.Scale, mesh.VertexColor = from.Size / from.MeshSize, colour
	mesh.Parent = part
	return part
end

------------------------------------------------------------------ the tool
return function(action: string?)
	assert(not RunService:IsRunning(), "Stop Play first")
	local reef = assert(workspace:FindFirstChild("SeaEggCoralReef"), "No reef here")
	local shared = assert(game:GetService("ReplicatedStorage"):FindFirstChild("SeaEgg"), "No SeaEgg folder")
	local want = action or "apply"
	assert(want == "apply" or want == "remove", 'Use "apply" or "remove"')

	-- Check every template before touching the reef.
	local templates: { [string]: Model } = {}
	if want == "apply" then
		for _, p in PIECES do
			local kit = shared:FindFirstChild(p.kit or "Tidegarden")
			local template = kit and kit:FindFirstChild(p.name)
			assert(template and template:IsA("Model"), `{p.kit or "Tidegarden"}.{p.name} is missing`)
			templates[p.name] = template
		end
		for _, row in SCHOOLS do
			local kit = shared:FindFirstChild("Tidegarden")
			local template = kit and kit:FindFirstChild(row[2])
			assert(template and template:IsA("Model"), `Tidegarden.{row[2]} is missing`)
			local body = template:FindFirstChild("Body")
			-- ReefAmbience swims a fish by its CFrame and knows nothing of pivots, so the mesh itself has to face -Z.
			assert(body and body:IsA("MeshPart") and body.PivotOffset.LookVector.Z < -0.99, `The mesh of {row[2]} does not face -Z`)
			templates[row[2]] = template
		end
	end

	local homeFish = assert(workspace:FindFirstChild("SeaEggSanctuary"), "No sanctuary here"):FindFirstChild("Fish") :: Instance
	local back = restore(reef) + restore(homeFish)
	for _, row in GROUND do
		workspace.Terrain:SetMaterialSlot(row[1], row[2], "", if want == "apply" then row[4] else row[3])
	end
	local before = reef:FindFirstChild("Tidegarden09C")
	if before then
		before:Destroy()
	end
	if want == "remove" then
		return `Tidegarden removed, {back} pieces of 09B restored`
	end

	local on = RaycastParams.new()
	on.FilterType = Enum.RaycastFilterType.Include
	on.FilterDescendantsInstances = { workspace.Terrain }
	local function groundAt(x: number, z: number): number
		local hit = workspace:Raycast(V(x, 178, z), V(0, -130, 0), on)
		return if hit then hit.Position.Y else 60
	end
	local function lowestAround(x: number, z: number, radius: number): number
		local low = groundAt(x, z)
		for i = 1, 8 do
			local a = i * math.pi / 4
			low = math.min(low, groundAt(x + math.cos(a) * radius, z + math.sin(a) * radius))
		end
		return low
	end

	-- Every part by its kind. A coral and its simple far twin share a kind and a place.
	local byKind: { [string]: { BasePart } } = {}
	for _, part in reef:GetDescendants() do
		if part:IsA("BasePart") then
			local kind = string.gsub(part.Name, "Far$", "")
			local list = byKind[kind] or {}
			table.insert(list, part)
			byKind[kind] = list
		end
	end
	local missing: { string } = {}
	local function find(kind: string, x: number, z: number): { BasePart }
		local found = {}
		for _, part in byKind[kind] or {} do
			-- Look where 09B had it, so the order of the tables does not matter.
			local at = ((part:GetAttribute("Was09CFrame") or part.CFrame) :: CFrame).Position
			if (V(at.X, 0, at.Z) - V(x, 0, z)).Magnitude < 1.6 then
				table.insert(found, part)
			end
		end
		if #found == 0 then
			table.insert(missing, `{kind} {x},{z}`)
		end
		return found
	end
	local function folderAt(path: string): Instance
		local at: Instance = reef
		for _, name in string.split(path, ".") do
			at = assert(at:FindFirstChild(name), path)
		end
		return at
	end

	local hidden, changed = 0, 0
	for _, row in HIDE do
		for _, part in find(row[1], row[2], row[3]) do
			hide(part)
			hidden += 1
		end
	end
	local function findGroup(path: string, x: number, z: number, reach: number, names: string): { BasePart }
		local found = {}
		for _, part in folderAt(path):GetDescendants() do
			if part:IsA("BasePart") and not isSolid(part) then
				local at = part.Position
				local kind = string.gsub(part.Name, "Far$", "")
				local wanted = names == "" or table.find(string.split(names, " "), kind) ~= nil
				if wanted and (V(at.X, 0, at.Z) - V(x, 0, z)).Magnitude <= reach then
					table.insert(found, part)
				end
			end
		end
		if #found == 0 then
			table.insert(missing, `{path} {x},{z}`)
		end
		return found
	end
	for _, row in HIDE_GROUPS do
		for _, part in findGroup(row[1], row[2], row[3], row[4], row[5]) do
			hide(part)
			hidden += 1
		end
	end
	for _, row in MOVE_GROUPS do
		local x, z = row[2] + row[6], row[3] + row[7]
		local by = V(row[6], groundAt(x, z) - groundAt(row[2], row[3]) - row[8], row[7])
		for _, part in findGroup(row[1], row[2], row[3], row[4], row[5]) do
			remember(part)
			part.CFrame += by
			changed += 1
		end
	end
	for _, row in MOVE do
		for _, part in find(row[1], row[2], row[3]) do
			assert(not isSolid(part), `{part:GetFullName()} is solid, guardians need it`)
			remember(part)
			local at = part.Position
			local x, z = at.X + row[4], at.Z + row[5]
			local to = V(x, at.Y + groundAt(x, z) - groundAt(at.X, at.Z), z)
			part.CFrame = CFrame.new(to) * CFrame.Angles(0, math.rad(row[6]), 0) * part.CFrame.Rotation
			changed += 1
		end
	end
	for _, row in SETTLE do
		local found = find(row[1], row[2], row[3])
		local down = 0
		for _, part in found do
			local at, foot = part.Position, math.min(part.Size.X, part.Size.Z) * 0.3
			down = math.max(down, bottomOf(part) - lowestAround(at.X, at.Z, foot) + 0.3)
		end
		for _, part in found do
			remember(part)
			part.CFrame -= V(0, down, 0)
			changed += 1
		end
	end
	local blades = 0
	for _, blade in folderAt("KelpForestHint"):GetChildren() do
		local foot = blade:FindFirstChild("Section1")
		if foot and foot:IsA("BasePart") then
			local x = foot.Position.X
			for _, row in FOREST do
				if x >= row[1] and x < row[2] then
					blades += 1
					for _, part in blade:GetChildren() do
						if part:IsA("BasePart") then
							remember(part)
							part.CFrame += V(row[3], -row[5], row[4])
							changed += 1
						end
					end
				end
			end
		end
	end
	if blades == 0 then
		table.insert(missing, "KelpForestHint")
	end
	for _, row in TINT do
		for _, part in find(row[1], row[2], row[3]) do
			remember(part)
			part.Color = row[4]
			changed += 1
		end
	end
	for _, row in RECOLOUR do
		local count = 0
		for _, part in folderAt(row[1]):GetDescendants() do
			if part:IsA("BasePart") and string.gsub(part.Name, "Far$", "") == row[2] and same(part.Color, row[3]) then
				remember(part)
				part.Color = row[4]
				count += 1
			end
		end
		if count == 0 then
			table.insert(missing, `{row[1]} {row[2]} colour`)
		end
		changed += count
	end

	local root = Instance.new("Folder")
	root.Name = "Tidegarden09C"
	local folders: { [string]: Folder } = {}
	for _, p in PIECES do
		local folder = folders[p.area]
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = p.area
			folder.Parent = root
			folders[p.area] = folder
		end
		local model = templates[p.name]:Clone()
		model:ScaleTo(model:GetScale() * p.tall / model:GetExtentsSize().Y)
		-- Template pivots are the middle of the box, so half the height lifts the foot to the ground.
		local y = lowestAround(p.x, p.z, (FOOT[p.name] or 0.3) * p.tall) - p.sink
		model:PivotTo(CFrame.new(p.x, y, p.z)
			* CFrame.Angles(0, math.rad(p.turn), 0)
			* CFrame.Angles(math.rad(p.lean or 0), 0, math.rad(p.roll or 0))
			* CFrame.new(0, p.tall / 2, 0))
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				if p.tint and part:IsA("MeshPart") then
					part = tinted(part, p.tint)
				end
				part.Name = p.name
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
				part.CastShadow = p.shadow == true
				local size = math.max(part.Size.X, part.Size.Y, part.Size.Z)
				part:SetAttribute("FarAt", p.far or math.clamp(size * 14, 100, 240))
				part:AddTag("SeaEggNear")
				if p.sway then
					part:AddTag("SeaEggSway")
				end
				part.Parent = folder
			end
		end
		model:Destroy()
	end

	local shoals, swapped = Instance.new("Folder"), 0
	shoals.Name = "fish"
	shoals.Parent = root
	local function swapSchool(old: Instance, name: string, row: { any })
		local mesh = templates[row[2]]:FindFirstChild("Body") :: MeshPart
		local centre = old:GetAttribute("Centre") :: Vector3
		local to: Vector3 = row[3] or centre
		local by = to - centre
		local school = Instance.new("Model")
		school.Name = name
		for name, value in old:GetAttributes() do
			school:SetAttribute(name, value)
		end
		school:SetAttribute("Centre", to)
		for _, was in old:GetChildren() do
			if was:IsA("BasePart") then
				local fish = mesh:Clone()
				fish.Name = "Fish"
				fish.Size *= was.Size.Z / mesh.Size.Z
				fish:PivotTo(was.CFrame + by)
				fish:SetAttribute("FarAt", was:GetAttribute("FarAt") or 240)
				fish:AddTag("SeaEggNear")
				fish.Parent = school
				hide(was)
				swapped += 1
			end
		end
		old:RemoveTag("SeaEggSchool") -- or the hidden fish would go on swimming
		old:SetAttribute("Was09CSchool", true)
		school:AddTag("SeaEggSchool")
		school.Parent = shoals
	end
	for _, row in SCHOOLS do
		swapSchool(folderAt("Fish." .. row[1]), row[1], row)
	end
	for _, row in HOME_SCHOOLS do
		swapSchool(assert(homeFish:FindFirstChild(row[1]), row[1]), "Home" .. row[1], row)
	end
	root.Parent = reef

	if #missing > 0 then
		warn("PlaceTidegarden found nothing at: " .. table.concat(missing, "; "))
	end
	return `Tidegarden placed: {#PIECES} pieces in, {swapped} fish swapped, {hidden} parts hidden, {changed} moved or recoloured, {#missing} not found`
end
