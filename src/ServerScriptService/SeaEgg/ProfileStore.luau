--!strict
-- Loading and saving whole profiles, one owner at a time. Every request is an UpdateAsync that first checks, in the
-- same atomic step, who holds the record. It knows nothing about Players or the game, and gets its data store, clock
-- and waiting from outside, so the tests run it with their own.
--
-- A record is { data, lock = { id, at }?, saved, offline }. `lock.id` belongs to one visit of one player. `saved`
-- names the last write, so a write that succeeded but was reported as failed is recognised when it is tried again.
local Config = require(script.Parent.DataConfig)
local Items = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("Items"))
local OfflineEarnings = require(script.Parent.OfflineEarnings)
local ProfileSchema = require(script.Parent.ProfileSchema)

-- update calls `change` with the stored value and writes what it returns; nil writes nothing. May yield and may error.
export type Adapter = {
	name: string,
	update: (key: string, userId: number, change: (old: any) -> any) -> (),
	budget: () -> number,
}
export type Session = { key: string, userId: number, id: string, writes: number, busy: boolean, renewed: number }
export type Loaded = { data: ProfileSchema.Data, new: boolean, award: OfflineEarnings.Award? }
type Clock = { now: () -> number, wait: (seconds: number) -> (), random: () -> number }

local ProfileStore = {}

function ProfileStore.new(adapter: Adapter, clock: Clock)
	local store = { adapter = adapter }

	local function backOff(try: number)
		local delay = math.min(Config.LongestDelay, Config.FirstDelay * 2 ^ (try - 1))
		clock.wait(delay * (1 + clock.random()))
	end

	function store.session(userId: number, id: string): Session
		return { key = Config.KeyPrefix .. userId, userId = userId, id = id, writes = 0, busy = false, renewed = 0 }
	end

	local function held(record: any, session: Session, now: number): boolean
		local lock = record.lock
		return type(lock) == "table" and lock.id ~= session.id and type(lock.at) == "number" and math.abs(now - lock.at) < Config.LockExpiry
	end

	-- Claims the record and pays offline earnings in one write, so they are paid exactly once whatever happens next.
	-- Returns the profile, or nil and Failed, Locked, Corrupt, Newer or Cancelled. After any of those nothing of the
	-- player's was changed.
	function store.load(session: Session, cancelled: () -> boolean, trouble: (reason: string) -> ()): (Loaded?, string?)
		local tries, waited = 0, 0
		while not cancelled() do
			local result: Loaded?, reason: string? = nil, nil
			local ok, problem = pcall(adapter.update, session.key, session.userId, function(old: any)
				result, reason = nil, nil -- the store may run this again if the record changed underneath
				local now = clock.now()
				if old == nil then
					local data = ProfileSchema.fresh(now)
					result = { data = data, new = true, award = nil }
					return { data = ProfileSchema.copy(data), lock = { id = session.id, at = now }, new = true }
				elseif type(old) ~= "table" or type(old.data) ~= "table" then
					reason = "Corrupt"
					return nil
				elseif held(old, session, now) then
					reason = "Locked"
					return nil
				end
				local data, why = ProfileSchema.read(old.data, session.userId, now)
				if not data then
					reason = why
					return nil
				end
				if type(old.lock) == "table" and old.lock.id == session.id then
					-- An earlier try did arrive. Its award is already inside `data`.
					result = { data = data, new = old.new == true, award = old.offline }
					return nil
				end
				local rate = 0
				for _, item in data.inventory.items do
					if item.kind == "Creature" and item.placed then
						rate += Items.income(item.species, item.size, item.mutation)
					end
				end
				local award = OfflineEarnings.between(rate, data.accounted, now)
				data.economy.owed += award.amount -- EconomyService moves it to the wallet as far as it fits
				data.accounted = math.max(data.accounted, now)
				result = { data = data, new = false, award = award }
				return { data = ProfileSchema.copy(data), lock = { id = session.id, at = now }, offline = award }
			end)
			if ok and result then
				session.renewed = clock.now()
				return result, nil
			elseif ok and reason == "Locked" then
				if waited >= Config.LockedWait then
					return nil, "Locked"
				end
				trouble("Locked")
				local pause = Config.LockedEvery * (1 + 0.3 * clock.random())
				waited += pause
				clock.wait(pause)
			elseif ok and reason then
				return nil, reason
			else
				tries += 1
				warn(`Loading {session.key} failed ({tries} of {Config.LoadTries}): {problem}`)
				if tries >= Config.LoadTries then
					return nil, "Failed"
				end
				trouble("Retrying")
				backOff(tries)
			end
		end
		return nil, "Cancelled"
	end

	-- Writes `data`, or only the lock when it is nil. `release` gives the record up. One write per session at a time, in
	-- order. Returns true, or false and Failed or Lost. Lost means another server owns the record: stop saving.
	function store.save(session: Session, data: ProfileSchema.Data?, release: boolean, stop: () -> boolean): (boolean, string?)
		if data and not ProfileSchema.sound(data) then
			warn(`Refused to save {session.key}: the data is not sound`)
			return false, "Failed"
		end
		while session.busy do
			clock.wait(0.1)
		end
		session.busy = true
		session.writes += 1
		local mark = `{session.id}#{session.writes}`
		local saved, reason = false, "Failed" :: string?
		for try = 1, Config.SaveTries do
			local outcome: string? = nil
			local ok, problem = pcall(adapter.update, session.key, session.userId, function(old: any)
				outcome = nil
				if type(old) ~= "table" then
					outcome = "Lost" -- erased, for example at the player's request. Never bring it back
					return nil
				elseif old.saved == mark then
					outcome = "Saved"
					return nil
				elseif type(old.lock) ~= "table" or old.lock.id ~= session.id then
					outcome = "Lost"
					return nil
				end
				outcome = "Saved"
				local record = table.clone(old)
				record.data = if data then ProfileSchema.copy(data) else old.data
				record.lock = if release then nil else { id = session.id, at = clock.now() }
				record.saved = mark
				if data then
					record.new, record.offline = nil, nil -- the player has seen these
				end
				return record
			end)
			if ok and outcome then
				saved, reason = outcome == "Saved", if outcome == "Saved" then nil else outcome
				break
			end
			warn(`Saving {session.key} failed ({try} of {Config.SaveTries}): {problem}`)
			if try == Config.SaveTries or stop() then
				break
			end
			backOff(try)
		end
		if saved then
			session.renewed = clock.now()
		end
		session.busy = false
		return saved, reason
	end

	return store
end

export type Store = typeof(ProfileStore.new(nil :: any, nil :: any))

return ProfileStore
