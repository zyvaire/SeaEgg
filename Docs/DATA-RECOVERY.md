# Recovering a player's saved reef

For the owner only. Nothing in the game can do any of this: there is no remote, command or button for it. The snippets run in Studio's command bar and need **Game Settings → Security → Enable Studio Access to API Services**. Switch it off again afterwards. The setting is on in SeaEggDev since 11F.3. These snippets follow Roblox's documentation but have not been run yet.

Stores: `SeaEggPlayers_Dev_v1` for testing, `SeaEggPlayers_v1` for the live place once its PlaceId is in `DataConfig.LivePlaces`. Key: `User_<UserId>`. **Check the store name before every write.**

## What the game does by itself

- **Load fails:** six tries over about 40 seconds, then the player is sent away with a message. Nothing is written over their record.
- **Record has lost its shape, or a version upgrade fails:** the player is sent away and the record stays exactly as it is. This is when you need the steps below.
- **One item is unusable** (removed species, broken value, duplicate id): it moves to `data.recovery` with the reason. It comes back by itself when the config knows it again. Duplicates stay there for you to judge.
- **A creature's spot no longer works:** it goes to the bag.

## 1. Look at the versions

Roblox keeps the state before the first write of each hour, for 30 days.

```lua
local s = game:GetService("DataStoreService"):GetDataStore("SeaEggPlayers_Dev_v1")
local pages = s:ListVersionsAsync("User_123", Enum.SortDirection.Descending)
for _, v in pages:GetCurrentPage() do
	local r = s:GetVersionAsync("User_123", v.Version)
	local ok, text = pcall(function() return `{r.data.economy.shells} shells, {#r.data.inventory.items} items` end)
	print(v.Version, os.date("!%F %T", v.CreatedTime // 1000), ok and text or "damaged")
end
```

## 2. Put a good version back

The player must be out of the game. This refuses while a server holds the record, and moves the clock forward so the recovery itself pays no offline earnings.

```lua
local s = game:GetService("DataStoreService"):GetDataStore("SeaEggPlayers_Dev_v1")
local good = s:GetVersionAsync("User_123", "PASTE_VERSION")
good.lock, good.offline, good.saved = nil, nil, nil
good.data.accounted = os.time()
s:UpdateAsync("User_123", function(now)
	if now and now.lock and os.time() - now.lock.at < 300 then warn("Still in a server, nothing changed") return nil end
	return good, { 123 }
end)
```

The damaged record stays available as an older version for 30 days.

## Stuck behind "your last visit is still being saved"

Only happens after a server crashed. It clears by itself five minutes after that server's last save.

## A request to erase a player's data

Register the key pattern `User_{UserId}` in Creator Hub so Roblox can do this, or call `RemoveAsync("User_<UserId>")`. A server that still has the player will not write the record back.
