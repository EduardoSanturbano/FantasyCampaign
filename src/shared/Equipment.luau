--!strict
-- Weapons and classes (docs/DESIGN.md, "Atributos, classes e habilidades": the class is the
-- weapon; its actions are the weapon's, and each asks for a minimum in an attribute; you can always
-- change weapons, and with them the class). Shared by the server (which decides) and the client
-- (the equipment screen, the actions bar).
--
-- For now there is one slot, the weapon. Everyone owns the six common weapons (how weapons are
-- found or bought is to come: docs/PENDENCIAS.md); the Runic Blade joins when Hilda forges it
-- (flag "arma_runica"). The weapon chosen is kept on the character (appearance.arma).
-- Besides the weapon's actions, everyone has the knives and Fôlego (CombatRules.PARTY_SKILLS).

local Equipment = {}

export type WeaponSkill = { id: string, attr: string?, min: number? } -- the minimum to use it
export type Weapon = {
	id: string,
	name: string,
	class: string,
	glyph: string,
	piece: string, -- the model (ServerStorage/NpcParts/Weapons, art/combat/weapons.py)
	skills: { WeaponSkill },
}

local WEAPONS: { [string]: Weapon } = {
	espada = { id = "espada", name = "Espada", class = "Guerreiro", glyph = "⚔", piece = "Espada",
		skills = { { id = "golpe" }, { id = "guarda_alta", attr = "vig", min = 2 }, { id = "estocada", attr = "str", min = 3 }, { id = "desafio", attr = "cha", min = 3 } } },
	machado = { id = "machado", name = "Machado", class = "Guerreiro", glyph = "🪓", piece = "Machado",
		skills = { { id = "machadada", attr = "str", min = 2 }, { id = "derrubar", attr = "str", min = 3 }, { id = "racha_escudo", attr = "vig", min = 3 }, { id = "giro", attr = "str", min = 4 } } },
	adaga = { id = "adaga", name = "Adaga", class = "Ladino", glyph = "🔪", piece = "Adaga",
		skills = { { id = "punhalada" }, { id = "corte_fundo", attr = "agi", min = 2 }, { id = "golpe_baixo", attr = "agi", min = 3 }, { id = "sombras", attr = "agi", min = 4 } } },
	arco = { id = "arco", name = "Arco", class = "Patrulheiro", glyph = "🏹", piece = "Arco",
		skills = { { id = "flechada" }, { id = "flecha_presa", attr = "agi", min = 2 }, { id = "tiro_certeiro", attr = "per", min = 3 }, { id = "chuva_flechas", attr = "per", min = 4 } } },
	cajado = { id = "cajado", name = "Cajado", class = "Mago", glyph = "🔮", piece = "Cajado",
		skills = { { id = "missil", attr = "int", min = 2 }, { id = "escudo_arcano", attr = "int", min = 3 }, { id = "chama", attr = "int", min = 4 }, { id = "bola_fogo", attr = "int", min = 5 } } },
	maca = { id = "maca", name = "Maça", class = "Clérigo", glyph = "🔨", piece = "Maca",
		skills = { { id = "pancada" }, { id = "bencao", attr = "cha", min = 2 }, { id = "prece", attr = "cha", min = 3 }, { id = "santuario", attr = "cha", min = 4 } } },
	runica = { id = "runica", name = "Lâmina Rúnica", class = "Guerreiro", glyph = "🗡", piece = "Runica",
		skills = { { id = "runa" }, { id = "estocada", attr = "str", min = 3 }, { id = "runa_pedra", attr = "vig", min = 3 }, { id = "runa_fogo", attr = "str", min = 4 } } },
}
Equipment.WEAPONS = WEAPONS
Equipment.ORDER = { "espada", "machado", "adaga", "arco", "cajado", "maca", "runica" }
Equipment.DEFAULT = "espada"

-- the weapons a character can pick (`runic`: Hilda's blade was forged)
function Equipment.Owned(runic: boolean): { string }
	local out = {}
	for _, id in Equipment.ORDER do
		if id ~= "runica" or runic then
			table.insert(out, id)
		end
	end
	return out
end

-- the weapon in the character's hand (the default if theirs is not one they own)
function Equipment.Equipped(appearance: any, runic: boolean): string
	local id = type(appearance) == "table" and appearance.arma
	if type(id) == "string" and table.find(Equipment.Owned(runic), id) then
		return id
	end
	return if runic then "runica" else Equipment.DEFAULT
end

-- the weapon's actions for these attributes: `usable` ones and `locked` ones (with what they ask)
function Equipment.Skills(weaponId: string, stats: any): ({ string }, { { id: string, attr: string, min: number } })
	local w = WEAPONS[weaponId] or WEAPONS[Equipment.DEFAULT]
	local usable, locked = {}, {}
	for _, s in w.skills do
		if s.attr and s.min and (stats[s.attr] or 0) < s.min then
			table.insert(locked, { id = s.id, attr = s.attr, min = s.min })
		else
			table.insert(usable, s.id)
		end
	end
	return usable, locked
end

return Equipment
