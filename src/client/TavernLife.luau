--!strict
-- Life in the tavern, on this client only: the NPCs built by the server (Tavern.NPCS, tagged
-- with a "Life" attribute) move a little so the room never looks frozen, and a crowd murmurs.
--   sit      patrons: now and then drink (the mug to the mouth), turn their heads to talk, gesture
--   barkeep  wipes the counter with one arm, looks around
--   walk     the serving girl walks the aisles (Tavern.WALK_PATH), pausing at each stop
-- Everything moves the figures' joints (Motor6D.C0) or anchored roots locally; the server never
-- sees it, so it costs no network and each player has their own lively tavern.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local TavernLife = {}

-- Talk in the room: a lively bar (voices, laughter, mugs), loud enough to hear over the music,
-- plus a few laughs now and then from the tables.
local CROWD = 9116319662 -- Lively Bar Walla 2, ProSoundEffects
local CROWD_VOLUME = 0.6
local WALK_SPEED = 5.5
local STEP_RATE = 7 -- leg swing speed (radians per second of the sine)

type Joints = { [string]: { motor: Motor6D, base: CFrame } }

-- Waits for the parts to arrive: with streaming, a figure's model can reach this client before
-- its torso and joints do.
local function joints(figure: Model): Joints?
	local torso = figure:WaitForChild("Torso", 20)
	if not torso then
		return nil
	end
	local result: Joints = {}
	for _, name in { "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" } do
		local motor = torso:WaitForChild(name, 10)
		if motor and motor:IsA("Motor6D") then
			result[name] = { motor = motor, base = motor.C0 }
		end
	end
	return result
end

-- Turns a joint from its posed rest by `angle` (radians, around the joint's swing axis).
local function move(j: Joints, name: string, angle: number, seconds: number, twist: number?)
	local joint = j[name]
	if not joint then
		return
	end
	local goal = joint.base * CFrame.Angles(twist or 0, 0, angle)
	if seconds <= 0 then
		joint.motor.C0 = goal
	else
		TweenService:Create(joint.motor, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { C0 = goal }):Play()
	end
end

local function alive(figure: Model): boolean
	return figure.Parent ~= nil
end

-- A seated patron: random small gestures with pauses.
local function patron(figure: Model, rng: Random)
	local j = joints(figure)
	if not j then
		return
	end
	task.wait(rng:NextNumber(0, 4))
	while alive(figure) do
		local pick = rng:NextInteger(1, 4)
		if pick == 1 then -- drink: the right arm up to the mouth, a sip, back down
			move(j, "Right Shoulder", math.rad(85), 0.6, math.rad(-12))
			move(j, "Neck", 0, 0.6, math.rad(-12))
			task.wait(1.4)
			move(j, "Right Shoulder", 0, 0.6)
			move(j, "Neck", 0, 0.6)
		elseif pick == 2 then -- talk: turn the head to a neighbour and gesture
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			move(j, "Neck", math.rad(28 * side), 0.5)
			task.wait(0.4)
			for _ = 1, rng:NextInteger(2, 3) do
				move(j, "Left Shoulder", math.rad(-25), 0.3)
				task.wait(0.35)
				move(j, "Left Shoulder", 0, 0.3)
				task.wait(0.35)
			end
			task.wait(rng:NextNumber(0.5, 1.5))
			move(j, "Neck", 0, 0.6)
		elseif pick == 3 then -- laugh: lean the head back a moment
			move(j, "Neck", 0, 0.25, math.rad(14))
			task.wait(0.5)
			move(j, "Neck", 0, 0.4)
		else -- just look around
			move(j, "Neck", math.rad(rng:NextNumber(-35, 35)), 0.8)
			task.wait(rng:NextNumber(1, 2.5))
			move(j, "Neck", 0, 0.8)
		end
		task.wait(rng:NextNumber(2.5, 6))
	end
end

-- The barkeep: wipes the counter in circles with the left arm, looks up now and then.
local function barkeep(figure: Model, rng: Random)
	local j = joints(figure)
	if not j then
		return
	end
	local t = 0
	local look = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not alive(figure) then
			connection:Disconnect()
			return
		end
		t += dt
		local wipe = j["Left Shoulder"]
		if wipe then
			wipe.motor.C0 = wipe.base * CFrame.Angles(math.sin(t * 3) * 0.25, 0, math.cos(t * 3) * 0.12)
		end
	end)
	while alive(figure) do
		task.wait(rng:NextNumber(3, 7))
		look = rng:NextNumber(-40, 40)
		move(j, "Neck", math.rad(look), 0.7)
		task.wait(rng:NextNumber(1, 2))
		move(j, "Neck", 0, 0.7)
	end
end

