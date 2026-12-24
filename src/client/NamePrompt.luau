--!strict
-- Asks for the character's name: a small panel in the middle of the screen, over the scene,
-- with a text box and the confirm button. The server validates and filters the name
-- (SetCharacterName); a refused name makes the box shake and flash red, no text. Yields until
-- a name is accepted (returns it) or, when `cancellable`, the player cancels (returns nil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local UiKit = require(script.Parent.UiKit)

local THEME = UiKit.THEME
local DESIGN_HEIGHT = 620
local MIN_UI_SCALE, MAX_UI_SCALE = 0.85, 1.8

local NamePrompt = {}

function NamePrompt.Ask(initial: string?, cancellable: boolean?): string?
	local player = Players.LocalPlayer
	local setName = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetCharacterName") :: RemoteFunction
	local camera = workspace.CurrentCamera

	local gui = Instance.new("ScreenGui")
	gui.Name = "NamePrompt"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0, 400, 0, 156)
	panel.BackgroundColor3 = THEME.panel
	panel.BackgroundTransparency = 0.05
	UiKit.corner(panel, 6)
	UiKit.stroke(panel, THEME.gold, 1.5)
	local scale = Instance.new("UIScale")
	scale.Scale = math.clamp(camera.ViewportSize.Y / DESIGN_HEIGHT, MIN_UI_SCALE, MAX_UI_SCALE)
	scale.Parent = panel
	panel.Parent = gui

	local title = UiKit.label("Nome", THEME.titleFont, 24, THEME.gold)
	title.Size = UDim2.new(1, 0, 0, 30)
	title.Position = UDim2.new(0, 0, 0, 10)
	title.Parent = panel

	local box = Instance.new("TextBox")
	box.Name = "Name"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 46)
	box.Size = UDim2.new(1, -40, 0, 40)
	box.BackgroundColor3 = THEME.row
	box.TextColor3 = THEME.text
	box.FontFace = THEME.titleFont
	box.TextSize = 24
	box.Text = initial or ""
	box.PlaceholderText = ""
	box.ClearTextOnFocus = false
	UiKit.corner(box, 4)
	local border = UiKit.stroke(box, THEME.dimBronze, 1.2)
	box.Parent = panel
	box:GetPropertyChangedSignal("Text"):Connect(function()
		-- keep it short as you type
		if utf8.len(box.Text) and (utf8.len(box.Text) :: number) > CharacterOptions.NAME_MAX then
			box.Text = box.Text:sub(1, utf8.offset(box.Text, CharacterOptions.NAME_MAX + 1) - 1)
		end
	end)
	box.Focused:Connect(function()
		TweenService:Create(border, TweenInfo.new(0.15), { Color = THEME.gold }):Play()
	end)
	box.FocusLost:Connect(function()
		TweenService:Create(border, TweenInfo.new(0.15), { Color = THEME.dimBronze }):Play()
	end)

	local function action(text: string, x: number): TextButton
		local b = UiKit.button(text, 1.05)
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(x, 0, 1, -14)
		b.Size = UDim2.new(0, 160, 0, 38)
		b.FontFace = THEME.titleFont
		b.TextSize = 24
		UiKit.stroke(b, THEME.gold, 1.5)
		b.Parent = panel
		return b
	end
	local confirm = action("Confirmar", if cancellable then 0.72 else 0.5)
	confirm.Name = "Confirm"
	local cancelled = false

	local function refuse()
		local home = box.Position
		border.Color = Color3.fromRGB(200, 70, 60)
		for _, dx in { 10, -10, 7, -7, 3, 0 } do
			box.Position = home + UDim2.fromOffset(dx, 0)
			task.wait(0.04)
		end
		box.Position = home
		TweenService:Create(border, TweenInfo.new(0.6), { Color = THEME.dimBronze }):Play()
	end

	local accepted: string? = nil
	local busy = false
	local done = Instance.new("BindableEvent")
	local function submit()
		if busy or accepted then
			return
		end
		if not CharacterOptions.CleanName(box.Text) then
			refuse()
			return
		end
		busy = true
		local ok, success, name = pcall(setName.InvokeServer, setName, box.Text)
		busy = false
		if ok and success then
			accepted = name
			done:Fire()
		else
			refuse()
		end
	end
	confirm.Activated:Connect(submit)
	if cancellable then
		local cancel = action("Cancelar", 0.28)
		cancel.Name = "Cancel"
		cancel.Activated:Connect(function()
			if busy or accepted then
				return
			end
			cancelled = true
			done:Fire()
		end)
	end
	box.FocusLost:Connect(function(enter)
		if enter then
			submit()
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	box:CaptureFocus()
	if not accepted and not cancelled then
		done.Event:Wait()
	end
	gui:Destroy()
	return accepted
end

return NamePrompt
