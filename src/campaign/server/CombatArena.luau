--!strict
-- The fights' arenas. The road's fights happen on the combat field below; each of the story's has
-- a place of its own, built by ArenaScenes (the crypt, the mine, the Old Forge, the snowy pass...).
--
-- The combat field: an open meadow ringed by autumn trees, a dirt road across it and the fallen
-- log on the road (the ambush). Pieces from ServerStorage/CombatProps (art/combat/field.py,
-- imported by art/combat/import_field.luau). The board's hexes are not parts here: each client
-- draws them (client/CombatView) from CombatRules' layout; the server only knows which hexes
-- the rocks, bushes and the log block.
--
-- The field is built once, far from the tavern and the travel board, and kept loaded for every
-- client (Persistent): the camera goes there while the players' characters stay in the tavern.

local ServerStorage = game:GetService("ServerStorage")

local HexGrid = require(game:GetService("ReplicatedStorage").Shared.HexGrid)
local CombatRules = require(game:GetService("ReplicatedStorage").Shared.CombatRules)
local ArenaScenes = require(script.Parent.ArenaScenes)
local SceneKit = require(script.Parent.SceneKit)

local CombatArena = {}

CombatArena.AT = CFrame.new(0, 40, -700)

-- obstacles, by offset (column, row); the log lies across two hexes of the road
local OBSTACLES = {
	{ prop = "Log", cells = { { 4, 3 }, { 5, 3 } } },
	{ prop = "Rock", cells = { { 1, 2 } } },
	{ prop = "RockSmall", cells = { { 7, 4 } } },
	{ prop = "Bush", cells = { { 7, 1 } } },
	{ prop = "Stump", cells = { { 2, 1 } } },
}
-- where each side starts (offset); the party on the south side, the hoods by the north trees
CombatArena.PARTY_START = { { 4, 6 }, { 2, 6 }, { 6, 6 }, { 3, 5 }, { 5, 5 } }
CombatArena.ENEMY_START = { { 4, 0 }, { 6, 0 }, { 2, 0 }, { 5, 1 }, { 3, 1 } }

export type Arena = {
	model: Model,
	fighters: Folder,
	blocked: { [string]: boolean },
	world: (q: number, r: number) -> Vector3, -- a hex's centre on the ground
	origin: CFrame,
	kind: string, -- "campo" (the meadow) or one of ArenaScenes.PLACES
}

local arenas: { [string]: Arena } = {}

-- where the crypt's scenes play (BrumavaleService); the other arenas' places are in ArenaScenes
CombatArena.CRYPT_AT = ArenaScenes.PLACES.cripta

local function place(name: string, cf: CFrame, scale: number?, parent: Instance): Model?
	local folder = ServerStorage:FindFirstChild("CombatProps")
	local template = folder and folder:FindFirstChild(name)
	if not (template and template:IsA("Model")) then
		warn(`[CombatArena] ServerStorage/CombatProps/{name} is missing (art/combat/import_field.luau)`)
		return nil
	end
	local m = template:Clone()
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

