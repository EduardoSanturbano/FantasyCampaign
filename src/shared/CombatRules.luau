--!strict
-- The rules of a fight on the board (docs/DESIGN.md, "Combate"), shared by the server (which
-- decides) and the client (which shows the dice, the minimums and the ranges).
--
-- One roll per action: the action's die plus the attribute it uses. Below the MINIMUM it fails;
-- above it, the higher the better: an attack's damage, a heal's life, is the whole total.
-- An attack's minimum is the target's defence. Everyone moves up to `move` hexes and then does
-- ONE action, which ends the turn.
--
-- For now everyone fights with the same starting kit (equipment and the weapon classes come
-- later): a short sword, throwing knives and catching one's breath, plus the merchant's balm if
-- the party helped him on the road (flag "balsamo"), once per fight.

local HexGrid = require(script.Parent.HexGrid)

local CombatRules = {}

-- the board: a rectangle of flat-top hexes (odd-q columns), centred on the field's origin
CombatRules.COLS, CombatRules.ROWS, CombatRules.R = 9, 7, 3.2
local mean = Vector3.zero
do
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for col = 0, CombatRules.COLS - 1 do
		for row = 0, CombatRules.ROWS - 1 do
			local q, r = HexGrid.fromOffset(col, row)
			local c = HexGrid.center(q, r, CombatRules.R)
			lo, hi = lo:Min(c), hi:Max(c)
		end
	end
	mean = (lo + hi) / 2
end

