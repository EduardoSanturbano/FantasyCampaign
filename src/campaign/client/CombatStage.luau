--!strict
-- What goes with an action's motion in its close-up (Shared/CombatMotions says what, client/CombatView
-- starts it and steps it after the bodies are posed): the shot from the side that shows both, the
-- blade's trail, the cubes of light, dust and blood, what is shot, the bow's string and the arrow on
-- it, the weapon that flies out of the hand or stays stuck in the ground, the sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CombatAnims = require(script.Parent.CombatAnims)
local CombatMotions = require(ReplicatedStorage.Shared.CombatMotions)
local CombatSounds = require(script.Parent.CombatSounds)

local CombatStage = {}

local TAU = math.pi * 2
local V, C = Vector3.new, CFrame.new
local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local function colors(...: string): { Color3 }
	local out = {}
	for _, s in { ... } do
		table.insert(out, hex(s))
	end
	return out
end

-- the cubes: colours, speed, gravity, size, seconds
local FX: { [string]: any } = {
	spark = { c = colors("fff4c0", "ffd45a", "ff9a3a"), v = 9, g = 18, s = 0.2, life = 0.4, glow = true },
	blood = { c = colors("c8202c", "8a101c", "e04a4a"), v = 6, g = 20, s = 0.2, life = 0.55 },
	wood = { c = colors("8a5c36", "b8804a", "c4c9d2"), v = 7, g = 20, s = 0.26, life = 0.8 },
	stone = { c = colors("8d8a80", "6b5a40", "a89c84"), v = 7, g = 20, s = 0.28, life = 0.8, up = true },
	dust = { c = colors("cfc0a0", "b8a682", "ddd0b4"), v = 3.4, g = -1, s = 0.34, life = 0.7, flat = true },
	smoke = { c = colors("6a6664", "8a8683", "4a4746"), v = 1.4, g = -3.5, s = 0.6, life = 1, up = true },
	ash = { c = colors("9a9690", "c0bcb4", "6e6a66"), v = 4, g = 1, s = 0.28, life = 0.8 },
	fire = { c = colors("ffe07a", "ff9a2a", "ee4a16"), v = 5, g = -5, s = 0.34, life = 0.55, glow = true },
	arcane = { c = colors("e4fbff", "58b4ff", "2c68d8"), v = 7, g = 0, s = 0.22, life = 0.5, glow = true },
	fey = { c = colors("fff0ff", "e08aff", "9a4ce0"), v = 6.5, g = 3, s = 0.22, life = 0.7, glow = true },
	holy = { c = colors("fffbe0", "ffe27a", "ffc23a"), v = 6, g = -3, s = 0.24, life = 0.7, glow = true },
	rune = { c = colors("ffb04a", "ff7a1e"), v = 2, g = -2, s = 0.16, life = 0.7, glow = true },
	boom = { c = colors("fff2b0", "ffb03a", "ee4a16", "5a4a44"), v = 13, g = 4, s = 0.6, life = 0.75, glow = true },
	ring = { ring = true, c = colors("fff2c8", "ffdf9a"), s = 0.24, life = 0.5, glow = true },
	stars = { stars = true, c = colors("ffd84a", "fff2a8"), s = 0.26, life = 0.9, glow = true },
}
for name, of in { blue = "arcane", fey = "fey", fire = "fire", holy = "holy", ash = "ash", red = "blood" } do
	FX["gather" .. name] = { gather = true, c = FX[of].c, s = 0.18, life = 0.7, glow = name ~= "ash" }
end
FX.gather = FX.gatherholy

local ORB: { [string]: any } = {
	fire = { c = colors("ffe07a", "ff8a2a") }, bigfire = { c = colors("fff0a0", "ff7a1e") }, arcane = { c = colors("e4fbff", "4aa8ff") },
	fey = { c = colors("ffffff", "d87aff") }, ash = { c = colors("b8b4ac", "7a766f"), dull = true },
}
local TRAIL: { [string]: Color3 } = {
	[""] = hex("fff6dc"), thin = hex("ffffff"), wide = hex("ffe9b8"), rune = hex("ffb04a"), fire = hex("ff9a3a"), blood = hex("ff6a5a"), claw = hex("ffb8a0"),
}

