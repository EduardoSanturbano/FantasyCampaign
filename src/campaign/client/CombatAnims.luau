--!strict
-- The fighters' bodies in a fight (client/CombatView drives it every frame): a guard that breathes
-- for each weapon (the idle), the legs while walking, one motion for each action, the reaction of
-- whoever is hit and the fall, all made by turning the R6 joints (no Animation assets).
--
-- A pose gives each joint a few numbers, in words the body understands:
--   rs / ls (shoulders): { raise, out }  raise = forward and up (1.57 = pointing ahead, 3 = over the
--                                         head); out = the raised arm swung outward (minus: across)
--   rh / lh (hips):      { forward, out } from the vertical: the legs stay under a leaning body
--   neck:                { nod, tilt, turn }  nod down (+), turn to its left (+)
--   root (the torso):    { lean, tilt, turn } lean forward (+), turn to its left (+)
--   w (the wrist):       { pitch, yaw, roll } the weapon turned in the fist
--   p:                   { x, air, z } the body moved; `air` = off the ground (a lunge is z -). The
--                        feet find the floor alone.
--   fall 0..1            the legs let go of the ground and go with the torso
--   shake                a held effort trembling
--   g = true             from the weapon's guard, whatever else the pose says
-- A key is { time, pose, ease }; what a key leaves out stays as in the key before. The attacks, the
-- failures and the reactions are in Shared/CombatMotionData; the healing and guarding motions are here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatMotions = require(ReplicatedStorage.Shared.CombatMotions)
local WolfAnims = require(script.Parent.WolfAnims)

local CombatAnims = {}

type Pose = { [string]: any }
type Full = { [string]: { number } } -- every channel, three numbers each

local DATA = CombatMotions.Data
local CHANNELS = { "rs", "ls", "rh", "lh", "neck", "root", "p", "w", "fall", "shake" }

local function full(p: Pose, base: Full?): Full
	local out: Full = {}
	for _, c in CHANNELS do
		local v = p[c]
		if v == nil then
			local b = base and c ~= "shake" and base[c]
			out[c] = if b then { b[1], b[2], b[3] } else { 0, 0, 0 }
		elseif type(v) == "number" then
			out[c] = { v, 0, 0 }
		else
			out[c] = { v[1] or 0, v[2] or 0, v[3] or 0 }
		end
	end
	return out
end

local function mix(a: Full, b: Full, k: number): Full
	local out: Full = {}
	for _, c in CHANNELS do
		local x, y = a[c], b[c]
		out[c] = { x[1] + (y[1] - x[1]) * k, x[2] + (y[2] - x[2]) * k, x[3] + (y[3] - x[3]) * k }
	end
	return out
end

-- ------------------------------------------------------------------ the guards (idle), by weapon
-- how strong the breath is, its speed, and an optional bounce (light feet)
local GUARD: { [string]: { pose: Full, breath: number, speed: number, bounce: number? } } = {
	espada = { pose = full(DATA.GUARDS.espada), breath = 0.05, speed = 1.7 },
	machado = { pose = full(DATA.GUARDS.machado), breath = 0.05, speed = 1.4 },
	adaga = { pose = full(DATA.GUARDS.adaga), breath = 0.04, speed = 2.4, bounce = 0.05 },
	arco = { pose = full(DATA.GUARDS.arco), breath = 0.04, speed = 1.3 },
	cajado = { pose = full(DATA.GUARDS.cajado), breath = 0.06, speed = 1.0 },
	maca = { pose = full(DATA.GUARDS.maca), breath = 0.06, speed = 1.2 },
	-- the Ash's taken: shuffling, arms reaching, the head hanging
	tomado = { pose = full(DATA.GUARDS.tomado), breath = 0.12, speed = 0.8 },
	-- the priest and the Herald: hands held together, calm
	prece = { pose = full({ rs = { 0.75, -0.55 }, ls = { 0.75, -0.55 }, neck = { 0.12, 0, 0 } }), breath = 0.04, speed = 1.0 },
	nada = { pose = full(DATA.GUARDS.nada), breath = 0.03, speed = 1.6 },
}
GUARD.runica = GUARD.espada

-- which guard a fighter takes: the party by the weapon in hand, the enemies by their kind
local BY_KIND = {
	bandido = "espada", arqueiro = "arco", elfo_tomado = "arco", anao_tomado = "maca", thrain = "maca",
	tomado = "tomado", padre = "prece", arauto = "prece",
}
function CombatAnims.Guard(weapon: string?, kind: string?): string
	if kind then
		return BY_KIND[kind] or "nada"
	end
	return if weapon and GUARD[weapon] then weapon else "espada"
