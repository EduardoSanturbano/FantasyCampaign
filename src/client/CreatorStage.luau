--!strict
-- The character creator's scene: one simple set per race, built on this client only (not
-- replicated), far from the map, plus the race's light. The character stands at `origin` facing
-- -Z, toward the camera; the set fills the view behind and around it (the camera never turns:
-- dragging turns the character).
-- Depth comes from FOG, not from big models: a few simple pieces near the character, more of them
-- fading into the fog behind, and a far "dome" of walls the fog paints entirely in the race's
-- color, so the horizon and the sky are one colored haze and nothing of the map or the void
-- shows. (The place's Atmosphere and skybox ignore this and are set aside while the stage is up;
-- the Atmosphere also thins out with altitude, so it could not do this job.)
--
--   Human       open field in a warm haze: wooden fences, hay, a dirt track
--   Elf         misty grove at dawn: tall trunks, ferns, pale green-silver mist
--   Dwarf       mountain hall: rock walls, stone pillars, a forge glowing to the side
--   Dragonborn  volcanic crag at dusk: basalt spires, lava cracks, red haze
--   Celestial   marble terrace above the clouds: columns, a sea of clouds, bright pale sky

local Lighting = game:GetService("Lighting")

local CreatorStage = {}

local ORIGIN = Vector3.new(0, 20, 3400) -- far from the map (the baseplate ends at 1024)
local DOME = 520 -- distance of the fogged walls around the stage (past every fog end)

export type Stage = { origin: CFrame, destroy: () -> () }

type Builder = {
	part: (size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?) -> BasePart,
	wedge: (size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?) -> BasePart,
	light: (at: Vector3, color: Color3, brightness: number, range: number) -> PointLight,
	rng: Random,
}

-- Positions below are relative to the character's feet (x right as seen by the camera is -X,
-- +Z is behind the character, away from the camera).
local function at(x: number, y: number, z: number, yaw: number?): CFrame
	return CFrame.new(ORIGIN + Vector3.new(x, y, z)) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

-- Spots on an arc behind and beside the character: `count` places between `from` and `to`
-- degrees (0 = straight behind), at `radius` (+- jitter).
local function arc(b: Builder, count: number, from: number, to: number, radius: number, jitter: number): { Vector3 }
	local spots = {}
	for i = 1, count do
		local t = if count == 1 then 0.5 else (i - 1) / (count - 1)
		local angle = math.rad(from + (to - from) * t + b.rng:NextNumber(-4, 4))
		local r = radius + b.rng:NextNumber(-jitter, jitter)
		table.insert(spots, Vector3.new(math.sin(angle) * r, 0, math.cos(angle) * r))
	end
	return spots
end

local function cframeAt(p: Vector3, y: number, yaw: number?): CFrame
	return at(p.X, y, p.Z, yaw)
end

-- Faces the camera side: a house or a spire on the arc turns its front toward the character.
local function facingCenter(p: Vector3): number
	-- LookVector of Angles(0, yaw, 0) is (-sin yaw, 0, -cos yaw); it must point from p to the centre
	return math.deg(math.atan2(p.X, p.Z))
end

local SETS: { [string]: (b: Builder) -> () } = {}

