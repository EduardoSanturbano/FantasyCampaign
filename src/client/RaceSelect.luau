--!strict
-- Race screen, shown before the character creator and laid out like it: race emblems in a
-- column on the left, the chosen race's figure in the middle under a light of the race's
-- color, its lore on the right, and the confirm button under the figure once a race is
-- chosen. Dark stage with drifting embers and low fog. No instructional text.
--
-- The figures are built by the server with the game's own look code
-- (ReplicatedStorage/RaceShowcase/<race>_<bodyType>). This client clones them into a small
-- dark room of its own (not replicated), far above the map, lit only by a spotlight of the
-- race's color, and darkens the Lighting while the screen is open (restored on close). Each
-- new pick alternates between the masculine and feminine figure. Drag to turn the figure.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local UiKit = require(script.Parent.UiKit)
local Audio = require(script.Parent.Audio)

local THEME = UiKit.THEME
local player = Players.LocalPlayer

local DESIGN_HEIGHT = 620 -- layout is designed for this screen height and scaled
local MIN_UI_SCALE, MAX_UI_SCALE = 0.85, 1.8
local PANEL_GAP = 0.5 -- center-to-panel distance, fraction of screen height (as the creator)
local LORE_WIDTH = 340
local LORE_GAP = 0.62 -- lore distance from center, fraction of the panel gap
local MEDALLION = 72
local DRAG_SENSITIVITY = 0.01
local FADE = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local NEUTRAL_LIGHT = Color3.fromRGB(120, 104, 88)
local ROOM = Vector3.new(0, 1500, 0) -- floor center of the figure's room
local CAMERA_FROM, CAMERA_AT = Vector3.new(0, 3.6, -18), Vector3.new(0, 2.55, 0) -- relative to ROOM
local SPOT_BRIGHTNESS = 6

local RaceSelect = {}

local function tween(instance: Instance, props: { [string]: any }, info: TweenInfo?)
	TweenService:Create(instance, info or FADE, props):Play()
end

-- A soft vertical shaft of light from the top of the stage down to the figure's feet.
local function makeBeam(parent: Instance): (CanvasGroup, Frame)
	local beam = Instance.new("CanvasGroup")
	beam.Name = "Beam"
	beam.AnchorPoint = Vector2.new(0.5, 0)
	beam.Position = UDim2.fromScale(0.5, 0)
	beam.Size = UDim2.fromScale(0.42, 0.9)
	beam.BackgroundTransparency = 1
	beam.GroupTransparency = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.75, 0.85),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = beam
	local shaft = Instance.new("Frame")
	shaft.Size = UDim2.fromScale(1, 1)
	shaft.BorderSizePixel = 0
	local sides = Instance.new("UIGradient")
	sides.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	sides.Parent = shaft
	shaft.Parent = beam
	beam.Parent = parent
	return beam, shaft
end

type Room = { folder: Folder, spot: SpotLight, fill: PointLight, destroy: () -> () }

