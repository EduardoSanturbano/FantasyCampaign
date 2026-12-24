--!strict
-- Each player's profile in a DataStore: their character slots (an Appearance each, name
-- included), and later their campaigns. DataStores belong to the whole experience, so the
-- campaign place reads and writes the same profiles.
--
--   Profile_v1 / player_<userId> = { version = 1, slots = { [1] = Appearance?, [2] = ..., [3] = ... } }
--
-- The first load of a player who made a character before slots existed moves that character
-- (Appearance_v1) into slot 1. If DataStores are unavailable (Studio without API access), it
-- keeps working in memory for the session and warns.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)

type Appearance = CharacterOptions.Appearance
export type Profile = { version: number, slots: { [number]: Appearance } }

local MAX_ATTEMPTS = 3

local function open(name: string): DataStore?
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, name)
	if ok then
		return result
	end
	warn(`[ProfileStore] DataStore {name} unavailable, profiles won't persist: {result}`)
	return nil
end
local profiles = open("Profile_v1")
local legacy = open("Appearance_v1")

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
	warn(`[ProfileStore] {label} failed: {lastError}`)
	return false, tostring(lastError)
end

local ProfileStore = {}

ProfileStore.MAX_SLOTS = 3
ProfileStore.OPEN_SLOTS = 1 -- slots players can use for now; the others show locked

local function clean(data: any): Profile
	local profile: Profile = { version = 1, slots = {} }
	if type(data) == "table" and type(data.slots) == "table" then
		for i = 1, ProfileStore.MAX_SLOTS do
			local slot = data.slots[i] or data.slots[tostring(i)]
			if type(slot) == "table" then
				profile.slots[i] = CharacterOptions.Sanitize(slot)
			end
		end
	end
	return profile
end

-- The player's profile. `ok` is false when the store could not be read: callers must then not
-- save over it (they would erase real data).
function ProfileStore.Load(player: Player): (boolean, Profile)
	if not profiles or player.UserId <= 0 then
		return true, clean(nil)
	end
	local store = profiles :: DataStore
	local ok, data = withRetries(`Load {player.Name}`, function()
		return store:GetAsync(keyFor(player))
	end)
	if not ok then
		return false, clean(nil)
	end
	if data ~= nil then
		return true, clean(data)
	end
	-- no profile yet: bring over a character made before slots existed
	local profile = clean(nil)
	if legacy then
		local oldStore = legacy :: DataStore
		local readOld, old = withRetries(`Load legacy {player.Name}`, function()
			return oldStore:GetAsync(keyFor(player))
		end)
		if not readOld then
			return false, profile
		end
		if type(old) == "table" then
			profile.slots[1] = CharacterOptions.Sanitize(old)
		end
	end
	return true, profile
end

function ProfileStore.Save(player: Player, profile: Profile): boolean
	if not profiles or player.UserId <= 0 then
		return true
	end
	local store = profiles :: DataStore
	-- slots are saved as a string-keyed map: DataStores keep arrays with holes badly
	local slots = {}
	for i, slot in profile.slots do
		slots[tostring(i)] = slot
	end
	local ok = withRetries(`Save {player.Name}`, function()
		store:SetAsync(keyFor(player), { version = profile.version, slots = slots }, { player.UserId })
		return nil
	end)
	return ok
end

-- What the slots screen shows: per slot, the character's name and race, or false if empty.
function ProfileStore.Summary(profile: Profile): { any }
	local summary = {}
	for i = 1, ProfileStore.MAX_SLOTS do
		local slot = profile.slots[i]
		summary[i] = if slot then { name = slot.name, race = slot.race, bodyType = slot.bodyType } else false
	end
	return summary
end

return ProfileStore