SETS.Human = function(b)
	local wood, old = Color3.fromRGB(120, 92, 62), Color3.fromRGB(96, 78, 58)
	b.part(Vector3.new(1100, 2, 1100), at(0, -1, 0), Color3.fromRGB(116, 128, 70), Enum.Material.Grass)
	-- a dirt track crossing behind the character, running off into the haze both ways
	b.part(Vector3.new(400, 0.2, 7), at(0, 0.02, 12, 8), Color3.fromRGB(112, 86, 60), Enum.Material.Mud)
	-- fences: posts and two rails, in runs that fade into the fog one behind another
	local function fence(from: Vector3, to: Vector3)
		local dir = to - from
		local len = dir.Magnitude
		local yaw = math.deg(math.atan2(-dir.X, -dir.Z))
		local posts = math.max(2, math.floor(len / 6) + 1)
		for i = 0, posts - 1 do
			local p = from + dir * (i / (posts - 1))
			b.part(Vector3.new(0.6, 3.6, 0.6), at(p.X, 1.8, p.Z, yaw + b.rng:NextNumber(-4, 4)), old, Enum.Material.Wood)
		end
		local mid = (from + to) / 2
		for _, h in { 1.3, 2.7 } do
			b.part(Vector3.new(0.35, 0.45, len), at(mid.X, h + b.rng:NextNumber(-0.1, 0.1), mid.Z, yaw), wood, Enum.Material.Wood)
		end
	end
	fence(Vector3.new(-40, 0, 20), Vector3.new(30, 0, 22))
	fence(Vector3.new(30, 0, 22), Vector3.new(60, 0, -10))
	fence(Vector3.new(-40, 0, 20), Vector3.new(-70, 0, -8))
	fence(Vector3.new(-90, 0, 70), Vector3.new(20, 0, 80))
	fence(Vector3.new(40, 0, 90), Vector3.new(150, 0, 60))
	fence(Vector3.new(-200, 0, 150), Vector3.new(-60, 0, 170))
	fence(Vector3.new(80, 0, 190), Vector3.new(220, 0, 160))
	-- hay bales and a few bushes scattered in the field
	for _, p in arc(b, 7, -120, 120, 26, 10) do
		b.part(Vector3.new(4, 3, 3), cframeAt(p, 1.5, b.rng:NextNumber(0, 180)), Color3.fromRGB(170, 140, 80), Enum.Material.Grass)
	end
	for _, p in arc(b, 12, -150, 150, 70, 40) do
		local s = b.rng:NextNumber(3, 6)
		b.part(Vector3.new(s * 1.4, s, s * 1.2), cframeAt(p, s / 2 - 0.5, b.rng:NextNumber(0, 360)), Color3.fromRGB(84, 100, 56), Enum.Material.LeafyGrass)
	end
	-- a lone tree and a far row of trees, just silhouettes in the haze
	for _, spec in { { Vector3.new(-26, 0, 34), 1 }, { Vector3.new(120, 0, 240), 1.4 }, { Vector3.new(-150, 0, 260), 1.6 },
		{ Vector3.new(10, 0, 300), 1.5 }, { Vector3.new(220, 0, 320), 1.8 }, { Vector3.new(-280, 0, 330), 1.8 } } do
		local p, k = spec[1], spec[2]
		b.part(Vector3.new(1.6, 12, 1.6) * k, cframeAt(p, 6 * k), Color3.fromRGB(80, 62, 46), Enum.Material.Wood)
		b.part(Vector3.new(11, 8, 10) * k, cframeAt(p, 14 * k, b.rng:NextNumber(0, 90)), Color3.fromRGB(78, 100, 54), Enum.Material.LeafyGrass)
		b.part(Vector3.new(8, 6, 8) * k, cframeAt(p, 18.5 * k, b.rng:NextNumber(0, 90)), Color3.fromRGB(88, 110, 60), Enum.Material.LeafyGrass)
	end
end

