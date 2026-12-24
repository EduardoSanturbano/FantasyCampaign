--!strict
-- The wolf's body in a fight (server/Enemies.BuildBeast makes its joints, client/CombatAnims.Pose
-- calls this every frame): standing low and uneasy, the trot, the bite's leap, being hit, the
-- sidestep and the fall. Each joint turns by { pitch, yaw, roll }: pitch lifts what points forward
-- and swings a leg forward; `move` shifts the body (z minus is forward).

local WolfAnims = {}

type Pose = { [string]: Vector3 }
type Rig = { motors: { [string]: Motor6D }, base: { [string]: CFrame }, pose: Pose }

local V = Vector3.new
local ZERO = Vector3.zero
local LIMBS = { "Corpo", "Cabeca", "Boca", "Cauda", "FE", "FE2", "FD", "FD2", "TE", "TE2", "TD", "TD2" }

-- standing: the head low between the shoulders, looking up from under its brow
local STAND: Pose = {
	Cabeca = V(-0.2, 0, 0), Boca = V(-0.1, 0, 0), Cauda = V(0.1, 0, 0),
}
-- before the leap: chest down, haunches up, legs folded
local CROUCH: Pose = {
	move = V(0, -0.55, 0.75), Corpo = V(-0.14, 0, 0), Cabeca = V(-0.02, 0, 0), Boca = V(-0.28, 0, 0), Cauda = V(-0.55, 0, 0),
	FE = V(0.75, 0, 0), FE2 = V(-1.15, 0, 0), FD = V(0.6, 0, 0), FD2 = V(-1.0, 0, 0),
	TE = V(0.5, 0, 0), TE2 = V(-0.45, 0, 0), TD = V(0.4, 0, 0), TD2 = V(-0.35, 0, 0),
}
-- the leap: stretched out in the air, the jaws open
local LEAP: Pose = {
	move = V(0, 0.75, -1.3), Corpo = V(0.2, 0, 0), Cabeca = V(0.3, 0, 0), Boca = V(-0.75, 0, 0), Cauda = V(-0.4, 0, 0),
	FE = V(1.2, 0, 0), FE2 = V(-0.35, 0, 0), FD = V(1.0, 0, 0), FD2 = V(-0.5, 0, 0),
	TE = V(-0.75, 0, 0), TE2 = V(0.1, 0, 0), TD = V(-0.6, 0, 0), TD2 = V(0.05, 0, 0),
}
-- the jaws shut on it, the head wrenched to a side and the other
local BITE: Pose = {
	move = V(0, 0.15, -2.1), Corpo = V(0.04, 0, 0), Cabeca = V(-0.15, 0.4, 0.35), Boca = V(0.06, 0, 0), Cauda = V(-0.5, 0.3, 0),
	FE = V(0.55, 0, 0), FE2 = V(-0.4, 0, 0), FD = V(0.35, 0, 0), FD2 = V(-0.3, 0, 0),
	TE = V(-0.45, 0, 0), TE2 = V(0.2, 0, 0), TD = V(-0.3, 0, 0), TD2 = V(0.15, 0, 0),
}
local SHAKE: Pose = table.clone(BITE)
SHAKE.Cabeca = V(-0.1, -0.45, -0.4)
SHAKE.Cauda = V(-0.5, -0.3, 0)
-- hit: thrown back, the head up and away, the tail tucked
local HURT: Pose = {
	move = V(0.15, -0.3, 0.8), Corpo = V(0.1, 0.12, 0.12), Cabeca = V(0.35, 0.65, 0.3), Boca = V(-0.6, 0, 0), Cauda = V(0.9, 0, 0),
	FE = V(0.55, 0, 0), FE2 = V(-0.35, 0, 0), FD = V(0.65, 0, 0), FD2 = V(-0.6, 0, 0),
	TE = V(0.45, 0, 0), TE2 = V(-0.6, 0, 0), TD = V(0.35, 0, 0), TD2 = V(-0.5, 0, 0),
}
-- a jump aside, low
local DODGE: Pose = {
	move = V(1.7, 0.25, 0.7), Corpo = V(0.05, -0.2, -0.18), Cabeca = V(-0.05, 0.3, 0), Boca = V(-0.3, 0, 0), Cauda = V(-0.2, 0.5, 0),
	FE = V(0.4, 0, 0.3), FE2 = V(-0.6, 0, 0), FD = V(0.3, 0, 0.3), FD2 = V(-0.5, 0, 0),
	TE = V(-0.2, 0, 0.3), TE2 = V(-0.2, 0, 0), TD = V(-0.3, 0, 0.3), TD2 = V(-0.2, 0, 0),
}
-- on its side, the legs let go
local LYING: Pose = {
	Corpo = V(0, 0, 0), Cabeca = V(-0.3, 0.1, -0.12), Boca = V(-0.35, 0, 0), Cauda = V(0.5, 0, 0),
	FE = V(0.55, 0, 0), FE2 = V(-0.7, 0, 0), FD = V(0.15, 0, 0), FD2 = V(-0.35, 0, 0),
	TE = V(0.3, 0, 0), TE2 = V(-0.35, 0, 0), TD = V(-0.1, 0, 0), TD2 = V(-0.15, 0, 0),
}

