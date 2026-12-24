--!strict
-- Walking legs for the figures a cutscene moves (server Cutscene: the walk step tags the figure
-- "Strider" and sets its "Walking" attribute while it goes). On this client only: while it walks,
-- the hips swing (R6 hips are mirrored, so both get the same angle to alternate), the arms swing
-- against the legs (not the Guide's: his arms hold the staff, TavernLife moves them), and the body
-- bobs a little; when it stops, the joints settle back to rest.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Strides = {}

local STEP_RATE = 8 -- radians of the sine per second
local LEG = math.rad(32)
local ARM = math.rad(22)
local SETTLE = 0.2 -- seconds to ease back to rest

type Joint = { motor: Motor6D, base: CFrame }

local function joint(torso: Instance, name: string): Joint?
	local motor = torso:FindFirstChild(name)
	if motor and motor:IsA("Motor6D") then
		return { motor = motor, base = motor.C0 }
	end
	return nil
end

local active: { [Model]: boolean } = {}

local function stride(figure: Model)
	if active[figure] then
		return
	end
	local torso = figure:FindFirstChild("Torso")
	if not torso then
		return
	end
	active[figure] = true
	local arms = figure:GetAttribute("Life") ~= "guide"
	local legs = { joint(torso, "Right Hip"), joint(torso, "Left Hip") }
	local hands = if arms then { joint(torso, "Right Shoulder"), joint(torso, "Left Shoulder") } else {}
	local phase, amount = 0, 0
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		local walking = figure.Parent ~= nil and figure:GetAttribute("Walking") == true
		amount = math.clamp(amount + (if walking then dt else -dt) / SETTLE, 0, 1)
		phase += dt * STEP_RATE
		local s = math.sin(phase) * amount
		for _, j in legs do
			j.motor.C0 = j.base * CFrame.Angles(0, 0, s * LEG)
		end
		for _, j in hands do
			j.motor.C0 = j.base * CFrame.Angles(0, 0, -s * ARM)
		end
		if not walking and amount <= 0 then
			for _, j in legs do
				j.motor.C0 = j.base
			end
			for _, j in hands do
				j.motor.C0 = j.base
			end
			connection:Disconnect()
			active[figure] = nil
		end
	end)
end

local function watch(figure: Instance)
	if not figure:IsA("Model") then
		return
	end
	if figure:GetAttribute("Walking") == true then
		stride(figure)
	end
	figure:GetAttributeChangedSignal("Walking"):Connect(function()
		if figure:GetAttribute("Walking") == true then
			stride(figure)
		end
	end)
end

function Strides.Start()
	for _, figure in CollectionService:GetTagged("Strider") do
		watch(figure)
	end
	CollectionService:GetInstanceAddedSignal("Strider"):Connect(watch)
end

return Strides