SETS.Elf = function(b)
	local bark, moss = Color3.fromRGB(86, 80, 70), Color3.fromRGB(70, 96, 62)
	b.part(Vector3.new(700, 2, 700), at(0, -1, 0), Color3.fromRGB(62, 84, 58), Enum.Material.Grass)
	-- tall trunks in rings, nearer ones thicker; canopies are lost in the mist above
	for ring, spec in { { 7, 20, 3.2 }, { 11, 38, 4.2 }, { 15, 62, 5 } } do
		for _, p in arc(b, spec[1], -150, 150, spec[2], 6) do
			local r = spec[3] * b.rng:NextNumber(0.75, 1.15)
			local trunk = b.part(Vector3.new(90, r, r), cframeAt(p, 45) * CFrame.Angles(0, 0, math.rad(90)), bark, Enum.Material.Wood, Enum.PartType.Cylinder)
			trunk.Color = bark:Lerp(moss, b.rng:NextNumber(0, 0.35))
			-- roots spreading at the foot
			for k = 1, 3 do
				local a = math.rad(k * 120 + b.rng:NextNumber(-20, 20))
				b.wedge(Vector3.new(r * 0.5, r * 0.9, r * 1.4), cframeAt(p + Vector3.new(math.sin(a) * r * 0.6, 0, math.cos(a) * r * 0.6), r * 0.45, math.deg(a)), trunk.Color, Enum.Material.Wood)
			end
			-- a few tilted leaf clusters high on the trunk, fading into the mist
			for k = 1, 3 do
				local s = r * b.rng:NextNumber(1.6, 2.4)
				local off = Vector3.new(b.rng:NextNumber(-1, 1), 0, b.rng:NextNumber(-1, 1)) * r * 1.2
				b.part(Vector3.new(s * 1.6, s * 0.7, s * 1.3), cframeAt(p + off, b.rng:NextNumber(16, 34), b.rng:NextNumber(0, 360))
					* CFrame.Angles(math.rad(b.rng:NextNumber(-25, 25)), 0, math.rad(b.rng:NextNumber(-25, 25))),
					Color3.fromRGB(72, 104, 70):Lerp(Color3.fromRGB(150, 170, 120), b.rng:NextNumber(0, 0.3)), Enum.Material.LeafyGrass)
			end
		end
	end
	-- ferns: a few thin fronds fanning out from one spot, around the clearing
	for _, p in arc(b, 16, -165, 165, 12, 4) do
		local yaw0 = b.rng:NextNumber(0, 360)
		for k = 0, 4 do
			local len = b.rng:NextNumber(1.6, 2.6)
			b.part(Vector3.new(0.5, 0.12, len), cframeAt(p, 0.4, yaw0 + k * 72) * CFrame.new(0, 0, -len / 2) * CFrame.Angles(math.rad(28), 0, 0),
				Color3.fromRGB(78, 116, 66), Enum.Material.LeafyGrass)
		end
	end
	-- mossy stones, low and flat
	for _, p in arc(b, 5, -120, 120, 9, 2) do
		local s = b.rng:NextNumber(0.8, 1.4)
		b.part(Vector3.new(s * 1.6, s * 0.6, s * 1.2), cframeAt(p, s * 0.25, b.rng:NextNumber(0, 360)), Color3.fromRGB(112, 120, 108), Enum.Material.Slate)
	end
	-- faint glowing motes of light among the trees
	for _, p in arc(b, 6, -100, 100, 16, 5) do
		b.part(Vector3.new(0.35, 0.35, 0.35), cframeAt(p, b.rng:NextNumber(3, 9)), Color3.fromRGB(210, 240, 200), Enum.Material.Neon)
	end
end

