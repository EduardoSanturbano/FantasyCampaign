--!strict
-- The fight's sounds (client/CombatView plays them in time with the close-up): the swing of each
-- kind of weapon and what it hits, the bow, the thrown knife, the spells, healing and blessings,
-- the shield, a miss. Free Creator Store audio (Pro Sound Effects, APM and a few creators' own).

local SoundService = game:GetService("SoundService")

local CombatRules = require(game:GetService("ReplicatedStorage").Shared.CombatRules)

local CombatSounds = {}

local IDS = {
	swing = 9126283592, -- Wood Swish, fast movement in air
	swingHeavy = 135315310485417, -- sword swing whoosh
	miss = 9126283272, -- a short swish
	blade = 9119747138, -- Sword Impact (metal hits)
	flesh = 9113506634, -- Body Hits (leather)
	blunt = 9113502506, -- Body Hits (wood panel)
	stab = 9113570867, -- Boxing Hits, quick pop
	bow = 124216268310447, -- a string twang
	knife = 162135544, -- Throw Knife
	magic = 93989620006639, -- Magic Spell Cast
	fire = 100453569471578, -- Flame Whoosh
	boom = 86043814502994, -- Explosion
	shimmer = 1841209502, -- Beautiful Shimmer (healing, blessings)
	shield = 9116653976, -- Metal Hits (guarding)
}

-- the blows that crush (axes, maces, hammers) and the ones that pierce (daggers, thrusts)
local HEAVY = {
	machadada = true, martelada = true, racha_escudo = true, derrubar = true, giro = true,
	pancada = true, martelo_runico = true, ate_a_morte = true, agarrar = true,
}
local PIERCE = { punhalada = true, estocada = true, corte_fundo = true, golpe_baixo = true, garras = true }

local made: { [string]: Sound } = {}
local function sound(name: string): Sound
	local s = made[name]
	if not s then
		s = Instance.new("Sound")
		s.Name = "Fx_" .. name
		s.SoundId = "rbxassetid://" .. IDS[name]
		s.Parent = SoundService
		made[name] = s
	end
	return s :: Sound
end

local rng = Random.new()
local function play(name: string, volume: number?, cut: number?)
	local s = sound(name):Clone()
	s.Volume = volume or 0.7
	s.PlaybackSpeed = rng:NextNumber(0.94, 1.06) -- never twice the very same
	s.Parent = SoundService
	s:Play()
	task.delay(cut or 4, function()
		s:Destroy()
	end)
end

-- any of them by name (client/CombatStage)
CombatSounds.Play = play

-- loads them all now, so the first blow is not silent
function CombatSounds.Preload()
	for name in IDS do
		sound(name)
	end
end

-- the weapon leaving: a swing, the bowstring, the knife, the spell
function CombatSounds.Launch(skill: CombatRules.Skill)
	local shot = skill.shot
	if shot == "arrow" then
		play("bow", 0.8)
	elseif shot == "knife" then
		play("knife", 0.7)
	elseif shot == "fire" then
		play("fire", 0.7)
	elseif shot then
		play("magic", 0.6)
	elseif HEAVY[skill.id] then
		play("swingHeavy", 0.7)
	else
		play("swing", 0.7)
	end
end

-- the blow arriving (`ok`: it hit someone)
function CombatSounds.Land(skill: CombatRules.Skill, ok: boolean)
	if not ok then
		if not skill.shot then
			play("miss", 0.5)
		end
		return
	end
	local shot = skill.shot
	if shot == "fire" then
		play(if skill.area then "boom" else "flesh", 0.6)
	elseif shot == "arrow" or shot == "knife" then
		play("stab", 0.8)
	elseif shot then
		play("blunt", 0.4)
	elseif HEAVY[skill.id] then
		play("blunt", 0.9)
	elseif PIERCE[skill.id] then
		play("stab", 0.9)
		play("flesh", 0.5)
	else
		play("blade", 0.6)
		play("flesh", 0.6)
	end
end

-- what is not a blow: healing, blessings, guards (`ok`: it worked)
function CombatSounds.Cast(skill: CombatRules.Skill, ok: boolean)
	local status = skill.status and skill.status.id
	if not ok then
		play("miss", 0.4)
	elseif status == "protegido" then
		play("shield", 0.7)
		play("shimmer", 0.35, 2.5)
	elseif status == "furtivo" then
		play("swing", 0.5)
	elseif status == "provocado" then
		play("shield", 0.8)
	else
		play("shimmer", 0.6, 3)
	end
end

-- a state hurting at the start of a turn (bleeding, burning)
function CombatSounds.Tick(status: string)
	if status == "queimando" then
		play("fire", 0.5)
	elseif status == "sangrando" then
		play("flesh", 0.6)
	end
end

return CombatSounds
