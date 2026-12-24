--!strict
-- Levels (docs/DESIGN.md, "Atributos, classes e habilidades" and "Nível"). A character's level
-- goes up with the campaign's milestones (the end of each chapter: the flag "nivel"), never down,
-- and is kept in the character's slot (appearance.nivel), with the points spent (appearance.pontos).
--
-- Each level after the first: the race's two AFFINITY attributes get +1 each by themselves, and
-- the player spends FREE points where they like (Humans get 2 free and no affinities; they start
-- with 2 points more already). Life grows 2 per level. Each race unlocks its own actions at
-- levels 2 and 4 (CombatRules.SKILLS; the race trees to come).

local CombatRules = require(script.Parent.CombatRules)

local Progression = {}

Progression.MAX_LEVEL = 10

local AFFINITY: { [string]: { string } } = {
	Human = {},
	Elf = { "agi", "int" },
	Dwarf = { "vig", "str" },
	Dragonborn = { "str", "cha" },
	Celestial = { "cha", "per" },
}

-- the race's own actions and the level that unlocks each
local RACE_SKILLS: { [string]: { { level: number, skill: string } } } = {
	Human = { { level = 2, skill = "segundo_folego" }, { level = 4, skill = "ate_a_morte" } },
	Elf = { { level = 2, skill = "faisca" }, { level = 4, skill = "vinculo" } },
	Dwarf = { { level = 2, skill = "martelo_runico" }, { level = 4, skill = "pele_de_pedra" } },
	Dragonborn = { { level = 2, skill = "sopro" }, { level = 4, skill = "garras" } },
	Celestial = { { level = 2, skill = "luz" }, { level = 4, skill = "raio_de_luz" } },
}

Progression.AFFINITY = AFFINITY
Progression.RACE_SKILLS = RACE_SKILLS

function Progression.Free(race: string): number
	return if race == "Human" then 2 else 1
end

local function level(appearance: any): number
	local n = type(appearance) == "table" and appearance.nivel
	return if type(n) == "number" then math.clamp(math.floor(n), 1, Progression.MAX_LEVEL) else 1
end
Progression.Level = level

local function spent(appearance: any): { [string]: number }
	local out: { [string]: number } = {}
	local p = type(appearance) == "table" and appearance.pontos
	for _, key in CombatRules.ATTR_ORDER do
		local v = type(p) == "table" and p[key]
		out[key] = if type(v) == "number" and v >= 0 then math.floor(v) else 0
	end
	return out
end
Progression.Spent = spent

-- the character's attributes now: the race's start, the affinities and the points spent
function Progression.Stats(appearance: any): CombatRules.Stats
	local race = type(appearance) == "table" and appearance.race or "Human"
	local base = CombatRules.RACE_STATS[race] or CombatRules.RACE_STATS.Human
	local stats = table.clone(base) :: any
	local n = level(appearance)
	for _, key in Progression.AFFINITY[race] or {} do
		stats[key] += n - 1
	end
	for key, v in spent(appearance) do
		stats[key] += v
	end
	return stats
end

-- points still to spend
function Progression.Unspent(appearance: any): number
	local race = type(appearance) == "table" and appearance.race or "Human"
	local total = 0
	for _, v in spent(appearance) do
		total += v
	end
	return math.max(0, Progression.Free(race) * (level(appearance) - 1) - total)
end

function Progression.Life(appearance: any): number
	return CombatRules.Life(Progression.Stats(appearance)) + 2 * (level(appearance) - 1)
end

-- the race's actions unlocked at this level
function Progression.Skills(appearance: any): { string }
	local race = type(appearance) == "table" and appearance.race or "Human"
	local out = {}
	for _, entry in Progression.RACE_SKILLS[race] or {} do
		if level(appearance) >= entry.level then
			table.insert(out, entry.skill)
		end
	end
	return out
end

return Progression