end

-- ------------------------------------------------------------------ healing, blessing and guarding
-- { time, pose, shake? }, the effect at S; here the joints a pose leaves out are at rest, {} is the
-- guard, and the hips turn from the torso (`support` below turns these into keys like the others)
local V = Vector3.new
local S = CombatMotions.SUPPORT_STRIKE
local SUPPORT: { [string]: { any } } = {
	-- the balm: the flask looked at, then given
	balsamo = {
		{ 0, {} },
		{ 0.45, { rs = { 1.0, -0.4 }, ls = { 0.6, -0.4 }, neck = { 0.3, 0, 0 }, root = { 0.05, 0, 0 } } },
		{ S - 0.1, { rs = { 1.05, -0.45 }, ls = { 0.65, -0.45 }, neck = { 0.32, 0, 0 }, root = { 0.06, 0, 0 } }, 0.01 },
		{ S + 0.1, { rs = { 1.55, 0.05 }, ls = { 0.4, 0.3 }, neck = { 0.05, 0, 0 }, root = { 0.18, 0, -0.1 }, pos = V(0, -0.05, -0.3), rh = { 0.3, 0.05 }, lh = { -0.15, 0.05 } } },
		{ 2.5, { rs = { 1.5, 0.05 }, ls = { 0.4, 0.3 }, neck = { 0.05, 0, 0 }, root = { 0.15, 0, -0.1 }, pos = V(0, -0.05, -0.25) } },
		{ 3.0, {} },
	},
	-- the prayer: hands together, head down; then arms opened up
	prece = {
		{ 0, {} },
		{ 0.5, { rs = { 1.05, -0.6 }, ls = { 1.05, -0.6 }, neck = { 0.4, 0, 0 }, root = { 0.08, 0, 0 } } },
		{ S - 0.1, { rs = { 1.1, -0.62 }, ls = { 1.1, -0.62 }, neck = { 0.45, 0, 0 }, root = { 0.1, 0, 0 } }, 0.01 },
		{ S + 0.1, { rs = { 2.5, 0.6 }, ls = { 2.5, 0.6 }, neck = { -0.4, 0, 0 }, root = { -0.12, 0, 0 }, pos = V(0, 0.1, 0) } },
		{ 2.55, { rs = { 2.45, 0.6 }, ls = { 2.45, 0.6 }, neck = { -0.35, 0, 0 }, root = { -0.1, 0, 0 }, pos = V(0, 0.08, 0) } },
		{ 3.05, {} },
	},
	-- the healing light: gathered at the chest, given with both palms
	luz = {
		{ 0, {} },
		{ 0.5, { rs = { 0.9, -0.55 }, ls = { 0.9, -0.55 }, neck = { 0.25, 0, 0 }, root = { -0.05, 0, 0 } } },
		{ S - 0.1, { rs = { 0.95, -0.6 }, ls = { 0.95, -0.6 }, neck = { 0.28, 0, 0 }, root = { -0.06, 0, 0 } }, 0.012 },
		{ S + 0.05, { rs = { 1.6, 0.25 }, ls = { 1.6, 0.25 }, neck = { -0.05, 0, 0 }, root = { 0.15, 0, 0 }, pos = V(0, 0, -0.3), rh = { 0.3, 0.05 }, lh = { -0.15, 0.05 } } },
		{ 2.5, { rs = { 1.55, 0.25 }, ls = { 1.55, 0.25 }, root = { 0.12, 0, 0 }, pos = V(0, 0, -0.25) } },
		{ 3.0, {} },
	},
	-- the bond: arms opened low, then reached toward the ally
	vinculo = {
		{ 0, {} },
		{ 0.5, { rs = { 0.9, 0.95 }, ls = { 0.9, 0.95 }, neck = { 0.15, 0, 0 }, root = { -0.05, 0, 0 } } },
		{ S - 0.1, { rs = { 0.95, 1.0 }, ls = { 0.95, 1.0 }, neck = { 0.18, 0, 0 }, root = { -0.06, 0, 0 } }, 0.012 },
		{ S + 0.08, { rs = { 1.5, -0.1 }, ls = { 1.5, -0.1 }, neck = { 0, 0, 0 }, root = { 0.12, 0, 0 }, pos = V(0, 0, -0.3) } },
		{ 2.5, { rs = { 1.45, -0.1 }, ls = { 1.45, -0.1 }, root = { 0.1, 0, 0 }, pos = V(0, 0, -0.25) } },
		{ 3.0, {} },
	},
	-- a deep breath: chest up, arms open; then let out, fists closed
	folego = {
		{ 0, {} },
		{ 0.6, { rs = { 0.45, 1.0 }, ls = { 0.45, 1.0 }, root = { -0.2, 0, 0 }, neck = { -0.4, 0, 0 }, pos = V(0, 0.1, 0) } },
		{ S - 0.05, { rs = { 0.5, 1.05 }, ls = { 0.5, 1.05 }, root = { -0.22, 0, 0 }, neck = { -0.42, 0, 0 }, pos = V(0, 0.12, 0) } },
		{ S + 0.25, { rs = { 0.35, -0.25 }, ls = { 0.35, -0.25 }, root = { 0.15, 0, 0 }, neck = { 0.15, 0, 0 }, pos = V(0, -0.1, 0) } },
		{ 2.55, { rs = { 0.3, -0.2 }, ls = { 0.3, -0.2 }, root = { 0.1, 0, 0 }, neck = { 0.1, 0, 0 }, pos = V(0, -0.08, 0) } },
		{ 3.05, {} },
	},
	-- the will to live: bent over, then up with a fist raised
	segundo_folego = {
		{ 0, {} },
		{ 0.5, { rs = { 0.3, -0.2 }, ls = { 0.3, -0.2 }, root = { 0.4, 0, 0 }, neck = { 0.3, 0, 0 }, pos = V(0, -0.25, 0), rh = { 0.2, 0.1 }, lh = { -0.1, 0.1 } } },
		{ S - 0.1, { rs = { 0.3, -0.25 }, ls = { 0.3, -0.25 }, root = { 0.42, 0, 0 }, neck = { 0.32, 0, 0 }, pos = V(0, -0.27, 0), rh = { 0.2, 0.1 }, lh = { -0.1, 0.1 } }, 0.03 },
		{ S + 0.12, { rs = { 2.9, 0.15 }, ls = { 0.6, 0.6 }, root = { -0.15, 0, 0 }, neck = { -0.35, 0, 0 }, pos = V(0, 0.12, 0) } },
		{ 2.6, { rs = { 2.85, 0.15 }, ls = { 0.6, 0.6 }, root = { -0.12, 0, 0 }, neck = { -0.3, 0, 0 }, pos = V(0, 0.1, 0) } },
		{ 3.1, {} },
	},
	-- the stone skin: crouched, arms crossed, shaking; then flexed
	pele_de_pedra = {
		{ 0, {} },
		{ 0.5, { rs = { 1.2, -0.75 }, ls = { 1.2, -0.75 }, root = { 0.22, 0, 0 }, neck = { 0.2, 0, 0 }, pos = V(0, -0.3, 0), rh = { 0.1, 0.25 }, lh = { 0.1, 0.25 } } },
		{ S - 0.05, { rs = { 1.25, -0.8 }, ls = { 1.25, -0.8 }, root = { 0.25, 0, 0 }, neck = { 0.22, 0, 0 }, pos = V(0, -0.32, 0), rh = { 0.1, 0.25 }, lh = { 0.1, 0.25 } }, 0.05 },
		{ S + 0.15, { rs = { 0.9, 1.0 }, ls = { 0.9, 1.0 }, root = { -0.05, 0, 0 }, neck = { -0.1, 0, 0 }, pos = V(0, -0.2, 0), rh = { 0, 0.25 }, lh = { 0, 0.25 } } },
		{ 2.6, { rs = { 0.85, 1.0 }, ls = { 0.85, 1.0 }, root = { -0.05, 0, 0 }, neck = { -0.1, 0, 0 }, pos = V(0, -0.18, 0), rh = { 0, 0.25 }, lh = { 0, 0.25 } } },
		{ 3.1, {} },
	},
	guarda_alta = {
		{ 0, {} },
		{ 0.45, { rs = { 1.5, -0.7 }, ls = { 0.6, 0.4 }, root = { -0.05, 0, 0.3 }, neck = { 0.1, 0, -0.3 } } },
		{ S - 0.1, { rs = { 1.55, -0.75 }, ls = { 0.62, 0.42 }, root = { -0.06, 0, 0.32 }, neck = { 0.1, 0, -0.32 } }, 0.015 },
		{ S + 0.1, { rs = { 1.25, -0.3 }, ls = { 0.95, 0.6 }, root = { 0.1, 0, 0 }, neck = { -0.05, 0, 0 }, pos = V(0, -0.3, 0), rh = { 0.15, 0.3 }, lh = { 0.15, 0.3 } } },
		{ 2.6, { rs = { 1.2, -0.3 }, ls = { 0.9, 0.6 }, root = { 0.1, 0, 0 }, pos = V(0, -0.28, 0), rh = { 0.15, 0.3 }, lh = { 0.15, 0.3 } } },
		{ 3.1, {} },
	},
	desafio = {
		{ 0, {} },
		{ 0.5, { rs = { 0.6, 1.0 }, ls = { 0.6, 1.0 }, root = { -0.2, 0, 0 }, neck = { -0.35, 0, 0 }, pos = V(0, 0.08, 0) } },
		{ S - 0.1, { rs = { 0.65, 1.05 }, ls = { 0.65, 1.05 }, root = { -0.22, 0, 0 }, neck = { -0.38, 0, 0 }, pos = V(0, 0.1, 0) }, 0.03 },
		{ S, { rs = { 1.45, 0 }, ls = { 0.5, 1.1 }, root = { 0.15, 0, -0.15 }, neck = { -0.05, 0, 0.15 }, pos = V(0, 0, -0.3), rh = { 0.35, 0.1 }, lh = { -0.2, 0.1 } } },
		{ 2.55, { rs = { 1.4, 0 }, ls = { 0.5, 1.05 }, root = { 0.12, 0, -0.15 }, pos = V(0, 0, -0.28) } },
		{ 3.05, {} },
	},
	sombras = {
		{ 0, {} },
		{ 0.45, { rs = { 0.6, 0.2 }, ls = { 1.9, -0.9 }, root = { 0.25, 0, 0.3 }, neck = { 0.3, 0, -0.3 }, pos = V(0, -0.25, 0) } },
		{ S - 0.1, { rs = { 0.6, 0.2 }, ls = { 1.95, -0.95 }, root = { 0.28, 0, 0.32 }, neck = { 0.32, 0, -0.32 }, pos = V(0, -0.28, 0) }, 0.01 },
		{ S + 0.15, { rs = { 0.5, 0.1 }, ls = { 0.9, -0.6 }, root = { 0.45, 0, 0 }, neck = { -0.2, 0, 0 }, pos = V(0, -0.6, 0.2), rh = { 0.55, 0.2 }, lh = { -0.2, 0.2 } } },
		{ 2.6, { rs = { 0.5, 0.1 }, ls = { 0.85, -0.55 }, root = { 0.42, 0, 0 }, neck = { -0.2, 0, 0 }, pos = V(0, -0.55, 0.2), rh = { 0.5, 0.2 }, lh = { -0.2, 0.2 } } },
		{ 3.1, {} },
	},
	escudo_arcano = {
		{ 0, {} },
		{ 0.5, { rs = { 1.0, 0.3 }, ls = { 1.2, -0.5 }, root = { -0.05, 0, 0.3 }, neck = { 0.1, 0, -0.3 } } },
		{ S - 0.1, { rs = { 1.05, 0.3 }, ls = { 1.25, -0.55 }, root = { -0.06, 0, 0.32 }, neck = { 0.12, 0, -0.32 } }, 0.02 },
		{ S + 0.05, { rs = { 1.35, -0.35 }, ls = { 1.55, 0.55 }, root = { 0.1, 0, -0.1 }, neck = { 0, 0, 0.1 }, pos = V(0, 0, -0.25) } },
		{ 2.55, { rs = { 1.3, -0.35 }, ls = { 1.5, 0.55 }, root = { 0.08, 0, -0.1 }, pos = V(0, 0, -0.2) } },
		{ 3.05, {} },
	},
	bencao = {
		{ 0, {} },
		{ 0.5, { rs = { 1.9, 0 }, ls = { 0.6, -0.3 }, neck = { 0.3, 0, 0 }, root = { 0.05, 0, 0 } } },
		{ S - 0.1, { rs = { 1.95, 0 }, ls = { 0.62, -0.32 }, neck = { 0.32, 0, 0 }, root = { 0.06, 0, 0 } }, 0.01 },
		{ S + 0.1, { rs = { 2.3, 0.2 }, ls = { 1.6, 0.2 }, neck = { -0.1, 0, 0 }, root = { 0.1, 0, 0 }, pos = V(0, 0.05, -0.2) } },
		{ 2.55, { rs = { 2.25, 0.2 }, ls = { 1.55, 0.2 }, neck = { -0.08, 0, 0 }, root = { 0.08, 0, 0 }, pos = V(0, 0.05, -0.18) } },
		{ 3.05, {} },
	},
	santuario = {
		{ 0, {} },
		{ 0.55, { rs = { 2.9, -0.1 }, ls = { 2.9, -0.1 }, neck = { -0.45, 0, 0 }, root = { -0.15, 0, 0 }, pos = V(0, 0.15, 0) } },
		{ S - 0.1, { rs = { 2.95, -0.1 }, ls = { 2.95, -0.1 }, neck = { -0.5, 0, 0 }, root = { -0.17, 0, 0 }, pos = V(0, 0.18, 0) }, 0.02 },
		{ S + 0.05, { rs = { 0.6, -0.2 }, ls = { 0.6, -0.2 }, neck = { 0.3, 0, 0 }, root = { 0.5, 0, 0 }, pos = V(0, -0.45, 0), rh = { 0.4, 0.15 }, lh = { -0.1, 0.15 } } },
		{ 2.6, { rs = { 0.55, -0.2 }, ls = { 0.55, -0.2 }, neck = { 0.25, 0, 0 }, root = { 0.45, 0, 0 }, pos = V(0, -0.42, 0) } },
		{ 3.1, {} },
	},
	runa_pedra = {
		{ 0, {} },
		{ 0.5, { rs = { 2.7, 0 }, ls = { 2.4, -0.4 }, root = { -0.12, 0, 0 }, neck = { -0.3, 0, 0 } } },
		{ S - 0.1, { rs = { 2.75, 0 }, ls = { 2.45, -0.4 }, root = { -0.14, 0, 0 }, neck = { -0.32, 0, 0 } }, 0.03 },
		{ S, { rs = { 0.5, -0.2 }, ls = { 0.55, -0.5 }, root = { 0.35, 0, 0 }, neck = { 0.2, 0, 0 }, pos = V(0, -0.35, 0), rh = { 0.2, 0.25 }, lh = { 0, 0.25 } } },
		{ 2.6, { rs = { 0.48, -0.2 }, ls = { 0.52, -0.5 }, root = { 0.32, 0, 0 }, neck = { 0.18, 0, 0 }, pos = V(0, -0.33, 0), rh = { 0.2, 0.25 }, lh = { 0, 0.25 } } },
		{ 3.1, {} },
	},
}
-- an action of no motion of its own: by what it does
local function supportOf(id: string, kind: string?): string
	return if SUPPORT[id] then id elseif kind == "heal" then "luz" else "guarda_alta"
