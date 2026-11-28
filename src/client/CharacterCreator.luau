--!strict
-- Character creation screen: a menu on the left and the player's own character on the
-- right, previewed live (the server applies each change to the character).
-- Shown on first join until the player confirms; the server saves the result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)

type Appearance = CharacterOptions.Appearance

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local getStateRemote = remotes:WaitForChild("GetCreatorState") :: RemoteFunction
local previewRemote = remotes:WaitForChild("PreviewAppearance") :: RemoteEvent
local confirmRemote = remotes:WaitForChild("ConfirmAppearance") :: RemoteFunction

local THEME = {
	panel = Color3.fromRGB(18, 15, 14),
	row = Color3.fromRGB(32, 27, 24),
	button = Color3.fromRGB(48, 40, 34),
	buttonHover = Color3.fromRGB(70, 58, 46),
	gold = Color3.fromRGB(186, 150, 92),
	text = Color3.fromRGB(226, 214, 192),
	muted = Color3.fromRGB(150, 138, 120),
	titleFont = Font.fromEnum(Enum.Font.Fantasy),
	bodyFont = Font.fromEnum(Enum.Font.Garamond),
}

local CAMERA_DISTANCE = 9
local CAMERA_HEIGHT = 1
local SCREEN_SHIFT = 2.2 -- studs the character is pushed to the right of the screen center
local ROTATE_SPEED = math.rad(90) -- per second while a rotate button is held

