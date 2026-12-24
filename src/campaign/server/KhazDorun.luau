--!strict
-- Khaz-Dorun, the dwarves' hold (Chapter 2, docs/HISTORIA.md), built from the scene props
-- (server/SceneKit, art/scenes/anoes.py). Scene space: +Z south (the trail in), the mountain to
-- the north.
--
--   outside   a snowy trail between cliffs up to the mountain's face, and the great stone gate
--             (two leaves, "GateL"/"GateR") between two dwarf kings; two guards before it
--   the city  behind the gate, a whole town inside the rock: an avenue between great columns,
--             streets of houses in two tiers down both sides, arched bridges across, lamps on
--             long chains, forges at every corner, all cold; the council's table on the avenue
--             and, at the end, the Old Forge: the furnace with a dwarf king's face (clue
--             "fornalha"), the bell's mould (clue "molde"), the ledger on its lectern
--             ("registro"). When Hilda lights the furnace again the group "Fogo" is shown and
--             every forge in the city glows.
-- NPCs live in the model's NPCs folder; clues are models with a ClickDetector and "Clue".

local TweenService = game:GetService("TweenService")

local SceneKit = require(script.Parent.SceneKit)

local KhazDorun = {}

KhazDorun.AT = CFrame.new(-700, 40, 0)
KhazDorun.SPAWN_OUT = { Vector3.new(-4, 0, 62), Vector3.new(0, 0, 64), Vector3.new(4, 0, 62), Vector3.new(0, 0, 60) }
KhazDorun.SPAWN_IN = { Vector3.new(-4, 0, -58), Vector3.new(0, 0, -56), Vector3.new(4, 0, -58), Vector3.new(0, 0, -60) }

local M = Enum.Material
local rgb = Color3.fromRGB
local ROCK = rgb(104, 100, 96)
local DARK_ROCK = rgb(84, 78, 74)
local CAVE = rgb(74, 67, 62)
local PAVE, AVENUE = rgb(104, 96, 90), rgb(138, 126, 114)

-- the city's measures: the cavern's half width, its north end, the vault, the upper street's floor
local HALF, NORTH, VAULT, TIER = 74, -168, 47, 17.5

export type Scene = { model: Model, npcs: Folder, clues: { [string]: Model } }

local gates: { BasePart } = {}