end

local function support(keys: { any }): { any }
	local out = {}
	for i, key in keys do
		local ease = if i > 1 and key[1] - keys[i - 1][1] <= 0.2 then "out" else "io"
		if next(key[2]) == nil then
			table.insert(out, { key[1], { g = true }, ease })
			continue
		end
		local p = full(key[2])
		local pos = key[2].pos or Vector3.zero
		p.p = { pos.X, if pos.Y > 0.3 then pos.Y else 0, pos.Z }
		local lean, tilt, turn = p.root[1], p.root[2], p.root[3]
		local c, s = math.cos(turn), math.sin(turn)
		p.rh = { p.rh[1] - lean * c, p.rh[2] + tilt * c + lean * s * 0.5, 0 }
		p.lh = { p.lh[1] - lean * c, p.lh[2] - tilt * c - lean * s * 0.5, 0 }
		p.shake = { key[3] or 0, 0, 0 }
		table.insert(out, { key[1], p, ease })
	end
	return out
end

-- ------------------------------------------------------------------ sampling
type Key = { t: number, pose: Full, ease: string }
local compiled: { [string]: { Key } } = {}

-- the keys of a motion ("motion", "react" or "support") for this guard
local function keysOf(kind: string, name: string, guard: string): { Key }?
	local id = `{kind}/{name}/{guard}`
	if compiled[id] then
		return compiled[id]
	end
	local raw
	if kind == "motion" then
		local m = CombatMotions.Get(name)
		raw = m and m.keys
	elseif kind == "react" then
		raw = DATA.REACTIONS[name] and DATA.REACTIONS[name].keys
	else
		raw = support(SUPPORT[name])
	end
	if not raw then
		return nil
	end
	local base = (GUARD[guard] or GUARD.nada).pose
	local cur = base
	local out = {}
	for _, key in raw do
		cur = full(key[2], if key[2].g then base else cur)
		table.insert(out, { t = key[1], pose = cur, ease = key[3] or "io" })
	end
	compiled[id] = out
	return out
