--!strict
-- Shared look for the game's screens (race screen, character creator): brown + gold palette,
-- medieval fonts and the small builders every panel uses.

local Audio = require(script.Parent.Audio)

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

local TweenService = game:GetService("TweenService")
local HOVER = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function scaled(size: UDim2, k: number): UDim2
	return UDim2.new(size.X.Scale * k, size.X.Offset * k, size.Y.Scale * k, size.Y.Offset * k)
end

-- Every button in the game reacts (game-wide rule): on hover it brightens (background, text,
-- border) and grows a little, on press it dips (with a wooden click), on release it springs back. `grow` is the
-- hover size factor. The resting size is whatever the caller sets; it's read again whenever
-- the button isn't animating, so later layout changes are respected.
function UiKit.animate(b: GuiButton, grow: number?)
	local growBy = grow or 1.06
	local rest = {
		size = b.Size,
		background = b.BackgroundColor3,
		text = if b:IsA("TextButton") then b.TextColor3 else nil,
	}
	local animating = 0
	b:GetPropertyChangedSignal("Size"):Connect(function()
		if animating == 0 then
			rest.size = b.Size
		end
	end)
	local hovered = false
	local function go(sizeK: number, info: TweenInfo, lit: boolean)
		animating += 1
		local tween = TweenService:Create(b, info, {
			Size = scaled(rest.size, sizeK),
			BackgroundColor3 = if lit then THEME.buttonHover else rest.background,
		})
		tween.Completed:Once(function()
			animating -= 1
		end)
		tween:Play()
		if rest.text then
			TweenService:Create(b, info, { TextColor3 = if lit then THEME.brightGold else rest.text }):Play()
		end
		local border = b:FindFirstChildOfClass("UIStroke")
		if border then
			TweenService:Create(border, info, { Color = if lit then THEME.brightGold else THEME.gold }):Play()
		end
	end
	b.MouseEnter:Connect(function()
		if animating == 0 then
			rest.size = b.Size
		end
		hovered = true
		go(growBy, HOVER, true)
	end)
	b.MouseLeave:Connect(function()
		hovered = false
		go(1, HOVER, false)
	end)
	b.MouseButton1Down:Connect(function()
		go(0.93, PRESS, true)
		Audio.click()
	end)
	b.MouseButton1Up:Connect(function()
		go(if hovered then growBy else 1, RELEASE, hovered)
	end)
end

function UiKit.button(text: string, grow: number?): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = THEME.button
	b.Text = text
	b.FontFace = THEME.bodyFont
	b.TextSize = 24
	b.TextColor3 = THEME.gold
	UiKit.corner(b, 4)
	UiKit.animate(b, grow)
	return b
end

-- The wide confirm button both screens put at the bottom center.
function UiKit.confirmButton(): TextButton
	local confirm = UiKit.button("Confirmar", 1.05)
	confirm.Name = "Confirm"
	confirm.AnchorPoint = Vector2.new(0.5, 1)
	confirm.Position = UDim2.new(0.5, 0, 1, -28)
	confirm.Size = UDim2.new(0, 220, 0, 48)
	confirm.FontFace = THEME.titleFont
	confirm.TextSize = 28
	UiKit.stroke(confirm, THEME.gold, 1.5)
	return confirm
end

-- A full-screen black cover for scene changes: fades in (yields until black); call the
-- returned function to fade it out and remove it.
export type Blackout = { fadeOut: () -> () }
function UiKit.blackout(parent: Instance): Blackout
	local gui = Instance.new("ScreenGui")
	gui.Name = "Blackout"
	gui.DisplayOrder = 100
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	gui.Parent = parent
	local fade = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	local tween = TweenService:Create(frame, fade, { BackgroundTransparency = 0 })
	tween:Play()
	tween.Completed:Wait()
	return {
		fadeOut = function()
			local out = TweenService:Create(frame, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
			out.Completed:Once(function()
				gui:Destroy()
			end)
			out:Play()
		end,
	}
end

function UiKit.setCoreGuiVisible(visible: boolean)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, visible)
	end)
end

return UiKit
