--!strict
-- The main menu, built on the title screen (ReplicatedFirst/Title) once the game is loaded:
-- "Começar" under the logo; pressing it lifts the logo and shows the character slots.
--   a slot with a character  a portrait of the character (a figure the server builds, shown in a
--                            ViewportFrame), its name and race; × asks to confirm, then deletes it
--   an empty slot            a "+" (makes a new character)
--   a locked slot            dimmed, with a padlock (only ProfileStore.OPEN_SLOTS are open)
-- Menu.Open() yields until a slot is played and returns the server's answer and a black cover
-- (the next screen lifts it). The title GUI is only hidden, so the tavern's back arrow can open
-- the menu again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local UiKit = require(script.Parent.UiKit)

local THEME = UiKit.THEME
local player = Players.LocalPlayer
local RED = Color3.fromRGB(200, 70, 60)
local CARD = Vector2.new(210, 290)

local Menu = {}

export type Choice = { creating: boolean, appearance: CharacterOptions.Appearance, name: string }

local function tween(o: Instance, props: { [string]: any }, seconds: number?)
	TweenService:Create(o, TweenInfo.new(seconds or 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- A text-only button (no box): gold text that brightens and grows on hover, with a thin rule under it.
local function textButton(text: string, size: number): TextButton
	local b = UiKit.button(text, 1.08)
	b.BackgroundTransparency = 1
	b.FontFace = THEME.titleFont
	b.TextSize = size
	b.TextStrokeColor3 = Color3.new(0, 0, 0)
	b.TextStrokeTransparency = 0.4
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 1)
	line.Position = UDim2.new(0.5, 0, 1, 0)
	line.Size = UDim2.new(0.6, 0, 0, 1)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = THEME.gold
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = line
	line.Parent = b
	-- a stronger hover than the boxed buttons: the text turns almost white with a warm glow
	-- and the rule under it widens (deferred, so it wins over UiKit's own hover tween)
	local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	b.MouseEnter:Connect(function()
		task.defer(function()
			TweenService:Create(b, info, {
				TextColor3 = Color3.fromRGB(255, 240, 205),
				TextStrokeColor3 = Color3.fromRGB(200, 120, 40),
				TextStrokeTransparency = 0.55,
			}):Play()
			TweenService:Create(line, info, { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = THEME.brightGold }):Play()
		end)
	end)
	b.MouseLeave:Connect(function()
		task.defer(function()
			TweenService:Create(b, info, { TextColor3 = THEME.gold, TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }):Play()
			TweenService:Create(line, info, { Size = UDim2.new(0.6, 0, 0, 1), BackgroundColor3 = THEME.gold }):Play()
		end)
	end)
	return b
end

-- A padlock drawn with frames (body and shackle), so it needs no image.
local function padlock(parent: Instance)
	local lock = Instance.new("Frame")
	lock.Name = "Lock"
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.Position = UDim2.fromScale(0.5, 0.45)
	lock.Size = UDim2.fromOffset(46, 56)
	lock.BackgroundTransparency = 1
	local shackle = Instance.new("Frame")
	shackle.AnchorPoint = Vector2.new(0.5, 0)
	shackle.Position = UDim2.new(0.5, 0, 0, 0)
	shackle.Size = UDim2.fromOffset(30, 34)
	shackle.BackgroundTransparency = 1
	UiKit.corner(shackle, 15)
	UiKit.stroke(shackle, THEME.dimBronze, 4)
	shackle.Parent = lock
	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.new(0.5, 0, 1, 0)
	body.Size = UDim2.fromOffset(46, 34)
	body.BorderSizePixel = 0
	body.BackgroundColor3 = THEME.dimBronze
	UiKit.corner(body, 4)
	body.Parent = lock
	local hole = Instance.new("Frame")
	hole.AnchorPoint = Vector2.new(0.5, 0.5)
	hole.Position = UDim2.fromScale(0.5, 0.5)
	hole.Size = UDim2.fromOffset(6, 12)
	hole.BorderSizePixel = 0
	hole.BackgroundColor3 = Color3.fromRGB(20, 14, 10)
	UiKit.corner(hole, 3)
	hole.Parent = body
	lock.Parent = parent
end

local function raceName(id: string): string
	local race = CharacterOptions.Find(CharacterOptions.Races, id)
	return if race then race.name else id
end

-- The character's portrait: the figure the server builds for this slot (see GetProfile), cloned
-- into a ViewportFrame and framed from the knees up, in a warm light. Appears when it arrives.
local function portrait(parent: Instance, index: number)
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait"
	view.AnchorPoint = Vector2.new(0.5, 0)
	view.Position = UDim2.new(0.5, 0, 0, 8)
	view.Size = UDim2.fromOffset(CARD.X - 16, 190)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(205, 190, 172)
	view.LightColor = Color3.fromRGB(255, 226, 190)
	view.LightDirection = Vector3.new(-0.5, -0.6, 1)
	view.ImageTransparency = 1
	view.Parent = parent
	task.spawn(function()
		local folder = workspace:WaitForChild("SlotFigures_" .. player.UserId, 30)
		local figure = folder and folder:WaitForChild("Slot" .. index, 30)
		if not (figure and figure:IsA("Model") and view.Parent) then
			return
		end
		task.wait(0.2) -- its accessories and decals arrive right after it
		figure.Archivable = true
		local copy = figure:Clone()
		local world = Instance.new("WorldModel")
		world.Parent = view
		-- facing the camera (-Z), turned a little; framed from the root, not the bounding box
		-- (a stray part far away would wreck it), and stray parts dropped
		copy:PivotTo(CFrame.Angles(0, math.rad(-18), 0)) -- a model faces -Z: toward the camera
		local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart?
		local center = if root then root.Position else Vector3.zero
		for _, part in copy:GetDescendants() do
			if part:IsA("BasePart") and (part.Position - center).Magnitude > 8 then
				part:Destroy()
			end
		end
		copy.Parent = world
		local height = 5 * copy:GetScale()
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		local focus = center + Vector3.new(0, height * 0.22, 0)
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, height * 0.08, -height * 2.2), focus)
		camera.Parent = view
		view.CurrentCamera = camera
		TweenService:Create(view, TweenInfo.new(0.5), { ImageTransparency = 0 }):Play()
	end)