end

local EASE: { [string]: (number) -> number } = {
	io = function(k) return k * k * (3 - 2 * k) end,
	["in"] = function(k) return k * k end,
	out = function(k) return 1 - (1 - k) ^ 2 end,
	snap = function(k) return 1 - (1 - k) ^ 3 end,
	lin = function(k) return k end,
}

local function sample(keys: { Key }, t: number): Full
	if t <= keys[1].t then
		return mix(keys[1].pose, keys[1].pose, 0)
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t < b.t then
			return mix(a.pose, b.pose, EASE[b.ease]((t - a.t) / (b.t - a.t)))
		end
	end
	local last = keys[#keys].pose
	return mix(last, last, 0)
end

-- a body is never still: the breath of its guard, and the tremble of a held effort
local function live(p: Full, name: string, now: number, seed: number, idle: boolean)
	local g = GUARD[name] or GUARD.nada
	local b = math.sin(now * g.speed + seed)
	p.rs[1] += b * g.breath
	p.ls[1] += b * g.breath * 0.8
	p.neck[1] -= b * g.breath * 0.4
	p.root[1] += b * g.breath * 0.25
	if idle then
		if name == "tomado" then
			p.root[2] += math.sin(now * 0.7 + seed) * 0.08 -- the taken sway
			p.neck[2] += math.sin(now * 0.5 + seed) * 0.15
		elseif name == "cajado" then
			p.ls[2] += math.sin(now * 0.9 + seed) * 0.12 -- the free hand drifts, weaving
		end
		if g.bounce then
			p.p[2] += math.abs(math.sin(now * 2.6 + seed)) * g.bounce
		end
	end
	local s = p.shake[1]
	if s > 0 then
		p.rs[1] += math.sin(now * 47) * s
		p.rs[2] += math.sin(now * 53 + 1) * s
		p.ls[1] += math.sin(now * 59 + 2) * s
		p.root[1] += math.sin(now * 65 + 3) * s * 0.5
		p.root[3] += math.sin(now * 71 + 4) * s * 0.5
	end
end

-- ------------------------------------------------------------------ on the body
type Weapon = { part: BasePart, weld: Weld, offset: CFrame, arm: string, piece: string }
type Rig = {
	base: { [string]: CFrame }, back: { [string]: CFrame }, motors: { [string]: Motor6D },
	size: { [string]: Vector3 }, scale: number, rest: number, root: BasePart, weapons: { Weapon }, looked: number,
}
local rigs: { [Model]: Rig | false } = setmetatable({}, { __mode = "k" }) :: any
local MOTOR = {
	rs = { "Torso", "Right Shoulder" }, ls = { "Torso", "Left Shoulder" },
	rh = { "Torso", "Right Hip" }, lh = { "Torso", "Left Hip" },
	neck = { "Torso", "Neck" }, root = { "HumanoidRootPart", "RootJoint" },
}
local LIMB = { rs = "ra", ls = "la", rh = "rl", lh = "ll", neck = "head" }
local PART = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }

