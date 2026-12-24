--!strict
-- Puts the modelled scene props in the world: ServerStorage/SceneProps (art/scenes/*.py, brought
-- in by art/scenes/import_scenes.luau), shared by the fight arenas (CombatArena) and the open
-- scenes (KhazDorun, Ninho, Elarin, Torre).
--
-- Every prop stands on its pivot and faces -Z; `at` is in the scene's space. The props that burn
-- or glow bring their own light (LIGHTS), tagged "Flicker" when it is fire (client/Ambience makes
-- those tremble). A set of props can share a `group` that a story step turns on and off
-- ({ "show", group, on } in a cutscene): the furnace's fire, the ash's threads...

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local SceneKit = {}

export type Options = {
	scale: number?,
	tint: { [string]: Color3 }?, -- a kind's colour, for this one
	hide: { string }?, -- kinds left out (a cold forge has no Ember)
	dark: boolean?, -- no light of its own
	glow: number?, -- its own light, stronger or weaker
	solid: boolean?, -- walked into (the scenes the party walks): its meshes stop people
	block: Vector3?, -- or an invisible box of this size, standing on its foot, stops them
	query: boolean?, -- false: the fight's camera ignores it (small things on the board)
	group: string?, -- see `{ "show" }`
	name: string?,
}

local FIRE = Color3.fromRGB(255, 196, 142)
local LAMP = Color3.fromRGB(255, 206, 156)
local LAVA = Color3.fromRGB(255, 140, 84)
local ELF = Color3.fromRGB(176, 255, 214)
-- the light a prop gives: the kind that shines, colour, range, brightness, flickers
local LIGHTS: { [string]: { any } } = {
	Candelabro = { "Flame", FIRE, 24, 0.95, true },
	Velas = { "Flame", FIRE, 14, 0.75, true },
	AltarCripta = { "Flame", FIRE, 20, 0.8, true },
	NichoCripta = { "Flame", FIRE, 13, 0.6, true },
	Braseiro = { "Flame", FIRE, 30, 1.35, true },
	ForjaAna = { "Ember", LAVA, 18, 1.6, true },
	LampadaAna = { "Window", LAMP, 38, 1.15, false },
	LanternaMina = { "Window", LAMP, 28, 1.2, false },
	CasaAna1 = { "Window", LAMP, 18, 0.6, false },
	CasaAna2 = { "Window", LAMP, 18, 0.6, false },
	CasaAna3 = { "Window", LAMP, 18, 0.6, false },
	Atril = { "Flame", FIRE, 12, 1.2, true },
	MesaConselho = { "Flame", FIRE, 18, 1.2, true },
	FogoFornalha = { "Flame", FIRE, 60, 3, true },
	PocaLava = { "Lava", LAVA, 16, 1.6, true },
	RioLava = { "Lava", LAVA, 20, 1.6, true },
	LanternaElfa = { "Glow", ELF, 22, 1.3, false },
	PedraElfa = { "Glow", ELF, 9, 0.9, false },
	ArvoreMae = { "Glow", ELF, 30, 1.4, false },
}

function SceneKit.template(name: string): Model?
	local folder = ServerStorage:FindFirstChild("SceneProps")
	local t = folder and folder:FindFirstChild(name)
	if t and t:IsA("Model") then
		return t
	end
	warn(`[SceneKit] ServerStorage/SceneProps/{name} is missing (art/scenes/import_scenes.luau)`)
	return nil
end

-- a light at the middle of a part, a little in front of it
function SceneKit.light(part: BasePart, color: Color3, range: number, brightness: number, flicker: boolean?, offset: Vector3?): PointLight
	local a = Instance.new("Attachment")
	a.Name = "Glow"
	a.Position = part.CFrame:VectorToObjectSpace(offset or Vector3.zero)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(60, range)
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = a
	a.Parent = part
	if flicker then
		l:SetAttribute("Base", brightness)
		CollectionService:AddTag(l, "Flicker")
	end
	return l
end

function SceneKit.place(parent: Instance, name: string, at: CFrame, options: Options?): Model?
	local template = SceneKit.template(name)
	if not template then
		return nil
	end
	local o: Options = options or {}
	local m = template:Clone()
	for _, kind in o.hide or {} do
		local p = m:FindFirstChild(kind)
		if p then
			p:Destroy()
		end
	end
	for kind, color in o.tint or {} do
		local p = m:FindFirstChild(kind)
		if p and p:IsA("BasePart") then
			p.Color = color
		end
	end
	local scale = o.scale or 1
	if scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:PivotTo(at)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide = o.solid == true and p.CanCollide
			if o.query == false then
				p.CanQuery = false
			end
		end
	end
	if o.block then
		local b = Instance.new("Part")
		b.Name = "Block"
		b.Anchored = true
		b.CanTouch = false
		b.CanQuery = false
		b.CastShadow = false
		b.Transparency = 1
		b.Size = o.block
		b.CFrame = at * CFrame.new(0, o.block.Y / 2, 0)
		b:SetAttribute("Unseen", true)
		b.Parent = m
	end
	local l = LIGHTS[name]
	local shining = l and m:FindFirstChild(l[1])
	if l and not o.dark and shining and shining:IsA("BasePart") then
		SceneKit.light(shining, l[2], l[3] * math.sqrt(scale), l[4] * (o.glow or 1), l[5], at.LookVector * 1.2 * scale)
	end
	if o.group then
		m:SetAttribute("Group", o.group)
	end
	m.Name = o.name or name
	m.Parent = parent
	return m
end

-- a heavy chain of links between two points (the scene's space already applied)
function SceneKit.chain(parent: Instance, from: Vector3, to: Vector3, scale: number?)
	local s = scale or 1
	local span = to - from
	local pitch = 2.3 * s
	local n = math.max(1, math.round(span.Magnitude / pitch))
	local along = CFrame.lookAt(from, to) * CFrame.Angles(0, math.rad(90), 0) -- the link's length is its X
	for i = 1, n do
		local t = (i - 0.5) / n
		local sag = -math.sin(t * math.pi) * span.Magnitude * 0.05
		local at = CFrame.new(from + span * t + Vector3.new(0, sag, 0)) * along.Rotation * CFrame.Angles(if i % 2 == 0 then math.rad(90) else 0, 0, 0)
		SceneKit.place(parent, "EloGrosso", at, { scale = s })
	end
end

-- a light with no lamp to show for it, to lift the dark out of a place's middle
function SceneKit.fill(parent: Instance, at: CFrame, color: Color3, range: number, brightness: number)
	local p = SceneKit.box(parent, Vector3.one * 0.2, at, Color3.new(), Enum.Material.SmoothPlastic, "Fill")
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p:SetAttribute("Unseen", true)
	SceneKit.light(p, color, range, brightness, false)
end

-- a plain piece: floors, walls behind the props, ceilings
function SceneKit.box(parent: Instance, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, name: string?): Part
	local p = Instance.new("Part")
	p.Name = name or "Part"
	p.Anchored = true
	p.CanTouch = false
	p.Size = size
	p.CFrame = at
	p.Color = color
	p.Material = material or Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- slow drifting mist (or ash, snow, embers) from an invisible slab
function SceneKit.drift(parent: Instance, at: CFrame, size: Vector3, kind: string)
	local slab = SceneKit.box(parent, size, at, Color3.new(), Enum.Material.SmoothPlastic, "Drift")
	slab.Transparency = 1
	slab.CanCollide = false
	slab.CanQuery = false
	slab.CastShadow = false
	slab:SetAttribute("Unseen", true)
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 1
	e.Rotation = NumberRange.new(0, 360)
	if kind == "mist" then
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(168, 166, 162))
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.86), NumberSequenceKeypoint.new(1, 1) })
		e.Size = NumberSequence.new(9, 15)
		e.Lifetime = NumberRange.new(8, 13)
		e.Rate = 5
		e.Speed = NumberRange.new(0.3, 1)
		e.RotSpeed = NumberRange.new(-6, 6)
		e.SpreadAngle = Vector2.new(80, 80)
	else
		-- small flakes: snow and ash fall, embers rise
		local color = if kind == "snow" then Color3.fromRGB(244, 248, 255) elseif kind == "embers" then Color3.fromRGB(255, 140, 60) else Color3.fromRGB(150, 147, 142)
		e.Color = ColorSequence.new(color)
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		if kind == "embers" then
			e.LightEmission = 0.8
			e.LightInfluence = 0
			e.EmissionDirection = Enum.NormalId.Top
			e.Speed = NumberRange.new(2, 5)
			e.Lifetime = NumberRange.new(4, 7)
			e.Rate = 16
		else
			e.EmissionDirection = Enum.NormalId.Bottom
			e.Speed = NumberRange.new(3, 5.5)
			e.Lifetime = NumberRange.new(7, 10)
			e.Rate = if kind == "snow" then 60 else 30
			e.Acceleration = Vector3.new(0.4, 0, 0.2)
		end
		e.Size = NumberSequence.new(if kind == "embers" then 0.22 else 0.3)
		e.SpreadAngle = Vector2.new(18, 18)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
	end
	e.Parent = slab
end

-- Shows or hides everything in `scene` that belongs to `group` (its parts, lights, threads).
function SceneKit.show(scene: Instance, group: string, on: boolean)
	for _, d in scene:GetDescendants() do
		if d:GetAttribute("Group") == group then
			for _, x in d:GetDescendants() do
				if x:IsA("BasePart") or x:IsA("Decal") then
					if not x:GetAttribute("Unseen") and x.Name ~= "HumanoidRootPart" then
						x.Transparency = if on then 0 else 1
					end
				elseif x:IsA("Light") or x:IsA("Beam") or x:IsA("ParticleEmitter") then
					(x :: any).Enabled = on
				end
			end
		end
	end
end

-- facing a point from `at` (both in the same space, level)
function SceneKit.facing(at: Vector3, to: Vector3): CFrame
	return CFrame.lookAt(at, Vector3.new(to.X, at.Y, to.Z))
end

return SceneKit
