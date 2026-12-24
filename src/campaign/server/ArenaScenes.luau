--!strict
-- The story's fight arenas, one per fight, each its own place (docs/HISTORIA.md; CombatArena
-- builds and keeps them; client/ArenaLooks gives each its light and fog):
--
--   neve     the mountain pass where the wolves come: snow, pines, a cairn, what they left
--   cripta   under Brumavale's church: niches, sarcophagi, the bell over the altar
--   mina     Khaz-Dorun's old copper mine: timber frames, rails, veins of copper
--   forja    the Old Forge's floor, before the dwarf-king furnace
--   ninho    the crater, Ignarth chained at the north end
--   elarin   a glade among the elves' trees, rune stones and living roots
--   cinzas   the road where the Ash has passed: dead trees, a wrecked cart, the wall of mist
--   torre    the foot of the Tower of the Bell, among the bells that failed
--
-- Space: the board's centre at the origin (x +-22.4, z +-20.8), +Z south, the party's side. The
-- board's camera looks from (0, 36, 42), so nothing tall may stand south of z = 30, and the
-- hexes where the sides start (CombatArena.PARTY_START, ENEMY_START) stay free.

local SceneKit = require(script.Parent.SceneKit)

local ArenaScenes = {}

ArenaScenes.PLACES = {
	cripta = CFrame.new(700, 40, -500),
	mina = CFrame.new(-700, 40, -500),
	forja = CFrame.new(-700, 40, -800),
	torre = CFrame.new(-1400, 40, -500),
	ninho = CFrame.new(1400, 40, -800),
	neve = CFrame.new(700, 40, 700),
	elarin = CFrame.new(1400, 40, 1300),
	cinzas = CFrame.new(0, 40, -1400),
} :: { [string]: CFrame }

type Obstacle = (prop: string, cells: { { number } }, yaw: number?, options: SceneKit.Options?) -> Model?
type Builder = (model: Model, origin: CFrame, obstacle: Obstacle) -> ()

local M = Enum.Material
local rgb = Color3.fromRGB
local STONE, DARK = rgb(134, 130, 124), rgb(84, 80, 78)

-- places a prop at x, z turned `yaw` degrees (0 faces north, 180 faces the party's side)
type Put = (name: string, x: number, z: number, yaw: number?, options: SceneKit.Options?, y: number?) -> Model?
local function putter(model: Model, origin: CFrame): Put
	return function(name, x, z, yaw, options, y)
		return SceneKit.place(model, name, origin * CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 180), 0), options)
	end
end