-- the pieces held in a hand, and how far their tip is from the fist
local TIP: { [string]: number } = {
	Espada = 2.88, Runica = 3.28, Adaga = 1.53, Machado = 2.5, Maca = 1.9, Martelo = 1.9, Cajado = 3.75, Sword = 3.05, Arco = 0, Bow = 0,
}
CombatAnims.TIP = TIP
local FIST = CFrame.new(0, -1, 0)

-- the weapons in its hands: each held by a weld of this client's, so the wrist can turn it
local function findWeapons(fig: Model, rig: Rig)
	table.clear(rig.weapons)
	for _, d in fig:GetChildren() do
		local piece, partName, offset = d:GetAttribute("Piece"), d:GetAttribute("Part"), d:GetAttribute("Offset")
		if not (d:IsA("BasePart") and type(piece) == "string" and TIP[piece] and typeof(offset) == "CFrame") then
			continue
		end
		local arm = fig:FindFirstChild(partName :: any)
		if not (arm and arm:IsA("BasePart")) then
			continue
		end
		local weld = d:FindFirstChild("Grip") :: Weld?
		if not weld then
			for _, w in d:GetChildren() do
				if w:IsA("WeldConstraint") then
					w.Enabled = false
				end
			end
			local made = Instance.new("Weld")
			made.Name = "Grip"
			made.Part0 = arm
			made.Part1 = d
			made.Parent = d
			weld = made
		end
		table.insert(rig.weapons, {
			part = d, weld = weld :: Weld, offset = offset.Rotation + offset.Position * rig.scale,
			arm = if partName == "Left Arm" then "la" else "ra", piece = piece,
		})
	end
