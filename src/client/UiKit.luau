--!strict
-- Shared look for the game's screens (race screen, character creator): brown + gold palette,
-- medieval fonts and the small builders every panel uses.

local UiKit = {}

UiKit.THEME = {
	background = Color3.fromRGB(12, 10, 9),
	panel = Color3.fromRGB(18, 15, 14),
	row = Color3.fromRGB(32, 27, 24),
	button = Color3.fromRGB(48, 40, 34),
	buttonHover = Color3.fromRGB(70, 58, 46),
	gold = Color3.fromRGB(186, 150, 92),
	brightGold = Color3.fromRGB(232, 188, 100),
	dimBronze = Color3.fromRGB(104, 82, 56),
	text = Color3.fromRGB(226, 214, 192),
	muted = Color3.fromRGB(150, 138, 120),
	titleFont = Font.fromEnum(Enum.Font.Fondamento),
	bodyFont = Font.fromEnum(Enum.Font.Fondamento),
	arrowFont = Font.fromEnum(Enum.Font.Merriweather), -- Fondamento's ‹ › are too small
}

local THEME = UiKit.THEME

function UiKit.corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function UiKit.stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UiKit.label(text: string, font: Font, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = color
	return l
end

function UiKit.button(text: string): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = THEME.button
	b.Text = text
	b.FontFace = THEME.bodyFont
	b.TextSize = 24
	b.TextColor3 = THEME.gold
	UiKit.corner(b, 4)
	b.MouseEnter:Connect(function()
		b.BackgroundColor3 = THEME.buttonHover
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundColor3 = THEME.button
	end)
	return b
end

-- The wide confirm button both screens put at the bottom center.
function UiKit.confirmButton(): TextButton
	local confirm = UiKit.button("Confirmar")
	confirm.Name = "Confirm"
	confirm.AnchorPoint = Vector2.new(0.5, 1)
	confirm.Position = UDim2.new(0.5, 0, 1, -28)
	confirm.Size = UDim2.new(0, 220, 0, 48)
	confirm.FontFace = THEME.titleFont
	confirm.TextSize = 28
	UiKit.stroke(confirm, THEME.gold, 1.5)
	return confirm
end

function UiKit.setCoreGuiVisible(visible: boolean)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, visible)
	end)
end

return UiKit
