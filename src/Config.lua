-- Config (ModuleScript) - ServerScriptService/SimpleAntiCheat/Config
-- All tuning lives here so the main script never needs editing.

return {
	-- How often each player is checked (seconds)
	CheckInterval = 0.5,

	-- Speed: allowed distance per second = WalkSpeed * SpeedTolerance + SpeedBuffer
	SpeedTolerance = 1.4,
	SpeedBuffer = 6,

	-- Fly: seconds a player may stay airborne before it counts as a flag
	MaxAirTime = 4,
	-- Studs below the root part we look for ground
	GroundCheckDistance = 12,

	-- Teleport: a single jump bigger than this (studs) in one check is a flag
	MaxSingleMove = 80,

	-- Flags needed before action is taken (one bad frame from lag is not enough)
	FlagsToPunish = 3,
	-- Flags slowly decay so honest players with a laggy moment recover
	FlagDecayPerCheck = 0.1,

	-- What to do: "Rubberband" (move back), "Kick"
	Punishment = "Rubberband",
	KickMessage = "Unusual movement detected. Please rejoin.",

	-- Remote spam protection: max calls per second for any watched RemoteEvent
	MaxRemoteCallsPerSecond = 15,

	-- Print flags to the server output (turn off in production)
	Debug = true,
}
