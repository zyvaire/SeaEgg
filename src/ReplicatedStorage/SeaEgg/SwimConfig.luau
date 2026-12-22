--!strict
-- All swim tuning lives here. Speeds are studs/s, rates are studs/s^2, angles are degrees.
return table.freeze({
	Speed = 22,
	VerticalSpeed = 15,
	Acceleration = 60,
	Braking = 110,

	DashSpeed = 44,
	DashDuration = 0.30,
	DashCooldown = 2,
	DashAcceleration = 400,

	-- Multiplies every speed. A future carry system can set the attribute on the Player.
	DefaultMultiplier = 1,
	MultiplierAttribute = "SwimSpeedMultiplier",

	TurnSpeed = 540, -- degrees per second
	-- Limits per unit of character mass, so any avatar scale behaves the same.
	MaxForcePerMass = 500,
	MaxTorquePerMass = 4000,
	OrientationResponsiveness = 40,

	HoverPitch = 12,
	CarryHoverPitch = 60, -- hovering with an egg or creature in hand
	CruisePitch = 72,
	MaxPitch = 82,
})
