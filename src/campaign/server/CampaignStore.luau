--!strict
-- The campaign's progress, in a DataStore. A campaign belongs to its leader's character (the
-- host keeps the story; the others keep only their characters and rejoin the host's campaign):
--
--   Campaign_v1 / campaign_<leaderUserId>_<leaderSlot> = Progress
--
-- Progress is kept in memory while the server runs and written when it changes (debounced), every
-- few minutes and when the server closes. If DataStores are unavailable (Studio without API
-- access) it works in memory and warns.

local DataStoreService = game:GetService("DataStoreService")

export type Progress = {
	version: number,
	leader: number, -- the leader's UserId
	leaderSlot: number,
	scene: string, -- where the party is: "Tavern" first
	step: string, -- how far into the scene's story: "arrival" before anything happened
	flags: { [string]: any }, -- story choices and facts, by name
	members: { number }, -- who played in it (UserIds), most recent party
	created: number,
	updated: number,
	sessions: number,
}

local CampaignStore = {}

local store: DataStore? = nil
do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, "Campaign_v1")
	if ok then
		store = result
	else
		warn(`[CampaignStore] DataStore unavailable, progress won't persist: {result}`)
	end
end

local function keyFor(leader: number, slot: number): string
	return `campaign_{leader}_{slot}`
end

local function fresh(leader: number, slot: number): Progress
	local now = os.time()
	return {
		version = 1,
		leader = leader,
		leaderSlot = slot,
		scene = "Tavern",
		step = "arrival",
		flags = {},
		members = {},
		created = now,
		updated = now,
		sessions = 0,
	}
end

-- A campaign that never started (Studio's "ResetCampaign" uses it to start over).
function CampaignStore.Fresh(leader: number, slot: number): Progress
	return fresh(leader, slot)
end

local function clean(data: any, leader: number, slot: number): Progress
	local progress = fresh(leader, slot)
	if type(data) ~= "table" then
		return progress
	end
	if type(data.scene) == "string" then
		progress.scene = data.scene
	end
	if type(data.step) == "string" then
		progress.step = data.step
	end
	if type(data.flags) == "table" then
		progress.flags = data.flags
	end
	if type(data.members) == "table" then
		progress.members = data.members
	end
	progress.created = if type(data.created) == "number" then data.created else progress.created
	progress.sessions = if type(data.sessions) == "number" then data.sessions else 0
	return progress
end

local function retry<T>(label: string, fn: () -> T): (boolean, T | string)
	local last: any
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		last = result
		task.wait(attempt)
	end
	warn(`[CampaignStore] {label} failed: {last}`)
	return false, tostring(last)
end

-- The campaign's progress (a fresh one if it never started). `ok` is false if it could not be
-- read: then nothing is saved over it.
function CampaignStore.Load(leader: number, slot: number): (boolean, Progress)
	if not store or leader <= 0 then
		return true, fresh(leader, slot)
	end
	local s = store :: DataStore
	local ok, data = retry(`Load {keyFor(leader, slot)}`, function()
		return s:GetAsync(keyFor(leader, slot))
	end)
	if not ok then
		return false, fresh(leader, slot)
	end
	return true, clean(data, leader, slot)
end

function CampaignStore.Save(progress: Progress): boolean
	if not store or progress.leader <= 0 then
		return true
	end
	local s = store :: DataStore
	progress.updated = os.time()
	local ok = retry(`Save {keyFor(progress.leader, progress.leaderSlot)}`, function()
		s:SetAsync(keyFor(progress.leader, progress.leaderSlot), progress, { progress.leader })
		return nil
	end)
	return ok
end

return CampaignStore
