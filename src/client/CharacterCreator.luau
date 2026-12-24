--!strict
-- Character creation screen: body options on the left, looks on the right and the
-- player's own character in the middle, previewed live (the server restyles it).
-- Drag anywhere outside the panels to turn the character (the camera stays). No instructional text.
-- The character stands in its race's own set (CreatorStage), far from the map.
-- Shown on first join until the player confirms; the server saves the result.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local UiKit = require(script.Parent.UiKit)
local CreatorStage = require(script.Parent.CreatorStage)
local NamePrompt = require(script.Parent.NamePrompt)

type Appearance = CharacterOptions.Appearance
type Row = CharacterOptions.Row

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local previewRemote = remotes:WaitForChild("PreviewAppearance") :: RemoteEvent
local confirmRemote = remotes:WaitForChild("ConfirmAppearance") :: RemoteFunction

local THEME = UiKit.THEME

local PANEL_WIDTH = 310
-- Layout is designed for a 620px-tall screen and scaled to the actual height.
local DESIGN_HEIGHT = 620
local MIN_UI_SCALE = 0.85
local MAX_UI_SCALE = 1.8
-- Distance from the screen center to each panel, as a fraction of screen height
-- (the character's on-screen width also follows the screen height).
local PANEL_GAP = 0.5
local ROW_HEIGHT = 84
local LABEL_Y = 8 -- row label position
local CONTROL_Y = 38 -- buttons/swatches position
local CONTROL = 34 -- button/swatch size
local CAMERA_HEIGHT = 0.5
-- Camera distance: full body when far, the face fills the view when near. Editing a head
-- option moves the camera in; the mouse wheel zooms freely between the two.
local FAR_DISTANCE = 10
local NEAR_DISTANCE = 3.2
local ZOOM_STEP = 1.2
local ZOOM_SPEED = 6 -- how fast the camera eases toward its target distance
local HEAD_FIELDS = { face = true, eyeColor = true, hair = true, hairColor = true, beard = true }
local DRAG_SENSITIVITY = 0.01 -- radians per pixel

local CharacterCreator = {}

local corner, stroke, label, button = UiKit.corner, UiKit.stroke, UiKit.label, UiKit.button

local function vertical(parent: Instance, padding: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return layout
end

local function makePanel(gui: ScreenGui, side: "left" | "right"): Frame
	local panel = Instance.new("Frame")
	panel.Name = if side == "left" then "LeftPanel" else "RightPanel"
	-- Anchored on the edge that faces the character; layout() places and scales it.
	panel.AnchorPoint = Vector2.new(if side == "left" then 1 else 0, 0.5)
	panel.Size = UDim2.new(0, PANEL_WIDTH, 0, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.Active = true -- clicks on the panel must not turn the character
	panel.BackgroundColor3 = THEME.panel
	panel.BackgroundTransparency = 0.08
	corner(panel, 6)
	stroke(panel, THEME.gold, 1.5)

	local padding = Instance.new("UIPadding")
	for _, edge in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[edge] = UDim.new(0, 18)
	end
	padding.Parent = panel
	vertical(panel, 12)
	panel.Parent = gui
	return panel
end

-- Hides Roblox's chat, player list and backpack while the creator is open.
local setCoreGuiVisible = UiKit.setCoreGuiVisible

-- Face and beard layers otherwise download on first pick, leaving a blank face for
-- seconds. Preloading needs Decal instances: plain content strings report failure.
local function preloadFaceImages()
	local decals = {}
	local function add(id: number?)
		if id and id ~= 0 then
			local decal = Instance.new("Decal")
			decal.Texture = `rbxassetid://{id}`
			table.insert(decals, decal)
		end
	end
	for _, face in CharacterOptions.Faces do
		local layers = face.layers
		if layers then
			add(layers.base)
			add(layers.iris)
			add(layers.ink)
		end
	end
	for _, beard in CharacterOptions.Beards do
		add(beard.image)
	end
	ContentProvider:PreloadAsync(decals)
end

-- onBack, if given, adds a back arrow (top left) that closes the creator and hands back the
-- current look (to return to the race screen).
-- onConfirmed (optional) takes over after the player confirms: the screen is black (the
-- Blackout it receives) and the character is free; the caller lifts the cover when its scene is set.
function CharacterCreator.Open(initial: Appearance, onBack: ((Appearance) -> ())?, onConfirmed: ((UiKit.Blackout) -> ())?)
	task.spawn(preloadFaceImages)
	local appearance: Appearance = CharacterOptions.Sanitize(initial)
	local refreshers: { () -> () } = {}
	local openPalette: Frame? = nil

	local function refreshAll()
		for _, refresh in refreshers do
			refresh()
		end
	end

	local targetDistance = FAR_DISTANCE

	local function update(field: string, value: any)
		targetDistance = if HEAD_FIELDS[field] then NEAR_DISTANCE else FAR_DISTANCE
		local updated = table.clone(appearance) :: any
		updated[field] = value
		appearance = CharacterOptions.Sanitize(updated)
		refreshAll()
		previewRemote:FireServer(appearance)
	end

	setCoreGuiVisible(false)

	local gui = Instance.new("ScreenGui")
	gui.Name = "CharacterCreator"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local panels = {
		left = makePanel(gui, "left"),
		right = makePanel(gui, "right"),
	}

	-- A swatch grid that opens under a row; only one is open at a time.
	local function makePalette(parent: Frame, order: number, getColors: () -> { any }, getSelected: () -> string, onPick: (string) -> ()): Frame
		local palette = Instance.new("Frame")
		palette.Name = "Palette"
		palette.LayoutOrder = order
		palette.Visible = false
		palette.BackgroundTransparency = 1
		palette.Size = UDim2.new(1, 0, 0, 0)
		palette.AutomaticSize = Enum.AutomaticSize.Y
		palette.Parent = parent

		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(0, CONTROL, 0, CONTROL)
		grid.CellPadding = UDim2.new(0, 6, 0, 6)
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = palette

		local function rebuild()
			for _, child in palette:GetChildren() do
				if child:IsA("GuiButton") then
					child:Destroy()
				end
			end
			for i, option in getColors() do
				local swatch = Instance.new("TextButton")
				swatch.Name = option.id
				swatch.LayoutOrder = i
				swatch.Text = ""
				swatch.AutoButtonColor = false
				swatch.BackgroundColor3 = option.color
				corner(swatch, 4)
				local selected = option.id == getSelected()
				stroke(swatch, if selected then THEME.gold else THEME.row, if selected then 2.5 else 1)
				swatch.Activated:Connect(function()
					onPick(option.id)
				end)
				swatch.Parent = palette
			end
		end
		table.insert(refreshers, function()
			if palette.Visible then
				rebuild()
			end
		end)
		palette:GetPropertyChangedSignal("Visible"):Connect(function()
			if palette.Visible then
				rebuild()
			end
		end)
		return palette
	end

	local function togglePalette(palette: Frame)
		local opening = openPalette ~= palette
		if openPalette then
			openPalette.Visible = false
			openPalette = nil
		end
		if opening then
			palette.Visible = true
			openPalette = palette
		end
	end

	for index, row in CharacterOptions.Rows do
		local parent = panels[row.side]
		local order = index * 2

		local frame = Instance.new("Frame")
		frame.Name = row.field
		frame.LayoutOrder = order
		frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
		frame.BackgroundColor3 = THEME.row
		corner(frame, 4)
		frame.Parent = parent

		local name = label(row.label, THEME.titleFont, 20, THEME.muted)
		name.Position = UDim2.new(0, 12, 0, LABEL_Y)
		name.Size = UDim2.new(1, -24, 0, 20)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = frame

		if row.kind == "style" or row.kind == "body" then
			local hasColor = row.colorField ~= nil
			local swatchCount = (if hasColor then 1 else 0) + (if row.colorField2 then 1 else 0)
			local rightInset = 8 + swatchCount * (CONTROL + 6) + (if swatchCount > 0 then 2 else 0)

			local prev = button("‹")
			prev.FontFace = THEME.arrowFont
			prev.Name = "Previous"
			prev.Position = UDim2.new(0, 8, 0, CONTROL_Y)
			prev.Size = UDim2.new(0, CONTROL, 0, CONTROL)
			prev.Parent = frame

			local nextButton = button("›")
			nextButton.FontFace = THEME.arrowFont
			nextButton.Name = "Next"
			nextButton.AnchorPoint = Vector2.new(1, 0)
			nextButton.Position = UDim2.new(1, -rightInset, 0, CONTROL_Y)
			nextButton.Size = UDim2.new(0, CONTROL, 0, CONTROL)
			nextButton.Parent = frame

			local value = label("", THEME.bodyFont, 21, THEME.text)
			value.Position = UDim2.new(0, 8 + CONTROL + 4, 0, CONTROL_Y)
			value.Size = UDim2.new(1, -(8 + CONTROL + 4 + rightInset + CONTROL + 4), 0, CONTROL)
			value.TextTruncate = Enum.TextTruncate.AtEnd
			value.Parent = frame

			-- Color swatches at the right end of the row (one, or two for outfit main + details);
			-- each opens its own palette under the row.
			local swatches: { { button: TextButton, field: string, second: boolean } } = {}
			local colorFields = {}
			if row.colorField2 then
				table.insert(colorFields, { row.colorField2, true })
			end
			if hasColor then
				table.insert(colorFields, { row.colorField, false })
			end
			for i, entry in colorFields do
				local colorField, second = entry[1] :: string, entry[2] :: boolean
				local s = Instance.new("TextButton")
				s.Name = if second then "Color2" else "Color"
				s.Text = ""
				s.AutoButtonColor = false
				s.AnchorPoint = Vector2.new(1, 0)
				s.Position = UDim2.new(1, -8 - (swatchCount - i) * (CONTROL + 6), 0, CONTROL_Y)
				s.Size = UDim2.new(0, CONTROL, 0, CONTROL)
				corner(s, 4)
				stroke(s, THEME.gold, 1.5)
				s.Parent = frame
				table.insert(swatches, { button = s, field = colorField, second = second })

				local palette = makePalette(parent, order + 1, function()
					return CharacterOptions.GetColors(row, appearance, second)
				end, function()
					return (appearance :: any)[colorField]
				end, function(id)
					update(colorField, id)
				end)
				s.Activated:Connect(function()
					togglePalette(palette)
				end)
			end

			local function step(direction: number)
				local styles = CharacterOptions.GetStyles(row, appearance)
				local current = 1
				for i, option in styles do
					if option.id == (appearance :: any)[row.field] then
						current = i
						break
					end
				end
				update(row.field, styles[(current - 1 + direction) % #styles + 1].id)
			end
			prev.Activated:Connect(function()
				step(-1)
			end)
			nextButton.Activated:Connect(function()
				step(1)
			end)

			table.insert(refreshers, function()
				local styles = CharacterOptions.GetStyles(row, appearance)
				local current = CharacterOptions.Find(styles, (appearance :: any)[row.field]) or styles[1]
				value.Text = current.name
				-- A row with a single style and no color has nothing to choose (e.g. beard on
				-- the feminine body), so it is hidden.
				frame.Visible = #styles > 1 or hasColor
				prev.Visible = #styles > 1
				nextButton.Visible = #styles > 1
				for _, sw in swatches do
					local colors = CharacterOptions.GetColors(row, appearance, sw.second)
					local color = CharacterOptions.Find(colors, (appearance :: any)[sw.field]) or colors[1]
					sw.button.BackgroundColor3 = color.color
				end
			end)
		elseif row.kind == "palette" then
			-- A single swatch that opens the palette below the row (long color lists).
			local s = Instance.new("TextButton")
			s.Name = "Color"
			s.Text = ""
			s.AutoButtonColor = false
			s.AnchorPoint = Vector2.new(1, 0)
			s.Position = UDim2.new(1, -8, 0, CONTROL_Y)
			s.Size = UDim2.new(0, CONTROL, 0, CONTROL)
			corner(s, 4)
			stroke(s, THEME.gold, 1.5)
			s.Parent = frame
			local palette = makePalette(parent, order + 1, function()
				return CharacterOptions.GetColors(row, appearance)
			end, function()
				return (appearance :: any)[row.field]
			end, function(id)
				update(row.field, id)
			end)
			s.Activated:Connect(function()
				togglePalette(palette)
			end)
			table.insert(refreshers, function()
				local colors = CharacterOptions.GetColors(row, appearance)
				local color = CharacterOptions.Find(colors, (appearance :: any)[row.field]) or colors[1]
				s.BackgroundColor3 = color.color
			end)
		elseif row.kind == "color" then
			-- Few enough options to show every swatch inline.
			local strip = Instance.new("Frame")
			strip.Name = "Swatches"
			strip.BackgroundTransparency = 1
			strip.Position = UDim2.new(0, 8, 0, CONTROL_Y)
			strip.Size = UDim2.new(1, -16, 0, CONTROL)
			strip.Parent = frame
			local layout = Instance.new("UIListLayout")
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			layout.Padding = UDim.new(0, 8)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = strip

			local function rebuild()
				for _, child in strip:GetChildren() do
					if child:IsA("GuiButton") then
						child:Destroy()
					end
				end
				for i, option in CharacterOptions.GetColors(row, appearance) do
					local s = Instance.new("TextButton")
					s.Name = option.id
					s.LayoutOrder = i
					s.Text = ""
					s.AutoButtonColor = false
					s.Size = UDim2.new(0, CONTROL, 0, CONTROL)
					s.BackgroundColor3 = option.color
					corner(s, 4)
					local selected = option.id == (appearance :: any)[row.field]
					stroke(s, if selected then THEME.gold else THEME.row, if selected then 2.5 else 1)
					s.Activated:Connect(function()
						update(row.field, option.id)
					end)
					s.Parent = strip
				end
			end
			table.insert(refreshers, rebuild)
		elseif row.kind == "slider" then
			local track = Instance.new("TextButton")
			track.Name = "Track"
			track.Text = ""
			track.AutoButtonColor = false
			track.BackgroundColor3 = THEME.button
			track.Position = UDim2.new(0, 18, 0, CONTROL_Y + CONTROL / 2 - 3)
			track.Size = UDim2.new(1, -36, 0, 6)
			corner(track, 3)
			track.Parent = frame

			local fill = Instance.new("Frame")
			fill.BackgroundColor3 = THEME.gold
			fill.BorderSizePixel = 0
			corner(fill, 3)
			fill.Parent = track

			-- One notch per height step.
			local steps = #CharacterOptions.Heights
			local function fraction(level: number): number
				return (level - 1) / (steps - 1)
			end
			for level = 1, steps do
				local notch = Instance.new("Frame")
				notch.Name = "Notch"
				notch.AnchorPoint = Vector2.new(0.5, 0.5)
				notch.Position = UDim2.new(fraction(level), 0, 0.5, 0)
				notch.Size = UDim2.new(0, 4, 0, 12)
				notch.BackgroundColor3 = THEME.muted
				notch.BorderSizePixel = 0
				notch.Parent = track
			end

			local knob = Instance.new("Frame")
			knob.AnchorPoint = Vector2.new(0.5, 0.5)
			knob.Size = UDim2.new(0, 16, 0, 16)
			knob.BackgroundColor3 = THEME.text
			knob.ZIndex = 2
			corner(knob, 8)
			stroke(knob, THEME.gold, 1.5)
			knob.Parent = track

			local dragging = false
			-- Snaps to the nearest step and only sends when the step changes.
			local function setFromX(x: number, _final: boolean)
				local t = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
				local level = math.round(t * (steps - 1)) + 1
				if level ~= appearance.heightLevel then
					update("heightLevel", level)
				end
			end
			track.InputBegan:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then
					dragging = true
					setFromX(input.Position.X, false)
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if
					dragging
					and (
						input.UserInputType == Enum.UserInputType.MouseMovement
						or input.UserInputType == Enum.UserInputType.Touch
					)
				then
					setFromX(input.Position.X, false)
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if
					dragging
					and (
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch
					)
				then
					dragging = false
					setFromX(input.Position.X, true)
				end
			end)

			table.insert(refreshers, function()
				local t = fraction(appearance.heightLevel)
				fill.Size = UDim2.new(t, 0, 1, 0)
				knob.Position = UDim2.new(t, 0, 0.5, 0)
			end)
		end
	end

	local confirm = UiKit.confirmButton()
	confirm.Parent = gui

	-- Scale the UI with the screen and keep the panels close to the character.
	local uiScales: { UIScale } = {}
	for _, target in { panels.left, panels.right, confirm } :: { GuiObject } do
		local uiScale = Instance.new("UIScale")
		uiScale.Parent = target
		table.insert(uiScales, uiScale)
	end
	local function layout()
		local viewport = workspace.CurrentCamera.ViewportSize
		local gap = viewport.Y * PANEL_GAP
		local scale = math.clamp(viewport.Y / DESIGN_HEIGHT, MIN_UI_SCALE, MAX_UI_SCALE)
		-- On narrow screens, shrink so the panels stay inside the screen.
		local room = viewport.X / 2 - gap - 16
		scale = math.min(scale, room / PANEL_WIDTH)
		for _, uiScale in uiScales do
			uiScale.Scale = scale
		end
		panels.left.Position = UDim2.new(0.5, -gap, 0.5, 0)
		panels.right.Position = UDim2.new(0.5, gap, 0.5, 0)
		confirm.Position = UDim2.new(0.5, 0, 1, -28 * scale)
	end
	layout()
	local layoutConnection = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

	refreshAll()

	-- Stage: the race's own set, far from the map (CreatorStage). The character is carried there
	-- and held still (its root anchored on this client only); dragging outside the panels turns
	-- the character while the camera stays in front of it. close() brings it back.
	local stage = CreatorStage.Build(appearance.race)
	local home: CFrame? = nil
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local yaw = 0
	local distance = FAR_DISTANCE
	local dragInput: InputObject? = nil
	local lastX = 0

	local connections: { RBXScriptConnection } = {}
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragInput = input
				lastX = input.Position.X
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputChanged:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
				targetDistance = math.clamp(targetDistance - input.Position.Z * ZOOM_STEP, NEAR_DISTANCE, FAR_DISTANCE)
				return
			end
			if not dragInput then
				return
			end
			local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
				and dragInput.UserInputType == Enum.UserInputType.MouseButton1
			if isMouse or input == dragInput then
				yaw += (input.Position.X - lastX) * DRAG_SENSITIVITY
				lastX = input.Position.X
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input)
			if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragInput = nil
			end
		end)
	)
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function(dt)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not (character and root) then
				return
			end
			if not home then
				home = root.CFrame
			end
			-- an R6 root sits at the torso's centre, 3 studs (scaled) above the feet; the stage's
			-- origin is the feet, facing the camera
			local scale = character:GetScale()
			local stand = stage.origin * CFrame.new(0, 3 * scale, 0)
			root.Anchored = true
			root.CFrame = stand * CFrame.Angles(0, yaw, 0)
			distance += (targetDistance - distance) * math.min(1, dt * ZOOM_SPEED)
			-- the closer the camera, the more the focus moves from the body to the head
			local closeness = math.clamp((FAR_DISTANCE - distance) / (FAR_DISTANCE - NEAR_DISTANCE), 0, 1)
			local head = character:FindFirstChild("Head") :: BasePart?
			local bodyFocus = stand.Position + Vector3.new(0, CAMERA_HEIGHT, 0)
			local focus = if head then bodyFocus:Lerp(head.Position, closeness) else bodyFocus
			camera.CFrame = CFrame.lookAt(focus + stand.LookVector * distance * scale, focus)
		end)
	)

	local function close(goHome: boolean?)
		for _, connection in connections do
			connection:Disconnect()
		end
		layoutConnection:Disconnect()
		gui:Destroy()
		stage.destroy()
		-- back to where the character stood, free to move again
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root then
			root.Anchored = false
			if home and goHome ~= false then
				character:PivotTo(home)
			end
		end
	end

	if onBack then
		local back = button("‹")
		back.Name = "Back"
		back.FontFace = THEME.arrowFont
		back.TextSize = 30
		-- below Roblox's top bar (its menu button always sits in the top-left corner)
		back.Position = UDim2.new(0, 20, 0, 72)
		back.Size = UDim2.new(0, 44, 0, 44)
		stroke(back, THEME.gold, 1.5)
		back.Parent = gui
		back.Activated:Connect(function()
			close()
			onBack(appearance)
		end)
	end

	local busy = false
	confirm.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		-- the character's name first, over the scene with the panels hidden; cancelling it
		-- brings the panels back
		local shown = {}
		for _, child in gui:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				child.Visible = false
				table.insert(shown, child)
			end
		end
		local name = NamePrompt.Ask(if appearance.name ~= "" then appearance.name else nil, true)
		if not name then
			for _, child in shown do
				child.Visible = true
			end
			busy = false
			return
		end
		appearance.name = name
		local ok, accepted = pcall(confirmRemote.InvokeServer, confirmRemote, appearance)
		if ok and accepted then
			local cover = UiKit.blackout(player:WaitForChild("PlayerGui"))
			if onConfirmed then
				close(false) -- the next scene places the character itself
				onConfirmed(cover)
			else
				close()
				camera.CameraType = Enum.CameraType.Custom
				setCoreGuiVisible(true)
				cover.fadeOut()
			end
		else
			for _, child in shown do
				child.Visible = true
			end
			busy = false
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	previewRemote:FireServer(appearance)
end

return CharacterCreator
