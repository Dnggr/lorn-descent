-- Every tunable movement number. Units: studs, seconds, studs/second.
return {
	Gravity = 110,
	TerminalSpeed = 220,
	MaxStep = 1 / 20, -- longest simulated frame, so lag spikes can't launch the player

	-- Ground
	WalkSpeed = 18,
	SprintSpeed = 32,
	GroundAccel = 170,
	StopDecel = 130,
	OverspeedDecel = 14, -- how slowly extra momentum bleeds off while running

	-- Air
	AirAccel = 45,
	AirControlSpeed = 20,
	JumpSpeed = 42,
	CoyoteTime = 0.12,
	JumpBuffer = 0.12,

	-- Body
	HoverHeight = 3, -- root part centre above the floor
	SlideHoverHeight = 1.7,
	MaxSlopeY = 0.7,
	GroundSnap = 1,

	-- Slide
	SlideMinSpeed = 20,
	SlideEndSpeed = 10,
	SlideBoost = 10,
	SlideBoostCooldown = 1.2,
	SlideFriction = 11,
	SlideMaxSpeed = 75,

	-- Wall-run
	WallRunMinSpeed = 14,
	WallRunSpeed = 30,
	WallRunTime = 1.7,
	WallRunGravityScale = 0.15,
	WallRunMaxRise = 8,
	WallReach = 2.6,
	WallRunCooldown = 0.35,
	WallJumpOut = 26,
	WallJumpUp = 38,

	-- Climbing picks
	ClimbReach = 3.4,
	ClimbStandOff = 1.6,
	ClimbSpeed = 12,
	ClimbLeapCost = 18,
	ClimbLeapSpeed = 40,

	MaxStamina = 100,
	StaminaHang = 4,
	StaminaClimb = 13,
	StaminaRegen = 45,

	-- Mantle
	MantleReach = 2.8,
	MantleMaxHeight = 4.2, -- ledge height above the root part
	MantleTime = 0.24,

	-- Grapple
	GrappleRange = 200,
	HookSpeed = 420,
	ReelInSpeed = 34,
	ReelOutSpeed = 48,
	MinRope = 5,
	MaxRope = 240,
	RopeStiffness = 14,
	RopeMaxCorrection = 40,
	GrappleJumpBoost = 22,

	-- Falls (impact speed)
	SafeImpact = 78,
	FatalImpact = 150,
	HealthRegen = 12,
	HealthRegenDelay = 4,
}
