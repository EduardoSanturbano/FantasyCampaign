--!strict
-- The title screen, shown from the very first frame (ReplicatedFirst runs before anything else
-- loads) in place of Roblox's default loading screen: a dark backdrop with embers rising, the
-- crest and the game's name, and a loading bar under it that fills as the game loads: the place,
-- then its meshes, images and sounds, then the race screen's figures (built by the server). When
-- everything is in, the bar fades and the GUI gets the attribute Ready = true; the main client
-- (client/Menu) builds the menu on top of it. Self-contained: nothing else of the game is loaded yet.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local GOLD = Color3.fromRGB(186, 150, 92)
local BRIGHT = Color3.fromRGB(240, 200, 120)
local CREST = 75901022592363 -- the sword with laurels (art/races/symbols.py)
local TITLE = "Campanha de Fantasia"

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Title"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 50

local back = Instance.new("Frame")
back.Name = "Backdrop"
back.Size = UDim2.fromScale(1, 1)
back.BorderSizePixel = 0
back.BackgroundColor3 = Color3.fromRGB(26, 18, 13)
local glow = Instance.new("UIGradient")
glow.Color = ColorSequence.new(Color3.fromRGB(70, 44, 26), Color3.fromRGB(8, 6, 5))
glow.Transparency = NumberSequence.new(0)
glow.Rotation = 90
glow.Offset = Vector2.new(0, -0.15)
glow.Parent = back
back.Parent = gui

-- embers drifting up from the bottom of the screen
local embers = Instance.new("Frame")
embers.Name = "Embers"
embers.Size = UDim2.fromScale(1, 1)
embers.BackgroundTransparency = 1
embers.Parent = back

local logo = Instance.new("Frame")
logo.Name = "Logo"
logo.AnchorPoint = Vector2.new(0.5, 0.5)
logo.Position = UDim2.fromScale(0.5, 0.42)
logo.Size = UDim2.new(0, 760, 0, 300)
logo.BackgroundTransparency = 1
local scale = Instance.new("UIScale")
scale.Parent = logo
logo.Parent = gui

local crest = Instance.new("ImageLabel")
crest.Name = "Crest"
crest.AnchorPoint = Vector2.new(0.5, 0)
crest.Position = UDim2.new(0.5, 0, 0, 0)
crest.Size = UDim2.new(0, 110, 0, 110)
crest.BackgroundTransparency = 1
crest.Image = "rbxassetid://" .. CREST
crest.ImageColor3 = GOLD
crest.Parent = logo

local title = Instance.new("TextLabel")
title.Name = "Name"
title.AnchorPoint = Vector2.new(0.5, 0)
title.Position = UDim2.new(0.5, 0, 0, 112)
title.Size = UDim2.new(1, 0, 0, 110)
title.BackgroundTransparency = 1
title.Text = TITLE
title.FontFace = Font.fromName("GrenzeGotisch", Enum.FontWeight.Bold)
title.TextSize = 96
title.TextColor3 = Color3.new(1, 1, 1)
title.TextStrokeColor3 = Color3.fromRGB(20, 12, 6)
title.TextStrokeTransparency = 0.2
local shine = Instance.new("UIGradient")
shine.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, GOLD),
	ColorSequenceKeypoint.new(0.5, BRIGHT),
	ColorSequenceKeypoint.new(1, GOLD),
})
shine.Rotation = 90
shine.Parent = title
title.Parent = logo

-- the ornament under the name: two rules and a diamond
local function rule(x: number)
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.new(0.5, x, 0, 236)
	r.Size = UDim2.new(0, 230, 0, 2)
	r.BorderSizePixel = 0
	r.BackgroundColor3 = GOLD
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(if x < 0 then 1 else 0, if x < 0 then 0 else 1)
	fade.Parent = r
	r.Parent = logo
end
rule(-130)
rule(130)
local diamond = Instance.new("Frame")
diamond.Name = "Diamond"
diamond.AnchorPoint = Vector2.new(0.5, 0.5)
diamond.Position = UDim2.new(0.5, 0, 0, 236)
diamond.Size = UDim2.new(0, 12, 0, 12)
diamond.Rotation = 45
diamond.BorderSizePixel = 0
diamond.BackgroundColor3 = BRIGHT
diamond.Parent = logo