function KhazDorun.Build(): Scene
	local origin = KhazDorun.AT
	local model = Instance.new("Model")
	model.Name = "KhazDorun"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local rng = Random.new(8)

	local function box(parent: Instance, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, name: string?): Part
		return SceneKit.box(parent, size, origin * at, color, material, name)
	end
	-- a prop at x, z turned `yaw` degrees (180 faces south)
	local function put(parent: Instance, name: string, x: number, z: number, yaw: number?, options: SceneKit.Options?, y: number?): Model?
		return SceneKit.place(parent, name, origin * CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 180), 0), options)
	end

	-- ---------------------------------------------------------------- outside
	local outside = Instance.new("Model")
	outside.Name = "Outside"
	box(outside, Vector3.new(420, 2, 260), CFrame.new(0, -1, 90), rgb(232, 237, 244), M.Snow, "Ground")
	for k = 0, 11 do -- the trail, swept to the gate
		box(outside, Vector3.new(rng:NextNumber(10, 12), 0.1, 11), CFrame.new(math.sin(k * 0.9) * (k * 0.25), 0.02, -36 + k * 10), rgb(168, 164, 160), M.Pavement, "Trail")
	end
	for _, side in { -1, 1 } do
		for k = 0, 5 do -- the cliffs that close the way
			put(outside, if k % 2 == 0 then "PenhascoNeve2" else "PenhascoNeve", side * rng:NextNumber(32, 38), -26 + k * 21, side * 90 + rng:NextNumber(-15, 15),
				{ scale = rng:NextNumber(1.1, 1.5), solid = true })
			put(outside, "PenhascoNeve2", side * rng:NextNumber(54, 64), -20 + k * 24, rng:NextNumber(0, 360), { scale = rng:NextNumber(1.7, 2.3) })
		end
		for _, p in { { 19, -14 }, { 22, 8 }, { 17, 24 }, { 23, 40 }, { 18, 57 }, { 24, 76 } } do
			put(outside, "PinheiroNeve" .. rng:NextInteger(1, 3), side * p[1], p[2] + side * 4, rng:NextNumber(0, 360),
				{ scale = rng:NextNumber(0.8, 1.15), block = Vector3.new(2, 10, 2) })
		end
		put(outside, "RochaNeve", side * 12, 34 + side * 7, 40, { scale = 1.2, solid = true })
		put(outside, "MonteNeve", side * 13, 14, 80, { scale = 1.3 })
		put(outside, "MonteNeve", side * 12, 50 - side * 6, 10, { scale = 1.6 })
		-- the two kings, and the fires at the gate
		put(outside, "EstatuaAna", side * 15.5, -33, 180, { scale = 1.45, block = Vector3.new(12, 20, 9) })
		put(outside, "Braseiro", side * 9, -31, 180, { solid = true, glow = 0.55 })
	end
	put(outside, "Marco", -9.5, 46, 160, { solid = true })
	-- the mountain's face: two masses either side of the gate and one above it, 10 thick
	box(outside, Vector3.new(120, 110, 10), CFrame.new(-67, 53, -45), ROCK, M.Slate, "Face")
	box(outside, Vector3.new(120, 110, 10), CFrame.new(67, 53, -45), ROCK, M.Slate, "Face")
	box(outside, Vector3.new(14, 88, 10), CFrame.new(0, 64, -45), ROCK, M.Slate, "Face")
	-- the gate's frame: stepped jambs, a lintel with the hold's crown of stone
	for _, side in { -1, 1 } do
		box(outside, Vector3.new(3, 23, 3), CFrame.new(side * 8.5, 11.5, -39), rgb(150, 144, 136), M.Slate, "Jamb")
		box(outside, Vector3.new(2.4, 26, 2), CFrame.new(side * 11.2, 13, -39.4), DARK_ROCK, M.Slate, "Jamb")
	end
	box(outside, Vector3.new(21, 3.4, 3.4), CFrame.new(0, 21.7, -38.8), rgb(150, 144, 136), M.Slate, "Lintel")
	box(outside, Vector3.new(26, 2.4, 2.6), CFrame.new(0, 25, -39), DARK_ROCK, M.Slate, "Lintel")
	for k = -2, 2 do
		box(outside, Vector3.new(2, 5 - math.abs(k), 2), CFrame.new(k * 4.4, 28 - math.abs(k) * 0.5, -39), rgb(150, 144, 136), M.Slate, "Crown")
	end
	-- the mountain's ledges, snow on them: clear of the kings and the crown
	for _, l in { { -80, 6 }, { -56, 20 }, { -36, 34 }, { -14, 42 }, { 12, 44 }, { 35, 33 }, { 57, 18 }, { 80, 8 } } do
		put(outside, "PenhascoNeve", l[1], -39, 180, { scale = rng:NextNumber(1.2, 1.6) }, l[2])
	end
	-- the gate: two leaves of stone banded with iron
	table.clear(gates)
	for _, side in { -1, 1 } do
		local leaf = box(outside, Vector3.new(7, 20, 1.2), CFrame.new(side * 3.5, 10, -40.4), DARK_ROCK, M.Slate, if side < 0 then "GateL" else "GateR")
		leaf:SetAttribute("Closed", leaf.CFrame)
		table.insert(gates, leaf)
		for _, y in { 3, 10, 17 } do
			local band = box(leaf, Vector3.new(6.8, 0.9, 0.25), CFrame.new(side * 3.5, y, -39.7), rgb(66, 66, 72), M.Metal, "Band")
			band.CanCollide = false
			leaf:SetAttribute("Bands", true)
		end
		local ring = box(leaf, Vector3.new(0.5, 2.4, 0.5), CFrame.new(side * 1.2, 7, -39.5), rgb(176, 128, 66), M.Metal, "Ring")
		ring.CanCollide = false
	end
	outside.Parent = model

	-- ---------------------------------------------------------------- the city
	local city = Instance.new("Model")
	city.Name = "City"
	local depth = -50 - NORTH
	local mid = (NORTH - 50) / 2
	box(city, Vector3.new(HALF * 2, 1, depth), CFrame.new(0, -0.5, mid), PAVE, M.Pavement, "Floor")
	box(city, Vector3.new(14, 1, 12), CFrame.new(0, -0.51, -45), PAVE, M.Pavement, "Floor")
	box(city, Vector3.new(20, 0.08, depth - 24), CFrame.new(0, 0.01, mid + 12), AVENUE, M.Pavement, "Avenue")
	box(city, Vector3.new(HALF * 2, 3, depth), CFrame.new(0, VAULT + 1.5, mid), CAVE, M.Slate, "Vault")
	for _, side in { -1, 1 } do
		box(city, Vector3.new(3, VAULT, depth), CFrame.new(side * HALF, VAULT / 2, mid), CAVE, M.Slate, "Wall")
		-- the upper street's terrace: its wall, its floor, its parapet
		box(city, Vector3.new(HALF - 50, TIER, depth), CFrame.new(side * (HALF + 50) / 2, TIER / 2, mid), rgb(92, 85, 79), M.Slate, "Terrace")
		box(city, Vector3.new(1, 1.6, depth), CFrame.new(side * 50.4, TIER + 0.8, mid), rgb(150, 142, 132), M.Slate, "Parapet")
		box(city, Vector3.new(1.6, 1, depth), CFrame.new(side * 49.9, TIER - 0.4, mid), rgb(150, 142, 132), M.Slate, "Cornice")
	end
	box(city, Vector3.new(HALF * 2, VAULT, 3), CFrame.new(0, VAULT / 2, NORTH), CAVE, M.Slate, "Wall")
	-- the great columns, and the arched bridges between the two sides of the upper street
	local COLUMNS = { -66, -96, -126 }
	for _, z in COLUMNS do
		for _, side in { -1, 1 } do
			put(city, "ColunaAna", side * 21, z, 0, { block = Vector3.new(10, 46, 10) })
			put(city, "Braseiro", side * 12.5, z + 6, 180, { solid = true, glow = 0.3 })
		end
	end
	for _, z in { -96, -126 } do
		put(city, "PonteAna", 0, z, 90, { scale = 1 }, TIER)
		for _, side in { -1, 1 } do
			put(city, "PonteAna", side * 35, z, 90, { scale = 0.92 }, TIER)
			for _, x in { 19.5, 50 } do -- the feet of the arches
				local b = box(city, Vector3.new(3, 16, 8), CFrame.new(side * x, 8, z), CAVE, M.Slate, "Block")
				b.Transparency = 1
				b.CanQuery = false
			end
		end
	end
	-- the houses: the lower street against the terrace, the upper one on it
	for _, side in { -1, 1 } do
		local z, k = -60, 0
		while z > -140 do
			local kind = "CasaAna" .. (k + (if side < 0 then 0 else 1)) % 3 + 1
			if not (z < -90 and z > -102) and not (z < -120 and z > -132) then
				put(city, kind, side * 46.5, z, side * 90, { solid = true, glow = 0.55, dark = k % 2 == 1 })
			end
			put(city, "CasaAna" .. (k + (if side < 0 then 1 else 2)) % 3 + 1, side * 62, z - 3, side * 90, { dark = k % 2 == 0, scale = 1.05, glow = 0.7 }, TIER)
			k += 1
			z -= 15
		end
		for _, l in { -74, -104, -134 } do -- the lamps, on rods from the vault
			put(city, "LampadaAna", side * 34, l, 180, { scale = 1.3, glow = 0.42 }, 27)
			box(city, Vector3.new(0.3, VAULT - 27, 0.3), CFrame.new(side * 34, (VAULT + 27) / 2, l), rgb(66, 66, 72), M.Metal, "Rod").CanCollide = false
		end
		-- the kings watching the way in
		put(city, "EstatuaAna", side * 13, -54.5, side * 90, { scale = 1.1, block = Vector3.new(9, 18, 10) })
	end
	for _, l in { -80, -112 } do
		put(city, "LampadaAna", 0, l, 180, { scale = 1.5, glow = 0.35 }, 32)
		box(city, Vector3.new(0.35, VAULT - 32, 0.35), CFrame.new(0, (VAULT + 32) / 2, l), rgb(66, 66, 72), M.Metal, "Rod").CanCollide = false
	end
	-- the smiths' corners: cold forges, their tools where they were left. Their embers come back
	-- with the furnace (group "Fogo")
	for i, f in { { -31, -80, -90 }, { 31, -82, 90 }, { -31, -111, -90 }, { 31, -111, 90 }, { 32, -140, 90 } } do
		local yaw = f[3]
		put(city, "ForjaAna", f[1], f[2], yaw, { hide = { "Ember" }, dark = true, solid = true })
		put(city, "ForjaAna", f[1], f[2], yaw, { hide = { "Plank", "Stone", "Iron", "Coal", "Dark", "Hole", "Leather", "Timber" }, group = "Fogo", name = "Brasas", glow = 0.6 })
		local inward = -math.sign(f[1])
		put(city, "Bigorna", f[1] + inward * 5.5, f[2] - 1, yaw + 20, { solid = true })
		put(city, if i % 2 == 0 then "Tina" else "Carvao", f[1] + inward * 1, f[2] + 6, yaw + 10, { solid = true })
		put(city, if i % 2 == 0 then "SuporteArmas" else "LingotesPilha", f[1] - inward * 1, f[2] - 6.5, yaw, { solid = true })
	end
	put(city, "Martinete", 36, -148, 60, { solid = true })
	put(city, "Cadinho", -34, -146, -60, { solid = true })
	put(city, "Vagonete", -27, -138, 30, { solid = true })
	put(city, "Minerio", -23.5, -134, 100)
	-- the council's table, in the middle of the avenue: who sits there decides for everyone
	put(city, "MesaConselho", 0, -88, 180, { solid = true, glow = 0.35 })
	for k = -1, 1 do
		put(city, "CadeiraAna", k * 5.4, -92.4, 180, { solid = true, scale = if k == 0 then 1.25 else 1 })
	end
	put(city, "CadeiraAna", -12, -88, -90, { solid = true })
	put(city, "CadeiraAna", 12, -88, 90, { solid = true })
	-- the Old Forge's furnace fire: out until Hilda brings her ember
	put(city, "FogoFornalha", 0, -156, 180, { group = "Fogo", glow = 0.36 })
	for _, x in { -21, 21 } do
		put(city, "Braseiro", x, -150, 180, { scale = 1.3, solid = true, glow = 0.55 })
	end
	SceneKit.show(city, "Fogo", false)
	SceneKit.fill(city, origin * CFrame.new(0, 16, -62), rgb(255, 214, 178), 46, 0.25)
	SceneKit.fill(city, origin * CFrame.new(0, 15, -136), rgb(255, 214, 178), 46, 0.25)
	city.Parent = model

	local clues: { [string]: Model } = {}
	local function clue(id: string, m: Model?)
		if not m then
			return
		end
		m.Name = "Clue_" .. id
		m:SetAttribute("Clue", id)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 22
		click.Parent = m
		m.Parent = model
		clues[id] = m
	end
	-- the bell's mould, cracked, bronze stuck inside; the ledger; the furnace, cold
	clue("molde", put(model, "MoldeSino", -20, -134, 140, { solid = true }))
	clue("registro", put(model, "Atril", 19, -134, 200, { solid = true, glow = 0.4 }))
	clue("fornalha", put(model, "Fornalha", 0, -156, 180, { solid = true }))

	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	model.Parent = workspace
	return { model = model, npcs = npcs, clues = clues }
end

-- swings the gate's leaves open (or shut); their iron goes with them
function KhazDorun.OpenGate(open: boolean)
	for _, leaf in gates do
		local closed = leaf:GetAttribute("Closed") :: CFrame
		local side = if leaf.Name == "GateL" then -1 else 1
		local hinge = closed * CFrame.new(side * 3.5, 0, 0)
		local goal = if open then hinge * CFrame.Angles(0, math.rad(side * -100), 0) * hinge:ToObjectSpace(closed) else closed
		local info = TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		for _, piece in leaf:GetChildren() do
			if piece:IsA("BasePart") then
				TweenService:Create(piece, info, { CFrame = goal * leaf.CFrame:ToObjectSpace(piece.CFrame) }):Play()
			end
		end
		TweenService:Create(leaf, info, { CFrame = goal }):Play()
	end
end

return KhazDorun