end

-- Asks to confirm deleting a character: a small dark panel over the menu with the name and two
-- choices. Yields; returns true to delete.
local function confirmDelete(parent: Instance, name: string): boolean
	local shade = Instance.new("TextButton") -- blocks the menu behind
	shade.Name = "Confirm"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.45
	shade.ZIndex = 20
	shade.Parent = parent
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.55)
	panel.Size = UDim2.fromOffset(420, 160)
	panel.BackgroundColor3 = THEME.panel
	panel.ZIndex = 21
	UiKit.corner(panel, 6)
	UiKit.stroke(panel, RED, 1.5)
	panel.Parent = shade
	local question = UiKit.label(`Excluir {name}?`, THEME.titleFont, 28, THEME.text)
	question.Size = UDim2.new(1, -30, 0, 50)
	question.Position = UDim2.new(0, 15, 0, 20)
	question.TextTruncate = Enum.TextTruncate.AtEnd
	question.ZIndex = 22
	question.Parent = panel
	local answer: boolean? = nil
	local done = Instance.new("BindableEvent")
	local function choice(text: string, x: number, color: Color3, value: boolean)
		local b = UiKit.button(text, 1.05)
		b.Name = if value then "Delete" else "Cancel"
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(x, 0, 1, -18)
		b.Size = UDim2.fromOffset(160, 40)
		b.FontFace = THEME.titleFont
		b.TextSize = 24
		b.TextColor3 = color
		b.ZIndex = 22
		UiKit.stroke(b, color, 1.5)
		b.Parent = panel
		b.Activated:Connect(function()
			answer = value
			done:Fire()
		end)
	end
	choice("Cancelar", 0.28, THEME.gold, false)
	choice("Excluir", 0.72, RED, true)
	if answer == nil then
		done.Event:Wait()
	end
	shade:Destroy()
	return answer == true
end

-- One slot card: a dark see-through card with a thin gold border; the whole card is a button.
local function card(parent: Instance, index: number, slot: any, open: boolean): TextButton
	local c = UiKit.button("", 1.04)
	c.Name = "Slot" .. index
	c.Size = UDim2.fromOffset(CARD.X, CARD.Y)
	c.BackgroundColor3 = Color3.fromRGB(10, 7, 5)
	c.BackgroundTransparency = 0.35
	c.LayoutOrder = index
	UiKit.stroke(c, if open then THEME.gold else THEME.dimBronze, 1.2)
	local shade = Instance.new("UIGradient")
	shade.Transparency = NumberSequence.new(0.1, 0.5)
	shade.Rotation = 90
	shade.Parent = c
	if not open then
		c.AutoButtonColor = false
		c.Active = false
		c.BackgroundTransparency = 0.6
		padlock(c)
	elseif slot then
		portrait(c, index)
		local name = UiKit.label(if slot.name ~= "" then slot.name else "—", THEME.titleFont, 26, THEME.text)
		name.Size = UDim2.new(1, -16, 0, 34)
		name.Position = UDim2.new(0, 8, 0, 200)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.Parent = c
		local sub = UiKit.label(raceName(slot.race), THEME.bodyFont, 20, THEME.muted)
		sub.Size = UDim2.new(1, -16, 0, 26)
		sub.Position = UDim2.new(0, 8, 0, 234)
		sub.Parent = c
	else
		local plus = UiKit.label("+", THEME.arrowFont, 64, THEME.gold)
		plus.AnchorPoint = Vector2.new(0.5, 0.5)
		plus.Position = UDim2.fromScale(0.5, 0.45)
		plus.Size = UDim2.fromOffset(80, 80)
		plus.Parent = c
	end
	c.Parent = parent
	return c
