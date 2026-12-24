--!strict
-- The travel board (docs/DESIGN.md, "Viagem em tabuleiro"): a tabletop map of hexes the party
-- crosses between places, like a board game. Built from simple parts on a wooden table, far from
-- the tavern; past its sea, banks of white cloud close the view all round, on a floor of cloud.
--
--   terrain   meadow, forest (autumn trees), hill (raised), road, river (impassable but for the
--             bridge), mountains (impassable). Near Brumavale the land is grey with ash.
--   places    Pedravelha (where the tavern is; the start) and Brumavale (the destination), each a
--             little group of houses with its name floating above
--   events    a carved totem on the road for each; stepping on one plays its scene (Story/Travel)
--   party     ONE piece: a wooden base carrying miniatures of the party and of Corvin
--
-- Each hex is a Model "Hex_q_r" (three boxes make a hexagon) with attributes Q, R, Passable, Top
-- (its surface height) and Stop (an event or a place: you can enter it but not cross it).

local ServerStorage = game:GetService("ServerStorage")

local HexGrid = require(game:GetService("ReplicatedStorage").Shared.HexGrid)
local SceneKit = require(script.Parent.SceneKit)

local TravelBoard = {}

TravelBoard.R = 4 -- hex circumradius, studs
TravelBoard.ORIGIN = CFrame.new(0, 40, 420) -- the board's centre, on the table
local COLS, ROWS = 14, 9 -- the island's heart (the old rectangular board; places live here)
local MARGIN = 3 -- rings of hexes around it: a ragged coast, then the sea
local GAP = 0.93 -- tiles a little smaller than the grid: dark lines between them

-- the places on the map (offset col, row); every route goes from one to another
local PLACES = {
	Pedravelha = { 1, 7 },
	Brumavale = { 12, 1 },
	["Khaz-Dorun"] = { 2, 1 },
	["Ninho de Brasa"] = { 12, 7 },
	Elarin = { 4, 5 },
	["Torre do Sino"] = { 9, 0 },
}
local ASH_AT = PLACES.Brumavale -- the land greys around it

-- A route: where the piece starts and stops, the road drawn between (bends), the event totems on
-- it, the story module with its scenes (Story/<story>), the flag its progress is saved in and
-- the scene the campaign goes on to when the party arrives.
export type Route = {
	start: { number },
	goal: { number },
	road: { { number } },
	events: { [string]: { number } },
	story: string,
	flag: string,
	arriveScene: string,
	startKey: string?, -- the story's field for the departure scene (default START)
	arrivalKey: string?, -- and for the arrival (default ARRIVAL)
}
TravelBoard.ROUTES = {
	estrada_norte = { -- the Prologue's road: Pedravelha to Brumavale
		start = PLACES.Pedravelha,
		goal = PLACES.Brumavale,
		road = { { 1, 7 }, { 4, 6 }, { 6, 6 }, { 8, 4 }, { 10, 3 }, { 12, 1 } },
		events = { mercador = { 4, 6 }, pegadas = { 8, 4 }, emboscada = { 10, 3 } },
		story = "Travel",
		flag = "viagem",
		arriveScene = "Brumavale",
	},
	khazdorun = { -- Chapter 2's road: Brumavale west over the river and up into the mountains
		start = PLACES.Brumavale,
		goal = PLACES["Khaz-Dorun"],
		road = { { 12, 1 }, { 9, 1 }, { 5, 1 }, { 2, 1 } },
		events = { refugiados = { 10, 1 }, lobos = { 4, 1 } },
		story = "Travel2",
		flag = "viagem2",
		arriveScene = "KhazDorun",
	},
	-- Chapter 3: from Khaz-Dorun to the place voted first, then from there to the other one
	kd_ninho = {
		start = PLACES["Khaz-Dorun"],
		goal = PLACES["Ninho de Brasa"],
		road = { { 2, 1 }, { 5, 1 }, { 9, 2 }, { 11, 5 }, { 12, 7 } },
		events = { acampamento = { 9, 2 } },
		story = "Travel3",
		flag = "viagem3a",
		arriveScene = "Ninho",
		startKey = "START_A",
		arrivalKey = "ARRIVAL_NINHO",
	},
	kd_elarin = {
		start = PLACES["Khaz-Dorun"],
		goal = PLACES.Elarin,
		road = { { 2, 1 }, { 3, 3 }, { 4, 5 } },
		events = { acampamento = { 3, 3 } },
		story = "Travel3",
		flag = "viagem3a",
		arriveScene = "Elarin",
		startKey = "START_A",
		arrivalKey = "ARRIVAL_ELARIN",
	},
	ninho_elarin = {
		start = PLACES["Ninho de Brasa"],
		goal = PLACES.Elarin,
		road = { { 12, 7 }, { 10, 6 }, { 8, 6 }, { 6, 6 }, { 4, 5 } },
		events = { nevoa = { 10, 6 } },
		story = "Travel3",
		flag = "viagem3b",
		arriveScene = "Elarin",
		startKey = "START_B",
		arrivalKey = "ARRIVAL_ELARIN",
	},
	elarin_ninho = {
		start = PLACES.Elarin,
		goal = PLACES["Ninho de Brasa"],
		road = { { 4, 5 }, { 6, 6 }, { 8, 6 }, { 10, 6 }, { 12, 7 } },
		events = { nevoa = { 6, 6 } },
		story = "Travel3",
		flag = "viagem3b",
		arriveScene = "Ninho",
		startKey = "START_B",
		arrivalKey = "ARRIVAL_NINHO",
	},
	-- Chapter 4: from the last place of Chapter 3 north to the Tower of the Bell
	elarin_torre = {
		start = PLACES.Elarin,
		goal = PLACES["Torre do Sino"],
		road = { { 4, 5 }, { 5, 3 }, { 6, 2 }, { 8, 1 }, { 9, 0 } },
		events = { nevoa_final = { 5, 3 } },
		story = "Travel4",
		flag = "viagem4",
		arriveScene = "Torre",
	},
	ninho_torre = {
		start = PLACES["Ninho de Brasa"],
		goal = PLACES["Torre do Sino"],
		road = { { 12, 7 }, { 11, 5 }, { 10, 3 }, { 9, 0 } },
		events = { nevoa_final = { 11, 5 } },
		story = "Travel4",
		flag = "viagem4",
		arriveScene = "Torre",
	},
} :: { [string]: Route }