SETS.Dwarf = function(b)
	local rock, dark = Color3.fromRGB(96, 88, 82), Color3.fromRGB(58, 52, 48)
	b.part(Vector3.new(300, 2, 300), at(0, -1, 0), Color3.fromRGB(78, 72, 66), Enum.Material.Slate)
	-- the hall: rough rock walls in a ring and a low ceiling lost in darkness
	for _, p in arc(b, 16, -175, 175, 42, 3) do
		local h = b.rng:NextNumber(50, 70)
		b.part(Vector3.new(b.rng:NextNumber(14, 20), h, 10), cframeAt(p, h / 2, facingCenter(p)), rock:Lerp(dark, b.rng:NextNumber(0, 0.6)), Enum.Material.Rock)
	end
	b.part(Vector3.new(120, 4, 120), at(0, 44, 0), dark, Enum.Material.Rock)
	-- carved square pillars with wide bases and capitals
	for _, p in arc(b, 6, -120, 120, 22, 1) do
		local base = cframeAt(p, 0, facingCenter(p))
		b.part(Vector3.new(4.6, 2, 4.6), base * CFrame.new(0, 1, 0), dark, Enum.Material.Slate)
		b.part(Vector3.new(3.4, 40, 3.4), base * CFrame.new(0, 22, 0), rock, Enum.Material.Slate)
		b.part(Vector3.new(4.6, 2, 4.6), base * CFrame.new(0, 26, 0), dark, Enum.Material.Slate)
	end
	-- the forge behind: a stone hearth with a glowing mouth, an anvil and a warm light
	local forge = at(-13, 0, 16, -35) -- to one side, so the character never hides it
	b.part(Vector3.new(10, 8, 6), forge * CFrame.new(0, 4, 0), dark, Enum.Material.Brick)
	b.part(Vector3.new(5, 3, 1), forge * CFrame.new(0, 3, -3), Color3.fromRGB(190, 70, 20), Enum.Material.Neon)
	b.part(Vector3.new(6, 16, 4), forge * CFrame.new(0, 16, 1), dark, Enum.Material.Brick)
	b.light((forge * CFrame.new(0, 4, -5)).Position, Color3.fromRGB(255, 130, 60), 1.2, 26)
	local anvil = at(-6, 0, 10, 20)
	b.part(Vector3.new(1.4, 2, 1.4), anvil * CFrame.new(0, 1, 0), dark, Enum.Material.Metal)
	b.part(Vector3.new(3, 0.9, 1.3), anvil * CFrame.new(0, 2.4, 0), Color3.fromRGB(70, 70, 74), Enum.Material.Metal)
	-- braziers along the walls
	for _, p in arc(b, 4, -100, 100, 30, 1) do
		b.part(Vector3.new(2, 3, 2), cframeAt(p, 1.5), dark, Enum.Material.Metal)
		b.part(Vector3.new(1.4, 0.8, 1.4), cframeAt(p, 3.4), Color3.fromRGB(200, 90, 30), Enum.Material.Neon)
		b.light(ORIGIN + p + Vector3.new(0, 4.5, 0), Color3.fromRGB(255, 150, 70), 0.6, 18)
	end
	-- a warm key light from the camera side so the character reads in the dark hall
	b.light(ORIGIN + Vector3.new(0, 7, -8), Color3.fromRGB(255, 214, 170), 0.5, 16)
end

SETS.Dragonborn = function(b)
	local basalt = Color3.fromRGB(72, 58, 54)
	b.part(Vector3.new(1100, 2, 1100), at(0, -1, 0), Color3.fromRGB(86, 70, 62), Enum.Material.Basalt)
	-- lava cracks across the ground, glowing
	for i = 1, 9 do
		local a = math.rad(b.rng:NextNumber(-150, 150))
		local r = b.rng:NextNumber(8, 40)
		b.part(Vector3.new(b.rng:NextNumber(0.6, 1.4), 0.3, b.rng:NextNumber(8, 20)), at(math.sin(a) * r, 0.02, math.cos(a) * r, b.rng:NextNumber(0, 180)), Color3.fromRGB(255, 90, 30), Enum.Material.Neon)
	end
	-- jagged basalt spires: near ones short, far ones towering
	for ring, spec in { { 9, 26, 6, 13 }, { 13, 50, 18, 36 }, { 15, 90, 34, 70 } } do
		for _, p in arc(b, spec[1], -160, 160, spec[2], 6) do
			local h = b.rng:NextNumber(spec[3], spec[4])
			local w = h * b.rng:NextNumber(0.25, 0.4)
			local base = cframeAt(p, 0, b.rng:NextNumber(0, 360))
			b.part(Vector3.new(w, h * 0.6, w), base * CFrame.new(0, h * 0.3, 0), basalt, Enum.Material.Basalt)
			b.wedge(Vector3.new(w, h * 0.4, w), base * CFrame.new(0, h * 0.8, 0), basalt, Enum.Material.Basalt)
			if ring == 1 then
				b.part(Vector3.new(w * 0.15, h * 0.5, w * 0.15), base * CFrame.new(w * 0.5, h * 0.25, 0), Color3.fromRGB(255, 80, 20), Enum.Material.Neon)
			end
		end
	end
	-- a glow from below the horizon behind, like a lava river
	b.light(ORIGIN + Vector3.new(0, 3, 20), Color3.fromRGB(255, 90, 40), 1.2, 34)
	b.light(ORIGIN + Vector3.new(0, 7, -8), Color3.fromRGB(255, 200, 160), 0.5, 16)