end

function Menu.Open(): (Choice, UiKit.Blackout)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local getProfile = remotes:WaitForChild("GetProfile") :: RemoteFunction
	local chooseSlot = remotes:WaitForChild("ChooseSlot") :: RemoteFunction
	local deleteSlot = remotes:WaitForChild("DeleteSlot") :: RemoteFunction
	local playerGui = player:WaitForChild("PlayerGui")
	local title = playerGui:WaitForChild("Title") :: ScreenGui
	if not title:GetAttribute("Ready") then
		title:GetAttributeChangedSignal("Ready"):Wait()
	end
	local logo = title:WaitForChild("Logo") :: Frame
	-- opened again (back from the tavern): the logo back in the middle, a fresh menu
	title.Enabled = true
	logo.Position = UDim2.fromScale(0.5, 0.42)
	logo:SetAttribute("Shrink", 1)
	local old = title:FindFirstChild("Menu")
	if old then
		old:Destroy()
	end

	-- the menu: "Começar" fades in under the logo
	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.BackgroundTransparency = 1
	menu.Size = UDim2.fromScale(1, 1)
	-- scaled around the screen's centre (a UIScale grows a frame from its anchor point)
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = menu
	menu.Parent = title
	local function layout()
		scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.6, 1.6)
	end
	layout()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

	local start = textButton("Começar", 40)
	start.Name = "Start"
	start.AnchorPoint = Vector2.new(0.5, 0.5)
	start.Position = UDim2.fromScale(0.5, 0.72)
	start.Size = UDim2.fromOffset(240, 60)
	start.TextTransparency = 1
	start.Parent = menu
	tween(start, { TextTransparency = 0 }, 1)

	local slotsRow = Instance.new("Frame")
	slotsRow.Name = "Slots"
	slotsRow.AnchorPoint = Vector2.new(0.5, 0.5)
	slotsRow.Position = UDim2.fromScale(0.5, 0.64)
	slotsRow.Size = UDim2.fromOffset(CARD.X * 3 + 60, CARD.Y)
	slotsRow.BackgroundTransparency = 1
	slotsRow.Visible = false
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.Padding = UDim.new(0, 30)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = slotsRow
	slotsRow.Parent = menu

	local chosen: Choice? = nil
	local done = Instance.new("BindableEvent")
	local busy = false

	local function buildSlots(profile: any)
		for _, child in slotsRow:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i = 1, profile.maxSlots do
			local slot = profile.slots[i]
			local open = i <= profile.openSlots
			local c = card(slotsRow, i, slot, open)
			if not open then
				continue
			end
			c.Activated:Connect(function()
				if busy then
					return
				end
				busy = true
				local ok, result = pcall(chooseSlot.InvokeServer, chooseSlot, i)
				if ok and result then
					chosen = result
					done:Fire()
				else
					busy = false
				end
			end)
			if slot then
				local remove = UiKit.button("×", 1.25)
				remove.Name = "Delete"
				remove.BackgroundTransparency = 1
				remove.FontFace = THEME.arrowFont
				remove.TextSize = 26
				remove.AnchorPoint = Vector2.new(1, 0)
				remove.Position = UDim2.new(1, -6, 0, 4)
				remove.Size = UDim2.fromOffset(30, 30)
				remove.ZIndex = 3
				remove.Parent = c
				remove.Activated:Connect(function()
					if busy then
						return
					end
					busy = true
					if not confirmDelete(menu, if slot.name ~= "" then slot.name else "—") then
						busy = false
						return
					end
					local ok, summary = pcall(deleteSlot.InvokeServer, deleteSlot, i)
					busy = false
					if ok and summary then
						profile.slots = summary
						buildSlots(profile)
					end
				end)
			end
		end
	end

	start.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		local ok, profile = pcall(getProfile.InvokeServer, getProfile)
		busy = false
		if not ok or not profile then
			return
		end
		start.Active = false
		tween(start, { TextTransparency = 1 }, 0.3)
		task.delay(0.3, function()
			start.Visible = false
		end)
		-- the logo rises and shrinks; the slots appear under it
		tween(logo, { Position = UDim2.fromScale(0.5, 0.2) }, 0.6)
		task.spawn(function()
			for k = 1, 30 do
				local t = k / 30
				logo:SetAttribute("Shrink", 1 - 0.38 * (1 - (1 - t) ^ 2))
				task.wait(0.02)
			end
		end)
		buildSlots(profile)
		slotsRow.Visible = true
	end)

	if not chosen then
		done.Event:Wait()
	end
	local cover = UiKit.blackout(playerGui)
	title.Enabled = false
	return chosen :: Choice, cover
end

return Menu