type Tile = { q: number, r: number, col: number, row: number, kind: string, passable: boolean, model: Model, top: number, ash: number }
export type Board = {
	model: Model,
	tiles: { [string]: Tile },
	token: Model,
	tokenBase: BasePart,
	world: (q: number, r: number) -> Vector3, -- a hex's surface centre, world space
	key: (col: number, row: number) -> string,
	markers: { [string]: Model },
	route: Route,
	fog: { [string]: Model }, -- the clouds still over each hex
	labels: { [string]: BillboardGui }, -- the places' names, by hex (hidden until the hex is seen)
}

-- the events that share another's marker
local EVENT_MARKER: { [string]: string } = { nevoa_final = "nevoa" }

local COLORS = {
	meadow = Color3.fromRGB(164, 128, 72),
	forest = Color3.fromRGB(128, 88, 50),
	hill = Color3.fromRGB(146, 118, 68),
	road = Color3.fromRGB(222, 196, 150), -- a pale dirt road, easy to follow
	water = Color3.fromRGB(70, 104, 128),
	sea = Color3.fromRGB(46, 84, 118),
	mountain = Color3.fromRGB(112, 106, 100),
	town = Color3.fromRGB(176, 150, 106),
}
local LEAVES = {
	Color3.fromRGB(196, 74, 40), Color3.fromRGB(222, 138, 46), Color3.fromRGB(168, 48, 38),
	Color3.fromRGB(206, 168, 64), Color3.fromRGB(120, 116, 58),
}
local ASH = Color3.fromRGB(124, 120, 116)

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): WedgePart
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- a hexagon of radius r, height h, its top at `top` (three boxes at 0, 60 and 120 degrees)
local function hexagon(parent: Instance, center: Vector3, r: number, h: number, top: number, color: Color3, material: Enum.Material, query: boolean)
	for i = 0, 2 do
		-- each box a hair lower than the last: three coplanar tops with their textures turned
		-- 60 degrees apart fight over the same pixels and the board's ground flickers
		local t = top - i * 0.04
		local p = part(parent, Vector3.new(r, h - i * 0.04, r * math.sqrt(3)), CFrame.new(center.X, t - (h - i * 0.04) / 2, center.Z) * CFrame.Angles(0, math.rad(60 * i), 0), color, material)
		p.CanQuery = query
	end
end