-- Whether a standing figure (the Guide, or one a cutscene is walking) is just ahead of `at`,
-- going `way`: the serving girl stops rather than walk through them.
local function blocked(self: Model, at: Vector3, way: Vector3): boolean
	local folder = self.Parent
	if not folder then
		return false
	end
	for _, other in folder:GetChildren() do
		if other ~= self and other:IsA("Model") and (other:GetAttribute("Life") == "guide" or other:GetAttribute("Walking") == true) then
			local r = other:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				local d = Vector3.new(r.Position.X - at.X, 0, r.Position.Z - at.Z)
				if d.Magnitude < 3 and d:Dot(way) > 0 then
					return true
				end
			end
		end
	end
	return false
end

-- The serving girl: walks the path back and forth, legs and arms swinging, pausing at stops.
local function walker(figure: Model, path: { Vector3 }, origin: CFrame, rng: Random)
	local j = joints(figure)
	local root = figure:WaitForChild("HumanoidRootPart", 20) :: BasePart?
	if not (j and root and #path >= 2) then
		return
	end
	local height = 3 * figure:GetScale()
	local points = {}
	for _, p in path do
		table.insert(points, (origin * CFrame.new(p)).Position + Vector3.new(0, height, 0))
	end
	-- R6 joints are mirrored: "forward" is +angle on the right side and -angle on the left. Legs
	-- alternate, and each arm swings against the leg on its side, so in joint angles both hips
	-- share one value and both shoulders the opposite one.
	local function swing(phase: number, amount: number)
		local a = math.sin(phase) * amount
		for name, k in { ["Right Hip"] = 1, ["Left Hip"] = 1, ["Right Shoulder"] = -0.7, ["Left Shoulder"] = -0.7 } do
			local joint = j[name]
			if joint then
				joint.motor.C0 = joint.base * CFrame.Angles(0, 0, a * k)
			end
		end
	end
	local index, direction = 1, 1
	root.CFrame = CFrame.lookAt(points[1], points[2])
	while alive(figure) do
		local nextIndex = index + direction
		if nextIndex < 1 or nextIndex > #points then
			direction = -direction
			nextIndex = index + direction
		end
		local from, to = points[index], points[nextIndex]
		local distance = (to - from).Magnitude
		local elapsed, phase = 0, 0
		local way = (to - from).Unit
		while elapsed < distance / WALK_SPEED and alive(figure) do
			local dt = RunService.Heartbeat:Wait()
			-- someone standing in her way (the Guide, or anyone a cutscene walks): she waits
			if blocked(figure, root.Position, way) then
				swing(phase, 0)
				continue
			end
			elapsed += dt
			phase += dt * STEP_RATE
			local p = from:Lerp(to, math.min(1, elapsed / (distance / WALK_SPEED)))
			root.CFrame = CFrame.lookAt(p, p + (to - from).Unit * Vector3.new(1, 0, 1))
			swing(phase, math.rad(32))
		end
		swing(0, 0)
		index = nextIndex
		-- a pause at the ends (serving, at the bar) and sometimes on the way
		if index == 1 or index == #points or rng:NextNumber() < 0.35 then
			move(j, "Right Shoulder", math.rad(60), 0.4) -- holds out a tray / a mug
			task.wait(rng:NextNumber(1.5, 3.5))
			move(j, "Right Shoulder", 0, 0.4)
			task.wait(0.4)
		end
	end
end

local crowd: Sound? = nil

-- The party's own characters on their stools: they breathe (shoulders rise and fall, the head
-- follows), and now and then look around. Returns a function that stops it and puts the joints back.
function TavernLife.Breathe(character: Model): () -> ()
	local j = joints(character)
	if not j then
		return function() end
	end
	local rng = Random.new()
	local t = rng:NextNumber(0, 6)
	local look, lookGoal, nextLook = 0, 0, rng:NextNumber(2, 5)
	local connection = RunService.Heartbeat:Connect(function(dt)
		if not character.Parent then
			return
		end
		t += dt
		nextLook -= dt
		if nextLook <= 0 then
			lookGoal = if lookGoal ~= 0 then 0 else math.rad(rng:NextNumber(-35, 35))
			nextLook = rng:NextNumber(2, 6)
		end
		look += (lookGoal - look) * math.min(1, dt * 2.5)
		local breath = math.sin(t * 1.6) -- about one breath every 4 seconds
		for name, side in { ["Right Shoulder"] = 1, ["Left Shoulder"] = -1 } do
			local joint = j[name]
			if joint then
				joint.motor.C0 = joint.base * CFrame.new(0, breath * 0.04, 0) * CFrame.Angles(0, 0, side * breath * 0.03)
			end
		end
		local neck = j["Neck"]
		if neck then
			neck.motor.C0 = neck.base * CFrame.Angles(breath * 0.035, 0, look)
		end
	end)
	return function()
		connection:Disconnect()
		for _, joint in j do
			joint.motor.C0 = joint.base
		end
	end