local CharacterCreator = {}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function label(text: string, font: Font, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = color
	return l
end

local function button(text: string): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = THEME.button
	b.Text = text
	b.FontFace = THEME.titleFont
	b.TextSize = 22
	b.TextColor3 = THEME.gold
	corner(b, 4)
	b.MouseEnter:Connect(function()
		b.BackgroundColor3 = THEME.buttonHover
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundColor3 = THEME.button
	end)
	return b
end

function CharacterCreator.Open(initial: Appearance)
	local appearance: Appearance = CharacterOptions.Sanitize(initial)
	local rowUpdaters: { () -> () } = {}

	local gui = Instance.new("ScreenGui")
	gui.Name = "CharacterCreator"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 24, 0.5, 0)
	panel.Size = UDim2.new(0.4, 0, 1, -48)
	panel.BackgroundColor3 = THEME.panel
	panel.BackgroundTransparency = 0.08
	corner(panel, 6)
	stroke(panel, THEME.gold, 1.5)
	panel.Parent = gui

	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(380, 720)
	sizeLimit.MinSize = Vector2.new(260, 0)
	sizeLimit.Parent = panel

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 18)
	padding.PaddingBottom = UDim.new(0, 18)
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = panel

	local title = label("Criação de Personagem", THEME.titleFont, 30, THEME.gold)
	title.Size = UDim2.new(1, 0, 0, 36)
	title.TextScaled = true
	title.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Name = "Options"
	list.Position = UDim2.new(0, 0, 0, 52)
	list.Size = UDim2.new(1, 0, 1, -52 - 108)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = THEME.gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local function sendPreview()
		previewRemote:FireServer(appearance)
	end

	for index, category in CharacterOptions.Categories do
		local row = Instance.new("Frame")
		row.Name = category.field
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -8, 0, 56)
		row.BackgroundColor3 = THEME.row
		corner(row, 4)
		row.Parent = list

		local name = label(category.label, THEME.bodyFont, 15, THEME.muted)
		name.Position = UDim2.new(0, 10, 0, 4)
		name.Size = UDim2.new(1, -20, 0, 16)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = row

		local prev = button("‹")
		prev.Name = "Previous"
		prev.Position = UDim2.new(0, 8, 0, 22)
		prev.Size = UDim2.new(0, 30, 0, 28)
		prev.Parent = row

		local nextButton = button("›")
		nextButton.Name = "Next"
		nextButton.AnchorPoint = Vector2.new(1, 0)
		nextButton.Position = UDim2.new(1, -8, 0, 22)
		nextButton.Size = UDim2.new(0, 30, 0, 28)
		nextButton.Parent = row

		local value = label("", THEME.bodyFont, 20, THEME.text)
		value.Position = UDim2.new(0, 44, 0, 22)
		value.Size = UDim2.new(1, -88, 0, 28)
		value.Parent = row

		local swatch: Frame? = nil
		if category.kind == "color" then
			local s = Instance.new("Frame")
			s.AnchorPoint = Vector2.new(1, 0.5)
			s.Position = UDim2.new(1, -46, 0, 36)
			s.Size = UDim2.new(0, 18, 0, 18)
			corner(s, 3)
			stroke(s, THEME.gold, 1)
			s.Parent = row
			swatch = s
		end

		local function refresh()
			local options = CharacterOptions.GetOptions(category, appearance)
			local current = CharacterOptions.Find(options, (appearance :: any)[category.field]) or options[1]
			value.Text = current.name
			if swatch then
				swatch.BackgroundColor3 = current.color
			end
		end
		table.insert(rowUpdaters, refresh)

		local function step(direction: number)
			local options = CharacterOptions.GetOptions(category, appearance)
			local currentIndex = 1
			for i, option in options do
				if option.id == (appearance :: any)[category.field] then
					currentIndex = i
					break
				end
			end
			local newIndex = (currentIndex - 1 + direction) % #options + 1
			local updated = table.clone(appearance) :: any
			updated[category.field] = options[newIndex].id
			appearance = CharacterOptions.Sanitize(updated)
			for _, update in rowUpdaters do
				update()
			end
			sendPreview()
		end

		prev.Activated:Connect(function()
			step(-1)
		end)
		nextButton.Activated:Connect(function()
			step(1)
		end)
		refresh()
	end

	-- Bottom bar: rotate the view and confirm.
	local rotateLeft = button("‹ Girar")
	rotateLeft.AnchorPoint = Vector2.new(0, 1)
	rotateLeft.Position = UDim2.new(0, 0, 1, -56)
	rotateLeft.Size = UDim2.new(0.5, -4, 0, 40)
	rotateLeft.Parent = panel

	local rotateRight = button("Girar ›")
	rotateRight.AnchorPoint = Vector2.new(1, 1)
	rotateRight.Position = UDim2.new(1, 0, 1, -56)
	rotateRight.Size = UDim2.new(0.5, -4, 0, 40)
	rotateRight.Parent = panel

	local confirm = button("Confirmar")
	confirm.Name = "Confirm"
	confirm.AnchorPoint = Vector2.new(0, 1)
	confirm.Position = UDim2.new(0, 0, 1, 0)
	confirm.Size = UDim2.new(1, 0, 0, 46)
	confirm.TextSize = 26
	stroke(confirm, THEME.gold, 1.5)
	confirm.Parent = panel

	-- Camera: orbit in front of the character, shifted so the panel doesn't cover it.
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local yaw = 0
	local rotating = 0

	local function holdToRotate(b: TextButton, direction: number)
		b.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				rotating = direction
			end
		end)
		b.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				rotating = 0
			end
		end)
	end
	holdToRotate(rotateLeft, -1)
	holdToRotate(rotateRight, 1)

	local cameraConnection = RunService.RenderStepped:Connect(function(dt)
		yaw += rotating * ROTATE_SPEED * dt
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local flat = root.CFrame * CFrame.Angles(0, yaw, 0)
		local focus = root.Position + Vector3.new(0, CAMERA_HEIGHT, 0)
		local cameraPosition = focus + flat.LookVector * CAMERA_DISTANCE
		local facing = CFrame.lookAt(cameraPosition, focus)
		camera.CFrame = CFrame.lookAt(cameraPosition, focus - facing.RightVector * SCREEN_SHIFT)
	end)

	local busy = false
	confirm.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		confirm.Text = "..."
		local ok, accepted = pcall(confirmRemote.InvokeServer, confirmRemote, appearance)
		if ok and accepted then
			cameraConnection:Disconnect()
			camera.CameraType = Enum.CameraType.Custom
			gui:Destroy()
		else
			confirm.Text = "Confirmar"
			busy = false
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	sendPreview()
end

function CharacterCreator.Start()
	local state = getStateRemote:InvokeServer()
	if state and state.creating then
		-- Wait for the first character so the camera has something to look at.
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		CharacterCreator.Open(state.appearance)
	end
end

return CharacterCreator
