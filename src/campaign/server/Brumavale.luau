--!strict
-- Brumavale, the ghost village of Chapter 1 (docs/HISTORIA.md). The pieces are modelled in Blender
-- (art/brumavale/village.py, imported into ServerStorage/VillageProps by
-- art/brumavale/import_village.luau); here they are placed. Scene space: +Z south (the road in),
-- the church to the north.
--
--   the square      cobbles, the well in the middle, the feast table left mid-meal (clue "mesa"),
--                   two market stalls, lamp posts, barrels and crates
--   the houses      five round the square, more beyond in the fog; the forge to the north-west,
--                   the barn to the south-east; the diary on the porch bench of a west house
--                   (clue "diario"); Lia's cellar hatch against the south wall of an east house
--                   (clue "porao", found last)
--   the church      north, its tower and open belfry with the bell; the footprints run from the
--                   square to its door (clue "pegadas")
--   the cemetery    east of the church, walled: headstones, open graves, the iron trapdoor
--   the road        south, between fences, past a cart and the sign, out into the fog
-- Ash lies over everything. Clues are models with a ClickDetector and the attribute "Clue".
-- NPCs (Lia, Father Anselmo, the Guide) live in the model's NPCs folder, for the cutscenes.

local ServerStorage = game:GetService("ServerStorage")

local SceneKit = require(script.Parent.SceneKit)

local Brumavale = {}

Brumavale.AT = CFrame.new(700, 40, 0)
Brumavale.SPAWN = { Vector3.new(-4, 0, 62), Vector3.new(0, 0, 64), Vector3.new(4, 0, 62), Vector3.new(0, 0, 60) }

local ASH = Color3.fromRGB(150, 148, 144)
local STONE = Color3.fromRGB(132, 128, 120)

export type Scene = { model: Model, npcs: Folder, clues: { [string]: Model } }

-- directions a piece can face (its front, the door side)
local N, S, E, W = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0)

