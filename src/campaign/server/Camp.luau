--!strict
-- The night camp (docs/DESIGN.md, "Viagem em tabuleiro"): when a turn on the travel board falls on
-- the night, nobody rolls; the party camps in a clearing in the woods by an old log cabin
-- (art/camp/camp.py, ServerStorage/CampProps; the trees are the combat field's), each one in a
-- corner of it, busy with something of their own (SPOTS), Corvin on watch, and a short scene plays.
-- Then it is morning. (Later: something may happen during the night.)
--
-- The clearing is built once, far from everything; the party's figures are built for each night.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Cutscene = require(script.Parent.Cutscene)
local Enemies = require(script.Parent.Enemies)

local Camp = {}

Camp.AT = CFrame.new(0, 40, 1100)

local SEAT_RADIUS = 5.2
-- the logs round the fire, by angle (0 = south, toward the way in); the north side is the cabin's
local SEATS = { math.rad(150), math.rad(215), math.rad(285) }

Camp.SHOTS = {
	-- the whole clearing: the fire in the middle, the cabin north, Corvin at its edge to the east
	wide = { from = Vector3.new(-2, 8.5, 19.5), at = Vector3.new(0.4, 1.6, -4), fov = 54 },
	fogo = { from = Vector3.new(3.6, 3, 4.2), at = Vector3.new(-4.4, 2.2, 0.6), fov = 48 },
	estrelas = { from = Vector3.new(-8.6, 5.4, 2.8), at = Vector3.new(-9.8, 0.4, -2.4), fov = 46 },
	afia = { from = Vector3.new(0.2, 2.8, 1.6), at = Vector3.new(3, 2, -4.6), fov = 48 },
	cabana = { from = Vector3.new(6.2, 3.2, -6.6), at = Vector3.new(-2.8, 2.7, -10.6), fov = 52 },
	corvin = { from = Vector3.new(15.2, 3.6, 5), at = Vector3.new(8.6, 3.3, 3), fov = 46 },
}

-- What each one does at the camp, in the order the party comes: where the root stands (camp space),
-- the way it looks, how the joints turn and what is in its hands. The joints as in
-- client/CombatAnims: rs/ls { raise, out }, rh/lh { forward, out }, neck { nod (- down), tilt, turn },
-- root { lean (- forward), tilt }. `life`: the small movement client/Ambience gives it.
type Spot = { at: Vector3, look: Vector3, body: CFrame?, pose: { [string]: { number } }, hold: string?, life: string }
local SPOTS: { Spot } = {
	-- on the west log, bent over the fire, the palms held out to it
	{
		at = Vector3.new(-5, 2.3, 1.35), look = Vector3.new(0, 0, 0), life = "aquece",
		pose = { rs = { 1.12, -0.12 }, ls = { 1.2, -0.12 }, rh = { 1.38, 0.1 }, lh = { 1.3, 0.16 }, neck = { -0.12, 0, 0 }, root = { -0.24, 0 } },
	},
	-- on a blanket by the tent, on the back, hands under the head, a knee up: counting stars
	{
		at = Vector3.new(-9.4, 0.72, -1.6), look = Vector3.new(-2, 0, 1.2), body = CFrame.Angles(math.rad(90), 0, 0), life = "deita",
		pose = { rs = { 2.75, 0.5 }, ls = { 2.75, 0.5 }, rh = { 0.05, 0.08 }, lh = { 0.6, 0.12 }, neck = { -0.25, 0, 0.1 } },
	},
	-- on the north log, a blade across the knees, the stone going along it
	{
		at = Vector3.new(2.6, 2.3, -4.5), look = Vector3.new(0.6, 0, 0.4), hold = "Adaga", life = "afia",
		pose = { rs = { 0.82, -0.5 }, ls = { 0.95, -0.52 }, rh = { 1.45, 0.14 }, lh = { 1.35, 0.2 }, neck = { -0.38, 0, 0 }, root = { -0.14, 0 } },
	},
	-- on the ground against the cabin's wall, the legs out, the arms over a raised knee
	{
		at = Vector3.new(-3.4, 1.05, -10.0), look = Vector3.new(0.5, 0, 0), life = "encosta",
		pose = { rs = { 0.95, -0.35 }, ls = { 0.35, 0.2 }, rh = { 1.95, 0.06 }, lh = { 1.5, 0.2 }, neck = { 0.06, 0.12, -0.25 }, root = { 0.16, 0.04 } },
	},
	-- by the woodpile, choosing a log for the fire
	{
		at = Vector3.new(6.2, 3, -11.6), look = Vector3.new(7.5, 0, -14), life = "encosta",
		pose = { rs = { 0.9, 0 }, ls = { 0.7, 0.1 }, rh = { 0.1, 0.05 }, lh = { -0.15, 0.08 }, neck = { -0.35, 0, 0 }, root = { -0.3, 0 } },
	},
}
-- Corvin keeps the first watch: standing at the clearing's edge, leaning on his staff, his back to
-- the light, his face to the road
local WATCH: Spot = {
	at = Vector3.new(8.6, 3, 3), look = Vector3.new(18, 0, 7), life = "vigia",
	pose = { ls = { 0.18, 0.05 }, rh = { 0.08, 0.06 }, lh = { -0.1, 0.1 }, neck = { 0.02, 0, 0.15 } },
}

local scene: Model? = nil

local function place(name: string, cf: CFrame, scale: number?, parent: Instance, folderName: string?): Model?
	local folder = ServerStorage:FindFirstChild(folderName or "CampProps")
	local template = folder and folder:FindFirstChild(name)
	if not (template and template:IsA("Model")) then
		warn(`[Camp] ServerStorage/{folderName or "CampProps"}/{name} is missing`)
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

local function seatAt(i: number): Vector3
	local a = SEATS[(i - 1) % #SEATS + 1]
	return Vector3.new(math.sin(a) * SEAT_RADIUS, 0, math.cos(a) * SEAT_RADIUS)
end

local function buildScene(): Model
	if scene then
		return scene
	end
	local o = Camp.AT
	local model = Instance.new("Model")
	model.Name = "Camp"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = o
	local ground = Instance.new("Part")
	ground.Anchored = true
	ground.Size = Vector3.new(240, 2, 240)
	ground.CFrame = o * CFrame.new(0, -1, 0)
	ground.Color = Color3.fromRGB(58, 70, 42)
	ground.Material = Enum.Material.Grass
	ground.Parent = model
	local fire = o.Position
	place("Cabin", CFrame.lookAt(o:PointToWorldSpace(Vector3.new(0, 0, -15)), fire), 1, model)
	local pit = place("FirePit", o, 1, model)
	place("Tent", CFrame.lookAt(o:PointToWorldSpace(Vector3.new(-10, 0, -5)), fire), 1, model)
	place("Woodpile", CFrame.lookAt(o:PointToWorldSpace(Vector3.new(7.5, 0, -14)), fire), 1, model)
	local lantern = place("Lantern", CFrame.lookAt(o:PointToWorldSpace(Vector3.new(4.5, 0, -10.5)), fire), 1, model)
	for _, p in (if lantern then lantern:GetDescendants() else {}) do
		if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
			p.Color = Color3.fromRGB(206, 124, 58)
		end
	end
	for i = 1, #SEATS do
		local at = o:PointToWorldSpace(seatAt(i))
		place("LogSeat", CFrame.lookAt(at, Vector3.new(fire.X, at.Y, fire.Z)), 1, model)
	end
	-- the fire itself, and its light
	if pit then
		local flame = Instance.new("Part")
		flame.Name = "Flame"
		flame.Anchored = true
		flame.CanCollide = false
		flame.Transparency = 1
		flame.Size = Vector3.new(1, 1, 1)
		flame.CFrame = o * CFrame.new(0, 0.5, 0)
		flame.Parent = model
		local f = Instance.new("Fire")
		f.Size = 3.2
		f.Heat = 6
		f.Parent = flame
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 188, 128)
		light.Range = 34
		light.Brightness = 2
		light.Shadows = true
		light.Parent = flame
	end
	-- the blanket by the tent, and a pack at its head
	local function cloth(size: Vector3, cf: CFrame, color: Color3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Size = size
		p.CFrame = o * cf
		p.Color = color
		p.Material = Enum.Material.Fabric
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = model
	end
	local bed = CFrame.lookAt(Vector3.new(-9.4, 0, -1.6), Vector3.new(-2, 0, 1.2))
	cloth(Vector3.new(3.3, 0.14, 6.6), bed * CFrame.new(0, 0.07, 0), Color3.fromRGB(112, 62, 48))
	cloth(Vector3.new(3.34, 0.16, 0.5), bed * CFrame.new(0, 0.08, -2.7), Color3.fromRGB(176, 150, 106))
	cloth(Vector3.new(2, 0.62, 0.9), bed * CFrame.new(0, 0.36, 2.55), Color3.fromRGB(128, 104, 72))
	-- the woods round the clearing
	local rng = Random.new(31)
	for k = 1, 70 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(20, 75)
		local kind = if k % 3 == 0 then "TreeB" else (if k % 3 == 1 then "TreeA" else "TreeC")
		place(kind, o * CFrame.new(math.cos(a) * d, 0, math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(1.1, 1.8), model, "CombatProps")
	end
	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	model.Parent = workspace
	scene = model
	return model
end

-- who says it ("" = the story), what, and the shot it is seen in
local LINES = {
	{ "", "A lenha estala. Lá fora, a floresta fica em silêncio.", "fogo" },
	{ "", "Alguém encontra um resto de pão na mochila e divide em pedaços iguais.", "fogo" },
	{ "", "As estrelas aparecem entre as copas, poucas e frias.", "estrelas", 2 },
	{ "", "A pedra corre pela lâmina, devagar, sempre no mesmo ritmo.", "afia", 3 },
	{ "", "A cabana está vazia há anos. O telhado ainda segura a chuva, e isso basta.", "cabana" },
	{ "Corvin", "Durmam. Eu fico com o primeiro turno.", "corvin" },
	{ "Corvin", "Já dormi em cabanas piores. E em melhores, com gente pior.", "corvin" },
	{ "Corvin", "Amanhã a estrada continua. Ela sempre continua.", "corvin" },
	{ "Corvin", "Quando eu era jovem, a noite não me assustava. Hoje ela só me cansa.", "corvin" },
}

local JOINT: { [string]: { string } } = {
	root = { "HumanoidRootPart", "RootJoint" }, neck = { "Torso", "Neck" },
	rs = { "Torso", "Right Shoulder" }, ls = { "Torso", "Left Shoulder" }, rh = { "Torso", "Right Hip" }, lh = { "Torso", "Left Hip" },
}

-- puts a figure (built standing) in its spot: the root there, the joints turned
local function settle(fig: Model, spot: Spot, at: CFrame)
	local root = fig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	root.CFrame = at
	for key, v in spot.pose do
		local holder = fig:FindFirstChild(JOINT[key][1])
		local m = holder and holder:FindFirstChild(JOINT[key][2])
		if m and m:IsA("Motor6D") then
			local a, b, c = v[1], v[2] or 0, v[3] or 0
			m.C0 *= if key == "rs" then CFrame.Angles(0, -b, a)
				elseif key == "ls" then CFrame.Angles(0, b, -a)
				elseif key == "rh" then CFrame.Angles(-b, 0, a)
				elseif key == "lh" then CFrame.Angles(b, 0, -a)
				else CFrame.Angles(-a, b, c)
		end
	end
	for key in { neck = 1, rs = 1, ls = 1 } do -- what client/Ambience moves, and from where
		local holder = fig:FindFirstChild(JOINT[key][1])
		local m = holder and holder:FindFirstChild(JOINT[key][2])
		if m and m:IsA("Motor6D") then
			m:SetAttribute("Rest", m.C0)
		end
	end
	fig:SetAttribute("Life", spot.life)
	CollectionService:AddTag(fig, "CampLife")
end

-- Plays a night at the camp: the party's figures round the fire (looks, plus the guide dressed
-- by `dress`), a few lines, then the morning. `ctx` is a cutscene context to borrow (flags,
-- names, votes). Yields until it ends.
function Camp.Night(ctx: Cutscene.Context, looks: { any }, guideLook: any, build: (any, CFrame, Instance) -> Model?, dress: (Model) -> ())
	local model = buildScene()
	local npcs = model:FindFirstChild("NPCs") :: Folder
	npcs:ClearAllChildren()
	local o = Camp.AT
	local function camper(look: any, spot: Spot): Model?
		-- built standing where it will be; a short one (a dwarf) sits as low as its legs
		local flat = Vector3.new(spot.look.X, spot.at.Y, spot.look.Z)
		local at = o * CFrame.lookAt(spot.at, flat) * (spot.body or CFrame.identity)
		local fig = build(look, at, npcs)
		if fig then
			fig.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		end
		return fig
	end
	local n = math.min(#looks, #SPOTS)
	for i = 1, n do
		local spot = SPOTS[i]
		local fig = camper(looks[i], spot)
		if fig then
			if spot.hold then
				Enemies.Arm(fig, spot.hold)
			end
			local flat = Vector3.new(spot.look.X, spot.at.Y, spot.look.Z)
			settle(fig, spot, o * CFrame.lookAt(spot.at, flat) * (spot.body or CFrame.identity))
		end
	end
	local guide = camper(guideLook, WATCH)
	if guide then
		guide.Name = "Guide"
		dress(guide) -- the staff in his fist, its foot on the ground
		local flat = Vector3.new(WATCH.look.X, WATCH.at.Y, WATCH.look.Z)
		settle(guide, WATCH, o * CFrame.lookAt(WATCH.at, flat))
	end
	-- a few lines, picked for the night: only of what someone there is doing
	local rng = Random.new()
	local pool = {}
	for _, line in LINES do
		if n >= ((line[4] or 1) :: number) then
			table.insert(pool, line)
		end
	end
	local steps: { any } = {
		{ "shot", "wide" },
		{ "say", "", "A noite cai na estrada. O grupo acampa numa clareira, ao lado de uma cabana abandonada." },
	}
	local last = "wide"
	for _ = 1, 3 do
		-- each line in a different corner of the camp
		local k = rng:NextInteger(1, #pool)
		for _ = 1, #pool do
			if pool[k][3] ~= last then
				break
			end
			k = k % #pool + 1
		end
		local line = table.remove(pool, k) :: any
		last = line[3]
		table.insert(steps, { "shot", last })
		table.insert(steps, { "say", line[1], line[2] })
	end
	table.insert(steps, { "shot", "wide" })
	table.insert(steps, { "say", "", "Amanhece." })
	local campCtx = table.clone(ctx)
	campCtx.origin = o
	campCtx.scene = model
	campCtx.shots = Camp.SHOTS
	Cutscene.context = campCtx
	Cutscene.Play(campCtx, steps)
	npcs:ClearAllChildren()
end

return Camp