local function outEase(k: number): number
	return 1 - (1 - k) ^ 2
end

local function sound(kind: string, n: number)
	if kind == "boom" then
		CombatSounds.Play("boom", 0.7)
	elseif kind == "stone" then
		CombatSounds.Play("blunt", 0.8)
	elseif kind == "dust" and n >= 14 then
		CombatSounds.Play("blunt", 0.55)
	elseif kind == "smoke" then
		CombatSounds.Play("fire", 0.25, 1)
	elseif kind == "arcane" then
		CombatSounds.Play("magic", 0.5)
	end
end

export type Target = { figure: Model, body: CombatAnims.Body, ok: boolean, push: boolean? }
export type Stage = { step: (now: number) -> (), stop: () -> (), length: number, strike: number }

-- the side shot: both in frame, from the side with the clearest view
local function sideShot(at: CFrame, D: number, avoid: { Vector3 }, ignore: { Instance }, side: number): (CFrame, number)
	local camera = workspace.CurrentCamera
	local aspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local near = D < 6
	local target = at * V(0, 2.75, -D * (if near then 0.42 else 0.47))
	local dist = (if near then 14.5 else 9.5 + D * 0.82) * math.max(1, 1.35 / aspect)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local best, bestScore = nil, -math.huge
	for i, shot in { { 1.28, 0.2 }, { -1.28, 0.2 }, { 0.95, 0.24 }, { -0.95, 0.24 }, { 1.7, 0.24 }, { -1.7, 0.24 }, { 1.28, 0.42 }, { -1.28, 0.42 }, { 0.9, 0.5 }, { -0.9, 0.5 }, { 1.28, 0.7 }, { -1.28, 0.7 } } do
		local yaw, pitch = shot[1] * side, shot[2]
		local dir = at:VectorToWorldSpace(V(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)))
		local eye = target + dir * dist
		local score = -i * 0.15
		-- the scenery, up to both of them and the ground they fall on; then the others standing there
		for _, from in { at * V(0, 3, 0), at * V(0, 4.5, 2), at * V(0, 1, 0), target, at * V(0, 3, -D), at * V(0, 4.5, -D - 2), at * V(0, 1, -D) } do
			local hit = workspace:Raycast(from, eye - from, params)
			if hit then
				score -= 2 + (1 - hit.Distance / dist) * 1.5
			end
		end
		for _, body in { at * V(0, 3, 0), at * V(0, 3, -D) } do
			local way = eye - body
			for _, p in avoid do
				local along = math.clamp((p - body):Dot(way.Unit), 0, way.Magnitude)
				if along > 1 and (p - (body + way.Unit * along)).Magnitude < 2.4 then
					score -= 3
				end
			end
		end
		if score > bestScore then
			best, bestScore = CFrame.lookAt(eye, target), score
		end
	end
	return best :: CFrame, math.deg(0.62)
end

