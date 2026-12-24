--!strict
-- An open scene on this client (server/BrumavaleService): your character walks the village
-- with the usual camera; the light is a grey, ash-heavy dusk with fog; things worth a look
-- (the clues: models with a ClickDetector) light up under the mouse. While a cutscene plays,
-- CutscenePlayer has the camera; when it ends the camera comes back to your character.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TravelView = require(script.Parent.TravelView)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ExploreView = {}
ExploreView.active = false

-- the light of each place: Brumavale's grey, ash-heavy dusk; Khaz-Dorun's cold mountain day
local LOOKS = {
	brumavale = {
		ClockTime = 17.2,
		Brightness = 1.3,
		Ambient = Color3.fromRGB(104, 104, 102),
		OutdoorAmbient = Color3.fromRGB(128, 128, 124),
		ColorShift_Top = Color3.fromRGB(210, 210, 205),
		FogColor = Color3.fromRGB(150, 150, 146),
		FogStart = 15,
		FogEnd = 170,
	},
	ninho = {
		ClockTime = 16.8,
		Brightness = 1.5,
		Ambient = Color3.fromRGB(140, 112, 102),
		OutdoorAmbient = Color3.fromRGB(154, 116, 100),
		ColorShift_Top = Color3.fromRGB(255, 150, 100),
		FogColor = Color3.fromRGB(132, 74, 54),
		FogStart = 40,
		FogEnd = 210,
	},
	elarin = {
		ClockTime = 10,
		Brightness = 0.95,
		Ambient = Color3.fromRGB(82, 94, 86),
		OutdoorAmbient = Color3.fromRGB(120, 150, 130),
		ColorShift_Top = Color3.fromRGB(220, 240, 225),
		FogColor = Color3.fromRGB(176, 200, 186),
		FogStart = 25,
		FogEnd = 200,
	},
	torre = {
		ClockTime = 16.5,
		Brightness = 0.9,
		Ambient = Color3.fromRGB(92, 92, 94),
		OutdoorAmbient = Color3.fromRGB(110, 110, 112),
		ColorShift_Top = Color3.fromRGB(180, 180, 182),
		FogColor = Color3.fromRGB(118, 118, 120),
		FogStart = 30,
		FogEnd = 260,
	},
	-- the city inside the mountain: lamplight on stone, warm haze down the avenue
	khazdorun_dentro = {
		ClockTime = 0,
		Brightness = 0,
		Ambient = Color3.fromRGB(112, 102, 96),
		OutdoorAmbient = Color3.fromRGB(94, 84, 76),
		ColorShift_Top = Color3.new(),
		FogColor = Color3.fromRGB(58, 48, 44),
		FogStart = 60,
		FogEnd = 250,
	},
	khazdorun = {
		ClockTime = 13.5,
		Brightness = 1.8,
		Ambient = Color3.fromRGB(96, 98, 106),
		OutdoorAmbient = Color3.fromRGB(140, 146, 160),
		ColorShift_Top = Color3.fromRGB(220, 228, 240),
		FogColor = Color3.fromRGB(196, 204, 216),
		FogStart = 30,
		FogEnd = 230,
	},
}
local DOME = 220
local ZOOM_MIN, ZOOM_MAX = 4, 24 -- how close and how far the camera may be from your character

local saved: { [string]: any } = {}
local dome: Folder? = nil
local hidden: { ScreenGui } = {}

local lookNow: string? = nil
local function setActive(on: boolean, origin: CFrame?, look: string?)
	if on and ExploreView.active and look ~= lookNow then
		setActive(false) -- another place's light (Khaz-Dorun's gate, then its city)
	end
	if on == ExploreView.active then
		return
	end
	lookNow = if on then look else nil
	ExploreView.active = on
	if on then
		TravelView.suspended = true
		-- the camera stays close to your character (the default lets it fly 400 studs away)
		player.CameraMinZoomDistance = ZOOM_MIN
		player.CameraMaxZoomDistance = ZOOM_MAX
		local LIGHT = LOOKS[look or ""] or LOOKS.brumavale
		local FOG = LIGHT.FogColor
		for key, value in LIGHT do
			saved[key] = (Lighting :: any)[key]
			;(Lighting :: any)[key] = value
		end
		for _, g in player.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and (g.Name == "Travel" or g.Name == "Party") then
				g.Enabled = false
				table.insert(hidden, g)
			end
		end
		-- the far walls the fog paints: the haze and the sky
		local f = Instance.new("Folder")
		f.Name = "ExploreDome"
		local o = (origin or CFrame.identity).Position
		for _, w in {
			{ Vector3.new(DOME * 2, 500, 10), Vector3.new(0, 0, DOME) },
			{ Vector3.new(DOME * 2, 500, 10), Vector3.new(0, 0, -DOME) },
			{ Vector3.new(10, 500, DOME * 2), Vector3.new(DOME, 0, 0) },
			{ Vector3.new(10, 500, DOME * 2), Vector3.new(-DOME, 0, 0) },
			{ Vector3.new(DOME * 2, 10, DOME * 2), Vector3.new(0, 250, 0) },
		} do
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = FOG
			p.Size = w[1]
			p.CFrame = CFrame.new(o + w[2])
			p.Parent = f
		end
		f.Parent = workspace
		dome = f
	else
		for key, value in saved do
			(Lighting :: any)[key] = value
		end
		table.clear(saved)
		for _, g in hidden do
			g.Enabled = true
		end
		table.clear(hidden)
		if dome then
			dome:Destroy()
			dome = nil
		end
		TravelView.suspended = false -- the board (if a road comes next) gets the camera back
	end
end

-- a soft outline on what the mouse is over, when it can be clicked
local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.85
highlight.FillColor = Color3.fromRGB(240, 200, 110)
highlight.OutlineColor = Color3.fromRGB(240, 210, 140)
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Enabled = false

local function watchClue(click: ClickDetector)
	local model = click.Parent
	click.MouseHoverEnter:Connect(function()
		if ExploreView.active and model then
			highlight.Adornee = model
			highlight.Enabled = true
		end
	end)
	click.MouseHoverLeave:Connect(function()
		if highlight.Adornee == model then
			highlight.Enabled = false
		end
	end)
end

function ExploreView.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("ExploreState", 600) :: RemoteEvent
	highlight.Parent = player:WaitForChild("PlayerGui")
	stateRemote.OnClientEvent:Connect(function(s)
		setActive(s.active == true, s.origin, s.look)
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if s.spawn and character and h then
			-- up from the stool and into the village
			h.Sit = false
			local seat = h.SeatPart
			local weld = seat and seat:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
			h:ChangeState(Enum.HumanoidStateType.GettingUp)
			task.wait(0.1)
			character:PivotTo(s.spawn)
		end
	end)
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ClickDetector") then
			watchClue(d)
		end
	end)
	for _, d in workspace:GetDescendants() do
		if d:IsA("ClickDetector") then
			watchClue(d)
		end
	end
	-- the camera back on your character whenever no scene and no fight has it
	RunService.RenderStepped:Connect(function()
		if not ExploreView.active then
			return
		end
		local cutscene = player.PlayerGui:FindFirstChild("Cutscene") :: ScreenGui?
		local fighting = player.PlayerGui:FindFirstChild("CombatHud") ~= nil
		if not (cutscene and cutscene.Enabled) and not fighting and camera.CameraType ~= Enum.CameraType.Custom then
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			if h then
				camera.CameraSubject = h
			end
		end
		if (cutscene and cutscene.Enabled) or fighting then
			highlight.Enabled = false
		end
	end)
end

return ExploreView
