--!strict
-- Rolls a real-looking 3D die on the scene's floor, on this client: the die (ReplicatedStorage/
-- Dice/<d6>, modelled in art/dice/dice.py) gets its numbers written on its faces (gold on dark
-- resin, like real dice; 6 and 9 underlined), is thrown from the camera's side, hops a few
-- times losing height, tumbles with a spin that dies down, and settles with the RESULT face up
-- (the result is decided before the roll, as the server will decide it). A d4 is read at its
-- top vertex, like a real one; its numbers are small even so, so when it settles its result also
-- floats over it, big, in the dice's gold (the other dice too, when seen from far: `tag`).
--
--   DiceRoller.Roll(sides, result, landAt, from) -> Model   (yields until it settles)
-- The die stays on the floor until DiceRoller.Clear() (or the next roll).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local DiceData = require(ReplicatedStorage.Shared.DiceData) :: any

local DiceRoller = {}

local GOLD = Color3.fromRGB(232, 196, 112)
local ROLL_SOUND = 9114073627 -- Dice Roll, ProSoundEffects
local DURATION = 1.7
local SCALE = 1.8 -- bigger than a real die next to a character, so the numbers read from the camera

local current: Model? = nil

-- The data is in the axes of art/dice (x, z, -y of Blender); the imported meshes came in turned
-- 180 degrees around Y (ReplicatedStorage/Dice has Flip = true).
local function fix(v: Vector3, flip: boolean): Vector3
	return if flip then Vector3.new(-v.X, v.Y, -v.Z) else v
end

-- The die with its numbers: a Model whose PrimaryPart is the die, labels as thin parts on the faces.
local function build(sides: number): (Model, any, boolean)
	local folder = ReplicatedStorage:WaitForChild("Dice")
	local name = "d" .. sides
	local data = DiceData[name]
	local flip = folder:GetAttribute("Flip") == true
	local model = Instance.new("Model")
	model.Name = "Die_" .. name
	local body = (folder:WaitForChild(name) :: BasePart):Clone()
	body.CFrame = CFrame.new()
	body.Anchored = true
	body.CastShadow = true
	body.Parent = model
	model.PrimaryPart = body
	for _, face in data.faces do
		local n = fix(face.n, flip)
		local up = fix(face.up, flip)
		local c = fix(face.c, flip)
		local back = -n
		local right = up:Cross(back)
		local side = face.r * (if sides == 4 then 1.75 else 1.35)
		local label = Instance.new("Part")
		label.Name = "Label" .. face.v
		label.Anchored = true
		label.CanCollide = false
		label.CanQuery = false
		label.CanTouch = false
		label.CastShadow = false
		label.Transparency = 1
		label.Size = Vector3.new(side, side, 0.02)
		-- the label's front (-Z) looks out of the face
		label.CFrame = CFrame.fromMatrix(c + n * 0.012, right, up, back)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.LightInfluence = 0.6
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 160
		gui.Parent = label
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.Merriweather
		t.TextScaled = true
		t.RichText = true
		t.TextColor3 = GOLD
		t.TextStrokeColor3 = Color3.fromRGB(60, 30, 10)
		t.TextStrokeTransparency = 0.4
		-- 6 and 9 are underlined on real dice, so they can't be mistaken
		local underline = (face.v == 6 or face.v == 9) and sides > 6
		t.Text = if underline then `<u>{face.v}</u>` else tostring(face.v)
		t.Parent = gui
		label.Parent = model
	end
	return model, data, flip
end

-- The die's orientation with `result` up (a random turn around the vertical).
local function restingRotation(data: any, flip: boolean, sides: number, result: number, rng: Random): CFrame
	local dir: Vector3
	if sides == 4 then
		dir = Vector3.yAxis
		for _, v in data.vertices do
			if v.v == result then
				dir = fix(v.p, flip).Unit
			end
		end
	else
		dir = Vector3.yAxis
		for _, f in data.faces do
			if f.v == result then
				dir = fix(f.n, flip).Unit
			end
		end
	end
	local up = Vector3.yAxis
	local axis = dir:Cross(up)
	local angle = math.acos(math.clamp(dir:Dot(up), -1, 1))
	local turn = if axis.Magnitude < 1e-4
		then (if dir.Y > 0 then CFrame.identity else CFrame.Angles(math.pi, 0, 0))
		else CFrame.fromAxisAngle(axis.Unit, angle)
	return CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0) * turn
end

-- How high the centre rests above the floor: the distance from the centre to a face.
local function restingHeight(data: any): number
	local f = data.faces[1]
	return math.abs(f.c:Dot(f.n))
end

-- What stood over the landed die (trees, houses, clouds...), see-through until it is cleared, so
-- the number reads; figures (anything with a Humanoid, or a fighter) are left alone.
local faded: { [BasePart]: number } = {}

local function unfade()
	for p, before in faded do
		if p.Parent then
			p.LocalTransparencyModifier = before
		end
	end
	table.clear(faded)
end

