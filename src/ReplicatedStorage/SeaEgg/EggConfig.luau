--!strict
-- All tuning for egg stealing, carrying and guardians. Distances are studs, times are seconds.
-- A nest is found by its GuardianAnchor (tag SeaEggGuardian). Its settings come from Nests[NestKind],
-- where NestKind is an attribute on the nest model; without one it uses CoralReef.
export type Guardian = {
	name: string,
	ChaseSpeed: number,
	Acceleration: number,
	ReturnSpeed: number,
	TurnSpeed: number, -- degrees per second
	WakeTime: number, -- eyes open, starts to rise
	AngryTime: number, -- inflates and turns; WakeTime + AngryTime is the thief's head start
	SettleTime: number,
	Rise: number, -- how far it lifts off the bed before it swims
	Radius: number, -- kept clear of solid rock and sand
	CatchRadius: number, -- from its body centre to the diver's centre
	FirstLunge: number, -- no lunge until this long after the chase starts
	LungeRange: number,
	LungeWindup: number, -- slows down with its mouth open
	LungeAimTime: number, -- the lunge direction is fixed this long after the windup starts
	LungeSpeed: number,
	LungeTime: number,
	LungeCooldown: number,
	RecoverTime: number,
	RecoverSpeed: number,
	TireAfter: number, -- a chase longer than this slowly speeds up, so nobody can circle forever
	TireGain: number, -- studs/s added per second after that
	TireMax: number,
}
export type Nest = { guardian: Guardian, eggName: string, rarity: string, eggPattern: string }

local KingPuffer: Guardian = {
	name = "King Puffer",
	ChaseSpeed = 20,
	Acceleration = 30,
	ReturnSpeed = 30,
	TurnSpeed = 170,
	WakeTime = 0.5,
	AngryTime = 1,
	SettleTime = 1.4,
	Rise = 4,
	Radius = 9,
	CatchRadius = 10.5,
	FirstLunge = 2,
	LungeRange = 21,
	LungeWindup = 0.55,
	LungeAimTime = 0.2,
	LungeSpeed = 40,
	LungeTime = 0.5,
	LungeCooldown = 2.5,
	RecoverTime = 1.1,
	RecoverSpeed = 8,
	TireAfter = 30,
	TireGain = 0.3,
	TireMax = 28,
}

local nests: { [string]: Nest } = {
	CoralReef = { guardian = KingPuffer, eggName = "Sunstripe Egg", rarity = "Common", eggPattern = "^SunstripeEgg%d+$" },
}

return table.freeze({
	Nests = nests,

	StealTime = 0.6,
	StealReach = 12, -- where the prompt appears, in all three dimensions
	ReachSlack = 4, -- allowed on top for network delay
	DeliverTime = 0.4,
	DeliverReach = 16,

	CarrySpeed = 0.85, -- multiplies SwimSpeedMultiplier
	CarryHeight = 2.5, -- every carried egg is shown at this height
	-- In the upper torso's space: held out past the head, so the egg shows ahead of the diver from behind.
	CarryOffset = CFrame.new(0, 3.3, -1.1),
	DropKey = Enum.KeyCode.Q,
	DropButton = Enum.KeyCode.ButtonB,

	SafeZ = 508, -- the line across the sanctuary exit; safety is toward -Z
	GuardianMinZ = 534, -- a guardian's centre never passes this, so its body stays outside the shell arch

	RespawnTime = 30, -- a delivered egg's place in the nest stays empty this long
	OutsideLimit = 120, -- a thief who hides this long loses the egg
	InsideLimit = 180, -- and so does one who never delivers

	-- Movement check while carrying. Allowance refills at PlausibleSpeed up to PlausibleBurst.
	PlausibleSpeed = 27,
	PlausibleBurst = 40,
	CheckEvery = 0.1,

	CatchPause = 0.5, -- the bubble burst shows for this long before the trip home
})