local function tree(parent: Instance, at: Vector3, rng: Random, ash: number)
	local s = rng:NextNumber(0.8, 1.2)
	local trunk = Color3.fromRGB(86, 60, 40):Lerp(ASH, ash)
	part(parent, Vector3.new(0.35, 1.3, 0.35) * s, CFrame.new(at + Vector3.new(0, 0.65 * s, 0)), trunk, Enum.Material.Wood)
	if ash > 0.6 then
		-- dead: bare branches
		for k = 1, 2 do
			part(parent, Vector3.new(0.12, 0.8, 0.12) * s, CFrame.new(at + Vector3.new(0, 1.2 * s, 0)) * CFrame.Angles(0, k * 2, math.rad(35)), trunk, Enum.Material.Wood)
		end
		return
	end
	local leaves = LEAVES[rng:NextInteger(1, #LEAVES)]:Lerp(ASH, ash)
	part(parent, Vector3.new(1.5, 1.1, 1.5) * s, CFrame.new(at + Vector3.new(0, 1.7 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), leaves, Enum.Material.LeafyGrass)
	part(parent, Vector3.new(1, 0.8, 1) * s, CFrame.new(at + Vector3.new(0, 2.5 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), leaves:Lerp(Color3.new(1, 1, 1), 0.08), Enum.Material.LeafyGrass)
end

local function house(parent: Instance, at: CFrame, wall: Color3, roof: Color3, scale: number?)
	local k = scale or 1
	local w, h, d = 2 * k, 1.6 * k, 1.8 * k
	part(parent, Vector3.new(w, h, d), at * CFrame.new(0, h / 2, 0), wall, Enum.Material.Plaster)
	local rh = 0.9 * k
	wedge(parent, Vector3.new(w + 0.2, rh, d / 2 + 0.1), at * CFrame.new(0, h + rh / 2, -(d / 2 + 0.1) / 2), roof, Enum.Material.Slate)
	wedge(parent, Vector3.new(w + 0.2, rh, d / 2 + 0.1), at * CFrame.new(0, h + rh / 2, (d / 2 + 0.1) / 2) * CFrame.Angles(0, math.pi, 0), roof, Enum.Material.Slate)
	part(parent, Vector3.new(0.5, 0.8, 0.1), at * CFrame.new(0, 0.4, d / 2 + 0.02), Color3.fromRGB(70, 46, 30), Enum.Material.Wood)
end

-- `height`: how high over the hex the name floats (above whatever stands there)
local function nameLabel(parent: BasePart, text: string, height: number?): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Name"
	gui.Size = UDim2.fromScale(14, 2.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height or 7, 0)
	gui.MaxDistance = 400
	gui.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Font.fromEnum(Enum.Font.Fondamento)
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = Color3.fromRGB(250, 242, 226)
	l.TextStrokeColor3 = Color3.fromRGB(40, 24, 12)
	l.TextStrokeTransparency = 0.1
	l.Parent = gui
	gui.Enabled = false -- shown once its hex is seen (TravelBoard.Reveal / Clear)
	gui.Parent = parent
	return gui
end

-- Builds the board and returns it (parented to the workspace). `figures` builds the party's
-- miniatures: it receives the base and returns nothing (TravelBoard.Token does the rest).
function TravelBoard.Build(route: Route): Board
	local model = Instance.new("Model")
	model.Name = "TravelBoard"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local origin = TravelBoard.ORIGIN
	local R = TravelBoard.R
	local rng = Random.new(21)

	-- which hexes are what
	local kinds: { [string]: string } = {}
	local function key(col: number, row: number): string
		return HexGrid.key(HexGrid.fromOffset(col, row))
	end
	local river = { { 6, 0 }, { 6, 1 }, { 6, 2 }, { 7, 3 }, { 7, 4 }, { 7, 5 }, { 8, 6 }, { 8, 7 }, { 8, 8 } }
	for _, c in river do
		kinds[key(c[1], c[2])] = "water"
	end
	local roadKeys: { [string]: boolean } = {}
	-- every route's road is drawn (the map is the same); the piece walks this route's
	for _, other in TravelBoard.ROUTES do
		local ROAD = other.road
		for i = 1, #ROAD - 1 do
			local aq, ar = HexGrid.fromOffset(ROAD[i][1], ROAD[i][2])
			local bq, br = HexGrid.fromOffset(ROAD[i + 1][1], ROAD[i + 1][2])
			for _, h in HexGrid.line(aq, ar, bq, br) do
				roadKeys[HexGrid.key(h[1], h[2])] = true
			end
		end
	end
	local isPlace: { [string]: boolean } = {}
	for _, c in PLACES do
		isPlace[key(c[1], c[2])] = true
	end
	local ashQ, ashR = HexGrid.fromOffset(ASH_AT[1], ASH_AT[2])
	local tiles: { [string]: Tile } = {}
	local centers: { [string]: Vector3 } = {}
	local sum, n = Vector3.zero, 0
	for col = 0, COLS - 1 do
		for row = 0, ROWS - 1 do
			local q, r = HexGrid.fromOffset(col, row)
			local c = HexGrid.center(q, r, R)
			centers[HexGrid.key(q, r)] = c
			sum += c
			n += 1
		end
	end
	local mean = sum / n

	-- the island: the heart with its corners worn away, a ragged coast of land around it, and the
	-- sea beyond (impassable: the edge of the world)
	local function isLand(col: number, row: number): boolean
		local k = key(col, row)
		if isPlace[k] or roadKeys[k] then
			return true
		end
		-- how far outside the heart (0 = on its border, negative = inside)
		local out = math.max(-col, col - (COLS - 1), -row, row - (ROWS - 1))
		local coast = math.noise(col * 0.45, row * 0.45, 2.2)
		if out < 0 then
			return true
		elseif out == 0 then
			return coast > -0.15 -- the border, with bays bitten into it
		elseif out == 1 then
			return coast > 0.05 -- capes
		end
		return out == 2 and coast > 0.35 -- the tips of the longest capes
	end

	local terrain = Instance.new("Folder")
	terrain.Name = "Hexes"
	terrain.Parent = model
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = model
	for col = -MARGIN, COLS - 1 + MARGIN do
		for row = -MARGIN, ROWS - 1 + MARGIN do
			local q, r = HexGrid.fromOffset(col, row)
			local k = HexGrid.key(q, r)
			centers[k] = centers[k] or HexGrid.center(q, r, R)
			local kind = kinds[k]
			local isGoal = col == route.goal[1] and row == route.goal[2]
			if not isLand(col, row) then
				kind = "sea"
			elseif isPlace[k] then
				kind = "town"
			elseif roadKeys[k] then
				kind = if kind == "water" then "bridge" else "road"
			elseif not kind then
				local hills = math.noise(col * 0.35, row * 0.35, 3.7)
				local woods = math.noise(col * 0.42, row * 0.42, 9.1)
				if col <= 3 and row <= 2 and (col + row) <= 4 then
					kind = "mountain"
				elseif hills > 0.3 then
					kind = "hill"
				elseif woods > -0.02 then
					kind = "forest"
				else
					kind = "meadow"
				end
			end
			local ash = math.clamp(1 - (HexGrid.distance(q, r, ashQ, ashR) - 0.5) / 2.5, 0, 1) * 0.75
			if kind == "town" and HexGrid.distance(q, r, ashQ, ashR) == 0 then
				ash = 0.55
			end
			local world = origin:PointToWorldSpace(centers[k] - mean)
			local height = if kind == "hill" then 1.4 elseif kind == "mountain" then 1.6 elseif kind == "water" then 0.6
				elseif kind == "sea" then 0.45 else 1
			local top = world.Y + height
			local hexModel = Instance.new("Model")
			hexModel.Name = `Hex_{q}_{r}`
			local base = if kind == "bridge" then COLORS.water else COLORS[kind]
			local color = (base or COLORS.meadow):Lerp(ASH, if kind == "water" or kind == "bridge" then ash * 0.4 else ash)
			if kind == "sea" then
				color = COLORS.sea
			end
			local material = if kind == "water" or kind == "bridge" or kind == "sea" then Enum.Material.SmoothPlastic
				elseif kind == "road" or kind == "town" then Enum.Material.Ground
				elseif kind == "mountain" then Enum.Material.Slate
				else Enum.Material.Grass
			hexagon(hexModel, world, R * GAP, height, top, color, material, true)
			-- water, the sea, mountains and the woods can't be walked (roads cross them)
			local passable = kind ~= "water" and kind ~= "mountain" and kind ~= "sea" and kind ~= "forest"
			hexModel:SetAttribute("Place", kind == "town")
			hexModel:SetAttribute("Q", q)
			hexModel:SetAttribute("R", r)
			hexModel:SetAttribute("Passable", passable)
			hexModel:SetAttribute("Top", top)
			hexModel:SetAttribute("Stop", isGoal)
			hexModel.Parent = terrain
			tiles[k] = { q = q, r = r, col = col, row = row, kind = kind, passable = passable, model = hexModel, top = top, ash = ash }

			-- decoration
			local at = Vector3.new(world.X, top, world.Z)
			if kind == "forest" then
				for _ = 1, rng:NextInteger(2, 4) do
					local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.4, R * 0.55)
					tree(decor, at + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), rng, ash)
				end
			elseif kind == "meadow" and rng:NextNumber() < 0.35 then
				local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.6, R * 0.5)
				tree(decor, at + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), rng, ash)
			elseif kind == "hill" then
				part(decor, Vector3.new(R * 0.9, 0.7, R * 0.8), CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), color:Lerp(Color3.fromRGB(110, 120, 60), 0.3), Enum.Material.Grass)
				if rng:NextNumber() < 0.5 then
					tree(decor, at + Vector3.new(rng:NextNumber(-1, 1), 0.6, rng:NextNumber(-1, 1)), rng, ash)
				end
			elseif kind == "mountain" then
				for p = 1, rng:NextInteger(2, 3) do
					local off = Vector3.new(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-1.2, 1.2))
					local s = rng:NextNumber(2.4, 3.4) * (if p == 1 then 1.2 else 0.8)
					local peak = CFrame.new(at + off + Vector3.new(0, s * 0.35, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0) * CFrame.Angles(math.rad(45), 0, math.rad(45))
					part(decor, Vector3.new(s, s, s), peak, Color3.fromRGB(122, 116, 110), Enum.Material.Slate)
					part(decor, Vector3.new(s, s, s) * 0.36, CFrame.new(at + off + Vector3.new(0, s * 0.35 + s * 0.62, 0)) * peak.Rotation, Color3.fromRGB(236, 236, 240), Enum.Material.Snow)
				end
			elseif kind == "water" or kind == "sea" then
				-- a lighter ripple across the water
				part(decor, Vector3.new(R * 0.9, 0.05, 0.25), CFrame.new(at + Vector3.new(0, 0.02, rng:NextNumber(-1, 1))) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), color:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.SmoothPlastic)
			end
		end
	end

	-- the bridges: a deck from the middle of the hex out to each neighbour the road goes on to
	-- (a road or a town; another bridge), so a bridge always lands on the road, never in the woods
	for _, t in tiles do
		if t.kind == "bridge" then
			local c = t.model:GetPivot().Position
			local at = Vector3.new(c.X, t.top, c.Z)
			local wood, dark = Color3.fromRGB(110, 76, 48), Color3.fromRGB(86, 58, 38)
			part(decor, Vector3.new(3, 0.15, 3), CFrame.new(at + Vector3.new(0, 0.5, 0)), wood, Enum.Material.WoodPlanks)
			for _, d in HexGrid.DIRS do
				local n = tiles[HexGrid.key(t.q + d[1], t.r + d[2])]
				if n and (n.kind == "road" or n.kind == "town" or n.kind == "bridge") then
					local np = n.model:GetPivot().Position
					local way = Vector3.new(np.X - c.X, 0, np.Z - c.Z)
					local half = way.Magnitude / 2
					local arm = CFrame.lookAt(at, at + way) * CFrame.new(0, 0, -half / 2)
					part(decor, Vector3.new(3, 0.15, half), arm * CFrame.new(0, 0.5, 0), wood, Enum.Material.WoodPlanks)
					-- the rails start past the middle, where the arms meet, so they don't cross the deck
					local rail = half - 1.6
					for _, side in { -1.5, 1.5 } do
						part(decor, Vector3.new(0.15, 0.2, rail), arm * CFrame.new(side, 0.9, -(half - rail) / 2), dark, Enum.Material.Wood)
					end
				end
			end
		end
	end

	-- nothing walkable may be cut off: from Pedravelha, every hex the piece could stand on must be
	-- reachable; a pocket left alone behind woods or water (or an islet) grows woods itself
	do
		local sq, sr = HexGrid.fromOffset(PLACES.Pedravelha[1], PLACES.Pedravelha[2])
		local reached = HexGrid.reach(sq, sr, 999, function(q, r)
			local t = tiles[HexGrid.key(q, r)]
			return t ~= nil and t.passable
		end, function()
			return false
		end)
		for k, t in tiles do
			if t.passable and not reached[k] then
				t.passable = false
				t.kind = "forest"
				t.model:SetAttribute("Passable", false)
				local c = t.model:GetPivot().Position
				for _ = 1, 3 do
					local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.4, R * 0.55)
					tree(decor, Vector3.new(c.X, t.top, c.Z) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), rng, t.ash)
				end
			end
		end
	end

	-- the places
	local function placeTile(c: { number }): Tile
		return tiles[key(c[1], c[2])]
	end
	-- each place's name, by its hex's key: a name appears only once the place has been seen
	local labels: { [string]: BillboardGui } = {}
	local start = placeTile(PLACES.Pedravelha)
	local startAt = Vector3.new(0, start.top, 0) + Vector3.new(start.model:GetPivot().X, 0, start.model:GetPivot().Z)
	local town = Instance.new("Model")
	town.Name = "Pedravelha"
	-- houses around the hex's back half, the middle and front left free for the party's piece
	for i, a in { 200, 250, 300 } do
		local off = Vector3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a))) * 2.55
		house(town, CFrame.new(startAt + off) * CFrame.Angles(0, math.rad(i * 25 - 30), 0), Color3.fromRGB(222, 204, 168), Color3.fromRGB(140, 72, 46), 0.75)
	end
	-- the Javali Manco: a bigger house
	house(town, CFrame.new(startAt + Vector3.new(2.6, 0, -0.4)) * CFrame.Angles(0, math.rad(-80), 0), Color3.fromRGB(210, 186, 140), Color3.fromRGB(110, 60, 40), 0.95)
	local marker = part(town, Vector3.new(0.2, 0.2, 0.2), CFrame.new(startAt), Color3.new(), Enum.Material.SmoothPlastic)
	marker.Transparency = 1
	labels[key(PLACES.Pedravelha[1], PLACES.Pedravelha[2])] = nameLabel(marker, "Pedravelha")
	town.Parent = model

	local goal = placeTile(PLACES.Brumavale)
	local goalAt = Vector3.new(goal.model:GetPivot().X, goal.top, goal.model:GetPivot().Z)
	local village = Instance.new("Model")
	village.Name = "Brumavale"
	local grey, darkRoof = Color3.fromRGB(150, 144, 136), Color3.fromRGB(78, 74, 72)
	for i, a in { 160, 210, 330 } do
		local off = Vector3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a))) * 2.5
		house(village, CFrame.new(goalAt + off) * CFrame.Angles(0, math.rad(i * 40), 0), grey, darkRoof, 0.75)
	end
	-- the church and its bell tower, at the back
	local church = CFrame.new(goalAt + Vector3.new(0.6, 0, -2.2)) * CFrame.Angles(0, math.rad(10), 0)
	part(village, Vector3.new(1.8, 2.2, 2.8), church * CFrame.new(0, 1.1, 0), grey, Enum.Material.Slate)
	wedge(village, Vector3.new(2, 1, 1.5), church * CFrame.new(0, 2.7, -0.75), darkRoof, Enum.Material.Slate)
	wedge(village, Vector3.new(2, 1, 1.5), church * CFrame.new(0, 2.7, 0.75) * CFrame.Angles(0, math.pi, 0), darkRoof, Enum.Material.Slate)
	part(village, Vector3.new(1, 4.4, 1), church * CFrame.new(0, 2.2, -1.6), grey, Enum.Material.Slate)
	part(village, Vector3.new(0.45, 0.5, 0.45), church * CFrame.new(0, 3.8, -1.6), Color3.fromRGB(176, 140, 70), Enum.Material.Metal)
	part(village, Vector3.new(0.7, 0.7, 0.7), church * CFrame.new(0, 4.75, -1.6) * CFrame.Angles(0, math.rad(45), math.rad(45)), darkRoof, Enum.Material.Slate)
	local goalMarker = part(village, Vector3.new(0.2, 0.2, 0.2), CFrame.new(goalAt), Color3.new(), Enum.Material.SmoothPlastic)
	goalMarker.Transparency = 1
	labels[key(PLACES.Brumavale[1], PLACES.Brumavale[2])] = nameLabel(goalMarker, "Brumavale")
	village.Parent = model

	-- Khaz-Dorun: a great stone gate cut into the mountain, the dwarves' hold
	local kd = placeTile(PLACES["Khaz-Dorun"])
	local kdAt = Vector3.new(kd.model:GetPivot().X, kd.top, kd.model:GetPivot().Z)
	local hold = Instance.new("Model")
	hold.Name = "KhazDorun"
	local rock = Color3.fromRGB(116, 110, 104)
	part(hold, Vector3.new(5.6, 3.6, 2.4), CFrame.new(kdAt + Vector3.new(0, 1.8, -1.4)), rock, Enum.Material.Slate)
	part(hold, Vector3.new(1.8, 2.4, 0.3), CFrame.new(kdAt + Vector3.new(0, 1.2, -0.1)), Color3.fromRGB(46, 40, 36), Enum.Material.Slate)
	for _, x in { -1.4, 1.4 } do
		part(hold, Vector3.new(0.7, 2.8, 0.7), CFrame.new(kdAt + Vector3.new(x, 1.4, 0)), Color3.fromRGB(150, 140, 120), Enum.Material.Slate)
	end
	local peak = CFrame.new(kdAt + Vector3.new(0, 4, -1.6)) * CFrame.Angles(math.rad(45), 0, math.rad(45))
	part(hold, Vector3.new(3.4, 3.4, 3.4), peak, Color3.fromRGB(122, 116, 110), Enum.Material.Slate)
	local kdMarker = part(hold, Vector3.new(0.2, 0.2, 0.2), CFrame.new(kdAt), Color3.new(), Enum.Material.SmoothPlastic)
	kdMarker.Transparency = 1
	labels[key(PLACES["Khaz-Dorun"][1], PLACES["Khaz-Dorun"][2])] = nameLabel(kdMarker, "Khaz-Dorun", 9)
	hold.Parent = model
	-- the Ninho de Brasa: a black cone with a red glow at its mouth
	local ninho = placeTile(PLACES["Ninho de Brasa"])
	local nAt = Vector3.new(ninho.model:GetPivot().X, ninho.top, ninho.model:GetPivot().Z)
	local nest = Instance.new("Model")
	nest.Name = "NinhoDeBrasa"
	for k, size in { 4.6, 3.4, 2.2 } do
		part(nest, Vector3.new(size, 1.2, size), CFrame.new(nAt + Vector3.new(0, 0.6 + (k - 1) * 1.1, -0.6)) * CFrame.Angles(0, k * 0.5, 0), Color3.fromRGB(46, 40, 38), Enum.Material.Basalt)
	end
	part(nest, Vector3.new(1.2, 0.3, 1.2), CFrame.new(nAt + Vector3.new(0, 3.5, -0.6)), Color3.fromRGB(255, 110, 40), Enum.Material.Neon)
	local nMarker = part(nest, Vector3.new(0.2, 0.2, 0.2), CFrame.new(nAt), Color3.new(), Enum.Material.SmoothPlastic)
	nMarker.Transparency = 1
	labels[key(PLACES["Ninho de Brasa"][1], PLACES["Ninho de Brasa"][2])] = nameLabel(nMarker, "Ninho de Brasa")
	nest.Parent = model
	-- Elarin: one great pale tree over the forest
	local elarin = placeTile(PLACES.Elarin)
	local eAt = Vector3.new(elarin.model:GetPivot().X, elarin.top, elarin.model:GetPivot().Z)
	local grove = Instance.new("Model")
	grove.Name = "Elarin"
	part(grove, Vector3.new(0.9, 4, 0.9), CFrame.new(eAt + Vector3.new(0, 2, -0.4)), Color3.fromRGB(196, 190, 176), Enum.Material.Wood)
	part(grove, Vector3.new(3.6, 2, 3.6), CFrame.new(eAt + Vector3.new(0, 4.4, -0.4)) * CFrame.Angles(0, 0.4, 0), Color3.fromRGB(150, 176, 140), Enum.Material.LeafyGrass)
	part(grove, Vector3.new(2.4, 1.4, 2.4), CFrame.new(eAt + Vector3.new(0.3, 5.6, -0.2)) * CFrame.Angles(0, 1.1, 0), Color3.fromRGB(176, 196, 160), Enum.Material.LeafyGrass)
	local eMarker = part(grove, Vector3.new(0.2, 0.2, 0.2), CFrame.new(eAt), Color3.new(), Enum.Material.SmoothPlastic)
	eMarker.Transparency = 1
	labels[key(PLACES.Elarin[1], PLACES.Elarin[2])] = nameLabel(eMarker, "Elarin", 8.5)
	grove.Parent = model
	-- the Tower of the Bell: a tall grey tower with the bell at its top, in the ash
	local torre = placeTile(PLACES["Torre do Sino"])
	local tAt = Vector3.new(torre.model:GetPivot().X, torre.top, torre.model:GetPivot().Z)
	local tower = Instance.new("Model")
	tower.Name = "TorreDoSino"
	local small = { scale = 0.064, dark = true, query = false }
	SceneKit.place(tower, "Torre", CFrame.new(tAt + Vector3.new(0, 0, -0.4)) * CFrame.Angles(0, math.pi, 0), small)
	SceneKit.place(tower, "Sino", CFrame.new(tAt + Vector3.new(0, 78.2 * 0.064, -0.4)) * CFrame.Angles(0, math.pi, 0), { scale = 0.17, dark = true, query = false })
	local tMarker = part(tower, Vector3.new(0.2, 0.2, 0.2), CFrame.new(tAt), Color3.new(), Enum.Material.SmoothPlastic)
	tMarker.Transparency = 1
	labels[key(PLACES["Torre do Sino"][1], PLACES["Torre do Sino"][2])] = nameLabel(tMarker, "Torre do Sino", 10.5) -- over the tower (7.4 tall)
	tower.Parent = model
	for _, c in PLACES do -- the route's goal stops the piece; the other places it can cross
		placeTile(c).model:SetAttribute("Stop", c == route.goal)
	end

	-- the events: a carved totem whose drawing tells the kind of event; the ambush, a surprise, is
	-- a guiding star that tells nothing (art/board/event_symbols.py, import_markers.luau)
	local markers: { [string]: Model } = {}
	for id, c in route.events do
		local t = placeTile(c)
		t.model:SetAttribute("Stop", true)
		t.model:SetAttribute("Event", id)
		local at = Vector3.new(t.model:GetPivot().X, t.top, t.model:GetPivot().Z)
		local props = ServerStorage:FindFirstChild("BoardProps")
		local pieces = props and props:FindFirstChild("EventMarkers")
		local template = pieces and pieces:FindFirstChild(EVENT_MARKER[id] or id)
		if not template then
			warn(`[TravelBoard] ServerStorage/BoardProps/EventMarkers has no marker for {id}`)
			continue
		end
		local marker = template:Clone() :: Model
		marker.Name = "Event_" .. id
		marker:PivotTo(CFrame.new(at))
		marker.Parent = model
		markers[id] = marker
	end

	-- the table under the board and the clouds around its edge
	local tableTop = origin.Position.Y - 0.05
	part(model, Vector3.new(132, 0.3, 114), CFrame.new(origin.Position.X, tableTop + 0.1, origin.Position.Z), Color3.fromRGB(46, 32, 22), Enum.Material.SmoothPlastic)
	-- under and around it, a floor of cloud as far as the eye goes (no table edge, no end of the world)
	local floor = part(model, Vector3.new(640, 2, 640), CFrame.new(origin.Position.X, tableTop - 2.5, origin.Position.Z), Color3.fromRGB(236, 232, 226), Enum.Material.SmoothPlastic)
	floor.CastShadow = false
	-- the cloud bank past the sea, all the way round (permanent: the world simply goes on in the
	-- clouds; without them the table's edge showed behind Pedravelha). Rows of white puffs just
	-- outside the outer hexes, higher the farther out, so from the board's camera they close the
	-- view like a horizon.
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, t in tiles do
		local p = t.model:GetPivot().Position - origin.Position
		minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
		minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
	end
	local cloudRng = Random.new(5)
	local clouds = Instance.new("Folder")
	clouds.Name = "Clouds"
	clouds.Parent = model
	-- puffs the size of the fog of war's (8 to 10), many rows of them rising gently outward
	local ROWS_OUT = {
		{ gap = 4, size = { 8, 10 }, lift = 0.8, step = 5 },
		{ gap = 9, size = { 8, 10 }, lift = 1.8, step = 5 },
		{ gap = 14, size = { 8, 11 }, lift = 2.9, step = 5.5 },
		{ gap = 20, size = { 9, 11 }, lift = 4.1, step = 6 },
		{ gap = 27, size = { 9, 12 }, lift = 5.4, step = 6.5 },
		{ gap = 35, size = { 10, 12 }, lift = 6.8, step = 7 },
	}
	for _, row in ROWS_OUT do
		local x0, x1 = minX - row.gap, maxX + row.gap
		local z0, z1 = minZ - row.gap, maxZ + row.gap
		-- walk the rectangle's sides
		local function puff(x: number, z: number)
			local s = cloudRng:NextNumber(row.size[1], row.size[2])
			local at = origin.Position + Vector3.new(x + cloudRng:NextNumber(-2, 2), row.lift + s * 0.12, z + cloudRng:NextNumber(-2, 2))
			local c = part(clouds, Vector3.new(s, s * 0.7, s), CFrame.new(at), Color3.fromRGB(244, 240, 234), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			c.CastShadow = false
			c.CanCollide = false
			c.CanQuery = false
		end
		local x = x0
		while x <= x1 do
			puff(x, z0)
			puff(x, z1)
			x += row.step
		end
		local z = z0 + row.step
		while z < z1 do
			puff(x0, z)
			puff(x1, z)
			z += row.step
		end
	end

	-- the fog of war: a cloud over every hex; the hexes near the piece clear as it travels
	-- (TravelBoard.Reveal), and what was seen stays clear (TravelService saves it)
	local fogFolder = Instance.new("Folder")
	fogFolder.Name = "Fog"
	fogFolder.Parent = model
	local fog: { [string]: Model } = {}
	local fogRng = Random.new(9)
	for k, t in tiles do
		local m = Instance.new("Model")
		m.Name = k
		local c = t.model:GetPivot().Position
		for n = 1, 3 do
			local size = fogRng:NextNumber(8, 10)
			local off = Vector3.new(fogRng:NextNumber(-1.6, 1.6), fogRng:NextNumber(2.6, 3.6), fogRng:NextNumber(-1.6, 1.6))
			if n == 1 then
				off = Vector3.new(0, 3.4, 0)
			end
			local ball = part(m, Vector3.new(size, size * 0.7, size), CFrame.new(Vector3.new(c.X, t.top, c.Z) + off), Color3.fromRGB(244, 240, 234), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			ball.CastShadow = false
		end
		m.Parent = fogFolder
		fog[k] = m
	end

	model.WorldPivot = origin -- GetPivot() is the board's centre
	model.Parent = workspace
	local board: Board = {
		model = model,
		tiles = tiles,
		token = nil :: any,
		tokenBase = nil :: any,
		world = function(q: number, r: number): Vector3
			local t = tiles[HexGrid.key(q, r)]
			local p = t.model:GetPivot().Position
			return Vector3.new(p.X, t.top, p.Z)
		end,
		key = key,
		markers = markers,
		route = route,
		fog = fog,
		labels = labels,
	}
	return board
end

-- Clears the clouds within `radius` hexes of (q, r) (fading them unless `instant`). Returns the
-- keys of the hexes cleared now.
function TravelBoard.Reveal(board: Board, q: number, r: number, radius: number, instant: boolean?): { string }
	local cleared = {}
	for k, m in board.fog do
		local t = board.tiles[k]
		if t and HexGrid.distance(q, r, t.q, t.r) <= radius then
			board.fog[k] = nil
			if board.labels[k] then
				board.labels[k].Enabled = true
			end
			table.insert(cleared, k)
			if instant then
				m:Destroy()
			else
				task.spawn(function()
					for a = 1, 10 do
						for _, p in m:GetChildren() do
							if p:IsA("BasePart") then
								p.Transparency = a / 10
								p.Size *= 1.03
							end
						end
						task.wait(0.05)
					end
					m:Destroy()
				end)
			end
		end
	end
	return cleared
end

-- Clears one hex's cloud at once (one seen before, by its key).
function TravelBoard.Clear(board: Board, key: string)
	if board.labels[key] then
		board.labels[key].Enabled = true
	end
	local m = board.fog[key]
	if m then
		board.fog[key] = nil
		m:Destroy()
	end
end

-- The party's piece: a wooden base with a gold rim carrying miniatures (built by `build`, one per
-- look, plus Corvin dressed by `dress`), welded so moving the base moves them all.
function TravelBoard.Token(board: Board, looks: { any }, guideLook: any, build: (any, CFrame, Instance) -> Model?, dress: (Model) -> (), at: Vector3): Model
	local token = Instance.new("Model")
	token.Name = "PartyToken"
	local base = part(token, Vector3.new(0.4, 3.6, 3.6), CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(96, 62, 38), Enum.Material.Wood, Enum.PartType.Cylinder)
	base.Name = "Base"
	local rim = part(token, Vector3.new(0.25, 3.8, 3.8), CFrame.new(at + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(206, 164, 80), Enum.Material.Metal, Enum.PartType.Cylinder)
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = rim
	w.Parent = rim
	rim.Anchored = false
	token.PrimaryPart = base
	token.Parent = board.model
	local SCALE = 0.38
	local spots = { Vector3.new(-0.75, 0, 0.6), Vector3.new(0.75, 0, 0.6), Vector3.new(-0.75, 0, -0.6), Vector3.new(0.75, 0, -0.6), Vector3.new(0, 0, -1.2) }
	local all = table.clone(looks)
	table.insert(all, guideLook)
	for i, look in all do
		if i > #spots then
			break
		end
		local feet = at + Vector3.new(0, 0.4, 0) + spots[i]
		local figure = build(look, CFrame.new(feet + Vector3.new(0, 3, 0)), token)
		if figure then
			figure:ScaleTo(figure:GetScale() * SCALE)
			local root = figure:FindFirstChild("HumanoidRootPart") :: BasePart
			-- facing the camera (south, +Z)
			local target = CFrame.lookAt(feet + Vector3.new(0, 3 * figure:GetScale(), 0), feet + Vector3.new(0, 3 * figure:GetScale(), 5))
			figure:PivotTo(target * root.CFrame:ToObjectSpace(figure:GetPivot()))
			if look == guideLook then
				dress(figure)
			end
			local humanoid = figure:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.PlatformStand = true
				humanoid.EvaluateStateMachine = false
			end
			for _, p in figure:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide = false
					p.CanQuery = false
					p.Massless = true
				end
			end
			root.Anchored = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = base
			weld.Part1 = root
			weld.Parent = root
		end
	end
	board.token = token
	board.tokenBase = base
	return token
end

return TravelBoard