end

local function rigOf(fig: Model): Rig?
	local r = rigs[fig]
	if r ~= nil then
		return r or nil
	end
	local base, back, motors, size = {}, {}, {}, {}
	for key, at in MOTOR do
		local holder = fig:FindFirstChild(at[1])
		local m = holder and holder:FindFirstChild(at[2])
		if m and m:IsA("Motor6D") then
			base[key], back[key], motors[key] = m.C0, m.C1:Inverse(), m
		end
	end
	for key, name in PART do
		local p = fig:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			size[key] = p.Size
		end
	end
	local root = fig:FindFirstChild("HumanoidRootPart")
	local whole = root ~= nil
	for key in MOTOR do
		whole = whole and motors[key] ~= nil
	end
	for key in PART do
		whole = whole and size[key] ~= nil
	end
	if not whole then
		rigs[fig] = false -- not a body of joints (the wolf)
		return nil
	end
	local scale = fig:GetScale()
	size.head = Vector3.one * 1.2 * scale
	local made: Rig = {
		base = base, back = back, motors = motors, size = size, scale = scale, rest = 0,
		root = root :: BasePart, weapons = {}, looked = 0,
	}
	rigs[fig] = made
	return made
end

local function turn(joint: string, v: { number }): CFrame
	local a, b, c = v[1], v[2], v[3]
	if joint == "rs" then
		return CFrame.Angles(0, -b, a)
	elseif joint == "ls" then
		return CFrame.Angles(0, b, -a)
	elseif joint == "rh" then
		return CFrame.Angles(-b, 0, a)
	elseif joint == "lh" then
		return CFrame.Angles(b, 0, -a)
	end
	return CFrame.Angles(a, b, c) -- neck and root: nod/lean, tilt, turn