end

-- The Guide waiting by the door, staff in his right fist: he breathes, his free arm sways a little,
-- he looks around the room, and every few seconds lifts the staff and sets it down with a tap,
-- like someone used to walking with it. The right arm (and the staff welded to it) moves little,
-- so the staff's foot stays on the floor.
local function guide(figure: Model, rng: Random)
	local j = joints(figure)
	if not j then
		return
	end
	local t = rng:NextNumber(0, 6)
	local look, lookGoal, nextLook = 0, 0, rng:NextNumber(2, 4)
	local tapAt, tapT = rng:NextNumber(4, 7), -1
	local walking = false
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not figure.Parent then
			connection:Disconnect()
			return
		end
		t += dt
		nextLook -= dt
		if nextLook <= 0 then
			lookGoal = if lookGoal ~= 0 then 0 else math.rad(rng:NextNumber(-40, 40))
			nextLook = rng:NextNumber(2.5, 6)
		end
		look += (lookGoal - look) * math.min(1, dt * 2)
		local breath = math.sin(t * 1.5)
		-- the staff tap: lift (0.3 s), set down (0.18 s), a small settle
		tapAt -= dt
		if tapAt <= 0 and tapT < 0 then
			tapT = 0
		end
		local lift = 0
		if tapT >= 0 then
			tapT += dt
			if tapT < 0.3 then
				lift = math.sin(tapT / 0.3 * math.pi / 2)
			elseif tapT < 0.48 then
				lift = 1 - (tapT - 0.3) / 0.18
			elseif tapT < 0.7 then
				lift = -0.15 * math.sin((tapT - 0.48) / 0.22 * math.pi)
			else
				tapT = -1
				tapAt = rng:NextNumber(5, 10)
			end
		end
		local right = j["Right Shoulder"]
		if right then
			right.motor.C0 = right.base * CFrame.new(0, breath * 0.025 + lift * 0.22, 0) * CFrame.Angles(0, 0, lift * math.rad(4))
		end
		local left = j["Left Shoulder"]
		if left then
			left.motor.C0 = left.base * CFrame.new(0, breath * 0.03, 0) * CFrame.Angles(0, 0, math.sin(t * 0.7) * 0.05 - 0.04)
		end
		local neck = j["Neck"]
		if neck then
			neck.motor.C0 = neck.base * CFrame.Angles(breath * 0.03 + lift * 0.04, 0, if walking then 0 else look)
		end
		-- walking (a cutscene moves him): he looks ahead; the legs are the campaign's Strides
		walking = figure:GetAttribute("Walking") == true
	end)
end

-- Leaving the tavern: the room's sound fades out.
function TavernLife.Stop()
	local s = crowd
	crowd = nil
	if s then
		local fade = TweenService:Create(s, TweenInfo.new(1), { Volume = 0 })
		fade.Completed:Once(function()
			s:Destroy()
		end)
		fade:Play()
	end
end

-- Starts the life of one tavern (call once per tavern the player sees).
function TavernLife.Start(tavern: Model, walkPath: { Vector3 })
	local origin = tavern:GetPivot()
	local folder = tavern:WaitForChild("NPCs", 10)
	if folder then
		local rng = Random.new()
		local function begin(figure: Instance)
			if not figure:IsA("Model") then
				return
			end
			-- the server tags the figure once it is posed
			local life = figure:GetAttribute("Life")
			if not life then
				figure:GetAttributeChangedSignal("Life"):Wait()
				life = figure:GetAttribute("Life")
			end
			if life == "sit" then
				patron(figure, rng)
			elseif life == "barkeep" then
				barkeep(figure, rng)
			elseif life == "walk" then
				walker(figure, walkPath, origin, rng)
			elseif life == "guide" then
				guide(figure, rng)
			elseif life == "member" then
				TavernLife.Breathe(figure) -- a stand-in for a party member (Studio)
			end
		end
		for _, figure in folder:GetChildren() do
			task.spawn(begin, figure)
		end
		folder.ChildAdded:Connect(function(figure)
			task.spawn(begin, figure)
		end)
	end
	if not crowd then
		local s = Instance.new("Sound")
		s.Name = "Crowd"
		s.SoundId = "rbxassetid://" .. CROWD
		s.Looped = true
		s.Volume = 0
		s.Parent = SoundService
		s:Play()
		TweenService:Create(s, TweenInfo.new(2.5), { Volume = CROWD_VOLUME }):Play()
		crowd = s
	end
end

return TavernLife
