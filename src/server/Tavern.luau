--!strict
-- The tavern where parties gather (the lobby, and the first scene of the campaign): a long hall
-- with the bar and its four stools in front, tables with benches and chairs, a fireplace, a
-- staircase, chandeliers, the door the guide will come through, and NPCs (patrons at the tables,
-- the barkeep behind the counter). The room shell, the counter and the stools are simple parts
-- built here; the furniture are Blender models (art/tavern/props.py) imported into
-- ServerStorage/TavernProps/<Prop> (pivot = the prop's feet, LookVector = its front). Each party
-- gets its own copy, far from the map, so parties never share stools.
--
-- Tavern space: the floor's centre at the origin, the counter along X with the stools in front
-- of it (+Z side), characters on the stools face -Z (the counter) with their backs to the camera.
-- Stool 1 is the one nearest the camera (on the right of the screen), the leader's.

local Tavern = {}

Tavern.STOOLS = 4
local STOOL_X = { 4.8, 1.6, -1.6, -4.8 }
local STOOL_Z = 0.6
local SEAT_TOP = 2.6
local BAR_FLOOR = 1.4 -- the raised floor behind the counter
-- The fixed camera: behind the stools, a little to the right and not too high, so the four
-- party members read side by side across the middle of the screen, the tables behind them.
Tavern.CAMERA = CFrame.lookAt(Vector3.new(3.5, 6.2, 11.5), Vector3.new(-1, 3.6, -1.5))

local WOOD = Color3.fromRGB(110, 74, 46)
local DARK = Color3.fromRGB(72, 46, 30)
local PLANK = Color3.fromRGB(132, 92, 58)
local WALL = Color3.fromRGB(150, 118, 86)

type Kit = {
	box: (name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, collide: boolean?) -> BasePart,
	cyl: (name: string, height: number, diameter: number, at: CFrame, color: Color3, material: Enum.Material?) -> BasePart,
}

-- The hall: x -40..14, z -7..26, 16 high. The camera (behind the stools, on the right) looks
-- toward -X/-Z, so the furnished part of the hall is at negative X.
local function walls(k: Kit)
	k.box("Floor", Vector3.new(54, 1, 33), CFrame.new(-13, -0.5, 9.5), PLANK, Enum.Material.WoodPlanks, true)
	k.box("BackWall", Vector3.new(54, 16, 1), CFrame.new(-13, 8, -7.5), WALL, Enum.Material.Plaster)
	k.box("LeftWall", Vector3.new(1, 16, 33), CFrame.new(-40.5, 8, 9.5), WALL, Enum.Material.Plaster)
	k.box("RightWall", Vector3.new(1, 16, 33), CFrame.new(14.5, 8, 9.5), WALL, Enum.Material.Plaster)
	k.box("FrontWall", Vector3.new(54, 16, 1), CFrame.new(-13, 8, 26.5), WALL, Enum.Material.Plaster)
	k.box("Ceiling", Vector3.new(54, 1, 33), CFrame.new(-13, 16.5, 9.5), DARK, Enum.Material.WoodPlanks)
	-- timber frame: beams across the ceiling, posts along the walls, a dark wainscot
	for i, z in { -3, 3, 9, 15, 21 } do
		k.box("Beam" .. i, Vector3.new(54, 0.9, 0.9), CFrame.new(-13, 15.6, z), DARK, Enum.Material.Wood)
	end
	for i, x in { -39.5, -27, -14, 13.5 } do
		k.box("Post" .. i, Vector3.new(1, 16, 1), CFrame.new(x, 8, -6.6), DARK, Enum.Material.Wood)
	end
	for i, z in { 3, 15, 25.5 } do
		k.box("PostL" .. i, Vector3.new(1, 16, 1), CFrame.new(-39.6, 8, z), DARK, Enum.Material.Wood)
	end
	k.box("Wainscot", Vector3.new(54, 2.6, 0.3), CFrame.new(-13, 1.3, -6.9), DARK, Enum.Material.WoodPlanks)
	k.box("WainscotL", Vector3.new(0.3, 2.6, 33), CFrame.new(-39.9, 1.3, 9.5), DARK, Enum.Material.WoodPlanks)
	-- a landing at the top of the stairs, along the left wall
	k.box("Landing", Vector3.new(6, 0.6, 7), CFrame.new(-37, 8.1, 7.5), DARK, Enum.Material.WoodPlanks)
	k.box("LandingBeam", Vector3.new(0.6, 8, 0.6), CFrame.new(-34.3, 4, 4.3), DARK, Enum.Material.Wood)
end

local function counter(k: Kit)
	-- the bar: a panelled body with a recess for the knees and a thick top overhanging it
	k.box("CounterBody", Vector3.new(16, 3.8, 1.6), CFrame.new(-1, 1.9, -2.6), WOOD, Enum.Material.WoodPlanks, true)
	k.box("CounterTop", Vector3.new(16.6, 0.4, 2.6), CFrame.new(-1, 4, -2.3), DARK, Enum.Material.Wood, true)
	k.box("CounterFoot", Vector3.new(16.2, 0.4, 0.3), CFrame.new(-1, 0.6, -1.7), DARK, Enum.Material.Wood)
	for i, x in { -8, -4, 0, 4 } do
		k.box("Panel" .. i, Vector3.new(0.25, 3.2, 0.2), CFrame.new(x + 1, 2, -1.75), DARK, Enum.Material.Wood)
	end
	-- a raised floor behind the counter, so the barkeep stands above it (the counter is high
	-- for the stools)
	k.box("BarFloor", Vector3.new(16, BAR_FLOOR, 3.6), CFrame.new(-1, BAR_FLOOR / 2, -5.2), PLANK, Enum.Material.WoodPlanks, true)
end

local function shelves(k: Kit)
	-- two long shelves on the back wall, bottles and mugs on them
	local colors = {
		Color3.fromRGB(110, 60, 130), Color3.fromRGB(60, 120, 70), Color3.fromRGB(140, 70, 40),
		Color3.fromRGB(70, 90, 130), Color3.fromRGB(120, 110, 60),
	}
	local rng = Random.new(3)
	for row, y in { 5.6, 7.4 } do
		k.box("Shelf" .. row, Vector3.new(15, 0.25, 1.1), CFrame.new(-1, y, -5.4), DARK, Enum.Material.Wood)
		for _, sx in { -8, 6 } do
			k.box("Bracket", Vector3.new(0.25, 0.7, 1), CFrame.new(sx, y - 0.45, -5.45), DARK, Enum.Material.Wood)
		end
		local x = -7.6
		while x < 5.8 do
			if rng:NextNumber() < 0.75 then
				local h = rng:NextNumber(0.8, 1.3)
				local c = colors[rng:NextInteger(1, #colors)]
				k.cyl("Bottle", h, 0.45, CFrame.new(x, y + 0.12 + h / 2, -5.4) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Glass)
				k.cyl("Neck", 0.4, 0.18, CFrame.new(x, y + 0.12 + h + 0.2, -5.4) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Glass)
			else
				k.cyl("Cup", 0.55, 0.45, CFrame.new(x, y + 0.4, -5.4) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 112, 70), Enum.Material.Wood)
			end
			x += rng:NextNumber(0.7, 1.3)
		end
	end
end

local function noticeBoard(k: Kit)
	-- the board on the back wall, between the bar and the door, papers pinned to it
	local at = CFrame.new(-12.5, 6, -6.85)
	k.box("Board", Vector3.new(4.2, 3.2, 0.2), at, DARK, Enum.Material.Wood)
	-- the board faces +Z (into the room)
	k.box("BoardFrame", Vector3.new(4.6, 3.6, 0.12), at * CFrame.new(0, 0, -0.12), Color3.fromRGB(56, 36, 24), Enum.Material.Wood)
	local rng = Random.new(5)
	for i = 1, 5 do
		local paper = k.box("Paper" .. i, Vector3.new(rng:NextNumber(0.8, 1.1), rng:NextNumber(0.9, 1.2), 0.05),
			at * CFrame.new(-1.4 + (i - 1) * 0.7, rng:NextNumber(-0.7, 0.7), 0.13) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-8, 8))),
			Color3.fromRGB(226, 210, 172), Enum.Material.Fabric)
		paper.CastShadow = false
	end