-- `n` props of `names` scattered in a ring, never inside `clear` (a test on x, z)
local function scatter(put: Put, rng: Random, names: { string }, n: number, near: number, far: number, lo: number, hi: number,
	clear: ((number, number) -> boolean)?, options: SceneKit.Options?)
	for k = 1, n do
		local a = (k + rng:NextNumber(-0.4, 0.4)) / n * math.pi * 2
		local d = rng:NextNumber(near, far)
		local x, z = math.cos(a) * d * 1.12, math.sin(a) * d
		if clear and clear(x, z) then
			continue
		end
		local o: SceneKit.Options = table.clone(options or {}) :: any
		o.scale = rng:NextNumber(lo, hi)
		put(names[rng:NextInteger(1, #names)], x, z, rng:NextNumber(0, 360), o)
	end
end
-- the south side stays low (the board's camera is there)
local function south(x: number, z: number): boolean
	return z > 24 and math.abs(x) < 62
end

local BUILD: { [string]: Builder } = {}

-- ------------------------------------------------------------------ the snowy pass
function BUILD.neve(model, origin, obstacle)
	local put = putter(model, origin)
	local rng = Random.new(7)
	SceneKit.box(model, Vector3.new(700, 2, 700), origin * CFrame.new(0, -1, 0), rgb(236, 240, 246), M.Snow, "Ground")
	-- the trail, trodden into the snow, climbing east to west
	for k = -9, 9 do
		SceneKit.box(model, Vector3.new(13, 0.1, rng:NextNumber(6.5, 8.5)), origin * CFrame.new(k * 11, 0.0, math.sin(k * 0.8) * 2.2) * CFrame.Angles(0, math.cos(k * 0.8) * -0.15, 0),
			rgb(196, 194, 196), M.Snow, "Trail")
	end
	-- the cliffs the wolves watch from, leaving the pass open in the middle
	for _, c in {
		{ "PenhascoNeve2", -38, -30, 1.0 }, { "PenhascoNeve", -22, -37, 1.0 }, { "PenhascoNeve", 22, -36, 1.05 }, { "PenhascoNeve2", 38, -29, 1.1 },
		{ "PenhascoNeve", -47, -12, 1.2 }, { "PenhascoNeve", 48, -10, 1.15 }, { "PenhascoNeve2", -56, 14, 1.0 }, { "PenhascoNeve2", 57, 16, 0.95 },
		{ "PenhascoNeve2", -26, -58, 1.5 }, { "PenhascoNeve2", 30, -60, 1.6 },
	} do
		put(c[1] :: any, c[2] :: any, c[3] :: any, rng:NextNumber(150, 210), { scale = c[4] :: any })
	end
	for _, p in { { -120, -190, 1.5 }, { 10, -240, 2.1 }, { 150, -180, 1.7 }, { -210, -60, 1.6 }, { 220, -40, 1.5 } } do
		put("PicoNeve", p[1], p[2], rng:NextNumber(0, 360), { scale = p[3] })
	end
	local open = function(x: number, z: number): boolean
		return south(x, z) or (z > 6 and math.abs(x) < 46) or (math.abs(x) < 13 and z < 0) or math.abs(z) < 6
	end
	scatter(put, rng, { "PinheiroNeve1", "PinheiroNeve3", "PinheiroNeve1" }, 26, 29, 40, 0.8, 1.15, open)
	scatter(put, rng, { "PinheiroNeve2", "PinheiroNeve1" }, 40, 48, 100, 0.9, 1.5, open)
	scatter(put, rng, { "MonteNeve" }, 16, 25, 34, 0.7, 1.5, nil)
	scatter(put, rng, { "RochaNeve", "RochaNeveBaixa" }, 9, 25, 30, 0.7, 1.3, nil)
	-- on the board
	obstacle("RochaNeve", { { 2, 2 } }, 160)
	obstacle("RochaNeveBaixa", { { 7, 3 } }, 200)
	obstacle("Marco", { { 1, 4 } }, 180) -- the travellers' cairn
	obstacle("Carcaca", { { 4, 3 }, { 5, 3 } }) -- what the wolves left of a stag
	obstacle("RochaNeve", { { 7, 1 } }, 40)
	SceneKit.drift(model, origin * CFrame.new(0, 34, 0), Vector3.new(90, 1, 80), "snow")
end

-- ------------------------------------------------------------------ the crypt
function BUILD.cripta(model, origin, obstacle)
	local put = putter(model, origin)
	SceneKit.box(model, Vector3.new(78, 2, 72), origin * CFrame.new(0, -1, 0), rgb(112, 106, 100), M.Pavement, "Ground")
	-- a paler aisle from the stairs to the altar
	SceneKit.box(model, Vector3.new(11, 0.08, 60), origin * CFrame.new(0, 0.0, 0), rgb(142, 134, 124), M.Pavement, "Aisle")
	local brick = rgb(98, 90, 84)
	for _, w in {
		{ Vector3.new(80, 18, 2), Vector3.new(0, 9, -36.4) }, { Vector3.new(80, 13, 2), Vector3.new(0, 6.5, 36.4) },
		{ Vector3.new(2, 18, 74), Vector3.new(-39, 9, 0) }, { Vector3.new(2, 18, 74), Vector3.new(39, 9, 0) },
	} do
		SceneKit.box(model, w[1], origin * CFrame.new(w[2]), brick, M.Slate, "Wall")
	end
	local roof = SceneKit.box(model, Vector3.new(80, 2, 74), origin * CFrame.new(0, 19, 0), rgb(70, 64, 60), M.Slate, "Ceiling")
	roof.CastShadow = false
	-- the side walls: burial niches and plain bays between the ribbed pillars
	for k = 0, 5 do
		local z = -28 + k * 11.2
		for _, side in { -1, 1 } do
			local yaw = if side < 0 then -90 else 90
			put(if (k + (if side < 0 then 0 else 1)) % 2 == 0 then "NichoCripta" else "ParedeCripta", side * 37, z, yaw)
			put("PilarCripta", side * 35.6, z + 5.6, yaw)
		end
	end
	for k = -3, 3 do
		if k ~= 0 then
			put(if math.abs(k) == 2 then "NichoCripta" else "ParedeCripta", k * 10.6, -34.6, 180)
		else
			put("ParedeCripta", 0, -34.6, 180)
		end
	end
	for _, x in { -15.9, 15.9 } do
		put("PilarCripta", x, -33.4, 180)
	end
	put("EscadaCripta", 0, 34.6, 0) -- the stairs they came down
	-- the bell over the altar, on its yoke, chained to the vault; the cord hangs beside it
	put("AltarCripta", 0, -30.5, 180)
	local bell = put("Sino", 0, -27, 180, { scale = 1.7, group = "Sino", name = "Bell" }, 8.2)
	put("SinoJugo", 0, -27, 180, { scale = 1.7 }, 8.2 + 3.8 * 1.7)
	SceneKit.box(model, Vector3.new(24, 1, 1.2), origin * CFrame.new(0, 17.4, -27), rgb(82, 58, 42), M.Wood, "Beam")
	for _, x in { -4.4, 4.4 } do
		put("Corrente", x, -27, 180, { scale = 0.6 }, 17.4)
	end
	put("CordaSino", 2.2, -26.4, 180, nil, 8.6)
	put("SinoQuebrado", 0.6, -26, 160, { scale = 1.4, group = "SinoNoChao" }, 1.4)
	SceneKit.show(model, "SinoNoChao", false)
	if bell then
		SceneKit.drift(model, origin * CFrame.new(0, 7, -26), Vector3.new(10, 1, 6), "mist")
	end
	SceneKit.drift(model, origin * CFrame.new(0, 1, 0), Vector3.new(66, 1, 60), "mist")
	SceneKit.fill(model, origin * CFrame.new(0, 13, 5), rgb(255, 208, 160), 46, 0.9)
	-- candlelight
	for _, c in { { -9, -27 }, { 9, -27 }, { -27, -30 }, { 27, -30 }, { -27, 4 }, { 27, 4 }, { -26, 29 }, { 26, 29 } } do
		put("Candelabro", c[1], c[2], 20)
	end
	for _, c in { { -33, -18 }, { 33, -17 }, { -33, 18 }, { 32, 17 }, { -8, 31 }, { 8, 31 } } do
		put("Velas", c[1], c[2], c[1] * 7)
	end
	for _, x in { -20, 20 } do
		put("EstandarteSino", x, -32, 180)
	end
	-- on the board: tombs and a fallen pillar, all low
	obstacle("Sarcofago", { { 1, 2 }, { 2, 3 } })
	obstacle("SarcofagoAberto", { { 6, 3 }, { 7, 2 } })
	obstacle("PilarQuebrado", { { 4, 2 } }, 150)
	obstacle("PilarQuebrado", { { 1, 5 } }, 30)
end

-- ------------------------------------------------------------------ the old copper mine
function BUILD.mina(model, origin, obstacle)
	local put = putter(model, origin)
	local rng = Random.new(5)
	SceneKit.box(model, Vector3.new(110, 2, 100), origin * CFrame.new(0, -1, 0), rgb(96, 80, 66), M.Ground, "Ground")
	local roof = SceneKit.box(model, Vector3.new(110, 3, 100), origin * CFrame.new(0, 21, 0), rgb(62, 52, 44), M.Slate, "Ceiling")
	roof.CastShadow = false
	for _, w in { { Vector3.new(110, 24, 2), Vector3.new(0, 11, -47) }, { Vector3.new(2, 24, 100), Vector3.new(-54, 11, 0) }, { Vector3.new(2, 24, 100), Vector3.new(54, 11, 0) } } do
		SceneKit.box(model, w[1], origin * CFrame.new(w[2]), rgb(66, 55, 47), M.Slate, "Wall")
	end
	-- the rock all round, copper showing in it
	for k = -3, 3 do
		if k ~= 0 then
			put(if k % 2 == 0 then "ParedeMina" else "RochaMina", k * 13.4, -36 - rng:NextNumber(0, 3), 180 + rng:NextNumber(-12, 12), { scale = rng:NextNumber(0.95, 1.15) })
		end
	end
	for k = 0, 4 do
		for _, side in { -1, 1 } do
			put(if (k + (if side < 0 then 0 else 1)) % 2 == 0 then "ParedeMina" else "RochaMina", side * (43.5 + rng:NextNumber(0, 2)), -24 + k * 14,
				(if side < 0 then -90 else 90) + rng:NextNumber(-12, 12), { scale = rng:NextNumber(0.9, 1.1) })
		end
	end
	for k = -3, 3 do -- low rock behind the party
		put("Rocha", k * 9 + rng:NextNumber(-2, 2), 33, rng:NextNumber(0, 360), { scale = rng:NextNumber(1.2, 1.9) })
	end
	-- the gallery they dug: the mouth, its timber frames, the rails out of it and round the floor
	put("BocaMina", 0, -34.5, 180, { scale = 1.25 })
	put("EscoraMina", 0, -27.5, 180, { scale = 1.12 })
	put("LanternaMina", -5.6, -27.2, 180, nil, 11.6)
	put("LanternaMina", 5.6, -27.2, 180, nil, 11.6)
	for k = 0, 1 do
		put("Trilho", 0, -34 + k * 7.6, 0)
	end
	for _, x in { -31, 31 } do
		for k = 0, 6 do
			put("Trilho", x, -26 + k * 7.9, 0)
		end
	end
	put("Vagonete", -31, -14, 0)
	put("Vagonete", -31, -9.4, 0)
	put("Vagonete", 31, 9, 0)
	for _, f in { { -31, -20 }, { -31, 14 }, { 31, -20 }, { 31, 14 } } do
		put("EscoraMina", f[1], f[2], 180, { scale = 0.9 })
		put("LanternaMina", f[1] - math.sign(f[1]) * 5, f[2] + 0.4, 180, nil, 10)
	end
	SceneKit.fill(model, origin * CFrame.new(0, 13, 6), rgb(255, 204, 150), 44, 0.8)
	put("Ferramentas", -25, -24, 150)
	put("Ferramentas", 26, 24, 20)
	put("Minerio", 25.5, -23, 100)
	put("Minerio", -26, 6, 40)
	put("Minerio", 12, -26, 10)
	put("Estalagmites", -17, -27, 0, { scale = 1.3 })
	put("Estalagmites", 19, -28, 90, { scale = 1.6 })
	put("Estalagmites", -26, 24, 200)
	-- on the board
	obstacle("VeioCobre", { { 1, 2 } }, 160)
	obstacle("VeioCobre", { { 6, 4 } }, 250)
	obstacle("Rocha", { { 7, 1 } }, 90)
	obstacle("Vagonete", { { 4, 3 } }, 115) -- off its rails
	obstacle("Rocha", { { 2, 4 } }, 200, { scale = 0.85 })
end

-- ------------------------------------------------------------------ the Old Forge
function BUILD.forja(model, origin, obstacle)
	local put = putter(model, origin)
	SceneKit.box(model, Vector3.new(170, 2, 150), origin * CFrame.new(0, -1, 0), rgb(98, 92, 88), M.Pavement, "Ground")
	SceneKit.box(model, Vector3.new(16, 0.08, 80), origin * CFrame.new(0, 0, 6), rgb(134, 122, 110), M.Pavement, "Aisle")
	local wall = rgb(72, 66, 62)
	SceneKit.box(model, Vector3.new(170, 60, 2), origin * CFrame.new(0, 30, -50), wall, M.Slate, "Wall")
	for _, side in { -1, 1 } do
		SceneKit.box(model, Vector3.new(2, 60, 150), origin * CFrame.new(side * 70, 30, 0), wall, M.Slate, "Wall")
	end
	local roof = SceneKit.box(model, Vector3.new(170, 3, 150), origin * CFrame.new(0, 47.5, 0), rgb(56, 50, 47), M.Slate, "Ceiling")
	roof.CastShadow = false
	put("Fornalha", 0, -38, 180)
	put("FogoFornalha", 0, -38, 180, { group = "Fogo" })
	SceneKit.show(model, "Fogo", false)
	-- the city goes on both sides: columns, houses with someone still at the window
	for _, side in { -1, 1 } do
		put("ColunaAna", side * 31, -30, 0)
		put("ColunaAna", side * 38, 12, 0)
		put("CasaAna2", side * 52, -36, side * 90 + 180 + side * -40)
		for k = 0, 2 do
			put("CasaAna" .. (k + (if side < 0 then 0 else 1)) % 3 + 1, side * 54, -18 + k * 15, side * 90)
		end
		put("Braseiro", side * 21, -29, 180)
		put("Braseiro", side * 27, 22, 180)
		put("LampadaAna", side * 26, -8, 180, nil, 26)
		SceneKit.box(model, Vector3.new(0.25, 20, 0.25), origin * CFrame.new(side * 26, 36, -8), rgb(66, 66, 72), M.Metal, "Rod")
	end
	SceneKit.fill(model, origin * CFrame.new(0, 14, 8), rgb(255, 206, 156), 46, 0.8)
	put("ForjaAna", -30, -12, -90, { hide = { "Ember" }, dark = true })
	put("ForjaAna", 30, -10, 90, { hide = { "Ember" }, dark = true })
	put("Cadinho", -33, 28, -90)
	put("Martinete", 35, 26, 90)
	put("Tina", -27, -3, -90)
	put("SuporteArmas", 28, 2, 90)
	put("Carvao", -26, -22, 200)
	put("LingotesPilha", 26, -21, 120)
	put("SuporteArmas", -28, 6, -90)
	put("Carvao", 27, 30, 40)
	-- on the board
	obstacle("Bigorna", { { 2, 2 } }, 150)
	obstacle("Bigorna", { { 6, 2 } }, 210)
	obstacle("LingotesPilha", { { 1, 4 } }, 200)
	obstacle("Carvao", { { 4, 3 } }, 180, { scale = 0.85 })
	obstacle("Tina", { { 7, 4 } }, 160)
end

-- ------------------------------------------------------------------ the crater
function BUILD.ninho(model, origin, obstacle)
	local put = putter(model, origin)
	local rng = Random.new(13)
	SceneKit.box(model, Vector3.new(600, 2, 600), origin * CFrame.new(0, -1, 0), rgb(112, 94, 88), M.Basalt, "Ground")
	-- Ignarth, chained, watching the fight over the north edge
	put("Ignarth", 0, -58, 180, { name = "Ignarth" })
	local embers = SceneKit.box(model, Vector3.new(40, 0.2, 50), origin * CFrame.new(0, 0.02, -60) * CFrame.Angles(0, 0.2, 0), rgb(150, 74, 52), M.CrackedLava, "Embers")
	SceneKit.light(embers, rgb(255, 150, 96), 50, 1.4, true, Vector3.new(0, 4, 0))
	for _, p in { { -17, -44 }, { 17, -44 }, { -17, -66 }, { 17, -66 } } do
		local side = math.sign(p[1])
		put("EstacaCorrente", p[1], p[2], side * 90)
		SceneKit.chain(model, origin:PointToWorldSpace(Vector3.new(p[1] - side * 1.6, 9, p[2])), origin:PointToWorldSpace(Vector3.new(side * 4.5, 6, p[2] - 4)), 0.7)
	end
	-- the crater's wall
	for k = 0, 17 do
		local a = math.rad(180 + k / 17 * 180 + rng:NextNumber(-3, 3)) -- the north half
		local d = rng:NextNumber(58, 66)
		local x, z = math.cos(a) * d * 1.05, math.sin(a) * d * 1.35 + 12
		put(if k % 3 == 1 then "Basalto2" else "Basalto1", x, z, math.deg(math.atan2(-x, -z)) + 180, { scale = rng:NextNumber(1.1, 1.8) })
	end
	scatter(put, rng, { "Basalto2", "Basalto1" }, 26, 92, 130, 1.8, 3.0, south)
	for _, c in { { -31, -20, 1.0 }, { 32, -16, 1.1 }, { -36, 2, 1.0 }, { 37, 8, 0.9 }, { -34, 22, 0.8 }, { 33, 25, 0.7 } } do
		put("Basalto3", c[1], c[2], rng:NextNumber(0, 360), { scale = c[3] })
	end
	-- rivers of lava down both sides
	for _, side in { -1, 1 } do
		for k = 0, 4 do
			put("RioLava", side * (28 + k * 2.2), -26 + k * 10.4, 90 + side * 12, { scale = 1.05 })
		end
	end
	put("Costelas", -46, -30, 130)
	put("Costelas", 47, -26, 220, { scale = 0.9 })
	put("CranioDragao", 27, 24, 30)
	put("CaixaEscamas", -24, -23.5, 160)
	put("CaixaEscamas", 24.5, -23, 210, { scale = 0.9 })
	SceneKit.fill(model, origin * CFrame.new(0, 15, 6), rgb(255, 176, 130), 50, 0.8)
	-- on the board
	obstacle("PocaLava", { { 2, 3 } }, 0)
	obstacle("PocaLava", { { 6, 2 } }, 120)
	obstacle("BasaltoBaixo", { { 1, 1 } }, 0)
	obstacle("BasaltoBaixo", { { 7, 4 } }, 60)
	obstacle("CaixaEscamas", { { 4, 3 } }, 170, { scale = 0.9 }) -- the scales the hoods came for
	SceneKit.drift(model, origin * CFrame.new(0, 0.5, -10), Vector3.new(90, 1, 80), "embers")
end

-- ------------------------------------------------------------------ the glade of Elarin
function BUILD.elarin(model, origin, obstacle)
	local put = putter(model, origin)
	local rng = Random.new(21)
	SceneKit.box(model, Vector3.new(600, 2, 600), origin * CFrame.new(0, -1, 0), rgb(92, 122, 78), M.Grass, "Ground")
	local ash = { Leaf = rgb(158, 158, 150), Leaf2 = rgb(182, 180, 172) }
	-- the trees, the Ash's share of them grey
	local function trees(n: number, near: number, far: number, lo: number, hi: number, seed: number)
		local r = Random.new(seed)
		for k = 1, n do
			local a = (k + r:NextNumber(-0.35, 0.35)) / n * math.pi * 2
			local d = r:NextNumber(near, far)
			local x, z = math.cos(a) * d * 1.15, math.sin(a) * d
			if south(x, z) then
				continue
			end
			put(if r:NextNumber() < 0.5 then "ArvoreElfica1" else "ArvoreElfica2", x, z, r:NextNumber(0, 360),
				{ scale = r:NextNumber(lo, hi), tint = if r:NextNumber() < 0.28 then ash else nil })
		end
	end
	trees(20, 31, 38, 0.8, 1.1, 2)
	trees(30, 46, 64, 1.1, 1.6, 3)
	trees(36, 74, 120, 1.5, 2.2, 4)
	-- the mother-tree far behind, over them all
	put("ArvoreMae", 0, -120, 180, { scale = 1.7, dark = true })
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2 + 0.15
		local d = 13 + 4 * (k % 2)
		put("CopaMae", math.cos(a) * d * 1.7, -120 + math.sin(a) * d * 1.7, k * 36, { scale = 1.9, tint = if k % 2 == 0 then ash else nil }, 49 * 1.7)
	end
	for _, s in { { -27, -22 }, { 27, -21 }, { -28, 6 }, { 28, 8 } } do
		put("LanternaElfa", s[1], s[2], if s[1] < 0 then 180 else 0, { glow = 0.5 })
	end
	put("PedraElfa", -10, -26, 170, { scale = 1.5 })
	put("PedraElfa", 0, -28, 180, { scale = 1.8 })
	put("PedraElfa", 10, -26, 190, { scale = 1.5 })
	scatter(put, rng, { "Samambaia", "Samambaia", "FloresElfas" }, 34, 24.5, 33, 0.9, 1.7, nil)
	scatter(put, rng, { "RaizArco" }, 5, 28, 34, 1, 1.5, south)
	-- on the board
	obstacle("PedraElfa", { { 2, 2 } }, 160)
	obstacle("PedraElfa", { { 6, 4 } }, 200)
	obstacle("RaizArco", { { 4, 3 }, { 5, 3 } })
	obstacle("Samambaia", { { 7, 1 } }, 30, { scale = 1.4 })
	obstacle("Samambaia", { { 1, 4 } }, 110, { scale = 1.4 })
	SceneKit.drift(model, origin * CFrame.new(0, 26, 0), Vector3.new(80, 1, 70), "ash")
end

-- a dead tree: an elven tree with no leaves, blackened
local BARE = { hide = { "Leaf", "Leaf2" }, tint = { Bark = rgb(88, 82, 78) } }

-- ------------------------------------------------------------------ the grey road
function BUILD.cinzas(model, origin, obstacle)
	local put = putter(model, origin)
	local rng = Random.new(17)
	SceneKit.box(model, Vector3.new(700, 2, 700), origin * CFrame.new(0, -1, 0), rgb(116, 111, 105), M.Sand, "Ground")
	for k = -4, 4 do -- the road, half buried, going north into the mist
		SceneKit.box(model, Vector3.new(rng:NextNumber(8.5, 10.5), 0.08, 13), origin * CFrame.new(math.sin(k * 0.7) * 2, 0, k * 12) * CFrame.Angles(0, math.cos(k * 0.7) * 0.12, 0),
			rgb(116, 110, 104), M.Ground, "Road")
	end
	scatter(put, rng, { "ArvoreElfica1", "ArvoreElfica2" }, 18, 30, 42, 0.55, 0.85, south, BARE)
	scatter(put, rng, { "ArvoreElfica1", "ArvoreElfica2" }, 26, 50, 90, 0.7, 1.1, south, BARE)
	scatter(put, rng, { "Duna" }, 26, 27, 46, 0.7, 1.7, function(x, z)
		return math.abs(x) < 11 or z > 26
	end)
	scatter(put, rng, { "Duna" }, 18, 52, 95, 1.8, 3.5, south)
	-- the wall of mist to the north, and those who stand in it
	for layer = 0, 4 do
		local w = SceneKit.box(model, Vector3.new(420, 70, 1), origin * CFrame.new(0, 33, -46 - layer * 9), rgb(176, 174, 170), M.SmoothPlastic, "MistWall")
		w.Transparency = 0.72
		w.CastShadow = false
		w.CanQuery = false
	end
	local grey = rgb(96, 94, 92)
	for i, f in { { -26, -40, 1.0 }, { -12, -53, 1.15 }, { 3, -44, 1.05 }, { 15, -58, 1.2 }, { 27, -42, 1.0 }, { -40, -60, 1.3 }, { 43, -62, 1.3 } } do
		put("EstatuaCapuz", f[1], f[2], 180 + (i % 3 - 1) * 8, {
			scale = 0.75 * f[3], tint = { Stone = grey, Dark = grey, Bronze = grey, Patina = grey, Iron = grey },
		}, -2.3)
	end
	put("EstandarteSino", -15, -26, 170)
	put("EstandarteSino", 15, -26, 190)
	put("PlacaEstrada", 9, 24, 200)
	-- on the board
	obstacle("CarrocaQuebrada", { { 4, 3 }, { 5, 3 } })
	obstacle("PilarQuebrado", { { 1, 2 } }, 20)
	obstacle("PilarQuebrado", { { 7, 1 } }, 250)
	obstacle("PlacaEstrada", { { 2, 4 } }, 165)
	obstacle("SinoQuebrado", { { 6, 4 } }, 200, { scale = 0.8 })
	SceneKit.drift(model, origin * CFrame.new(0, 1.5, -8), Vector3.new(100, 1, 80), "mist")
	SceneKit.drift(model, origin * CFrame.new(0, 34, 0), Vector3.new(90, 1, 80), "ash")
end

-- ------------------------------------------------------------------ the foot of the tower
function BUILD.torre(model, origin, obstacle)
	local put = putter(model, origin)
	local rng = Random.new(29)
	SceneKit.box(model, Vector3.new(700, 2, 700), origin * CFrame.new(0, -1, 0), rgb(116, 113, 109), M.Sand, "Ground")
	SceneKit.box(model, Vector3.new(58, 0.1, 54), origin * CFrame.new(0, 0, -2), rgb(104, 101, 98), M.Pavement, "Court")
	put("Torre", 0, -50, 180)
	put("Sino", 0, -50, 180, { scale = 2.4 }, 77)
	put("SinoJugo", 0, -50, 180, { scale = 2.4 }, 77 + 3.8 * 2.4)
	-- the court of the Order: hooded statues, their banners, braziers someone keeps lit
	for _, side in { -1, 1 } do
		for k, z in { -25, -6, 13 } do
			put("EstatuaCapuz", side * 30, z, side * 90, { scale = if k == 1 then 1.35 else 1.15 })
		end
		put("Braseiro", side * 13, -28, 180, { scale = 1.2 })
		put("Braseiro", side * 29, 24, 180)
		put("EstandarteSino", side * 20, -29, 180, { scale = 1.25 })
		SceneKit.box(model, Vector3.new(26, 5, 2.4), origin * CFrame.new(side * 34, 2.5, -34), STONE, M.Slate, "Wall")
		SceneKit.box(model, Vector3.new(26.6, 0.6, 3), origin * CFrame.new(side * 34, 5.2, -34), DARK, M.Slate, "Wall")
		-- the bells that failed, thrown out and half buried
		put("SinoQuebrado", side * 38, 2, side * 60, { scale = 1.8 })
		put("SinoQuebrado", side * 44, -20, side * 150, { scale = 2.4 })
		put("SinoQuebrado", side * 25.5, 27, side * 20, { scale = 1.1 })
	end
	scatter(put, rng, { "ArvoreElfica1", "ArvoreElfica2" }, 30, 56, 105, 0.6, 1.0, south, BARE)
	scatter(put, rng, { "Duna" }, 26, 34, 80, 1.0, 2.6, south)
	scatter(put, rng, { "PicoNeve" }, 7, 180, 230, 0.9, 1.4, function(_, z)
		return z > -40
	end, { tint = { Snow = rgb(150, 148, 146), Rock = rgb(96, 93, 91) } })
	-- on the board
	obstacle("SinoQuebrado", { { 4, 3 } }, 170, { scale = 0.95 })
	obstacle("PilarQuebrado", { { 1, 2 } }, 90)
	obstacle("PilarQuebrado", { { 7, 2 } }, 200)
	obstacle("PilarQuebrado", { { 2, 4 } }, 310)
	obstacle("PilarQuebrado", { { 6, 4 } }, 10)
	SceneKit.drift(model, origin * CFrame.new(0, 1.5, -10), Vector3.new(90, 1, 80), "mist")
	SceneKit.drift(model, origin * CFrame.new(0, 34, 0), Vector3.new(90, 1, 80), "ash")
end

ArenaScenes.BUILD = BUILD
ArenaScenes.BARE = BARE
return ArenaScenes
