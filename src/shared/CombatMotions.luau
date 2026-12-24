--!strict
-- Which motion an action plays and how long it takes, for the server (server/CombatService picks it,
-- so everyone sees the same) and the clients (client/CombatStage plays it). The motions themselves
-- are in CombatMotionData (generated): the attacks, the failures and the reactions.
--
-- A failure is only for the eyes, no rule changes with it:
--   missed by 1 or 2   the other's doing: the blow is parried or dodged
--   by more            a mishap of the weapon's own; the worst of them on a natural 1
--
-- A motion: guard, keys, hit (when it lands), strike (the last blow: the life drops), len, foe (the
-- reaction of the one attacked), and what goes with it: fx, trail, shots, nock/draw, orb, beam,
-- free/freeze/hide (the weapon out of the hand), shake, soot, claws.

local Data = require(script.Parent.CombatMotionData) :: any

local CombatMotions = {}

CombatMotions.ROLL = 2.6 -- seconds the die takes on the clients before anyone moves
CombatMotions.SUPPORT_STRIKE = 1.85 -- the healing, blessing and guarding motions (client/CombatAnims)

-- the least embarrassing first
local MISHAPS: { [string]: { string } } = {
	golpe = { "tropeco", "escapa" }, runa = { "tropeco", "escapa" }, runa_fogo = { "tropeco", "escapa" }, corte = { "tropeco", "escapa" },
	ate_a_morte = { "tropeco", "escapa" }, estocada = { "tropeco" },
	machadada = { "arma_presa", "rodopio" }, racha_escudo = { "arma_presa", "rodopio" }, giro = { "rodopio" }, derrubar = { "tropeco" },
	martelada = { "arma_presa", "no_pe" }, martelo_runico = { "arma_presa", "no_pe" }, pancada = { "no_pe", "rodopio", "escapa" },
	punhalada = { "tropeco", "escapa" }, corte_fundo = { "tropeco", "escapa" }, golpe_baixo = { "tropeco", "quatro_apoios" },
	garras = { "tropeco", "quatro_apoios" }, agarrar = { "quatro_apoios" }, faca = { "faca_escorrega" },
	flechada = { "corda" }, flecha = { "corda" }, tiro_certeiro = { "corda", "flecha_perdida" }, flecha_presa = { "corda", "flecha_perdida" }, chuva_flechas = { "flecha_perdida" },
	missil = { "fumaca", "culatra" }, chama = { "fumaca", "culatra" }, bola_fogo = { "culatra" }, faisca = { "fumaca" }, escudo_arcano = { "fumaca" },
	raio_de_luz = { "luz_apaga" }, luz = { "luz_apaga" }, prece = { "luz_apaga" }, bencao = { "luz_apaga" }, santuario = { "luz_apaga" },
	sopro = { "engasgo" }, cinza = { "engasgo" }, eco = { "engasgo" },
}
CombatMotions.MISHAPS = MISHAPS

function CombatMotions.Get(name: string?): any
	return name and (Data.ATTACKS[name] or Data.FAILS[name])
end

function CombatMotions.IsFail(name: string?): boolean
	return name ~= nil and Data.FAILS[name] ~= nil
end

-- The motion for this roll, or nil when the action has none here (healing and guards that worked,
-- the wolf): `any`, it reached someone; `short`, by how much it missed; `armed`, the target can parry.
function CombatMotions.Choose(skill: any, any: boolean, roll: number, short: number, armed: boolean, beast: boolean, rng: Random): string?
	if beast then
		return nil
	end
	local attack = if Data.ATTACKS[skill.id] then skill.id else nil
	if any then
		return attack
	end
	local list = MISHAPS[skill.id]
	if roll > 1 and short <= 2 and attack then
		if skill.shot or skill.sweep then
			return attack -- they step out of its way
		end
		return if armed and rng:NextNumber() < 0.5 then "aparado" else "esquiva"
	end
	if not list then
		return attack
	end
	return if roll == 1 then list[#list] else list[rng:NextInteger(1, #list)]
end

-- Seconds from the start of the close-up to the blow, and to the way back to the board.
function CombatMotions.Times(name: string?, kind: string): (number, number)
	local m = CombatMotions.Get(name)
	if m then
		return m.strike, math.max(m.len, m.strike + 1.5) + 0.2
	elseif kind == "attack" then
		return 1, 2.6 -- the wolf's bite
	end
	return CombatMotions.SUPPORT_STRIKE, CombatMotions.SUPPORT_STRIKE + 1.8
end

CombatMotions.Data = Data
return CombatMotions