end

local function light(part: BasePart, color: Color3, brightness: number, range: number, shadows: boolean?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = shadows == true
	l.Parent = part
end

-- Lanterns over the counter (tuned in play: PointLights look much stronger in a running game
-- than in the Edit viewport).
local function lights(k: Kit)
	for i, x in { -7, -1, 5 } do
		k.box("Chain" .. i, Vector3.new(0.1, 6, 0.1), CFrame.new(x, 12.6, -1.6), DARK, Enum.Material.Metal)
		local lamp = k.box("Lantern" .. i, Vector3.new(0.7, 0.9, 0.7), CFrame.new(x, 9.2, -1.6), Color3.fromRGB(196, 132, 70), Enum.Material.Neon)
		light(lamp, Color3.fromRGB(255, 178, 110), 0.8, 16, true)
	end
end

-- The furniture: Blender props cloned from ServerStorage/TavernProps. Yaw is in degrees; yaw 0
-- faces -Z (toward the back wall), 180 faces +Z (the camera side), 90 faces -X, -90 faces +X.
local TABLES = { Vector3.new(-17, 0, 3), Vector3.new(-29, 0, 0.5), Vector3.new(-23, 0, 13) }
local PROPS: { { any } } = {
	{ "Door", -24, 0, -6.9, 0 },
	{ "Window", -17, 4, -6.8, 180 }, -- sill inside
	{ "Window", -33, 4, -6.8, 180 },
	{ "Window", -39.8, 4, 19, -90 },
	{ "Fireplace", -38.6, 0, 0.5, -90 },
	{ "Rug", -36, 0, 0.5, 90 },
	{ "Rug", -19, 0, 8, 0 },
	{ "Stairs", -37, 0, 24, 180 }, -- rises toward -Z to the landing
	-- by the bar: barrels, a keg on the back counter, crates and sacks
	{ "Barrel", -10.6, 0, -5.2, 0 },
	{ "Barrel", -12.9, 0, -5.4, 30 },
	{ "Barrel", -11.6, 3.1, -5.3, 10 },
	{ "Keg", 4.5, 1.4, -5.4, 180 },
	{ "Keg", -6.5, 1.4, -5.4, 180 },
	{ "Crate", -31.5, 0, -5.4, 10 },
	{ "Crate", -31.3, 2.2, -5.5, -5 },
	{ "Sack", -29.4, 0, -5.6, 0 },
	{ "Sack", -33.6, 0, -4.8, 40 },
	{ "Crate", 10.5, 0, -5.4, 0 },
	-- chandeliers hang from the ceiling over the tables
	{ "Chandelier", -17, 16, 3, 0 },
	{ "Chandelier", -29, 16, 0.5, 0 },
	{ "Chandelier", -23, 16, 13, 0 },
}
local SEAT_BENCH = 1.9 -- top of a bench seat
local SEAT_CHAIR = 1.875

local function furnish(model: Model, origin: CFrame)
	local library = game:GetService("ServerStorage"):FindFirstChild("TavernProps")
	if not library then
		warn("[Tavern] ServerStorage/TavernProps is missing (art/tavern/import_props.luau)")
		return
	end
	local function put(name: string, x: number, y: number, z: number, yaw: number)
		local template = library:FindFirstChild(name)
		if not template then
			return
		end
		local copy = template:Clone() :: Model
		copy:PivotTo(origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0))
		copy.Parent = model
		return copy
	end
	for _, spec in PROPS do
		local copy = put(spec[1], spec[2], spec[3], spec[4], spec[5])
		if copy and spec[1] == "Door" then
			-- the doorway: a plane of light just behind the leaf, shown while it is open, so the
			-- open door leads somewhere instead of onto the plaster of the back wall
			local glow = Instance.new("Part")
			glow.Name = "Light"
			glow.Anchored = true
			glow.CanCollide = false
			glow.CanQuery = false
			glow.CanTouch = false
			glow.CastShadow = false
			glow.Material = Enum.Material.Neon
			glow.Color = Color3.fromRGB(255, 226, 178)
			glow.Transparency = 1 -- lit by the cutscene "door" step while the door is open
			glow.Size = Vector3.new(4.9, 7.95, 0.05)
			glow.CFrame = origin * CFrame.new(spec[2], spec[3] + 3.99, spec[4] - 0.08)
			glow.Parent = copy
		elseif copy and spec[1] == "Chandelier" then
			local wheel = Instance.new("Part")
			wheel.Name = "Glow"
			wheel.Anchored = true
			wheel.CanCollide = false
			wheel.Transparency = 1
			wheel.Size = Vector3.one * 0.2
			wheel.CFrame = origin * CFrame.new(spec[2], spec[3] - 5.4, spec[4])
			light(wheel, Color3.fromRGB(255, 184, 112), 0.9, 22, true)
			wheel.Parent = copy
		elseif copy and spec[1] == "Fireplace" then
			local fire = Instance.new("Part")
			fire.Name = "Fire"
			fire.Anchored = true
			fire.CanCollide = false
			fire.Transparency = 1
			fire.Size = Vector3.one * 0.2
			fire.CFrame = origin * CFrame.new(spec[2] + 1.2, 1.2, spec[4])
			light(fire, Color3.fromRGB(255, 120, 50), 1.6, 26, true)
			local flames = Instance.new("Fire")
			flames.Size = 4
			flames.Heat = 6
			flames.Color = Color3.fromRGB(255, 120, 40)
			flames.SecondaryColor = Color3.fromRGB(255, 200, 80)
			flames.Parent = fire
			fire.Parent = copy
		end
	end
	-- each table: benches along both long sides, a chair at each end, things on top
	for i, t in TABLES do
		put("Table", t.X, 0, t.Z, 0)
		put("Bench", t.X, 0, t.Z + 2.7, 0)
		put("Bench", t.X, 0, t.Z - 2.7, 180)
		put("Chair", t.X + 4.3, 0, t.Z, 90)
		put("Chair", t.X - 4.3, 0, t.Z, -90)
		put("Candle", t.X, 3.02, t.Z, 0)
		put("Tankard", t.X - 1.6, 3.02, t.Z + 0.9, 20 * i)
		put("Tankard", t.X + 1.2, 3.02, t.Z - 1.0, -30 * i)
		put("Meal", t.X + 1.9, 3.02, t.Z + 0.7, 15 * i)
		if i ~= 2 then
			put("Bottles", t.X - 0.9, 3.02, t.Z - 0.6, 40 * i)
		end
	end
	-- the counter: mugs along it, bottles at the far end
	for i, x in { 4.8, -2.2, -6.8 } do
		put("Tankard", x, 4.2, -2.0 + (i % 2) * 0.2, 25 * i)
	end
	put("Bottles", -8, 4.2, -2.6, 0)
	put("Meal", 1.4, 4.2, -2.4, 30)