local function buildField(): Arena
	local origin = CombatArena.AT
	local model = Instance.new("Model")
	model.Name = "CombatField"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = model
	local ground = place("Ground", origin, 1, model)

	local function world(q: number, r: number): Vector3
		return origin:PointToWorldSpace(CombatRules.Local(q, r))
	end
	local blocked: { [string]: boolean } = {}
	local rng = Random.new(11)
	for _, o in OBSTACLES do
		local sum = Vector3.zero
		for _, c in o.cells do
			local q, r = HexGrid.fromOffset(c[1], c[2])
			blocked[HexGrid.key(q, r)] = true
			sum += world(q, r)
		end
		local at = sum / #o.cells
		local yaw = rng:NextNumber(0, math.pi * 2)
		if #o.cells == 2 then -- along the two hexes
			local q1, r1 = HexGrid.fromOffset(o.cells[1][1], o.cells[1][2])
			local q2, r2 = HexGrid.fromOffset(o.cells[2][1], o.cells[2][2])
			local d = world(q2, r2) - world(q1, r1)
			yaw = math.atan2(-d.Z, d.X)
		end
		place(o.prop, CFrame.new(at) * CFrame.Angles(0, yaw, 0), 1, props)
	end

	-- the trees: a ring round the board (leaving the road's two ends open), and more of them
	-- further out on the hills, fading in the fog
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground :: any }
	local function groundAt(x: number, z: number): Vector3
		local top = origin:PointToWorldSpace(Vector3.new(x, 60, z))
		local hit = workspace:Raycast(top, Vector3.new(0, -120, 0), params)
		return if hit then hit.Position else origin:PointToWorldSpace(Vector3.new(x, 0, z))
	end
	model.Parent = workspace -- the ground must be in the world for the rays
	local kinds = { "TreeA", "TreeA", "TreeB", "TreeC", "TreeA", "TreeC" }
	for ringIndex, spec in { { n = 44, near = 32, far = 39 }, { n = 54, near = 43, far = 60 }, { n = 60, near = 62, far = 95 } } do
		for k = 1, spec.n do
			local a = (k + rng:NextNumber(-0.35, 0.35)) / spec.n * math.pi * 2
			local d = rng:NextNumber(spec.near, spec.far)
			local x, z = math.cos(a) * d, math.sin(a) * d
			-- the road runs east-west near z = 0: keep its way through the trees open
			if ringIndex < 3 and math.abs(z) < 7 and math.abs(x) > 20 then
				continue
			end
			local foot = groundAt(x, z)
			local kind = kinds[rng:NextInteger(1, #kinds)]
			place(kind, CFrame.new(foot - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
				rng:NextNumber(0.9, 1.3), props)
		end
	end
	for _ = 1, 14 do -- a few rocks and bushes in the grass between the board and the trees
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(23, 28)
		local foot = groundAt(math.cos(a) * d, math.sin(a) * d)
		place(if rng:NextNumber() < 0.5 then "Bush" else "RockSmall", CFrame.new(foot) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			rng:NextNumber(0.8, 1.2), props)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanTouch = false
			if d.Parent ~= ground then
				d.CanCollide = false
				d.CanQuery = false
			end
		end
	end
	local fighters = Instance.new("Folder")
	fighters.Name = "Fighters"
	fighters.Parent = model
	return { model = model, fighters = fighters, blocked = blocked, world = world, origin = origin, kind = "campo" }
end

-- One of the story's own arenas (ArenaScenes): its ground, its scenery and what stands on hexes.
local function buildStory(kind: string): Arena
	local origin = ArenaScenes.PLACES[kind]
	local model = Instance.new("Model")
	model.Name = "Arena_" .. kind
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local function world(q: number, r: number): Vector3
		return origin:PointToWorldSpace(CombatRules.Local(q, r))
	end
	local blocked: { [string]: boolean } = {}
	-- a prop on one hex (turned by `yaw`), or lying along two neighbours
	local function obstacle(prop: string, cells: { { number } }, yaw: number?, options: SceneKit.Options?): Model?
		local sum = Vector3.zero
		for _, c in cells do
			local q, r = HexGrid.fromOffset(c[1], c[2])
			blocked[HexGrid.key(q, r)] = true
			sum += world(q, r)
		end
		local turn = math.rad(yaw or 180)
		if #cells == 2 then
			local q1, r1 = HexGrid.fromOffset(cells[1][1], cells[1][2])
			local q2, r2 = HexGrid.fromOffset(cells[2][1], cells[2][2])
			local d = world(q2, r2) - world(q1, r1)
			turn = math.atan2(-d.Z, d.X)
		end
		local o: SceneKit.Options = table.clone(options or {}) :: any
		o.query = false
		return SceneKit.place(model, prop, CFrame.new(sum / #cells) * CFrame.Angles(0, turn, 0), o)
	end
	ArenaScenes.BUILD[kind](model, origin, obstacle)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Ground" then
			d.CanCollide = false
			if d.Name == "Ceiling" then
				d.CanQuery = false
			end
		end
	end
	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	local fighters = Instance.new("Folder")
	fighters.Name = "Fighters"
	fighters.Parent = model
	model.Parent = workspace
	return { model = model, fighters = fighters, blocked = blocked, world = world, origin = origin, kind = kind }
end

-- Shows or hides a closed place's roof (parts named "Ceiling"; hidden while a fight is played in
-- it, so the board's camera sees in; they cast no shadow, so the light stays the same).
function CombatArena.ShowCeiling(arena: Arena, on: boolean)
	for _, d in arena.model:GetDescendants() do
		if d.Name == "Ceiling" and d:IsA("BasePart") then
			d.Transparency = if on then 0 else 1
		end
	end
end

-- The arena of a kind ("campo" by default), built the first time it is asked for.
function CombatArena.Get(kind: string?): Arena
	local k = kind or "campo"
	if not arenas[k] then
		arenas[k] = if ArenaScenes.BUILD[k] then buildStory(k) else buildField()
	end
	return arenas[k]
end

return CombatArena