end

SETS.Celestial = function(b)
	local marble, gold = Color3.fromRGB(246, 236, 214), Color3.fromRGB(214, 176, 96)
	-- the terrace, its gold border (Limestone: the Marble texture reads as ice in this light) and a sea of clouds below it
	b.part(Vector3.new(36, 2, 36), at(0, -1, 4), Color3.fromRGB(226, 212, 186), Enum.Material.Limestone)
	b.part(Vector3.new(37, 0.6, 37), at(0, -1.9, 4), gold, Enum.Material.Metal)
	-- the sea of clouds: puffs rising to the terrace's edge near it, a rolling floor far away
	for _, p in arc(b, 22, -180, 180, 34, 8) do
		local s = b.rng:NextNumber(12, 20)
		b.part(Vector3.new(s * 1.5, s * 0.55, s), cframeAt(p, b.rng:NextNumber(-5, -1), b.rng:NextNumber(0, 360)), Color3.fromRGB(255, 250, 240), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	for _, p in arc(b, 46, -180, 180, 120, 75) do
		local s = b.rng:NextNumber(30, 60)
		b.part(Vector3.new(s * 1.6, s * 0.45, s), cframeAt(p, b.rng:NextNumber(-8, -2), b.rng:NextNumber(0, 360)), Color3.fromRGB(252, 248, 240), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	-- a half circle of square columns behind, with gold capitals and a lintel ring
	for _, p in arc(b, 7, -80, 80, 15, 0) do
		local base = cframeAt(p, 0, facingCenter(p))
		b.part(Vector3.new(3, 1.2, 3), base * CFrame.new(0, 0.6, 0), marble, Enum.Material.Limestone)
		b.part(Vector3.new(2, 20, 2), base * CFrame.new(0, 11, 0), marble, Enum.Material.Limestone)
		b.part(Vector3.new(3, 1.2, 3), base * CFrame.new(0, 21.6, 0), gold, Enum.Material.Metal)
		b.part(Vector3.new(7, 1.2, 3), base * CFrame.new(0, 22.8, 0), marble, Enum.Material.Limestone)
	end
	-- floating motes of light
	for _, p in arc(b, 10, -130, 130, 14, 6) do
		b.part(Vector3.new(0.4, 0.4, 0.4), cframeAt(p, b.rng:NextNumber(4, 16)), Color3.fromRGB(255, 240, 190), Enum.Material.Neon)
	end
end

-- Light and fog per race. PointLights are tuned in a running game: the Edit-mode viewport
-- renders them far weaker than play does.
-- Light and fog per race. The fog color is also the dome's color: the far haze and the sky.
type Mood = { lighting: { [string]: any }, fog: Color3, fogStart: number, fogEnd: number }
local MOODS: { [string]: Mood } = {
	Human = {
		lighting = { ClockTime = 16.4, Brightness = 2.4, Ambient = Color3.fromRGB(110, 98, 80), OutdoorAmbient = Color3.fromRGB(150, 132, 104), ColorShift_Top = Color3.fromRGB(255, 220, 170) },
		fog = Color3.fromRGB(226, 206, 168), fogStart = 40, fogEnd = 330,
	},
	Elf = {
		lighting = { ClockTime = 8, Brightness = 2, Ambient = Color3.fromRGB(96, 112, 104), OutdoorAmbient = Color3.fromRGB(150, 170, 160), ColorShift_Top = Color3.fromRGB(220, 240, 230) },
		fog = Color3.fromRGB(196, 214, 204), fogStart = 30, fogEnd = 220,
	},
	Dwarf = {
		lighting = { ClockTime = 0, Brightness = 0, Ambient = Color3.fromRGB(110, 88, 70), OutdoorAmbient = Color3.fromRGB(90, 72, 58), ColorShift_Top = Color3.fromRGB(0, 0, 0) },
		fog = Color3.fromRGB(40, 28, 20), fogStart = 40, fogEnd = 140,
	},
	Dragonborn = {
		lighting = { ClockTime = 17.6, Brightness = 2, Ambient = Color3.fromRGB(150, 100, 82), OutdoorAmbient = Color3.fromRGB(160, 104, 84), ColorShift_Top = Color3.fromRGB(255, 150, 110) },
		fog = Color3.fromRGB(122, 56, 40), fogStart = 30, fogEnd = 240,
	},
	Celestial = {
		lighting = { ClockTime = 15.5, Brightness = 2.2, Ambient = Color3.fromRGB(140, 132, 120), OutdoorAmbient = Color3.fromRGB(160, 154, 146), ColorShift_Top = Color3.fromRGB(255, 236, 200) },
		fog = Color3.fromRGB(170, 196, 232), fogStart = 60, fogEnd = 380,
	},
}

-- Builds the race's set and mood. Returns where the character's feet go and a destroy() that
-- removes the set and restores the Lighting and Atmosphere exactly as they were.
function CreatorStage.Build(raceId: string): Stage
	local folder = Instance.new("Folder")
	folder.Name = "CreatorStage"
	local builder: Builder
	local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): BasePart
		local p = Instance.new("Part")
		if shape then
			p.Shape = shape
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = size.Magnitude < 150
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = folder
		return p
	end
	local function wedge(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		local p = Instance.new("WedgePart")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = folder
		return p
	end
	local function light(position: Vector3, color: Color3, brightness: number, range: number): PointLight
		local holder = part(Vector3.one * 0.2, CFrame.new(position), color)
		holder.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color = color
		l.Brightness = brightness
		l.Range = range
		l.Parent = holder
		return l
	end
	builder = { part = part, wedge = wedge, light = light, rng = Random.new(7) }
	local set = SETS[raceId] or SETS.Human
	set(builder)
	-- the ground under the feet must hold the character (the creator anchors it anyway)
	local floor = part(Vector3.new(8, 1, 8), at(0, -0.5, 0), Color3.new(), Enum.Material.SmoothPlastic)
	floor.Transparency = 1
	floor.CanCollide = true

	local mood = MOODS[raceId] or MOODS.Human
	-- the dome: a floor-to-sky ring of walls and a lid past the fog's end, painted by the fog
	for _, wall in {
		{ Vector3.new(DOME * 2, 900, 10), Vector3.new(0, 0, DOME) },
		{ Vector3.new(DOME * 2, 900, 10), Vector3.new(0, 0, -DOME) },
		{ Vector3.new(10, 900, DOME * 2), Vector3.new(DOME, 0, 0) },
		{ Vector3.new(10, 900, DOME * 2), Vector3.new(-DOME, 0, 0) },
		{ Vector3.new(DOME * 2, 10, DOME * 2), Vector3.new(0, 440, 0) },
	} do
		local p = part(wall[1], CFrame.new(ORIGIN + wall[2]), mood.fog, Enum.Material.SmoothPlastic)
		p.CastShadow = false
	end
	local saved: { [string]: any } = {}
	local settings = table.clone(mood.lighting)
	settings.FogColor, settings.FogStart, settings.FogEnd = mood.fog, mood.fogStart, mood.fogEnd
	for key, value in settings do
		saved[key] = (Lighting :: any)[key]
		;(Lighting :: any)[key] = value
	end
	-- classic fog only works without an Atmosphere; the skybox is hidden by the dome anyway, but
	-- set aside too so no seam of it ever shows
	local setAside: { Instance } = {}
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("Sky") then
			table.insert(setAside, child)
			child.Parent = nil
		end
	end
	folder.Parent = workspace

	return {
		origin = CFrame.new(ORIGIN),
		destroy = function()
			for key, value in saved do
				(Lighting :: any)[key] = value
			end
			for _, child in setAside do
				child.Parent = Lighting
			end
			folder:Destroy()
		end,
	}
end

return CreatorStage