-- a hex's centre in the field's space (+X east, +Z south: the party's side)
function CombatRules.Local(q: number, r: number): Vector3
	return HexGrid.center(q, r, CombatRules.R) - mean
end

-- every hex on the board, as { q, r }
function CombatRules.Cells(): { { number } }
	local out = {}
	for col = 0, CombatRules.COLS - 1 do
		for row = 0, CombatRules.ROWS - 1 do
			local q, r = HexGrid.fromOffset(col, row)
			table.insert(out, { q, r })
		end
	end
	return out
end

function CombatRules.Inside(q: number, r: number): boolean
	local col, row = HexGrid.toOffset(q, r)
	return col >= 0 and col < CombatRules.COLS and row >= 0 and row < CombatRules.ROWS
end

export type Stats = { str: number, agi: number, vig: number, int: number, per: number, cha: number }
export type Skill = {
	id: string,
	name: string,
	glyph: string,
	die: number,
	attr: string, -- a key of Stats ("" = none)
	bonus: number?, -- a fixed bonus instead of an attribute (enemies)
	range: number, -- in hexes; 0 = only oneself
	kind: "attack" | "heal" | "buff", -- buff: no number, only the state it leaves (`status`)
	target: "enemy" | "ally" | "self",
	min: number?, -- a fixed minimum (heals, buffs; on an attack: magic, the defence doesn't count)
	uses: number?, -- per fight
	shot: string?, -- what flies to the target ("knife", "arrow")
	-- the classes' effects (docs/DESIGN.md, "Ações das classes")
	status: { id: string, turns: number, value: number? }?, -- left on whoever it reaches, if it works
	pierce: number?, -- the target's defence counts this much less
	area: number?, -- also reaches the target's side within this many hexes of the target
	sweep: boolean?, -- reaches every enemy next to the one acting
	aura: number?, -- (heal/buff) reaches every ally within this many hexes of the one acting
	push: number?, -- hexes the target is pushed away; stopped by something: stunned
	stunOver: number?, -- stuns when the total passes the minimum by this much
	flank: number?, -- bonus when an ally of the one acting stands next to the target
}

-- the states an action leaves on a fighter: they count the owner's turns (one goes at the start of
-- each of its turns); `value` is how much they change
export type Status = { turns: number, value: number?, by: string? }
CombatRules.STATUS = {
	sangrando = { name = "Sangrando", glyph = "🩸" }, -- loses `value` at the start of its turns
	queimando = { name = "Queimando", glyph = "🔥" }, -- the same, by fire
	atordoado = { name = "Atordoado", glyph = "💫" }, -- loses its next turn
	preso = { name = "Preso", glyph = "⛓" }, -- can't walk on its next turn
	marcado = { name = "Marcado", glyph = "🎯" }, -- the attacks against it need `value` less
	exposto = { name = "Exposto", glyph = "💔" }, -- its defence is `value` lower
	protegido = { name = "Protegido", glyph = "🛡" }, -- its defence is `value` higher
	inspirado = { name = "Inspirado", glyph = "✨" }, -- its next roll gets `value` more
	furtivo = { name = "Furtivo", glyph = "🌑" }, -- the enemies don't pick it; its next attack +`value`
	provocado = { name = "Provocado", glyph = "💢" }, -- must attack whoever provoked it (`by`)
}
CombatRules.STATUS_ORDER = { "atordoado", "preso", "sangrando", "queimando", "provocado", "marcado", "exposto", "protegido", "inspirado", "furtivo" }

CombatRules.ATTR_NAMES = {
	str = "Força", agi = "Agilidade", vig = "Vigor", int = "Intelecto", per = "Percepção", cha = "Carisma",
}
CombatRules.ATTR_ORDER = { "str", "agi", "vig", "int", "per", "cha" }

-- starting values by race (docs/DESIGN.md, "Valores iniciais")
local RACE_STATS: { [string]: Stats } = {
	Human = { str = 2, agi = 2, vig = 3, int = 2, per = 2, cha = 3 },
	Elf = { str = 1, agi = 3, vig = 1, int = 4, per = 2, cha = 1 },
	Dwarf = { str = 3, agi = 1, vig = 4, int = 2, per = 1, cha = 1 },
	Dragonborn = { str = 4, agi = 1, vig = 2, int = 1, per = 1, cha = 3 },
	Celestial = { str = 1, agi = 1, vig = 1, int = 2, per = 3, cha = 4 },
}

local SKILLS: { [string]: Skill } = {
	golpe = { id = "golpe", name = "Golpe", glyph = "⚔", die = 8, attr = "str", range = 1, kind = "attack", target = "enemy" },
	faca = { id = "faca", name = "Arremessar", glyph = "↗", die = 6, attr = "per", range = 4, kind = "attack", target = "enemy", shot = "knife" },
	folego = { id = "folego", name = "Fôlego", glyph = "♥", die = 6, attr = "vig", range = 0, kind = "heal", target = "self", min = 5 },
	balsamo = { id = "balsamo", name = "Bálsamo", glyph = "⚗", die = 8, attr = "int", range = 1, kind = "heal", target = "ally", min = 1, uses = 1 },
	-- the weapons' actions (shared/Equipment: the weapon is the class)
	estocada = { id = "estocada", name = "Estocada", glyph = "➹", die = 10, attr = "str", range = 1, kind = "attack", target = "enemy", pierce = 2 },
	machadada = { id = "machadada", name = "Machadada", glyph = "🪓", die = 12, attr = "str", range = 1, kind = "attack", target = "enemy" },
	racha_escudo = { id = "racha_escudo", name = "Racha-Escudo", glyph = "🛡", die = 12, attr = "vig", range = 1, kind = "attack", target = "enemy", status = { id = "exposto", turns = 2, value = 2 } },
	punhalada = { id = "punhalada", name = "Punhalada", glyph = "†", die = 4, attr = "agi", range = 1, kind = "attack", target = "enemy", flank = 3 },
	golpe_baixo = { id = "golpe_baixo", name = "Golpe Baixo", glyph = "✂", die = 6, attr = "agi", range = 1, kind = "attack", target = "enemy", status = { id = "preso", turns = 1 } },
	flechada = { id = "flechada", name = "Flechada", glyph = "🏹", die = 8, attr = "per", range = 5, kind = "attack", target = "enemy", shot = "arrow" },
	tiro_certeiro = { id = "tiro_certeiro", name = "Tiro Certeiro", glyph = "🎯", die = 10, attr = "per", range = 6, kind = "attack", target = "enemy", shot = "arrow", status = { id = "marcado", turns = 2, value = 2 } },
	missil = { id = "missil", name = "Míssil Arcano", glyph = "✨", die = 8, attr = "int", range = 4, kind = "attack", target = "enemy", shot = "light", min = 4 },
	chama = { id = "chama", name = "Chama", glyph = "🔥", die = 10, attr = "int", range = 3, kind = "attack", target = "enemy", shot = "fire", status = { id = "queimando", turns = 2, value = 2 } },
	pancada = { id = "pancada", name = "Pancada", glyph = "●", die = 6, attr = "str", range = 1, kind = "attack", target = "enemy", stunOver = 4 },
	prece = { id = "prece", name = "Prece de Cura", glyph = "🕯", die = 8, attr = "cha", range = 3, kind = "heal", target = "ally", min = 3 },
	-- the races' own actions, unlocked by level (shared/Progression)
	segundo_folego = { id = "segundo_folego", name = "Espírito de Viver", glyph = "✚", die = 8, attr = "vig", range = 0, kind = "heal", target = "self", min = 4 },
	ate_a_morte = { id = "ate_a_morte", name = "Até a Morte", glyph = "⚔", die = 12, attr = "str", range = 1, kind = "attack", target = "enemy" },
	faisca = { id = "faisca", name = "Faísca Feérica", glyph = "✧", die = 8, attr = "int", range = 5, kind = "attack", target = "enemy", shot = "light" },
	vinculo = { id = "vinculo", name = "Vínculo", glyph = "❀", die = 8, attr = "int", range = 4, kind = "heal", target = "ally", min = 4 },
	martelo_runico = { id = "martelo_runico", name = "Martelo da Forja", glyph = "⚒", die = 10, attr = "str", range = 1, kind = "attack", target = "enemy" },
	pele_de_pedra = { id = "pele_de_pedra", name = "Pele de Pedra", glyph = "▣", die = 10, attr = "vig", range = 0, kind = "heal", target = "self", min = 5 },
	sopro = { id = "sopro", name = "Sopro de Fogo", glyph = "♨", die = 8, attr = "str", range = 3, kind = "attack", target = "enemy", shot = "fire" },
	garras = { id = "garras", name = "Garras", glyph = "⟋", die = 12, attr = "str", range = 1, kind = "attack", target = "enemy" },
	luz = { id = "luz", name = "Luz Curadora", glyph = "☀", die = 8, attr = "cha", range = 3, kind = "heal", target = "ally", min = 3 },
	raio_de_luz = { id = "raio_de_luz", name = "Raio de Luz", glyph = "✺", die = 10, attr = "cha", range = 5, kind = "attack", target = "enemy", shot = "light" },
	-- the classes' new actions (docs/DESIGN.md, "Ações das classes")
	-- Guerreiro (espada): holds the line
	guarda_alta = { id = "guarda_alta", name = "Guarda Alta", glyph = "🛡", die = 6, attr = "vig", range = 0, kind = "buff", target = "self", min = 4, aura = 1, status = { id = "protegido", turns = 1, value = 2 } },
	desafio = { id = "desafio", name = "Desafio", glyph = "💢", die = 8, attr = "cha", range = 2, kind = "buff", target = "enemy", min = 5, status = { id = "provocado", turns = 1 } },
	-- Guerreiro (machado): breaks through
	derrubar = { id = "derrubar", name = "Derrubar", glyph = "⤴", die = 8, attr = "str", range = 1, kind = "attack", target = "enemy", push = 1 },
	giro = { id = "giro", name = "Giro", glyph = "🌀", die = 10, attr = "str", range = 1, kind = "attack", target = "enemy", sweep = true },
	-- Ladino (adaga): weakens, hides
	corte_fundo = { id = "corte_fundo", name = "Corte Fundo", glyph = "🩸", die = 6, attr = "agi", range = 1, kind = "attack", target = "enemy", status = { id = "sangrando", turns = 3, value = 2 } },
	sombras = { id = "sombras", name = "Sombras", glyph = "🌑", die = 8, attr = "agi", range = 0, kind = "buff", target = "self", min = 6, status = { id = "furtivo", turns = 2, value = 4 } },
	-- Patrulheiro (arco): from afar, holds them in place
	flecha_presa = { id = "flecha_presa", name = "Flecha Presa", glyph = "⛓", die = 6, attr = "per", range = 5, kind = "attack", target = "enemy", shot = "arrow", status = { id = "preso", turns = 1 } },
	chuva_flechas = { id = "chuva_flechas", name = "Chuva de Flechas", glyph = "☔", die = 6, attr = "per", range = 5, kind = "attack", target = "enemy", shot = "arrow", area = 1 },
	-- Mago (cajado): magic past the armour, in an area
	escudo_arcano = { id = "escudo_arcano", name = "Escudo Arcano", glyph = "🔷", die = 6, attr = "int", range = 3, kind = "buff", target = "ally", min = 4, status = { id = "protegido", turns = 1, value = 3 } },
	bola_fogo = { id = "bola_fogo", name = "Bola de Fogo", glyph = "☄", die = 8, attr = "int", range = 4, kind = "attack", target = "enemy", shot = "fire", min = 5, area = 1 },
	-- Clérigo (maça): heals and lifts the others
	bencao = { id = "bencao", name = "Bênção", glyph = "✨", die = 6, attr = "cha", range = 3, kind = "buff", target = "ally", min = 3, status = { id = "inspirado", turns = 2, value = 2 } },
	santuario = { id = "santuario", name = "Santuário", glyph = "⛪", die = 6, attr = "cha", range = 0, kind = "heal", target = "self", min = 4, aura = 2 },
	-- Guerreiro (lâmina rúnica): the forge's runes
	runa_fogo = { id = "runa_fogo", name = "Runa de Fogo", glyph = "🔥", die = 8, attr = "str", range = 1, kind = "attack", target = "enemy", status = { id = "queimando", turns = 2, value = 2 } },
	runa_pedra = { id = "runa_pedra", name = "Runa de Pedra", glyph = "🪨", die = 6, attr = "vig", range = 0, kind = "buff", target = "self", min = 4, status = { id = "protegido", turns = 1, value = 4 } },
	-- the grey hoods
	corte = { id = "corte", name = "Corte", glyph = "⚔", die = 6, attr = "", bonus = 2, range = 1, kind = "attack", target = "enemy" },
	-- Brumavale: Father Anselmo and the townsfolk taken by the Ash
	cinza = { id = "cinza", name = "Sopro de Cinza", glyph = "☁", die = 8, attr = "", bonus = 2, range = 4, kind = "attack", target = "enemy", shot = "ash" },
	agarrar = { id = "agarrar", name = "Agarrar", glyph = "✋", die = 4, attr = "", bonus = 2, range = 1, kind = "attack", target = "enemy", status = { id = "preso", turns = 1 } },
	-- the road to Khaz-Dorun and the hold itself
	mordida = { id = "mordida", name = "Mordida", glyph = "◣", die = 6, attr = "", bonus = 1, range = 1, kind = "attack", target = "enemy" },
	martelada = { id = "martelada", name = "Martelada", glyph = "⚒", die = 6, attr = "", bonus = 2, range = 1, kind = "attack", target = "enemy" },
	-- the runic blade the forge master makes for the party (flag "arma_runica")
	runa = { id = "runa", name = "Lâmina Rúnica", glyph = "🗡", die = 10, attr = "str", range = 1, kind = "attack", target = "enemy" },
	-- the Grey Herald, the pact's voice
	eco = { id = "eco", name = "Eco do Sino", glyph = "◎", die = 10, attr = "", bonus = 3, range = 3, kind = "attack", target = "enemy", shot = "ash" },
	flecha = { id = "flecha", name = "Flecha", glyph = "➶", die = 6, attr = "", bonus = 1, range = 5, kind = "attack", target = "enemy", shot = "arrow" },
}

CombatRules.RACE_STATS = RACE_STATS
CombatRules.SKILLS = SKILLS
-- what everyone can do whatever the weapon: the throwing knives and catching one's breath (the
-- weapon's own actions come from shared/Equipment)
CombatRules.PARTY_SKILLS = { "faca", "folego" }

export type EnemyKind = { name: string, life: number, defense: number, move: number, skills: { string }, weapon: string, agi: number }
local ENEMIES: { [string]: EnemyKind } = {
	bandido = { name = "Bandido", life = 13, defense = 6, move = 3, skills = { "corte" }, weapon = "Sword", agi = 2 },
	padre = { name = "Padre Anselmo", life = 24, defense = 6, move = 3, skills = { "cinza" }, weapon = "", agi = 2 },
	tomado = { name = "Tomado", life = 8, defense = 4, move = 3, skills = { "agarrar" }, weapon = "", agi = 1 },
	lobo = { name = "Lobo", life = 7, defense = 5, move = 4, skills = { "mordida" }, weapon = "", agi = 3 },
	anao_tomado = { name = "Anão Tomado", life = 10, defense = 5, move = 3, skills = { "martelada" }, weapon = "Hammer", agi = 1 },
	thrain = { name = "Conselheiro Thrain", life = 26, defense = 7, move = 3, skills = { "martelada", "cinza" }, weapon = "Hammer", agi = 2 },
	elfo_tomado = { name = "Elfo Tomado", life = 9, defense = 6, move = 4, skills = { "flecha" }, weapon = "ElfBow", agi = 3 },
	arauto = { name = "Arauto Cinzento", life = 42, defense = 8, move = 3, skills = { "eco", "cinza" }, weapon = "Robe", agi = 3 },
	arqueiro = { name = "Arqueiro", life = 9, defense = 5, move = 3, skills = { "flecha" }, weapon = "Bow", agi = 3 },
}

CombatRules.ENEMIES = ENEMIES
CombatRules.TURN_TIME = 20 -- seconds a player has to act

function CombatRules.Life(stats: Stats): number
	return 12 + stats.vig * 3
end

function CombatRules.Defense(stats: Stats): number
	return 5 + stats.agi // 2
end

function CombatRules.Move(stats: Stats): number
	return if stats.agi >= 3 then 4 else 3
end

-- what a skill adds to its die
function CombatRules.Bonus(skill: Skill, stats: Stats?): number
	if skill.bonus then
		return skill.bonus
	end
	return if stats and skill.attr ~= "" then (stats :: any)[skill.attr] or 0 else 0
end

-- the damage (or healing) a skill gives on average against a minimum: the chance of reaching it
-- times the total when it does
function CombatRules.Expected(skill: Skill, stats: Stats?, min: number): number
	local bonus = CombatRules.Bonus(skill, stats)
	local sum = 0
	for roll = 1, skill.die do
		if roll + bonus >= min then
			sum += roll + bonus
		end
	end
	return sum / skill.die
end

-- ------------------------------------------------------------------ the effects, for both sides
-- (`f` here is any fighter-like table: q, r, side, down, defense, status)
local function statusValue(f: any, id: string): number
	local st = f and f.status and f.status[id]
	return if st then st.value or 0 else 0
end
CombatRules.StatusValue = statusValue

-- the minimum an action needs against this target: the defence (or the action's own, for magic),
-- higher if protected, lower if exposed or marked or pierced
function CombatRules.MinAgainst(skill: Skill, target: any): number
	if skill.kind ~= "attack" then
		return skill.min or 1
	end
	local min = skill.min or target.defense
	min += statusValue(target, "protegido") - statusValue(target, "exposto") - statusValue(target, "marcado") - (skill.pierce or 0)
	return math.max(1, min)
end

local function near(a: any, b: any, n: number): boolean
	return HexGrid.distance(a.q, a.r, b.q, b.r) <= n
end

-- what the roll adds: the attribute (or the fixed bonus), inspired, from the shadows, flanking
function CombatRules.RollBonus(skill: Skill, actor: any, target: any?, all: { any }?): number
	local b = CombatRules.Bonus(skill, actor and actor.stats)
	b += statusValue(actor, "inspirado")
	if skill.kind == "attack" then
		b += statusValue(actor, "furtivo")
		if skill.flank and target and all then
			for _, o in all do
				if o ~= actor and o.id ~= actor.id and o.side == actor.side and not o.down and near(o, target, 1) then
					b += skill.flank
					break
				end
			end
		end
	end
	return b
end

-- everyone the action reaches: the target, those around it (area), those around the one acting
-- (a sweep, an aura)
function CombatRules.Reached(skill: Skill, actor: any, target: any, all: { any }): { any }
	local out = { target }
	local function add(o: any)
		if not table.find(out, o) then
			for _, x in out do
				if x.id == o.id then
					return
				end
			end
			table.insert(out, o)
		end
	end
	for _, o in all do
		if o.down then
			continue
		end
		if skill.area and o.side == target.side and near(o, target, skill.area) then
			add(o)
		elseif skill.sweep and o.side ~= actor.side and near(o, actor, 1) then
			add(o)
		elseif skill.aura and o.side == actor.side and near(o, actor, skill.aura) then
			add(o)
		end
	end
	return out
end

-- the label of the bonus ("Força", or "" for a fixed one)
function CombatRules.BonusName(skill: Skill): string
	return CombatRules.ATTR_NAMES[skill.attr] or ""
end

return CombatRules
