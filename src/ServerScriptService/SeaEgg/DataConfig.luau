--!strict
-- Tuning for saving, loading and offline earnings. Times are seconds. Server only.
return table.freeze({
	-- One record per player, "User_<UserId>". Every place uses the development store until its PlaceId is listed
	-- here, and Studio always does, so testing can never touch live progress. List the live place before launch.
	LivePlaces = {} :: { number },
	LiveStore = "SeaEggPlayers_v1",
	DevStore = "SeaEggPlayers_Dev_v1",
	KeyPrefix = "User_",

	AutoSave = 90, -- between saves of one player, give or take 10%
	SoonAfter = 20, -- after gaining or losing an egg or creature, save this soon, and never closer together than this
	AfterFailure = 30, -- until the next try when a save failed for good
	SpareRequests = 5, -- autosaves wait while the server has fewer data store requests left

	-- A server owns a record while it has the player. Every save renews that. A server that crashed stops renewing,
	-- and its claim runs out. Must stay well over AutoSave.
	LockExpiry = 300,
	LockedWait = 60, -- how long a joining player waits for their last server to finish
	LockedEvery = 3,

	LoadTries = 6,
	SaveTries = 5,
	FirstDelay = 1, -- doubles with every try, plus up to as much again at random
	LongestDelay = 12,
	ShutdownTime = 25, -- Roblox allows 30

	Offline = table.freeze({
		Share = 0.25, -- of normal income
		Longest = 8 * 3600,
		PopupAfter = 5 * 60, -- shorter absences still pay, without the popup
	}),
})
