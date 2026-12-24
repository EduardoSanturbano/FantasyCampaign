--!strict
-- Levels on the server (shared/Progression). When the campaign reaches a milestone (the flag
-- "nivel" set by a chapter's ending), every party member's character goes up to that level (never
-- down); a character joining a campaign further along catches up too. Each player then spends
-- their free points on the level-up screen (client/LevelUp), confirmed all at once; the server checks
-- and saves them in the character's slot (CharacterService.SetProgress).
--
-- Remotes: Progress (server -> client) { nivel, race, unspent, stats, life, weapon,
-- newSkills, gained (levels just gained) } and
-- ProgressSpend (client -> server, { [attribute] = points }).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Progression = require(ReplicatedStorage.Shared.Progression)

local LevelService = {}

export type Deps = {
	appearance: (Player) -> any,
	setProgress: (Player, number, { [string]: number }) -> any,
	campaignLevel: () -> number,
	runic: () -> boolean, -- the runic blade was forged
}

local deps: Deps
local progressRemote: RemoteEvent

local function send(player: Player, newSkills: { string }?, gained: number?)
	local a = deps.appearance(player)
	if not a then
		return
	end
	progressRemote:FireClient(player, {
		nivel = Progression.Level(a),
		race = a.race,
		unspent = Progression.Unspent(a),
		stats = Progression.Stats(a),
		life = Progression.Life(a),
		weapon = Equipment.Equipped(a, deps.runic()),
		newSkills = newSkills or {}, -- ids
		gained = gained or 0,
	})
end

-- a player's character up to the campaign's level, if it is behind
local function catchUp(player: Player)
	local a = deps.appearance(player)
	if not a then
		return
	end
	local target = deps.campaignLevel()
	local before = Progression.Skills(a)
	local from = Progression.Level(a)
	if Progression.Level(a) < target then
		a = deps.setProgress(player, target, Progression.Spent(a)) or a
	end
	local fresh = {}
	for _, id in Progression.Skills(a) do
		if not table.find(before, id) then
			table.insert(fresh, id)
		end
	end
	send(player, fresh, Progression.Level(a) - from)
end

-- The campaign reached level `n` (CampaignService, when the flag "nivel" changes).
function LevelService.OnCampaignLevel(_n: number)
	for _, p in Players:GetPlayers() do
		task.spawn(catchUp, p)
	end
end

-- Studio only (the DevNivel attribute): puts every character at exactly level `n` with no points
-- spent, up or down, so a test can be undone.
function LevelService.Force(n: number)
	for _, p in Players:GetPlayers() do
		if deps.appearance(p) then
			deps.setProgress(p, n, {})
			send(p)
		end
	end
end

function LevelService.Start(d: Deps)
	deps = d
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	progressRemote = Instance.new("RemoteEvent")
	progressRemote.Name = "Progress"
	progressRemote.Parent = remotes
	local spend = Instance.new("RemoteEvent")
	spend.Name = "ProgressSpend"
	spend.Parent = remotes
	spend.OnServerEvent:Connect(function(player, chosen)
		local a = deps.appearance(player)
		if not a or type(chosen) ~= "table" then
			return
		end
		local pontos = Progression.Spent(a)
		local total = 0
		for _, key in CombatRules.ATTR_ORDER do
			local n = chosen[key]
			if type(n) == "number" and n >= 1 and n <= 100 and n % 1 == 0 then
				pontos[key] += n
				total += n
			end
		end
		if total == 0 or total > Progression.Unspent(a) then
			return
		end
		deps.setProgress(player, Progression.Level(a), pontos)
		send(player)
	end)
	remotes:WaitForChild("CampaignReady").OnServerEvent:Connect(function(player)
		task.delay(3, catchUp, player)
	end)
end

return LevelService