-- `front`: a camera of the view's own is on (a blessing gone wrong); `avoid`: where the others are
function CombatStage.Play(actor: Model, body: CombatAnims.Body, name: string, skill: any, targets: { Target }, avoid: { Vector3 }, front: boolean): Stage?
	local m = CombatMotions.Get(name)
	local aRoot = actor:FindFirstChild("HumanoidRootPart") :: BasePart?
	local first = targets[1]
	local fRoot = first and first.figure:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (m and aRoot and fRoot) then
		return nil
	end
	local fail = CombatMotions.IsFail(name)
	local camera = workspace.CurrentCamera
	local held, _, s = CombatAnims.Held(actor)
	local floorY = aRoot.Position.Y - 3 * s
	local foeAt = V(fRoot.Position.X, floorY, fRoot.Position.Z)
	local from = V(aRoot.Position.X, floorY, aRoot.Position.Z)
	local D = (foeAt - from).Magnitude
	local at = if D > 0.5 then CFrame.lookAt(from, foeAt) else aRoot.CFrame.Rotation + from
	if D <= 0.5 then
		D = 5.54
		foeAt = at * V(0, 0, -D)
	end
	local toward = -at.LookVector -- from the foe to the actor
	local ash = skill.shot == "ash"

	local bin = Instance.new("Folder")
	bin.Name = "CombatStage"
	bin.Parent = workspace
	local function part(color: Color3, glow: boolean?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Color = color
		p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Size = Vector3.one * 0.05
		p.CFrame = C(from - V(0, 60, 0))
		p.Parent = bin
		return p
	end
	local AWAY = C(from - V(0, 60, 0))

	-- ---------------------------------------------------------------- the weapon in hand
	local undo: { () -> () } = {}
	local knife: Model? = nil
	if m.weapon == "FacaVoo" or m.weapon == "Martelo" then
		local _, own = CombatAnims.Held(actor)
		if held ~= m.weapon and held ~= "Arco" and held ~= "Bow" then
			for _, p in own do
				p.LocalTransparencyModifier = 1
				table.insert(undo, function()
					p.LocalTransparencyModifier = 0
				end)
			end
		end
	end
	local function newKnife(): Model?
		local folder = ReplicatedStorage:FindFirstChild("Weapons")
		local template = folder and folder:FindFirstChild("FacaVoo")
		if not template then
			return nil
		end
		local k = template:Clone() :: Model
		k:ScaleTo(1.5 * s)
		for _, d in k:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
			end
		end
		k:PivotTo(AWAY)
		k.Parent = bin
		return k
	end
	if m.weapon == "FacaVoo" then
		knife = newKnife()
	elseif m.weapon == "Martelo" and held ~= "Martelo" then
		local kit = ReplicatedStorage:FindFirstChild("CombatKit") -- server/CombatService
		local arm = actor:FindFirstChild("Right Arm")
		for _, t in if kit and arm then kit:GetChildren() else {} do
			if t:GetAttribute("Piece") == "Martelo" and t:IsA("BasePart") then
				local p = t:Clone()
				p.Anchored = false
				p.CanCollide = false
				p.CanQuery = false
				p.Massless = true
				p.Size *= s
				p.CFrame = (arm :: BasePart).CFrame
				p.Parent = actor
				table.insert(undo, function()
					p:Destroy()
				end)
			end
		end
		held = "Martelo"
		CombatAnims.Regrip(actor)
		table.insert(undo, function()
			CombatAnims.Regrip(actor)
		end)
	end
	local reach = if m.weapon == "FacaVoo" then 0.8 elseif held then CombatAnims.TIP[held] else 0
	local bow = held == "Arco" or held == "Bow"
	local strings: { BasePart } = {}
	if bow and m.draw then
		for _, d in actor:GetChildren() do
			if d:IsA("BasePart") and (d.Name == "ArcoDark" or d.Name == "BowString") then
				table.insert(strings, d)
			end
		end
	end

	-- ---------------------------------------------------------------- where things are now
	local frame = body.frame or {}
	local function limb(id: string): CFrame
		return frame[id] or at * C(0, 3 * s, 0)
	end
	local function on(id: string, x: number, y: number, z: number): Vector3
		return limb(id) * (V(x, y, z) * s)
	end
	local function tip(): Vector3
		if m.claws or reach == 0 then
			return on("ra", 0, -1.25, -0.2)
		end
		return on("hand", 0, -1, -reach)
	end
	local function local_(x: number, y: number, z: number): Vector3
		return at * (V(x, y, z) * s)
	end
	local stuck = from
	local function foeFrame(t: Target, id: string): Vector3
		local f = t.body.frame
		if f then
			return f[id].Position
		end
		local head = t.figure:FindFirstChild("Head") :: BasePart?
		return if head then head.Position else foeAt
	end
	local function place(where: any, t: Target): Vector3
		if type(where) == "table" then
			return local_(where[1], where[2], where[3])
		end
		local p = body.pose and body.pose.p or { 0, 0, 0 }
		if where == "feet" then
			return local_(p[1], 0.1, p[3])
		elseif where == "back" then
			return local_(p[1], 0.1, p[3] + 1)
		elseif where == "front" then
			local h = on("head", 0, 0, 0)
			return V(h.X, floorY + 0.1, h.Z) - toward * 0.6
		elseif where == "head" then
			return on("head", 0, 0, 0)
		elseif where == "mouth" then
			return on("head", 0, -0.3, -0.8)
		elseif where == "above" then
			return on("head", 0, 0, 0) + V(0, 2.4 * s, 0)
		elseif where == "tip" then
			return tip()
		elseif where == "stuck" then
			return stuck
		elseif where == "lhand" or where == "bow" then
			return on("la", 0, -1.25, 0)
		elseif where == "mid" then
			return local_(0, 0.1, 0):Lerp(foeAt + V(0, 0.1, 0), 0.5)
		elseif where == "clash" then
			return foeAt + V(0, 4.1, 0) + toward * 1.7
		end
		-- on the one attacked
		local root = t.figure:FindFirstChild("HumanoidRootPart") :: BasePart?
		local c = if root then root.Position else foeAt
		if where == "foehead" then
			return foeFrame(t, "head")
		elseif where == "foefeet" then
			local h = foeFrame(t, "torso")
			return V(h.X, floorY + 0.1, h.Z)
		end
		return V(c.X, floorY + 3.3 * t.figure:GetScale(), c.Z) + toward * 0.75
	end

	-- ---------------------------------------------------------------- the things on stage, each with its step
	type Thing = { from: number, to: number, step: (t: number) -> (), stop: () -> (), begun: boolean? }
	local things: { Thing } = {}
	local function add(t0: number, t1: number, begin: () -> ((number) -> (), () -> ()))
		local thing: Thing = { from = t0, to = t1, step = function() end, stop = function() end }
		thing.step = function(t)
			local step, stop = begin()
			thing.step, thing.stop = step, stop
			step(t)
		end
		table.insert(things, thing)
	end
	local rng = Random.new()

	local function burst(e: any, target: Target)
		local kind = if ash then (e.k :: string):gsub("fire", "ash") else e.k
		local f = FX[kind]
		if not f then
			return
		end
		local life = e.long or f.life
		add(e.t, e.t + life * 1.3, function()
			local follow = f.stars or f.gather or e.long
			local pos = place(e.at, target)
			local cubes, seeds = {}, {}
			for n = 1, e.n do
				cubes[n] = part(f.c[(n - 1) % #f.c + 1], f.glow)
				seeds[n] = { rng:NextNumber(), rng:NextNumber(), rng:NextNumber(), rng:NextNumber(), rng:NextNumber(), rng:NextNumber() }
			end
			sound(kind, e.n)
			return function(t)
				if follow then
					pos = place(e.at, target)
				end
				local dt = t - e.t
				for n, cube in cubes do
					local r = seeds[n]
					local i, a = n - 1, r[1] * TAU
					local p: Vector3? = nil
					local size, k = f.s * (0.6 + r[2] * 0.8), 0
					if f.ring then
						k = dt / life
						if k <= 1 then
							local q, R = i / e.n * TAU, 0.5 + 3.4 * outEase(k)
							p = pos + V(math.cos(q) * R, 0.12, math.sin(q) * R)
							size = f.s * (1 - k) * 1.5
						end
					elseif f.stars then
						k = dt / life
						if k <= 1 then
							local q = i / e.n * TAU + t * 5
							p = pos + V(math.cos(q) * 1.1, 1.05 + math.sin(q * 2) * 0.12, math.sin(q) * 1.1)
							size = f.s * math.min(1, k * 8, (1 - k) * 5)
						end
					elseif f.gather then
						k = (dt - i / e.n * 0.45) / (life * 0.8)
						if k >= 0 and k <= 1 then
							local R, q = 2.2 * (1 - k * k), a + k * 3
							p = pos + V(math.cos(q) * R, (r[3] - 0.5) * 2.6 * (1 - k), math.sin(q) * R)
							size = f.s * (0.4 + k)
						end
					else
						local d = dt - (if e.long then i / e.n * (e.long - 0.6) else 0)
						k = d / (f.life * (0.6 + r[4] * 0.6))
						if k >= 0 and k <= 1 then
							local el = if f.flat then 0.18 + r[5] * 0.3 elseif f.up then 0.9 + r[5] * 0.6 else (r[5] - 0.35) * 2.4
							local v = f.v * (0.4 + r[6] * 0.7) * (1 - math.exp(-3 * d)) / 3
							p = V(
								pos.X + math.cos(a) * math.cos(el) * v,
								math.max(floorY + 0.1, pos.Y + math.sin(el) * v - f.g * d * d / 2),
								pos.Z + math.sin(a) * math.cos(el) * v
							)
							size *= if k < 0.2 then k * 5 else (1 - k) * 1.25
						end
					end
					if p then
						cube.Size = Vector3.one * math.max(0.05, size * s)
						cube.CFrame = C(p) * CFrame.Angles(a + t * 3, a * 2, t * 2)
					else
						cube.CFrame = AWAY
					end
				end
			end, function()
				for _, cube in cubes do
					cube:Destroy()
				end
			end
		end)
	end
	local ON_FOE = { foe = true, foehead = true, foefeet = true }
	for _, e in m.fx or {} do
		if ON_FOE[e.at] then
			local spread = e.k == "boom" or e.k == "dust" or e.k == "ring"
			for i, t in targets do
				-- on everyone it reached; what falls on the ground, once
				if (spread and i == 1) or (not spread and (t.ok or fail)) then
					burst(e, t)
				end
			end
		else
			burst(e, first)
		end
	end

	-- arrows: a shaft, a head, two feathers
	local function newArrow(): ((cf: CFrame) -> (), () -> ())
		local bits = {
			{ part(hex("8a5c36")), V(0.1, 0.1, 2.5), V(0, 0, 0) }, { part(hex("c4c9d2")), V(0.24, 0.12, 0.34), V(0, 0, -1.32) },
			{ part(hex("c23434")), V(0.42, 0.05, 0.5), V(0, 0, 1.05) }, { part(hex("c23434")), V(0.05, 0.42, 0.5), V(0, 0, 1.05) },
		} :: { { any } }
		for _, b in bits do
			b[1].Size = b[2] * s
		end
		return function(cf)
			for _, b in bits do
				b[1].CFrame = cf * C(b[3] * s)
			end
		end, function()
			for _, b in bits do
				b[1]:Destroy()
			end
		end
	end
	local function aim(a: Vector3, b: Vector3): CFrame
		local d = b - a
		if d.Magnitude < 1e-3 then
			return C(a)
		end
		return CFrame.lookAlong(a, d, if math.abs(d.Unit.Y) > 0.99 then at.LookVector else Vector3.yAxis)
	end

	for _, shot in m.shots or {} do
		local kind = shot.k
		local flies = shot.t1 + (if shot.stay then 1.4 elseif kind == "arrow" then 0.9 elseif first.ok then 0 else 0.5)
		add(shot.t0, flies, function()
			local a = if shot.from == "mouth" then on("head", 0, -0.3, -0.9)
				elseif kind == "bigfire" then on("head", 0, 0, 0) + V(0, 1.2 * s, 0) - toward * 1.5
				elseif bow or kind == "fey" or kind == "ash" then on("la", 0, -1.2, 0)
				else tip()
			local miss = not first.ok and not shot.stay
			local b = foeAt + at.RightVector * (shot.dx or 0) + V(0, if shot.dz then 0.75 elseif shot.low then 0.9 else 3.3, 0) + toward * ((shot.dz or 0) + (if shot.stay then 0 else 0.6))
			local slow = 1
			if miss then -- past them
				slow = 1 + 8 / math.max(4, (b - a).Magnitude)
				b = a + (b - a) * slow
			end
			local function pos(k: number): Vector3
				local arc = math.sin(math.pi * math.min(1, k * slow))
				return a:Lerp(b, k) + at.RightVector * (shot.side or 0) * arc + V(0, (shot.arc or 0) * arc, 0)
			end
			if kind == "arrow" or kind == "knife" then
				CombatSounds.Play(if kind == "arrow" then "bow" else "knife", 0.7)
			end
			local set, drop
			local blade: Model? = nil
			local cubes = {}
			if kind == "arrow" then
				set, drop = newArrow()
			elseif kind == "knife" then
				blade = newKnife()
			else
				for i = 1, 6 do
					cubes[i] = part(ORB[kind].c[if i <= 2 then 3 - i else (i % 2) + 1], not ORB[kind].dull)
				end
			end
			return function(t)
				local k = math.clamp((t - shot.t0) / ((shot.t1 - shot.t0) * slow), 0, 1)
				local p = pos(k)
				local way = if k < 0.98 then aim(p, pos(math.min(1, k + 0.02))) else aim(pos(0.97), pos(1)).Rotation + p
				if set then
					if k < 1 then
						set(way)
					elseif shot.stay then
						set(way)
					elseif miss then
						set(AWAY)
					else -- in the one it hit
						local torso = first.body.frame and first.body.frame.torso
						set(if torso then torso * C(V(-0.1, 0.3, -1.35) * s) * CFrame.Angles(0, math.pi, 0) else AWAY)
					end
				elseif blade then
					blade:PivotTo(if k < 1 then way * CFrame.Angles(-t * 26, 0, 0) else AWAY)
				else
					local z = if kind == "fire" then 0.4 + k * 0.6 elseif kind == "bigfire" then 1.5 elseif kind == "arcane" then 0.55 elseif kind == "fey" then 0.6 else 0.5 + k * 0.5
					z *= s
					cubes[1].Size = Vector3.one * z
					cubes[1].CFrame = C(p) * CFrame.Angles(t * 9, t * 7, 0)
					cubes[2].Size = V(z * 0.62, z * 0.62, z * 1.05)
					cubes[2].CFrame = C(p) * CFrame.Angles(t * 5, 1, t * 8)
					for i = 1, 4 do
						cubes[i + 2].Size = Vector3.one * z * (1 - i * 0.18) * 0.7
						cubes[i + 2].CFrame = C(pos(math.max(0, k - i * 0.07))) * CFrame.Angles(t * 7 + i, i, 0)
					end
				end
			end, function()
				if drop then
					drop()
				end
				if blade then
					blade:Destroy()
				end
				for _, c in cubes do
					c:Destroy()
				end
			end
		end)
	end

	-- the bow: the arrow on the string, the string drawn to the hand
	if m.nock and bow then
		add(m.nock[1], m.nock[2], function()
			local set, drop = newArrow()
			return function(t)
				local hand = on("ra", 0, -1.05, -0.2)
				local to = if t > m.draw[1] - 0.12 then on("la", 0, -1, 0) + V(0, 0.15 * s, 0) else on("ra", 0, -3, -1)
				set(aim(hand, to) * C(0, 0, -1.25 * s))
			end, drop
		end)
		add(m.draw[1], if name == "corda" then 2.9 else m.draw[2], function()
			local a, b = part(hex("e8dcc0")), part(hex("e8dcc0"))
			for _, p in strings do
				p.LocalTransparencyModifier = 1
			end
			return function(t)
				local snapped = t >= m.draw[2]
				for i, p in { a, b } do
					local e = on("hand", 0, if i == 1 then 1.05 else -3.05, 0.13)
					local mid = on("ra", 0, -1.05, -0.2)
					local long = (mid - e).Magnitude
					p.Size = V(0.05, 0.05, long)
					p.CFrame = if snapped then AWAY else aim(e, mid) * C(0, 0, -long / 2)
				end
			end, function()
				a:Destroy()
				b:Destroy()
				for _, p in strings do
					p.LocalTransparencyModifier = 0
				end
			end
		end)
	end
	-- something following keys { time, place, turn } from the actor
	local function along(keys: { any }, t: number, bounce: boolean): CFrame
		local i = 1
		while i < #keys - 1 and t > keys[i + 1][1] do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		local k = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
		local up = b[2][2] > a[2][2]
		local ky = if bounce then (if up then outEase(k) else k * k) else k
		local function l(n: number, j: number, q: number): number
			return a[n][j] + (b[n][j] - a[n][j]) * q
		end
		return at * C(V(l(2, 1, k), l(2, 2, ky), l(2, 3, k)) * s) * CFrame.Angles(l(3, 1, k), l(3, 2, k), l(3, 3, k))
	end
	if m.freeArrow then
		add(m.freeArrow[1][1], m.len + 0.3, function()
			local set, drop = newArrow()
			CombatSounds.Play("bow", 0.6)
			return function(t)
				set(along(m.freeArrow, t, false))
			end, drop
		end)
	end
	-- the weapon stuck in the ground, or gone from the hand
	if m.freeze then
		add(m.freeze[1], m.freeze[2], function()
			body.hold = limb("hand")
			stuck = tip()
			return function() end, function()
				body.hold = nil
			end
		end)
	end
	if m.free then
		add(m.free.from, math.min(m.free.to, m.len + 0.3), function()
			local pose = body.pose :: any
			local mid = at:PointToObjectSpace(on("hand", 0, -1, -reach / 2)) / s
			local keys = { { m.free.from, { mid.X, mid.Y, mid.Z }, { pose.rs[1] + pose.w[1], 0, 0 } } }
			for _, key in m.free.keys do
				table.insert(keys, key)
			end
			return function(t)
				local cf = along(keys, t, true)
				if knife then
					knife:PivotTo(cf)
				else
					body.hold = cf * C(0, s, reach / 2 * s)
				end
			end, function()
				body.hold = nil
			end
		end)
	end
	-- the knife while it is in the hand
	if knife then
		local gone = if m.hide then m.hide[1] else m.free.from
		add(0, gone, function()
			return function()
				(knife :: Model):PivotTo(limb("ra") * C(0, -s, 0) * CFrame.Angles((body.pose :: any).w[1], (body.pose :: any).w[2], (body.pose :: any).w[3]) * C(0, 0, -0.35 * s))
			end, function()
				if not m.free then
					(knife :: Model):PivotTo(AWAY)
				end
			end
		end)
	end
	if m.orb then
		add(m.orb[1], m.orb[2], function()
			local a, b = part(hex("ff7a1e"), true), part(hex("fff0a0"), true)
			local light = Instance.new("PointLight")
			light.Color = hex("ff9a3a")
			light.Range = 14
			light.Brightness = 3
			light.Parent = a
			CombatSounds.Play("fire", 0.5)
			return function(t)
				local z = (0.3 + (t - m.orb[1]) / (m.orb[2] - m.orb[1]) * 1.4) * s
				local p = place("above", first)
				a.Size, a.CFrame = Vector3.one * z, C(p) * CFrame.Angles(t * 8, t * 6, 0)
				b.Size, b.CFrame = V(z * 0.98, z * 0.75, z * 0.75), C(p) * CFrame.Angles(t * 5, 1, t * 7)
			end, function()
				a:Destroy()
				b:Destroy()
			end
		end)
	end
	if m.beam then
		add(m.beam[1], m.beam[2], function()
			local a, b = part(hex("ffffff"), true), part(hex("ffe27a"), true)
			b.Transparency = 0.5
			return function(t)
				local k = (t - m.beam[1]) / (m.beam[2] - m.beam[1])
				local w = 0.9 * math.min(1, k * 8, (1 - k) * 4) * s
				local q, z = on("la", 0, -1.2, 0), foeAt + V(0, 3.4, 0) - toward * (if first.ok then 0 else 8)
				local long = (z - q).Magnitude
				local way = aim(q, z) * C(0, 0, -long / 2)
				a.Size, a.CFrame = V(w * 0.55, w * 0.55, long), way * CFrame.Angles(0, 0, t * 6)
				b.Size, b.CFrame = V(w, w, long * 0.99), way * CFrame.Angles(0, 0, -t * 4)
			end, function()
				a:Destroy()
				b:Destroy()
			end
		end)
	end
	if m.trail and (m.claws or reach > 0) then
		local style = m.trail[3] or ""
		add(m.trail[1], m.trail[2] + 0.16, function()
			CombatSounds.Launch(skill)
			local anchors = {}
			for _, side in if m.claws then { "ra", "la" } else { "hand" } do
				local p = part(Color3.new())
				p.Transparency = 1
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Position = (if m.claws then V(0, -1.25, -0.2) else V(0, -1, -reach)) * s
				b.Position = (if m.claws then V(0, -0.7, 0) else V(0, -1, -reach * (if style == "thin" then 0.82 else 0.35))) * s
				a.Parent, b.Parent = p, p
				p.CFrame = limb(side)
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a, b
				tr.Color = ColorSequence.new(TRAIL[style])
				tr.Transparency = NumberSequence.new(0.3, 1)
				tr.Lifetime = 0.15
				tr.LightEmission = 0.5
				tr.LightInfluence = 0
				tr.MinLength = 0
				tr.Parent = p
				table.insert(anchors, { p, side, tr } :: { any })
			end
			return function(t)
				for _, x in anchors do
					x[1].CFrame = limb(x[2])
					x[3].Enabled = t <= m.trail[2]
				end
			end, function()
				for _, x in anchors do
					x[1]:Destroy()
				end
			end
		end)
	end
	if m.soot then
		add(m.soot, m.len + 1.2, function()
			local head = actor:FindFirstChild("Head") :: BasePart?
			local was = head and head.Color
			if head then
				head.Color = hex("4a3c34")
			end
			return function() end, function()
				if head and was then
					TweenService:Create(head, TweenInfo.new(0.6), { Color = was }):Play()
				end
			end
		end)
	end

	-- ---------------------------------------------------------------- the ones attacked
	local strike, length = CombatMotions.Times(name, skill.kind)
	local blows = { m.hit }
	if not fail then
		for _, e in m.fx or {} do
			if e.at == "foe" and e.t - blows[#blows] >= 0.2 then
				table.insert(blows, e.t)
			end
		end
	end
	local t0 = os.clock()
	CombatAnims.Act(body, "motion", name, t0)
	if skill.kind == "attack" then
		for _, t in targets do
			local how = if fail or t.ok then m.foe elseif skill.shot then "sidestep" else "dodge"
			CombatAnims.Act(t.body, "react", how, t0 + m.hit, t.push)
			if t.ok and not fail then
				for i = 2, #blows do
					add(blows[i], blows[i] + 0.01, function()
						if not t.figure:GetAttribute("Down") then
							CombatAnims.Act(t.body, "react", how, t0 + blows[i], t.push)
						end
						return function() end, function() end
					end)
				end
			end
		end
	end
	for _, when in blows do
		add(when, when + 0.01, function()
			if name == "aparado" then
				CombatSounds.Play("shield", 0.8)
			elseif skill.kind == "attack" and not fail then
				local any = false
				for _, t in targets do
					any = any or t.ok
				end
				CombatSounds.Land(skill, any)
			end
			return function() end, function() end
		end)
	end
	if skill.shot and not fail and skill.shot ~= "arrow" and skill.shot ~= "knife" and m.shots then
		add(m.shots[1].t0, m.shots[1].t0 + 0.01, function()
			CombatSounds.Launch(skill)
			return function() end, function() end
		end)
	end

	-- ---------------------------------------------------------------- the shot, and every frame
	local ignore: { Instance } = { bin, actor }
	for _, t in targets do
		table.insert(ignore, t.figure)
	end
	local shotAt, fov
	if not front then
		-- whoever steps aside goes to the actor's right: seen from the left, they hide no one
		local aside = m.foe == "sidestep" or (skill.shot ~= nil and not first.ok and not fail)
		shotAt, fov = sideShot(at, D, avoid, ignore, if aside then -1 else 1)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = fov
	end
	local over = false
	local function stop()
		if over then
			return
		end
		over = true
		for _, thing in things do
			if thing.begun then
				thing.stop()
			end
		end
		body.hold = nil
		for _, f in undo do
			f()
		end
		bin:Destroy()
	end
	local function step(now: number)
		if over then
			return
		end
		local t = now - t0
		frame = body.frame or frame
		for i = #things, 1, -1 do
			local thing = things[i]
			if t >= thing.to and thing.begun then
				thing.stop()
				table.remove(things, i)
			elseif t >= thing.from then
				thing.begun = true
				thing.step(t)
			end
		end
		if shotAt and t < length then
			local st = m.shakeAt or m.hit
			local q = if m.shake and t > st and t < st + 0.35 then m.shake * (1 - (t - st) / 0.35) else 0
			camera.CFrame = shotAt * C(math.sin(t * 90) * q, math.cos(t * 77) * q, -t * 0.25)
		end
		if t > math.max(length, m.len + 1.3) then
			stop()
		end
	end
	return { step = step, stop = stop, length = length, strike = strike }
end

return CombatStage
