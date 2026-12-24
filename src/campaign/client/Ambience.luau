--!strict
-- Small life in the scenes, on this client: the light of every flame (tagged "Flicker" by
-- server/SceneKit) trembles a little, and the figures at the camp (tagged "CampLife" by
-- server/Camp, attribute "Life": what each is doing) breathe and go on with it.

local CollectionService = game:GetService("CollectionService")

local Ambience = {}

-- the joints a camper moves, as set by the server, and how: neck { nod, tilt, turn }, the arms' raise
type Body = { neck: Motor6D?, rs: Motor6D?, ls: Motor6D?, base: { [Motor6D]: CFrame }, seed: number }
local bodies: { [Instance]: Body } = setmetatable({}, { __mode = "k" }) :: any

local function bodyOf(fig: Instance): Body
	local b = bodies[fig]
	if b then
		return b
	end
	local made: Body = { base = {}, seed = math.random() * 50 }
	for key, at in { neck = { "Torso", "Neck" }, rs = { "Torso", "Right Shoulder" }, ls = { "Torso", "Left Shoulder" } } do
		local holder = fig:FindFirstChild(at[1])
		local m = holder and holder:FindFirstChild(at[2])
		local rest = m and m:GetAttribute("Rest")
		if m and m:IsA("Motor6D") and typeof(rest) == "CFrame" then
			(made :: any)[key] = m
			made.base[m] = rest
		end
	end
	if made.neck and made.rs and made.ls then
		bodies[fig] = made
	end
	return made
end

local function live(fig: Instance, t: number)
	local b = bodyOf(fig)
	local life = fig:GetAttribute("Life")
	t += b.seed
	local breath = math.sin(t * 1.5)
	local function set(m: Motor6D?, turn: CFrame)
		if m then
			m.C0 = b.base[m] * turn
		end
	end
	local nod, look, right, left = breath * 0.02, math.noise(t * 0.2, 5) * 0.35, breath * 0.02, breath * 0.02
	if life == "afia" then -- the stone along the blade, a stop to try the edge now and then
		local at = t % 9
		local stroke = if at < 6.5 then math.sin(at * 4.2) else 0
		right += stroke * 0.16
		look *= 0.2
		nod += if at > 7 and at < 8.5 then 0.12 else 0
	elseif life == "aquece" then -- the palms turned to the fire, nearer and back
		right += math.sin(t * 0.8) * 0.07
		left += math.sin(t * 0.8 + 0.7) * 0.07
	elseif life == "vigia" then -- the dark searched from one side to the other; the staff arm still
		look = math.sin(t * 0.32) * 0.5
		right = 0
	elseif life == "deita" then
		right, left = 0, 0
	end
	set(b.neck, CFrame.Angles(nod, 0, look))
	set(b.rs, CFrame.Angles(0, 0, right))
	set(b.ls, CFrame.Angles(0, 0, -left))
end

function Ambience.Start()
	game:GetService("RunService").PreRender:Connect(function()
		for _, fig in CollectionService:GetTagged("CampLife") do
			if fig:IsDescendantOf(workspace) then
				live(fig, os.clock())
			end
		end
	end)
	task.spawn(function()
		local seeds: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
		while true do
			local t = os.clock()
			for _, l in CollectionService:GetTagged("Flicker") do
				local base = l:GetAttribute("Base")
				if l:IsA("PointLight") and type(base) == "number" then
					local seed = seeds[l] or math.random() * 100
					seeds[l] = seed
					l.Brightness = base * (1 + math.noise(t * 2.4, seed) * 0.35)
				end
			end
			task.wait(0.08)
		end
	end)
end

return Ambience