-- loading: a thin dark track with a gold fill and a bright spark at its tip
local loading = Instance.new("Frame")
loading.Name = "Loading"
loading.AnchorPoint = Vector2.new(0.5, 0)
loading.Position = UDim2.new(0.5, 0, 0, 290)
loading.Size = UDim2.new(0, 360, 0, 4)
loading.BorderSizePixel = 0
loading.BackgroundColor3 = Color3.fromRGB(46, 34, 24)
loading.Parent = logo
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BorderSizePixel = 0
fill.BackgroundColor3 = GOLD
local fillShine = Instance.new("UIGradient")
fillShine.Color = ColorSequence.new(Color3.fromRGB(120, 90, 50), BRIGHT)
fillShine.Parent = fill
fill.Parent = loading
local spark = Instance.new("Frame")
spark.Name = "Spark"
spark.AnchorPoint = Vector2.new(0.5, 0.5)
spark.Position = UDim2.new(1, 0, 0.5, 0)
spark.Size = UDim2.fromOffset(8, 8)
spark.Rotation = 45
spark.BorderSizePixel = 0
spark.BackgroundColor3 = Color3.fromRGB(255, 236, 190)
spark.Parent = fill
local progress = 0 -- what the bar shows, eased toward `target`
local target = 0

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

local function layout()
	local camera = workspace.CurrentCamera
	if camera then
		-- "Shrink" (set by the menu) makes the logo smaller when the slots show under it
		scale.Scale = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.6) * ((logo:GetAttribute("Shrink") :: number?) or 1)
	end
end
layout()

local rng = Random.new()
local t = 0
local connection = RunService.RenderStepped:Connect(function(dt)
	t += dt
	layout()
	progress += (target - progress) * math.min(1, dt * 4)
	fill.Size = UDim2.new(progress, 0, 1, 0)
	spark.BackgroundTransparency = 0.2 + 0.3 * (0.5 + 0.5 * math.sin(t * 6))
	diamond.Rotation = 45 + math.sin(t * 0.8) * 6
	-- a new ember now and then
	if rng:NextNumber() < dt * 7 and #embers:GetChildren() < 60 then
		local e = Instance.new("Frame")
		local s = rng:NextInteger(2, 5)
		e.Size = UDim2.fromOffset(s, s)
		e.Rotation = 45
		e.BorderSizePixel = 0
		e.BackgroundColor3 = if rng:NextNumber() < 0.5 then BRIGHT else Color3.fromRGB(230, 120, 50)
		e.BackgroundTransparency = 0.2
		e.Position = UDim2.new(rng:NextNumber(), 0, 1.02, 0)
		e.Parent = embers
		local life = rng:NextNumber(5, 9)
		local tween = TweenService:Create(e, TweenInfo.new(life, Enum.EasingStyle.Linear), {
			Position = e.Position + UDim2.new(rng:NextNumber(-0.08, 0.08), 0, -rng:NextNumber(0.6, 1.0), 0),
			BackgroundTransparency = 1,
		})
		tween.Completed:Once(function()
			e:Destroy()
		end)
		tween:Play()
	end
end)
gui.Destroying:Connect(function()
	connection:Disconnect()
end)

-- 0-30%: the place itself
local started = os.clock()
while not game:IsLoaded() do
	target = math.min(0.3, (os.clock() - started) * 0.1)
	task.wait(0.1)
end
target = 0.3
-- 30-80%: the content the game has asked for (meshes, images, sounds), as the queue empties
local ContentProvider = game:GetService("ContentProvider")
local peak = math.max(ContentProvider.RequestQueueSize, 1)
local deadline = os.clock() + 20
while ContentProvider.RequestQueueSize > 0 and os.clock() < deadline do
	peak = math.max(peak, ContentProvider.RequestQueueSize)
	target = 0.3 + 0.5 * (1 - ContentProvider.RequestQueueSize / peak)
	task.wait(0.1)
end
ContentProvider:PreloadAsync({ crest })
target = 0.8
-- 80-100%: the race screen's figures, built by the server, each preloaded
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local showcase = ReplicatedStorage:WaitForChild("RaceShowcase", 60)
if showcase then
	local figures = showcase:GetChildren()
	for i, figure in figures do
		pcall(function()
			ContentProvider:PreloadAsync({ figure })
		end)
		target = 0.8 + 0.2 * i / #figures
	end
end
target = 1
task.wait(0.5)
TweenService:Create(loading, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
TweenService:Create(fill, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
TweenService:Create(spark, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
task.wait(0.5)
loading.Visible = false
gui:SetAttribute("Ready", true)
