--!strict
-- Client entry point of the campaign place ("Campanha"). The game begins where the lobby left
-- off: the screen starts black, then opens on the tavern with the party on its stools, backs to
-- a fixed camera, the room alive (TavernLife) and the music playing. The party's names are on the
-- left, as in the lobby; the music changes with the place (Soundtrack). UiKit and TavernLife are
-- the lobby's own modules (mapped by campaign.project.json).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local UiKit = require(script.UiKit)
local Soundtrack = require(script.Soundtrack)
local Strides = require(script.Strides)
local TavernLife = require(script.TavernLife)
local Ambience = require(script.Ambience)
local CombatView = require(script.CombatView)
local ExploreView = require(script.ExploreView)
local LevelUp = require(script.LevelUp)
local CutscenePlayer = require(script.CutscenePlayer)
local TravelView = require(script.TravelView)
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local THEME = UiKit.THEME
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- black from the first frame until the party is seated
local cover = Instance.new("ScreenGui")
cover.Name = "Arrival"
cover.IgnoreGuiInset = true
cover.ResetOnSpawn = false
cover.DisplayOrder = 100
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BorderSizePixel = 0
black.BackgroundColor3 = Color3.new(0, 0, 0)
black.Parent = cover
cover.Parent = player:WaitForChild("PlayerGui")

UiKit.setCoreGuiVisible(false)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
end)
-- the tavern's warm interior light (the room is closed: no sky, no haze)
for key, value in {
	ClockTime = 20,
	Brightness = 0.5,
	Ambient = Color3.fromRGB(78, 60, 46),
	OutdoorAmbient = Color3.fromRGB(60, 46, 36),
	EnvironmentDiffuseScale = 0.2,
	EnvironmentSpecularScale = 0.2,
	FogEnd = 100000,
} do
	(Lighting :: any)[key] = value
end
for _, child in Lighting:GetChildren() do
	if child:IsA("Atmosphere") or child:IsA("Sky") then
		child:Destroy()
	end
end
Soundtrack.Start() -- the music of each place (the tavern's only in the tavern)
Ambience.Start() -- the flames' light
Strides.Start() -- the legs of the figures a cutscene walks

-- the party's names, down the left side (same look as the lobby)
local gui = Instance.new("ScreenGui")
gui.Name = "Party"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
local list = Instance.new("Frame")
list.BackgroundTransparency = 1
list.AnchorPoint = Vector2.new(0, 0.5)
list.Position = UDim2.fromScale(0, 0.42)
list.Size = UDim2.fromOffset(320, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local scale = Instance.new("UIScale")
scale.Parent = list
list.Parent = gui
local function layoutScale()
	scale.Scale = math.clamp(camera.ViewportSize.Y / 620, 0.85, 1.8)
end
layoutScale()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutScale)

local title = UiKit.label("Grupo", THEME.titleFont, 34, THEME.brightGold)
title.Size = UDim2.new(1, 0, 0, 44)
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextStrokeColor3 = Color3.fromRGB(20, 10, 4)
title.TextStrokeTransparency = 0
local titlePad = Instance.new("UIPadding")
titlePad.PaddingLeft = UDim.new(0, 22)
titlePad.Parent = title
title.LayoutOrder = 0
title.Parent = list
gui.Parent = player:WaitForChild("PlayerGui")

local function renderMembers(members: { any })
	for _, child in list:GetChildren() do
		if child.Name == "Band" then
			child:Destroy()
		end
	end
	for i, member in members do
		local band = Instance.new("Frame")
		band.Name = "Band"
		band.Size = UDim2.new(1, 0, 0, 46)
		band.BackgroundColor3 = Color3.new(0, 0, 0)
		band.BorderSizePixel = 0
		band.LayoutOrder = i
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.55, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = band
		local name = UiKit.label(member.name, THEME.titleFont, 24, THEME.text)
		name.Size = UDim2.new(1, -44, 1, 0)
		name.Position = UDim2.fromOffset(22, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextStrokeTransparency = 0.6
		name.Parent = band
		band.Parent = list
	end
end

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stateRemote = remotes:WaitForChild("CampaignState") :: RemoteEvent
local ready = remotes:WaitForChild("CampaignReady") :: RemoteEvent

local lively = false
local breathing: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local opened = false
local lastState: any = nil
-- Studio: F6 starts a practice fight on the combat field (server/CombatService)
if RunService:IsStudio() then
	UserInputService.InputBegan:Connect(function(input, processed)
		local test = remotes:FindFirstChild("CombatTest") :: RemoteEvent?
		if not processed and input.KeyCode == Enum.KeyCode.F6 and test and not CombatView.active then
			test:FireServer()
		end
	end)
end
stateRemote.OnClientEvent:Connect(function(state)
	lastState = state
	local cutscene = player.PlayerGui:FindFirstChild("Cutscene") :: ScreenGui?
	if not state.keepCamera and not (cutscene and cutscene.Enabled) and (not TravelView.active or TravelView.suspended) and not CombatView.active and not ExploreView.active then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = state.camera
	end
	renderMembers(state.members)
	if not lively and typeof(state.tavern) == "Instance" then
		lively = true
		task.spawn(TavernLife.Start, state.tavern, state.walkPath or {})
	end
	for _, member in state.members do
		local other = Players:GetPlayerByUserId(member.userId)
		local character = other and other.Character
		if character and not breathing[character] then
			breathing[character] = true
			TavernLife.Breathe(character)
		end
	end
	if not opened then
		opened = true
		task.wait(1.5) -- the characters settle on their stools under the black
		local tween = game:GetService("TweenService"):Create(black, TweenInfo.new(1.6, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
		tween.Completed:Once(function()
			cover:Destroy()
		end)
		tween:Play()
	end
end)
CutscenePlayer.Start()
task.spawn(TravelView.Start)
task.spawn(CombatView.Start)
task.spawn(ExploreView.Start)
task.spawn(LevelUp.Start)
ready:FireServer()