-- { time from the strike, pose, how it gets there }
local KEYS: { [string]: { { any } } } = {
	bite = { { -0.95, STAND }, { -0.5, CROUCH, "out" }, { -0.24, CROUCH }, { -0.05, LEAP, "out" }, { 0.03, BITE, "in" }, { 0.2, SHAKE }, { 0.36, BITE }, { 0.52, SHAKE }, { 1.05, STAND } },
	hurt = { { 0, STAND }, { 0.09, HURT, "out" }, { 0.3, HURT }, { 0.85, STAND } },
	dodge = { { -0.22, STAND }, { 0.02, DODGE, "out" }, { 0.4, DODGE }, { 0.95, STAND } },
}

local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function rigOf(fig: Model): Rig?
	local r = rigs[fig]
	if r then
		return r
	end
	local motors, base = {}, {}
	for _, name in LIMBS do
		local p = fig:FindFirstChild("L_" .. name)
		local j = p and p:FindFirstChild("J_" .. name)
		local rest = j and j:GetAttribute("Rest")
		if not (j and j:IsA("Motor6D") and typeof(rest) == "CFrame") then
			return nil -- still arriving
		end
		motors[name], base[name] = j, rest
	end
	local made: Rig = { motors = motors, base = base, pose = STAND }
	rigs[fig] = made
	return made
end

local function mix(a: Pose, b: Pose, k: number): Pose
	local out: Pose = { move = (a.move or ZERO):Lerp(b.move or ZERO, k) }
	for _, l in LIMBS do
		out[l] = (a[l] or ZERO):Lerp(b[l] or ZERO, k)
	end
	return out
end

local function sample(keys: { { any } }, t: number): Pose?
	if t < keys[1][1] or t >= keys[#keys][1] then
		return nil
	end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t < b[1] then
			local k = (t - a[1]) / (b[1] - a[1])
			k = if b[3] == "out" then 1 - (1 - k) ^ 3 elseif b[3] == "in" then k * k else k * k * (3 - 2 * k)
			return mix(a[2], b[2], k)
		end
	end
	return nil
end

-- `body` is the fight's record of the figure (client/CombatAnims.Body): its action, its fall
function WolfAnims.Pose(fig: Model, body: any, moving: boolean, now: number)
	local rig = rigOf(fig)
	if not rig then
		return
	end
	local goal: Pose = STAND
	local pace = 0.25 -- how much of the way to the goal each frame (at 60)
	if fig:GetAttribute("Down") then
		body.action = nil
		goal, pace = LYING, 0.12
	else
		local action = body.action
		if action and action.kind == "react" and moving then
			body.action, action = nil, nil
		end
		local acted: Pose? = nil
		if action then
			local name = if action.name == "bite" then "bite" elseif action.name == "dodge" or action.name == "sidestep" then "dodge" else "hurt"
			local keys = KEYS[name]
			local t = now - action.t0
			acted = sample(keys, t)
			if acted and action.still then -- the server moves it
				acted.move = V(0, (acted.move or ZERO).Y, 0)
			elseif t >= keys[#keys][1] then
				body.action = nil
			end
		end
		if acted then
			goal, pace = acted, 1
		elseif moving then
			-- the trot: the legs in crossed pairs, the paws lifted as they come forward
			local s = now * 11 + body.seed
			local a, b = math.sin(s), math.cos(s)
			goal = {
				move = V(0, math.abs(b) * 0.16, 0), Corpo = V(b * a * 0.05, 0, a * 0.04),
				Cabeca = V(-0.12 + b * a * 0.08, 0, 0), Boca = V(-0.2, 0, 0), Cauda = V(-0.25, a * 0.2, 0),
				FE = V(a * 0.62, 0, 0), FE2 = V(-math.max(0, b) * 0.95, 0, 0), TD = V(a * 0.55, 0, 0), TD2 = V(-math.max(0, b) * 0.6, 0, 0),
				FD = V(-a * 0.62, 0, 0), FD2 = V(-math.max(0, -b) * 0.95, 0, 0), TE = V(-a * 0.55, 0, 0), TE2 = V(-math.max(0, -b) * 0.6, 0, 0),
			}
			pace = 0.5
		else
			-- waiting: the breath, the weight from side to side, the head following something, the
			-- tail slow; now and then the lips lift
			local t = now + body.seed
			local breath = math.sin(t * 2.1)
			local snarl = math.max(0, math.sin(t * 0.55) - 0.75) * 4
			local shift = math.sin(t * 0.7) * 0.05
			goal = mix(STAND, STAND, 0)
			goal.move = V(shift, breath * 0.035 - 0.03, 0)
			goal.Corpo = V(breath * 0.012, 0, -shift * 0.35)
			goal.Cabeca = V(-0.2 - breath * 0.03 - snarl * 0.12, math.noise(t * 0.35, 3) * 0.7, math.noise(t * 0.3, 9) * 0.25)
			goal.Boca = V(-0.08 - snarl * 0.3 + math.sin(t * 31) * snarl * 0.03, 0, 0)
			goal.Cauda = V(0.1 + breath * 0.04, math.sin(t * 1.3) * 0.28, 0)
			-- the paws stay where they are while the body shifts over them
			for _, l in { "FE", "FD", "TE", "TD" } do
				goal[l] = V(0, 0, -shift * 0.35)
			end
		end
	end
	rig.pose = if pace >= 1 then goal else mix(rig.pose, goal, pace)
	for _, name in LIMBS do
		local a = rig.pose[name] or ZERO
		local cf = rig.base[name] * CFrame.Angles(a.X, a.Y, a.Z)
		rig.motors[name].C0 = if name == "Corpo" then cf + (rig.pose.move or ZERO) else cf
	end
end

return WolfAnims
