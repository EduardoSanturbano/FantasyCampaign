--!strict
-- Loads and saves each player's chosen appearance in a DataStore.
-- If DataStores are unavailable (e.g. Studio without API access), it keeps working
-- in memory for the session and warns, so the creator can still be tested.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)

type Appearance = CharacterOptions.Appearance

local STORE_NAME = "Appearance_v1"
local MAX_ATTEMPTS = 3

local store: DataStore? = nil
do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
	if ok then
		store = result
	else
		warn(`[AppearanceStore] DataStore unavailable, appearances won't persist: {result}`)
	end
end

local function keyFor(player: Player): string
	return `player_{player.UserId}`
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T | string)
	local lastError: any
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < MAX_ATTEMPTS then
			task.wait(attempt)
		end
	end
	warn(`[AppearanceStore] {label} failed: {lastError}`)
	return false, tostring(lastError)
end

local AppearanceStore = {}

-- Returns the saved appearance, or nil if the player never finished character creation.
-- `ok` is false when the store could not be read, so callers don't treat it as a new player
-- and overwrite real data.
function AppearanceStore.Load(player: Player): (boolean, Appearance?)
	if not store or player.UserId <= 0 then
		return true, nil
	end
	local activeStore = store :: DataStore
	local ok, data = withRetries(`Load {player.Name}`, function()
		return activeStore:GetAsync(keyFor(player))
	end)
	if not ok then
		return false, nil
	end
	if data == nil then
		return true, nil
	end
	return true, CharacterOptions.Sanitize(data)
end

function AppearanceStore.Save(player: Player, appearance: Appearance): boolean
	if not store or player.UserId <= 0 then
		return true
	end
	local activeStore = store :: DataStore
	local ok = withRetries(`Save {player.Name}`, function()
		activeStore:SetAsync(keyFor(player), appearance, { player.UserId })
		return nil
	end)
	return ok
end

return AppearanceStore