function Brumavale.Build(): Scene
	local origin = Brumavale.AT
	local model = Instance.new("Model")
	model.Name = "Brumavale"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local props = ServerStorage:FindFirstChild("VillageProps")
	if not props then
		warn("[Brumavale] ServerStorage/VillageProps missing (art/brumavale/import_village.luau)")
	end

	local function box(parent: Instance, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, name: string?): Part
		local p = Instance.new("Part")
		p.Name = name or "Part"
		p.Anchored = true
		p.CanTouch = false
		p.Size = size
		p.CFrame = origin * at
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	-- a piece from VillageProps, its foot at `at` (scene space), its front toward `face`;
	-- `turn` turns it a little more (radians), `scale` grows it
	local function place(name: string, parent: Instance, at: Vector3, face: Vector3, turn: number?, scale: number?): Model?
		local template = props and props:FindFirstChild(name)
		if not template then
			return nil
		end
		local m = (template :: Model):Clone()
		if scale then
			m:ScaleTo(scale)
		end
		m:PivotTo(origin * CFrame.lookAt(at, at + face) * CFrame.Angles(0, turn or 0, 0))
		m.Parent = parent
		return m
	end

	-- the ground, the road, the square
	box(model, Vector3.new(420, 2, 420), CFrame.new(0, -1, 0), Color3.fromRGB(104, 106, 90), Enum.Material.Grass, "Ground")
	box(model, Vector3.new(8, 0.2, 150), CFrame.new(0, 0, 95), Color3.fromRGB(116, 104, 88), Enum.Material.Ground, "Road")
	box(model, Vector3.new(6, 0.2, 18), CFrame.new(0, 0, -27), Color3.fromRGB(116, 104, 88), Enum.Material.Ground, "ChurchPath")
	box(model, Vector3.new(44, 0.2, 44), CFrame.new(0, 0.1, 0), STONE, Enum.Material.Cobblestone, "Square")
	-- ash drifts. The ground's layers keep clear heights (road and paths top at 0.1, the square at
	-- 0.2, each drift its own step between 0.3 and 0.5): flat pieces a hair apart, with their
	-- textures turned, flicker
	local rng = Random.new(5)
	for i = 1, 60 do
		local x, z = rng:NextNumber(-90, 90), rng:NextNumber(-90, 110)
		local top = 0.3 + (i % 13) * 0.016
		box(model, Vector3.new(rng:NextNumber(4, 12), 0.12, rng:NextNumber(4, 12)), CFrame.new(x, top - 0.06, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			ASH, Enum.Material.Sand, "Ash")
	end

	-- the buildings (their doors toward the square or the road)
	local town = Instance.new("Folder")
	town.Name = "Town"
	town.Parent = model
	for _, b in {
		-- round the square
		{ "CasaA", Vector3.new(-30, 0, -8), E },
		{ "CasaB", Vector3.new(-29, 0, 14), E }, -- the diary on its porch
		{ "CasaC", Vector3.new(30, 0, -8), W },
		{ "CasaA", Vector3.new(30, 0, 14), W }, -- Lia's house: the cellar on its south side
		{ "CasaB", Vector3.new(-16, 0, 34), N },
		{ "CasaC", Vector3.new(16, 0, 32), N },
		{ "Ferraria", Vector3.new(-31, 0, -30), E },
		{ "Celeiro", Vector3.new(36, 0, 40), N },
		-- beyond, fading into the fog
		{ "CasaC", Vector3.new(-48, 0, 6), E },
		{ "CasaA", Vector3.new(-50, 0, 30), E },
		{ "CasaB", Vector3.new(50, 0, -12), W },
		{ "CasaB", Vector3.new(-44, 0, -52), S },
		{ "CasaA", Vector3.new(-14, 0, 62), E },
		{ "CasaC", Vector3.new(14, 0, 74), W },
		{ "CasaB", Vector3.new(-15, 0, 88), E },
		{ "CasaA", Vector3.new(58, 0, 18), W },
	} do
		place(b[1], town, b[2], b[3])
	end
	local church = place("Igreja", town, Vector3.new(0, 0, -50), S)
	if church then
		church.Name = "Church"
		for _, p in church:GetChildren() do
			if p:IsA("BasePart") and p.Name == "Hole" then
				p.CanCollide = false -- the doorway (the priest comes out of it)
			end
		end
		-- the Order's bell, hung in the belfry (its crown at 37.6)
		local belfry = church:GetPivot() * CFrame.new(0, 37.6, -12)
		SceneKit.place(church, "SinoJugo", belfry * CFrame.new(0, -0.1, 0), { scale = 1.05 })
		SceneKit.place(church, "Sino", belfry * CFrame.new(0, -3.8 * 1.05, 0), { scale = 1.05 })
		-- the candlelit nave seen through the open door: a plane of light over the doorway's dark face
		local glow = Instance.new("Part")
		glow.Name = "DoorLight"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.CanTouch = false
		glow.CastShadow = false
		glow.Material = Enum.Material.Neon
		glow.Color = Color3.fromRGB(255, 208, 140)
		glow.Transparency = 1 -- lit by the cutscene "door" step while the door is open
		glow.Size = Vector3.new(4, 5.9, 0.05)
		glow.CFrame = church:GetPivot() * CFrame.new(0, 3.75, -16.16) -- on the doorway's dark face
		glow.Parent = church
		-- the two leaves of the door, hinged at the sides of the arch; the "door" cutscene step
		-- swings them by their "Swing" angle (inward)
		local leaves = Instance.new("Folder")
		leaves.Name = "ChurchDoor"
		leaves.Parent = model
		for _, side in { 1, -1 } do
			local leaf = place("PortaIgreja", leaves, Vector3.zero, S)
			if leaf then
				leaf.Name = if side == 1 then "DoorRight" else "DoorLeft"
				local turn = if side == 1 then CFrame.identity else CFrame.Angles(0, math.pi, 0)
				leaf:PivotTo(church:GetPivot() * CFrame.new(side * 2, 0, -16.12) * turn)
				leaf:SetAttribute("Swing", 95 * side)
				for _, p in leaf:GetChildren() do
					if p:IsA("BasePart") then
						p.CanCollide = false
					end
				end
			end
		end
	end

	-- the square: the well, the stalls, the lamps, what was left standing about
	local square = Instance.new("Folder")
	square.Name = "SquareProps"
	square.Parent = model
	place("Poco", square, Vector3.new(0, 0, 0), S, 0.3)
	place("Barraca", square, Vector3.new(14, 0, -6), W)
	place("Barraca", square, Vector3.new(14, 0, 4), W, 0.1)
	for _, p in { Vector3.new(-19, 0, -19), Vector3.new(19, 0, -19), Vector3.new(-19, 0, 19), Vector3.new(19, 0, 19), Vector3.new(4, 0, 46), Vector3.new(-4, 0, 80) } do
		place("Poste", square, p, if p.X < 0 then E else W)
	end
	for _, b in {
		{ "Barril", Vector3.new(17.5, 0, -11), S }, { "Barril", Vector3.new(18.6, 0, -9.2), S }, { "Caixote", Vector3.new(17.6, 0, 9), S, 0.4 },
		{ "Caixote", Vector3.new(18.4, 0, 10.8), S, 0.1 }, { "Barril", Vector3.new(-24, 0, -14), S }, { "Caixote", Vector3.new(-23.4, 0, -2.6), S, 0.6 },
		{ "Lenha", Vector3.new(-36, 0, -24), N }, { "Barril", Vector3.new(-26.5, 0, -27), S }, { "Lenha", Vector3.new(-34.5, 0, 9), E },
		{ "Feno", Vector3.new(28, 0, 33), S, 0.3 }, { "Feno", Vector3.new(27, 0, 35.6), S, -0.2 }, { "Carroca", Vector3.new(-6, 0, 24), S, 0.5 },
		{ "Varal", Vector3.new(-38, 0, 24), E }, { "Barril", Vector3.new(24.5, 0, -3.5), S }, { "Caixote", Vector3.new(10, 0, 26), S, 0.2 },
	} do
		place(b[1], square, b[2], b[3], b[4])
	end

	-- the road in: fences on both sides (with gaps), the sign, dead trees
	local road = Instance.new("Folder")
	road.Name = "RoadProps"
	road.Parent = model
	for i = 0, 17 do
		if i % 6 ~= 3 then -- a gap now and then (a gate, a path)
			local z = 60 + i * 4.1
			place("Cerca", road, Vector3.new(-6.5, 0, z), E, rng:NextNumber(-0.03, 0.03))
			place("Cerca", road, Vector3.new(6.5, 0, z + 1.3), W, rng:NextNumber(-0.03, 0.03))
		end
	end
	place("Placa", road, Vector3.new(10, 0, 95), S, 0.4)
	for _, t in {
		Vector3.new(-12, 0, 104), Vector3.new(14, 0, 112), Vector3.new(-24, 0, 70), Vector3.new(26, 0, 60), Vector3.new(-60, 0, -20),
		Vector3.new(64, 0, -34), Vector3.new(-30, 0, -70), Vector3.new(46, 0, 70), Vector3.new(-66, 0, 52), Vector3.new(18, 0, -74),
	} do
		place("ArvoreSeca", road, t, S, rng:NextNumber(0, 6.28), rng:NextNumber(1.1, 1.6))
	end

	local clues: { [string]: Model } = {}
	local function clue(id: string, build: (Model) -> ())
		local m = Instance.new("Model")
		m.Name = "Clue_" .. id
		m:SetAttribute("Clue", id)
		build(m)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 16
		click.Parent = m
		m.Parent = model
		clues[id] = m
	end
	local function piece(m: Model, name: string, at: Vector3, face: Vector3, turn: number?)
		local p = place(name, m, at, face, turn)
		if p then
			for _, d in p:GetChildren() do
				d.Parent = m
			end
			p:Destroy()
		end
	end

	-- the feast table on the square, left mid-meal (clue "mesa")
	clue("mesa", function(m)
		piece(m, "Banquete", Vector3.new(-11, 0, 8), S)
	end)

	-- the diary on the porch bench, by the west house's door (clue "diario")
	clue("diario", function(m)
		piece(m, "Diario", Vector3.new(-22.8, 0, 17.6), E)
	end)

	-- Lia's cellar hatch, against the south wall of the east house (clue "porao")
	clue("porao", function(m)
		piece(m, "Alcapao", Vector3.new(27, 0, 22.2), S)
	end)

	-- the footprints: many feet, all from the square toward the church door (clue "pegadas")
	clue("pegadas", function(m)
		local from, to = Vector3.new(-5, 0, -5), Vector3.new(0, 0, -34)
		for k = 0, 24 do
			local t = k / 24
			local p = from:Lerp(to, t)
			for lane = -2, 2 do
				local side = if k % 2 == 0 then 0.3 else -0.3
				box(m, Vector3.new(0.45, 0.06, 0.9), CFrame.new(p.X + lane * 1.1 + side + rng:NextNumber(-0.2, 0.2), 0.52, p.Z + rng:NextNumber(-0.3, 0.3))
					* CFrame.Angles(0, math.atan2(to.X - from.X, to.Z - from.Z), 0), Color3.fromRGB(70, 66, 62), Enum.Material.Sand) -- above the ash (top 0.55)
			end
		end
	end)

	-- the cemetery, east of the church, inside a low stone wall
	local yard = Instance.new("Folder")
	yard.Name = "Cemetery"
	yard.Parent = model
	local yAt = Vector3.new(30, 0, -52)
	local STONES = { "Lapide1", "Lapide2", "Lapide3" }
	for k = 0, 11 do
		local x = (k % 4) * 4.5 - 6.75
		local z = math.floor(k / 4) * 6 - 6
		local at = yAt + Vector3.new(x + rng:NextNumber(-0.4, 0.4), 0, z)
		place(STONES[k % 3 + 1], yard, at + Vector3.new(0, 0, -2.2), S, rng:NextNumber(-0.15, 0.15))
		place(if k % 3 == 1 then "Cova" else "Tumulo", yard, at, S, if k % 3 == 1 then 0 else rng:NextNumber(-0.05, 0.05))
	end
	place("Trapdoor", yard, yAt + Vector3.new(0, 0, 9), S)
	for i = -3, 3 do
		place("MuroPedra", yard, yAt + Vector3.new(i * 4, 0, -12), S)
		if i ~= 0 then -- the gate gap, toward the church
			place("MuroPedra", yard, yAt + Vector3.new(i * 4, 0, 14), S)
		end
	end
	for j = 0, 6 do
		place("MuroPedra", yard, yAt + Vector3.new(-14, 0, j * 4 - 10), E)
		place("MuroPedra", yard, yAt + Vector3.new(14, 0, j * 4 - 10), E)
	end
	place("ArvoreSeca", yard, yAt + Vector3.new(11, 0, 11), S, 2.1, 1.4)

	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	model.Parent = workspace
	return { model = model, npcs = npcs, clues = clues }
end

return Brumavale