end

-- Patrons and the barkeep. `at` is where the figure's root goes (tavern space); seated figures
-- sit with their hips on the seat, legs forward; `scale` is the race's size for the hip height.
-- `life` is what the client animates (client/TavernLife): "sit" (drinks, talks), "barkeep"
-- (wipes the counter), "walk" (the server girl walks Tavern.WALK_PATH).
type Npc = { look: { [string]: any }, at: CFrame, pose: "sit" | "stand" | "lean", life: string? }
local function onBench(x: number, z: number, facing: number, seatTop: number): CFrame
	return CFrame.new(x, seatTop, z) * CFrame.Angles(0, math.rad(facing), 0)
end
Tavern.NPCS = {
	-- the barkeep, behind the counter, facing the room
	{ look = { race = "Human", bodyType = "Masculine", skinTone = "Tan", face = "M_Broad", hair = "BlackShort", hairColor = "SoftBlack", beard = "BraidedBeard", outfit = "M1_Worker" },
		at = CFrame.new(-2.6, 1.4, -4.3) * CFrame.Angles(0, math.pi, 0), pose = "lean", life = "barkeep" },
	-- the serving girl, walking between the bar and the tables
	{ look = { race = "Human", bodyType = "Feminine", skinTone = "Fair", face = "F_Bright", hair = "MessyBun", hairColor = "Auburn", outfit = "F3_Brawler" },
		at = CFrame.new(-10.5, 0, 4.6), pose = "stand", life = "walk" },
	-- table 1 (nearest): two on the far bench facing the camera, one with its back to it
	{ look = { race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Broad", hair = "Messy", hairColor = "Copper", beard = "BraidedBeard", outfit = "M3_Veteran" },
		at = onBench(-18.4, 3 - 2.9, 180, SEAT_BENCH), pose = "sit" },
	{ look = { race = "Human", bodyType = "Feminine", skinTone = "Fair", face = "F_Resolute", hair = "Auburn", hairColor = "Chestnut", outfit = "F2_Scout" },
		at = onBench(-15.4, 3 - 2.9, 180, SEAT_BENCH), pose = "sit" },
	{ look = { race = "Human", bodyType = "Masculine", skinTone = "Olive", face = "M_Resolute", hair = "BrownSwept", hairColor = "DarkBrown", beard = "Stubble", outfit = "M4_Pilgrim" },
		at = onBench(-16.6, 3 + 2.9, 0, SEAT_BENCH), pose = "sit" },
	-- table 2 (by the fireplace)
	{ look = { race = "Elf", bodyType = "Feminine", skinTone = "ElfPale", face = "F_Serene", hair = "BlondStraight", hairColor = "Platinum", eyeColor = "Violet", outfit = "F4_Healer" },
		at = onBench(-28, 0.5 - 2.9, 180, SEAT_BENCH), pose = "sit" },
	{ look = { race = "Dragonborn", bodyType = "Masculine", skinTone = "ScaleRed", face = "M_Stoic", hair = "BlackShort", hairColor = "SoftBlack", outfit = "M5_Woodcutter" },
		at = onBench(-30, 0.5 + 2.9, 0, SEAT_BENCH), pose = "sit" },
	-- table 3 (further back)
	{ look = { race = "Celestial", bodyType = "Feminine", skinTone = "ManaMist", face = "F_Gentle", hair = "MessyBun", hairColor = "Pearl", eyeColor = "Silver", outfit = "F1_Miller" },
		at = onBench(-21.6, 13 - 2.9, 180, SEAT_BENCH), pose = "sit" },
	{ look = { race = "Human", bodyType = "Masculine", skinTone = "Dark", face = "M_Keen", hair = "Cropped", hairColor = "Black", beard = "Goatee", outfit = "M2_Shepherd" },
		at = onBench(-27.4, 13, -90, SEAT_CHAIR) * CFrame.new(0, 0, 0.3), pose = "sit" },
	{ look = { race = "Human", bodyType = "Feminine", skinTone = "Light", face = "F_Bright", hair = "BraidBack", hairColor = "Blond", outfit = "F5_Huntress" },
		at = onBench(-24.4, 13 + 2.9, 0, SEAT_BENCH), pose = "sit" },
} :: { Npc }

-- The serving girl's walk (tavern space, feet on the floor), back and forth along the aisles
-- between the benches; she pauses at each end and in the middle.
Tavern.WALK_PATH = {
	Vector3.new(-10.5, 0, 4.6), -- near the end of the bar (clear of where the Guide stops)
	Vector3.new(-12.5, 0, 7.8),
	Vector3.new(-21, 0, 8.2), -- between tables 1 and 3
	Vector3.new(-25.5, 0, 6.8),
	Vector3.new(-31, 0, 6.6), -- by table 2 and the fireplace
}

-- Poses an R6 figure built by CharacterService.BuildFigure, whose root stands at `at` (for a
-- seated pose, `at` is the seat's top): seated figures bend at the hips, legs forward, the root
-- lifted so the hips rest on the seat; the barkeep leans on the counter with his arms forward.
function Tavern.Pose(figure: Model, pose: string, at: CFrame)
	local torso = figure:FindFirstChild("Torso")
	local root = figure:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (torso and root) then
		return
	end
	local scale = figure:GetScale()
	local function bend(joint: string, angle: number)
		local motor = torso:FindFirstChild(joint)
		if motor and motor:IsA("Motor6D") then
			motor.C0 = motor.C0 * CFrame.Angles(0, 0, angle)
		end
	end
	if pose == "sit" then
		bend("Right Hip", math.rad(90))
		bend("Left Hip", math.rad(-90))
		bend("Right Shoulder", math.rad(50))
		bend("Left Shoulder", math.rad(-50))
		-- hips on the seat: the root (torso centre) one torso-half above it, thighs half sunk
		root.CFrame = at * CFrame.new(0, 1.2 * scale, 0.25 * scale)
	elseif pose == "lean" then
		bend("Right Shoulder", math.rad(70))
		bend("Left Shoulder", math.rad(-70))
		root.CFrame = at * CFrame.new(0, 3 * scale, 0)
	else
		root.CFrame = at * CFrame.new(0, 3 * scale, 0)
	end
end

local function stools(k: Kit, model: Model)
	for i, x in STOOL_X do
		local base = CFrame.new(x, 0, STOOL_Z)
		for _, off in { Vector3.new(0.55, 0, 0.55), Vector3.new(-0.55, 0, 0.55), Vector3.new(0.55, 0, -0.55), Vector3.new(-0.55, 0, -0.55) } do
			k.box("Leg", Vector3.new(0.22, SEAT_TOP - 0.3, 0.22), base * CFrame.new(off.X, (SEAT_TOP - 0.3) / 2, off.Z), DARK, Enum.Material.Wood)
		end
		k.box("Rung", Vector3.new(1.3, 0.15, 0.15), base * CFrame.new(0, 0.8, 0.55), DARK, Enum.Material.Wood)
		local seat = Instance.new("Seat")
		seat.Name = "Stool" .. i
		seat.Anchored = true
		seat.Size = Vector3.new(1.6, 0.3, 1.6)
		-- the seat faces the counter (-Z): a Seat's sitter faces its LookVector
		seat.CFrame = base * CFrame.new(0, SEAT_TOP - 0.15, 0)
		seat.Color = WOOD
		seat.Material = Enum.Material.Wood
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.Disabled = false
		seat.Parent = model
	end
end

-- Builds a tavern with its floor centre at `origin` and returns it (not parented).
function Tavern.Build(origin: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Tavern"
	local function box(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, collide: boolean?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = collide == true
		p.CanTouch = false
		p.Size = size
		p.CFrame = origin * at
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local function cyl(name: string, height: number, diameter: number, at: CFrame, color: Color3, material: Enum.Material?): BasePart
		local p = box(name, Vector3.new(height, diameter, diameter), at, color, material)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local kit: Kit = { box = box, cyl = cyl }
	walls(kit)
	counter(kit)
	shelves(kit)
	noticeBoard(kit)
	lights(kit)
	furnish(model, origin)
	-- stools are placed relative to the origin too
	local stoolKit: Kit = { box = box, cyl = cyl }
	stools(stoolKit, model)
	for _, child in model:GetChildren() do
		if child:IsA("Seat") then
			child.CFrame = origin * child.CFrame
		end
	end
	model.WorldPivot = origin -- GetPivot() is the tavern's origin (the camera is placed from it)
	return model
end

return Tavern