end

local function lowest(cf: CFrame, size: Vector3): number
	local r, u, l = cf.RightVector.Y, cf.UpVector.Y, cf.LookVector.Y
	return cf.Y - (math.abs(r) * size.X + math.abs(u) * size.Y + math.abs(l) * size.Z) / 2
end

-- the joints for a pose, and where each part ends up (from the root part)
local function solve(rig: Rig, p: Full): ({ [string]: CFrame }, { [string]: CFrame })
	local s = rig.scale
	local stand = 1 - math.clamp(p.fall[1], 0, 1)
	local lean, tilt = p.root[1] * stand, p.root[2] * stand
	local c, z = math.cos(p.root[3]), math.sin(p.root[3])
	local joints: { [string]: CFrame } = {
		root = CFrame.new(p.p[1] * s, 0, p.p[3] * s) * rig.base.root * turn("root", p.root),
		neck = rig.base.neck * turn("neck", p.neck),
		rs = rig.base.rs * turn("rs", p.rs),
		ls = rig.base.ls * turn("ls", p.ls),
		rh = rig.base.rh * turn("rh", { p.rh[1] + lean * c, p.rh[2] - tilt * c - lean * z * 0.5, 0 }),
		lh = rig.base.lh * turn("lh", { p.lh[1] + lean * c, p.lh[2] + tilt * c + lean * z * 0.5, 0 }),
	}
	local torso = joints.root * rig.back.root
	local parts = { torso = torso }
	for joint, limb in LIMB do
		parts[limb] = torso * joints[joint] * rig.back[joint]
	end
	local low = math.huge
	for name, cf in parts do
		low = math.min(low, lowest(cf, rig.size[name]))
	end
	if rig.rest == 0 then
		-- how far the floor is under the root: the feet of the body standing straight
		local up = rig.base.root * rig.back.root
		rig.rest = lowest(up * rig.base.rh * rig.back.rh, rig.size.rl)
	end
	local up = Vector3.new(0, rig.rest - low + math.max(0, p.p[2]) * s, 0)
	joints.root += up
	for name, cf in parts do
		parts[name] = cf + up
	end
	return joints, parts
end

export type Action = { kind: string, name: string, t0: number, still: boolean? } -- still: not moved back (the server moves it)
export type Body = {
	action: Action?, seed: number,
	pose: Full?, -- as drawn last
	from: Full?, fromAt: number?, -- what it was doing when the action began, let go of quickly
	frame: { [string]: CFrame }?, -- where its parts are now, in the world; `hand`: the weapon's
	hold: CFrame?, -- the weapon out of the hand, here (stuck in the ground, in the air)
	downAt: number?, downFrom: { [string]: CFrame }?,
}

-- begins a motion ("motion", "react", "support")
function CombatAnims.Act(body: Body, kind: string, name: string, t0: number, still: boolean?)
	body.from, body.fromAt = body.pose, os.clock()
	body.action = { kind = kind, name = if kind == "support" then supportOf(name) else name, t0 = t0, still = still }
end