-- A closed dark room around the figure, a spotlight over it and a faint fill from the
-- camera's side so the face never goes black. Lighting is darkened (sun and sky off) and
-- restored by destroy().
local function buildRoom(): Room
	local folder = Instance.new("Folder")
	folder.Name = "RaceStage"
	local function slab(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Size = size
		part.Position = ROOM + offset
		part.Color = color
		part.Material = material
		part.TopSurface = Enum.SurfaceType.Smooth
		part.Parent = folder
		return part
	end
	local wall = Color3.fromRGB(6, 5, 5)
	slab("Floor", Vector3.new(80, 1, 80), Vector3.new(0, -0.5, 0), Color3.fromRGB(26, 22, 20), Enum.Material.Slate)
	slab("Ceiling", Vector3.new(80, 1, 80), Vector3.new(0, 30.5, 0), wall, Enum.Material.SmoothPlastic)
	slab("Back", Vector3.new(80, 32, 1), Vector3.new(0, 15, 40.5), wall, Enum.Material.SmoothPlastic)
	slab("Front", Vector3.new(80, 32, 1), Vector3.new(0, 15, -40.5), wall, Enum.Material.SmoothPlastic)
	slab("Left", Vector3.new(1, 32, 80), Vector3.new(-40.5, 15, 0), wall, Enum.Material.SmoothPlastic)
	slab("Right", Vector3.new(1, 32, 80), Vector3.new(40.5, 15, 0), wall, Enum.Material.SmoothPlastic)

	local lamp = slab("Lamp", Vector3.one, Vector3.new(0, 13, -3), wall, Enum.Material.SmoothPlastic)
	lamp.Transparency = 1
	lamp.CFrame = CFrame.lookAt(lamp.Position, ROOM + Vector3.new(0, 1.5, 0))
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 34
	spot.Range = 24
	spot.Brightness = 0
	spot.Shadows = true
	spot.Color = NEUTRAL_LIGHT
	spot.Parent = lamp
	local fillPart = slab("Fill", Vector3.one, Vector3.new(0, 4, -9), wall, Enum.Material.SmoothPlastic)
	fillPart.Transparency = 1
	local fill = Instance.new("PointLight")
	fill.Range = 14
	fill.Brightness = 0.35
	fill.Color = Color3.fromRGB(255, 226, 190)
	fill.Parent = fillPart

	local Lighting = game:GetService("Lighting")
	local saved = {}
	local dark = {
		Ambient = Color3.fromRGB(10, 9, 8),
		OutdoorAmbient = Color3.new(0, 0, 0),
		Brightness = 0,
		EnvironmentDiffuseScale = 0,
		EnvironmentSpecularScale = 0,
		ExposureCompensation = 0.4,
		GlobalShadows = true,
	}
	for key, value in dark do
		saved[key] = (Lighting :: any)[key]
		;(Lighting :: any)[key] = value
	end
	folder.Parent = workspace

	return {
		folder = folder,
		spot = spot,
		fill = fill,
		destroy = function()
			for key, value in saved do
				(Lighting :: any)[key] = value
			end
			folder:Destroy()
		end,
	}
end

-- Embers rising from the floor and fog drifting along it, for the whole time the screen is open.
local function startAmbience(layer: Frame): () -> ()
	local alive = true
	local rng = Random.new()
	task.spawn(function()
		while alive do
			local ember = Instance.new("Frame")
			local size = rng:NextInteger(2, 4)
			ember.Size = UDim2.fromOffset(size, size)
			ember.BorderSizePixel = 0
			ember.BackgroundColor3 = if rng:NextNumber() < 0.5 then THEME.brightGold else Color3.fromRGB(230, 120, 60)
			ember.BackgroundTransparency = 0.15
			ember.Position = UDim2.fromScale(rng:NextNumber(), 1.02)
			ember.Rotation = rng:NextNumber(0, 45)
			ember.Parent = layer
			local duration = rng:NextNumber(6, 11)
			local drift = rng:NextNumber(-0.06, 0.06)
			tween(ember, {
				Position = UDim2.fromScale(ember.Position.X.Scale + drift, rng:NextNumber(0.15, 0.6)),
				BackgroundTransparency = 1,
				Rotation = ember.Rotation + rng:NextNumber(-180, 180),
			}, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
			task.delay(duration, ember.Destroy, ember)
			task.wait(rng:NextNumber(0.08, 0.22))
		end
	end)
	-- fog: soft bands along the floor, faded at every edge, drifting slowly sideways
	for i = 1, 2 do
		local fog = Instance.new("CanvasGroup")
		fog.Name = "Fog"
		fog.AnchorPoint = Vector2.new(0.5, 1)
		fog.Size = UDim2.fromScale(1.4, 0.3 - i * 0.06)
		fog.Position = UDim2.fromScale(0.5 + (i - 1.5) * 0.2, 1)
		fog.BackgroundTransparency = 1
		local vertical = Instance.new("UIGradient")
		vertical.Rotation = 90
		vertical.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.6, 0.35),
			NumberSequenceKeypoint.new(1, 0.6),
		})
		vertical.Parent = fog
		local band = Instance.new("Frame")
		band.Size = UDim2.fromScale(1, 1)
		band.BorderSizePixel = 0
		band.BackgroundColor3 = Color3.fromRGB(70, 62, 56)
		band.BackgroundTransparency = 0.82
		local sides = Instance.new("UIGradient")
		sides.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.2),
			NumberSequenceKeypoint.new(0.7, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		sides.Parent = band
		band.Parent = fog
		fog.Parent = layer
		local sway = TweenInfo.new(16 + i * 5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		tween(fog, { Position = UDim2.fromScale(0.5 - (i - 1.5) * 0.2, 1) }, sway)
	end
	return function()
		alive = false
	end
end

-- Name, a gold rule and the lore, straight on the dark scene (no box). The lore is RichText:
-- the race's traits are the <b>bold</b> passages inside it.
local function makeLorePanel(parent: Instance): (CanvasGroup, TextLabel, TextLabel)
	local panel = Instance.new("CanvasGroup")
	panel.Name = "Lore"
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Size = UDim2.new(0, LORE_WIDTH, 0, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundTransparency = 1
	panel.GroupTransparency = 1
	panel.Visible = false
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 12)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel

	local name = UiKit.label("", THEME.titleFont, 40, THEME.brightGold)
	name.Name = "RaceName"
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, 44)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = panel

	local rule = Instance.new("Frame")
	rule.LayoutOrder = 2
	rule.Size = UDim2.new(0.55, 0, 0, 1)
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = THEME.gold
	rule.Parent = panel

	local lore = UiKit.label("", THEME.bodyFont, 20, THEME.text)
	lore.Name = "LoreText"
	lore.LayoutOrder = 3
	lore.Size = UDim2.new(1, 0, 0, 0)
	lore.AutomaticSize = Enum.AutomaticSize.Y
	lore.TextWrapped = true
	lore.RichText = true
	lore.TextXAlignment = Enum.TextXAlignment.Left
	lore.LineHeight = 1.15
	lore.Parent = panel

	panel.Parent = parent
	return panel, name, lore
end

-- onConfirm receives the chosen race and the body type of the figure on screen.
function RaceSelect.Open(initialRace: string?, onConfirm: (raceId: string, bodyType: string) -> ())
	UiKit.setCoreGuiVisible(false)
	local showcase = ReplicatedStorage:WaitForChild("RaceShowcase")

	local gui = Instance.new("ScreenGui")
	gui.Name = "RaceSelect"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5

	local background = Instance.new("Frame")
	background.Name = "Background"
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundTransparency = 1 -- the dark room is the background
	background.Active = true -- drags here turn the figure
	background.Parent = gui

	local ambience = Instance.new("Frame")
	ambience.Name = "Ambience"
	ambience.Size = UDim2.fromScale(1, 1)
	ambience.BackgroundTransparency = 1
	ambience.Parent = background

	-- The stage is a square as tall as the screen, centered: light, floor glow and figure.
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundTransparency = 1
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
	aspect.Parent = stage
	stage.Parent = background

	local beam, shaft = makeBeam(stage)
	beam.GroupTransparency = 0.75
	shaft.BackgroundColor3 = NEUTRAL_LIGHT
	local room = buildRoom()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(ROOM + CAMERA_FROM, ROOM + CAMERA_AT)

	-- Left: the column of emblems.
	local column = Instance.new("Frame")
	column.Name = "Races"
	column.AnchorPoint = Vector2.new(1, 0.5)
	column.AutomaticSize = Enum.AutomaticSize.XY
	column.BackgroundTransparency = 1 -- just the medallions, no box
	column.Active = true
	local clist = Instance.new("UIListLayout")
	clist.Padding = UDim.new(0, 24) -- room for a lit medallion's halo, so it never covers a neighbor
	clist.SortOrder = Enum.SortOrder.LayoutOrder
	clist.HorizontalAlignment = Enum.HorizontalAlignment.Center
	clist.Parent = column
	column.Parent = gui

	-- Right: the lore panel. Bottom: confirm.
	local lorePanel, raceName, loreText = makeLorePanel(gui)
	local confirm = UiKit.confirmButton()
	confirm.Visible = false
	confirm.Parent = gui

	local stopAmbience = startAmbience(ambience)

	-- Selection state
	local selected: string? = nil
	local bodyType = if math.random() < 0.5 then "Masculine" else "Feminine"
	local yaw = 0
	local figure: Model? = nil
	type Medallion = { button: TextButton, emblem: ImageLabel, ring: UIStroke, halo: Frame, glow: UIStroke, hovered: boolean }
	local medallions: { [string]: Medallion } = {}
	local QUICK = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local SPRING = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

	-- idle: dim bronze, dark ring. hover: grows, emblem warms to gold, ring and halo light up.
	-- selected: bright gold, thick ring, the halo stays on and breathes (see RenderStepped).
	local function paintMedallion(raceId: string, info: TweenInfo?, pressed: boolean?)
		local m = medallions[raceId]
		local isOn = raceId == selected
		local lit = isOn or m.hovered
		local k = if pressed then 0.9 elseif m.hovered then 1.1 elseif isOn then 1.05 else 1
		tween(m.button, {
			Size = UDim2.fromOffset(MEDALLION * k, MEDALLION * k),
			BackgroundColor3 = if lit then THEME.button else THEME.row,
		}, info or QUICK)
		tween(m.emblem, {
			ImageColor3 = if isOn then THEME.brightGold elseif m.hovered then THEME.gold else THEME.dimBronze,
			Size = UDim2.fromScale(if lit then 0.8 else 0.74, if lit then 0.8 else 0.74),
		}, info or QUICK)
		tween(m.ring, {
			Color = if isOn then THEME.brightGold elseif m.hovered then THEME.gold else THEME.button,
			Thickness = if isOn then 2.5 elseif m.hovered then 2 else 1.5,
		}, info or QUICK)
		tween(m.halo, { Size = UDim2.fromOffset(MEDALLION * k * 1.14, MEDALLION * k * 1.14) }, info or QUICK)
		tween(m.glow, { Transparency = if isOn then 0.35 elseif m.hovered then 0.6 else 1 }, info or QUICK)
	end

	-- a ring of light bursts out of the medallion when its race is chosen
	local function burst(raceId: string)
		local m = medallions[raceId]
		local wave = Instance.new("Frame")
		wave.AnchorPoint = Vector2.new(0.5, 0.5)
		wave.Position = UDim2.fromScale(0.5, 0.5)
		wave.Size = UDim2.fromOffset(MEDALLION, MEDALLION)
		wave.BackgroundTransparency = 1
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = wave
		local line = UiKit.stroke(wave, THEME.brightGold, 3)
		wave.Parent = m.button.Parent
		local out = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween(wave, { Size = UDim2.fromOffset(MEDALLION * 1.9, MEDALLION * 1.9) }, out)
		tween(line, { Transparency = 1, Thickness = 0.5 }, out)
		task.delay(0.65, wave.Destroy, wave)
	end

	local function placeFigure()
		if figure then
			figure:PivotTo(CFrame.new(ROOM) * CFrame.Angles(0, yaw, 0) * (figure:GetAttribute("Base") :: CFrame))
		end
	end

	local function showFigure(raceId: string)
		if figure then
			figure:Destroy()
			figure = nil
		end
		local template = showcase:FindFirstChild(`{raceId}_{bodyType}`)
		if not (template and template:IsA("Model")) then
			return
		end
		local clone = template:Clone()
		-- stand on the floor (y = 0 here), centered; placeFigure moves it into the room
		local box, size = clone:GetBoundingBox()
		local base = CFrame.new(-box.Position.X, -(box.Position.Y - size.Y / 2), -box.Position.Z) * clone:GetPivot()
		clone:SetAttribute("Base", base)
		clone.Parent = room.folder
		figure = clone
		yaw = 0
		placeFigure()
		-- the figure steps out of the dark: the light comes up on it
		room.spot.Brightness = 0
		tween(room.spot, { Brightness = SPOT_BRIGHTNESS }, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
	end

	local function select(raceId: string)
		if raceId == selected then
			return
		end
		local race = CharacterOptions.GetRace(raceId)
		if selected then
			bodyType = if bodyType == "Masculine" then "Feminine" else "Masculine"
		end
		local previous = selected
		selected = raceId
		if previous then
			paintMedallion(previous)
		end
		paintMedallion(raceId, SPRING)
		burst(raceId)

		showFigure(raceId)
		room.spot.Color = race.light
		tween(shaft, { BackgroundColor3 = race.light })
		tween(beam, { GroupTransparency = 0 })

		raceName.Text = race.name
		loreText.Text = race.lore
		lorePanel.Visible = true -- hidden until the first pick (its border would show empty)
		lorePanel.GroupTransparency = 1
		tween(lorePanel, { GroupTransparency = 0 })
		if not confirm.Visible then
			confirm.Visible = true
			confirm.BackgroundTransparency = 1
			confirm.TextTransparency = 1
			tween(confirm, { BackgroundTransparency = 0, TextTransparency = 0 })
		end
	end

	for i, race in CharacterOptions.Races do
		-- a fixed slot, so a growing medallion never pushes its neighbors
		local slot = Instance.new("Frame")
		slot.Name = race.id
		slot.LayoutOrder = i
		slot.Size = UDim2.fromOffset(MEDALLION, MEDALLION)
		slot.BackgroundTransparency = 1
		slot.Parent = column
		local halo = Instance.new("Frame")
		halo.Name = "Halo"
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.fromScale(0.5, 0.5)
		halo.Size = UDim2.fromOffset(MEDALLION * 1.14, MEDALLION * 1.14)
		halo.BackgroundTransparency = 1
		local haloRound = Instance.new("UICorner")
		haloRound.CornerRadius = UDim.new(1, 0)
		haloRound.Parent = halo
		local glow = UiKit.stroke(halo, THEME.gold, 6)
		glow.Transparency = 1
		local fade = Instance.new("UIGradient") -- the halo's stroke softens toward its edges
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 0.6),
		})
		fade.Rotation = 90
		fade.Parent = glow
		halo.Parent = slot

		local button = Instance.new("TextButton")
		button.Name = "Button"
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = UDim2.fromScale(0.5, 0.5)
		button.Text = ""
		button.AutoButtonColor = false
		button.Size = UDim2.fromOffset(MEDALLION, MEDALLION)
		button.BackgroundColor3 = THEME.row
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = button
		local ring = UiKit.stroke(button, THEME.button, 1.5)
		local emblem = Instance.new("ImageLabel")
		emblem.AnchorPoint = Vector2.new(0.5, 0.5)
		emblem.Position = UDim2.fromScale(0.5, 0.5)
		emblem.Size = UDim2.fromScale(0.74, 0.74)
		emblem.BackgroundTransparency = 1
		emblem.Image = if race.symbol then `rbxassetid://{race.symbol}` else ""
		emblem.ImageColor3 = THEME.dimBronze
		emblem.Parent = button
		button.Parent = slot
		local m = { button = button, emblem = emblem, ring = ring, halo = halo, glow = glow, hovered = false }
		medallions[race.id] = m
		button.MouseEnter:Connect(function()
			m.hovered = true
			paintMedallion(race.id)
		end)
		button.MouseLeave:Connect(function()
			m.hovered = false
			paintMedallion(race.id)
		end)
		button.MouseButton1Down:Connect(function()
			paintMedallion(race.id, TweenInfo.new(0.07), true)
			Audio.click()
		end)
		button.MouseButton1Up:Connect(function()
			paintMedallion(race.id, SPRING)
		end)
		button.Activated:Connect(function()
			select(race.id)
		end)
	end

	-- Layout: scale with the screen; column and lore sit at the creator's panel distance.
	local uiScales: { UIScale } = {}
	for _, target in { column, lorePanel, confirm } :: { GuiObject } do
		local s = Instance.new("UIScale")
		s.Parent = target
		table.insert(uiScales, s)
	end
	local function layout()
		local screen = workspace.CurrentCamera.ViewportSize
		local gap = screen.Y * PANEL_GAP
		local scale = math.clamp(screen.Y / DESIGN_HEIGHT, MIN_UI_SCALE, MAX_UI_SCALE)
		scale = math.min(scale, (screen.X / 2 - gap - 16) / LORE_WIDTH)
		for _, s in uiScales do
			s.Scale = scale
		end
		-- and keep the emblems (with their halo) inside the left edge
		local columnGap = math.min(gap, screen.X / 2 - MEDALLION * 1.3 * scale - 12)
		column.Position = UDim2.new(0.5, -columnGap, 0.5, 0)
		lorePanel.Position = UDim2.new(0.5, gap * LORE_GAP, 0.42, 0) -- a little above center
		confirm.Position = UDim2.new(0.5, 0, 1, -28 * scale)
	end
	layout()

	local connections: { RBXScriptConnection } = {}
	table.insert(connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout))

	-- Drag on the stage turns the figure.
	local dragInput: InputObject? = nil
	local lastX = 0
	table.insert(connections, background.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
			lastX = input.Position.X
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if not dragInput then
			return
		end
		local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
			and dragInput.UserInputType == Enum.UserInputType.MouseButton1
		if isMouse or input == dragInput then
			yaw += (input.Position.X - lastX) * DRAG_SENSITIVITY
			lastX = input.Position.X
			placeFigure()
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragInput = nil
		end
	end))
	-- a slow breath of light so the stage never looks frozen
	local clock = 0
	table.insert(connections, RunService.RenderStepped:Connect(function(dt)
		clock += dt
		if selected then
			beam.GroupTransparency = 0.08 + 0.08 * math.sin(clock * 1.3)
			local m = medallions[selected :: string]
			if not m.hovered then
				m.glow.Transparency = 0.35 + 0.2 * math.sin(clock * 2.2)
			end
		end
	end))

	local closing = false
	confirm.Activated:Connect(function()
		if closing or not selected then
			return
		end
		closing = true
		local raceId = selected :: string
		burst(raceId)
		tween(medallions[raceId].ring, { Thickness = 4 })
		local out = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local cover = Instance.new("Frame")
		cover.Size = UDim2.fromScale(1, 1)
		cover.BorderSizePixel = 0
		cover.BackgroundColor3 = Color3.new(0, 0, 0)
		cover.BackgroundTransparency = 1
		cover.ZIndex = 50
		cover.Parent = gui
		tween(cover, { BackgroundTransparency = 0 }, out)
		task.wait(0.65)
		stopAmbience()
		for _, connection in connections do
			connection:Disconnect()
		end
		room.destroy()
		camera.FieldOfView = 70
		onConfirm(raceId, bodyType)
		-- let the creator appear under the black cover, then lift it
		for _, child in gui:GetChildren() do
			if child ~= cover and child:IsA("GuiObject") then
				child.Visible = false
			end
		end
		task.wait(0.3)
		tween(cover, { BackgroundTransparency = 1 }, out)
		task.wait(0.6)
		gui:Destroy()
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	if initialRace and CharacterOptions.Find(CharacterOptions.Races, initialRace) then
		select(initialRace)
	end
end

return RaceSelect