local function fadeOver(at: Vector3, die: Model)
	-- the props are not queryable (CanQuery off), so look through the parts themselves: anything
	-- above the die inside a column leaning toward the camera
	local camera = workspace.CurrentCamera
	local toCamera = (camera.CFrame.Position - at).Unit
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and not p:IsDescendantOf(die) and p.Transparency < 1 and not faded[p] then
			local rel = p.Position - at
			if rel.Y > 0.3 and rel.Magnitude < 14 and p.Size.X < 30 and p.Size.Z < 30 then
				-- distance from the line die -> camera, measured flat
				local along = math.max(0, rel:Dot(toCamera))
				local nearest = at + toCamera * along
				local off = Vector3.new(p.Position.X - nearest.X, 0, p.Position.Z - nearest.Z)
				if off.Magnitude < 2.4 + p.Size.Magnitude * 0.25 then
					local model = p:FindFirstAncestorOfClass("Model")
					local isFigure = model ~= nil and (model:FindFirstChildOfClass("Humanoid") ~= nil or model:GetAttribute("Fighter") ~= nil
						or model:GetAttribute("Beast") ~= nil or model.Name == "PartyToken")
					if not isFigure then
						faded[p] = p.LocalTransparencyModifier
						p.LocalTransparencyModifier = 0.8
					end
				end
			end
		end
	end
end

function DiceRoller.Clear()
	unfade()
	if current then
		current:Destroy()
		current = nil
	end
end

-- Throws a d`sides` from `from` (a point toward the camera) to land on the floor at `landAt`
-- (a CFrame on the floor), showing `result`. Yields until it settles; returns the die.
-- `scale`: its size (default SCALE; bigger when seen from far, as over the combat board).
function DiceRoller.Roll(sides: number, result: number, landAt: CFrame, from: Vector3, scale: number?, tagged: boolean?): Model
	local size = scale or SCALE
	DiceRoller.Clear()
	local rng = Random.new()
	local model, data, flip = build(sides)
	model:ScaleTo(size)
	local final = restingRotation(data, flip, sides, result, rng)
	local rest = restingHeight(data) * size
	local target = landAt.Position + Vector3.new(0, rest, 0)
	local start = from
	model:PivotTo(CFrame.new(start))
	model.Parent = workspace
	current = model

	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. ROLL_SOUND
	sound.Volume = 0.8
	sound.Parent = SoundService
	task.delay(DURATION * 0.22, function()
		SoundService:PlayLocalSound(sound)
		task.delay(3, function()
			sound:Destroy()
		end)
	end)

	-- the tumble: a random spin axis and speed that die down; the last part eases into `final`
	local axis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-1, 1)).Unit
	local spin = rng:NextNumber(5, 7) * math.pi
	local startTurn = CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
	-- hops: (start, end, peak height) as fractions of the roll; the first one is the fall
	local hops = { { 0.0, 0.3, 0 }, { 0.3, 0.55, 1.1 }, { 0.55, 0.74, 0.45 }, { 0.74, 0.86, 0.14 } }
	local dropHeight = start.Y - target.Y
	local t = 0
	while t < DURATION do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / DURATION)
		-- across the floor: fast at first, slowing down (ease out)
		local glide = 1 - (1 - math.min(1, s / 0.9)) ^ 2.2
		local flat = Vector3.new(start.X, 0, start.Z):Lerp(Vector3.new(target.X, 0, target.Z), glide)
		local height = 0
		for i, hop in hops do
			if s >= hop[1] and s < hop[2] then
				local u = (s - hop[1]) / (hop[2] - hop[1])
				if i == 1 then
					height = dropHeight * (1 - u * u) -- falling
				else
					height = hop[3] * 4 * u * (1 - u) -- a hop
				end
			end
		end
		-- the spin slows to a stop; from 72% it settles into the result
		local turned = startTurn * CFrame.fromAxisAngle(axis, spin * (1 - (1 - s) ^ 2.5))
		local settle = math.clamp((s - 0.72) / 0.28, 0, 1)
		settle = settle * settle * (3 - 2 * settle)
		local rot = turned:Lerp(final, settle)
		model:PivotTo(CFrame.new(Vector3.new(flat.X, target.Y + height, flat.Z)) * rot.Rotation)
	end
	model:PivotTo(CFrame.new(target) * final.Rotation)
	fadeOver(target, model)
	if sides == 4 or tagged then
		local high = if sides == 4 then 1.9 else 1.15
		local tag = Instance.new("BillboardGui")
		tag.Name = "Result"
		tag.Size = UDim2.fromScale((high - 0.4) * size, (high - 0.4) * size)
		tag.StudsOffsetWorldSpace = Vector3.new(0, high * size, 0)
		tag.AlwaysOnTop = true
		tag.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.Merriweather
		t.TextScaled = true
		t.Text = tostring(result)
		t.TextColor3 = GOLD
		t.TextStrokeColor3 = Color3.fromRGB(60, 30, 10)
		t.TextStrokeTransparency = 0
		t.TextTransparency = 1
		t.TextStrokeTransparency = 1
		t.Parent = tag
		tag.Adornee = model.PrimaryPart
		tag.Parent = model
		local scale = Instance.new("UIScale")
		scale.Scale = 0.4
		scale.Parent = t
		local info = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		game:GetService("TweenService"):Create(scale, info, { Scale = 1 }):Play()
		game:GetService("TweenService"):Create(t, TweenInfo.new(0.2), { TextTransparency = 0, TextStrokeTransparency = 0 }):Play()
	end
	return model
end

return DiceRoller