function CombatAnims.Support(id: string, kind: string?): string
	return supportOf(id, kind)
end

local LYING = { root = { 0, 0, 0 }, neck = { -0.1, 0, 0.35 }, rs = { 0.15, 0.55 }, ls = { 0.1, 0.8 }, rh = { 0.05, 0.12 }, lh = { 0.12, 0.2 } }

-- Poses one figure for this frame: its guard, the walk, and the action playing.
function CombatAnims.Pose(fig: Model, body: Body, guard: string, moving: boolean, now: number)
	if fig:GetAttribute("Beast") then
		WolfAnims.Pose(fig, body, moving, now)
		return
	end
	local rig = rigOf(fig)
	if not rig then
		return
	end
	-- the weapon may be changed, or arrive late
	local missing = #rig.weapons == 0
	for _, w in rig.weapons do
		missing = missing or w.part.Parent ~= fig
	end
	if missing and now - rig.looked > 0.4 then
		rig.looked = now
		findWeapons(fig, rig)
	end

	if fig:GetAttribute("Down") then
		-- it fell: the root is laid on its back (server/CombatService), the limbs let go
		if not body.downAt then
			body.downAt, body.downFrom, body.action, body.hold = now, {}, nil, nil
			for joint, motor in rig.motors do
				(body.downFrom :: any)[joint] = motor.C0
			end
		end
		local k = math.clamp((now - body.downAt :: number) / 0.4, 0, 1)
		k = k * k * (3 - 2 * k)
		for joint, motor in rig.motors do
			motor.C0 = (body.downFrom :: any)[joint]:Lerp(rig.base[joint] * turn(joint, (LYING :: any)[joint]), k)
		end
		return
	end
	body.downAt = nil

	local rest = (GUARD[guard] or GUARD.nada).pose
	local pose = mix(rest, rest, 0)
	local idle = true
	local action = body.action
	if action and action.kind == "react" and moving then
		body.action, action = nil, nil -- walking again
	end
	if action then
		local keys = keysOf(action.kind, action.name, guard)
		local t = now - action.t0
		if keys and t < keys[#keys].t then
			pose = sample(keys, t)
			if action.still then
				pose.p[3] = 0
			end
			idle = false
		else
			body.action = nil
		end
	end
	if idle and moving then
		local s = math.sin(now * 13 + body.seed) * 0.6
		pose.rs = { pose.rs[1] * 0.6 - s * 0.6, pose.rs[2] * 0.6 + 0.03, 0 }
		pose.ls = { pose.ls[1] * 0.6 + s * 0.6, pose.ls[2] * 0.6 + 0.03, 0 }
		pose.rh, pose.lh = { s, 0, 0 }, { -s, 0, 0 }
		pose.root, pose.neck, pose.p = { 0.1, 0, s * 0.12 }, { 0, 0, -s * 0.12 }, { 0, 0, 0 }
	end
	live(pose, guard, now, body.seed, idle)
	local since = now - (body.fromAt or 0)
	if body.from and since < 0.09 then
		pose = mix(body.from, pose, since / 0.09)
	else
		body.from = nil
	end
	body.pose = pose

	local joints, parts = solve(rig, pose)
	for joint, motor in rig.motors do
		motor.C0 = joints[joint]
	end
	local at = rig.root.CFrame
	local frame: { [string]: CFrame } = {}
	for name, cf in parts do
		frame[name] = at * cf
	end
	local fist = FIST.Rotation + FIST.Position * rig.scale
	local grip = fist * CFrame.Angles(pose.w[1], pose.w[2], pose.w[3]) * fist:Inverse()
	local side = if rig.weapons[1] then rig.weapons[1].arm else "ra"
	frame.hand = body.hold or frame[side] * grip
	for _, w in rig.weapons do
		w.weld.C0 = (if body.hold then frame[w.arm]:Inverse() * body.hold else grip) * w.offset
	end
	body.frame = frame
end

-- what it holds: the piece's name (nil: empty hands), its parts, and the body's scale
function CombatAnims.Held(fig: Model): (string?, { BasePart }, number)
	local rig = rigOf(fig)
	local out = {}
	if not rig then
		return nil, out, 1
	end
	for _, w in rig.weapons do
		table.insert(out, w.part)
	end
	return if rig.weapons[1] then rig.weapons[1].piece else nil, out, rig.scale
end

-- the weapons are looked for again on the next frame (something was put in the hand, or taken)
function CombatAnims.Regrip(fig: Model)
	local rig = rigOf(fig)
	if rig then
		findWeapons(fig, rig)
	end
end

return CombatAnims
