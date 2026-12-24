--!strict
-- Where profiles are kept. The real one is Roblox's DataStoreService. The mock keeps text in memory and only exists for
-- Studio: it survives leaving and rejoining within one test, not the end of it.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.DataConfig)

local StoreAdapters = {}

function StoreAdapters.storeName(): string
	local live = not RunService:IsStudio() and table.find(Config.LivePlaces, game.PlaceId) ~= nil
	return if live then Config.LiveStore else Config.DevStore
end

function StoreAdapters.real(name: string)
	local store = DataStoreService:GetDataStore(name)
	return {
		name = name,
		update = function(key: string, userId: number, change: (old: any) -> any)
			store:UpdateAsync(key, function(old)
				local new = change(old)
				if new == nil then
					return nil -- cancels the write
				end
				-- The id lets Roblox find the record for a deletion request. Studio's test players have none.
				return new, if userId > 0 then { userId } else nil
			end)
		end,
		budget = function(): number
			return math.min(
				DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead),
				DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardWrite)
			)
		end,
	}
end

-- `records` holds JSON, as the real store does, so anything that would not survive there does not survive here.
-- `before` and `after` run round each request and may wait or error; an error in `after` is a write that did arrive.
function StoreAdapters.mock()
	local mock = {
		name = "Mock",
		records = {} :: { [string]: string },
		requests = 0,
		before = nil :: ((key: string) -> ())?,
		after = nil :: ((key: string) -> ())?,
	}
	function mock.update(key: string, _userId: number, change: (old: any) -> any)
		mock.requests += 1
		if mock.before then
			mock.before(key)
		end
		local text = mock.records[key]
		local new = change(if text then HttpService:JSONDecode(text) else nil)
		if new ~= nil then
			mock.records[key] = HttpService:JSONEncode(new)
		end
		if mock.after then
			mock.after(key)
		end
	end
	function mock.budget(): number
		return 100
	end
	return mock
end

-- A live server always uses the real store. Studio does too when it is allowed to reach it, unless the Workspace
-- attribute SeaEggStore is "Mock". ServerStorage.SeaEggMockSeed (JSON of key to record) fills the mock for a test.
function StoreAdapters.pick()
	if not RunService:IsStudio() then
		return StoreAdapters.real(StoreAdapters.storeName())
	end
	if workspace:GetAttribute("SeaEggStore") ~= "Mock" then
		local ok, problem = pcall(function()
			DataStoreService:GetDataStore(Config.DevStore):GetAsync("StudioCheck")
		end)
		if ok or not string.find(tostring(problem), "not allowed", 1, true) and not string.find(tostring(problem), "403", 1, true) then
			return StoreAdapters.real(Config.DevStore)
		end
	end
	print("Player data: MOCK storage. Nothing outlives this playtest.")
	local mock = StoreAdapters.mock()
	local seed = ServerStorage:FindFirstChild("SeaEggMockSeed")
	if seed and seed:IsA("StringValue") then
		for key, record in HttpService:JSONDecode(seed.Value) do
			mock.records[key] = HttpService:JSONEncode(record)
		end
	end
	return mock
end

return StoreAdapters
