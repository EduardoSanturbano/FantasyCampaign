--!strict
-- The combat HUD (docs/DESIGN.md, "HUD de combate"), drawn from the fight's state by
-- client/CombatView, which also hands it the callbacks:
--
--   top            the turn order: who acts now is first, bigger, in gold; enemies in red
--   top left       the turn's clock (20 s, red in the last 5), only on your turn
--   bottom centre  your actions (8 per page), each with its die in the corner; picking one and
--                  then a target shows the big die in the middle with the minimum; clicking it rolls
--   bottom left    the party's life, yours the biggest, at the bottom; clicking yours opens the
--                  equipment + stats screen
--   bottom right   the bag (that screen) and ending the turn
--   right          the log of what everyone did
--
-- CombatHud.new(myName) -> Hud (see the fields below).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local ActionIcons = require(ReplicatedStorage.Shared.ActionIcons)
local UiKit = require(script.Parent.UiKit)

local THEME = UiKit.THEME
local GREEN = Color3.fromRGB(120, 190, 100)
local RED = Color3.fromRGB(200, 80, 64)
local DESIGN_HEIGHT = 720
local player = Players.LocalPlayer

local CombatHud = {}
local portraitOf: (string?, Model?) -> ViewportFrame?

local function tween(o: Instance, seconds: number, props: { [string]: any })
	TweenService:Create(o, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function frame(parent: Instance, name: string, size: UDim2, pos: UDim2, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor or Vector2.zero
	f.BackgroundColor3 = THEME.panel
	f.BackgroundTransparency = 0.15
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function text(parent: Instance, s: string, size: number, color: Color3, font: Font?): TextLabel
	local l = UiKit.label(s, font or THEME.titleFont, size, color)
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.TextStrokeTransparency = 0.5
	l.Parent = parent
	return l
end

-- a small "d8" badge drawn as a gold diamond
local function dieBadge(parent: Instance, die: number, size: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Die"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	local diamond = Instance.new("Frame")
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Position = UDim2.fromScale(0.5, 0.5)
	diamond.Size = UDim2.fromScale(0.72, 0.72)
	diamond.Rotation = 45
	diamond.BackgroundColor3 = Color3.fromRGB(30, 22, 14)
	diamond.BorderSizePixel = 0
	UiKit.stroke(diamond, THEME.brightGold, math.max(1, size / 22))
	diamond.Parent = holder
	local l = text(holder, "d" .. die, size * 0.42, THEME.brightGold, THEME.arrowFont)
	l.Name = "Face"
	l.Size = UDim2.fromScale(1, 1)
	l.TextStrokeTransparency = 1
	holder.Parent = parent
	return holder
end

local function raceEmblem(raceId: string?): string
	local race = raceId and CharacterOptions.Find(CharacterOptions.Races, raceId)
	return if race and race.symbol then "rbxassetid://" .. race.symbol else ""
end

-- minimalist backpack: white lines on the brown tile
local function backpackIcon(parent: GuiObject)
	local white = Color3.fromRGB(245, 238, 226)
	local W = 2
	local function line(name: string, x: number, y: number, w: number, h: number, wPx: number?, hPx: number?)
		local f = Instance.new("Frame")
		f.Name = name
		f.BorderSizePixel = 0
		f.BackgroundColor3 = white
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.new(w, wPx or 0, h, hPx or 0)
		f.Parent = parent
	end
	line("Top", 0.26, 0.32, 0.48, 0, W, W)
	line("Bottom", 0.26, 0.84, 0.48, 0, W, W)
	line("Left", 0.26, 0.32, 0, 0.52, W, W)
	line("Right", 0.74, 0.32, 0, 0.52, W, W)
	line("Flap", 0.26, 0.52, 0.48, 0, W, W)
	line("LoopTop", 0.4, 0.18, 0.2, 0, W, W)
	line("LoopL", 0.4, 0.18, 0, 0.14, W, 0)
	line("LoopR", 0.6, 0.18, 0, 0.14, W, 0)
end

export type OrderEntry = { id: string?, name: string, race: string?, enemy: boolean, current: boolean, down: boolean, figure: Model? }
export type LifeEntry = { name: string, life: number, max: number, own: boolean, down: boolean }
export type SkillEntry = { skill: CombatRules.Skill, usable: boolean, uses: number?, req: string? } -- req: what a locked action asks for

function CombatHud.new(myName: string): any
	local hud: any = {}
	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	hud.gui = gui
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.Parent = gui
	local camera = workspace.CurrentCamera
	local function layout()
		local vp = camera.ViewportSize
		local k = math.clamp(vp.Y / DESIGN_HEIGHT, 0.7, 1.6)
		scale.Scale = k
		root.Size = UDim2.fromOffset(vp.X / k, vp.Y / k)
	end
	layout()
	local viewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

	-- ------------------------------------------------------------ turn order (top)
	local order = Instance.new("Frame")
	order.Name = "TurnOrder"
	order.BackgroundTransparency = 1
	order.AnchorPoint = Vector2.new(0.5, 0)
	order.Position = UDim2.new(0.5, 0, 0, 14)
	order.Size = UDim2.fromOffset(700, 106)
	local orderLayout = Instance.new("UIListLayout")
	orderLayout.FillDirection = Enum.FillDirection.Horizontal
	orderLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	orderLayout.Padding = UDim.new(0, 18)
	orderLayout.SortOrder = Enum.SortOrder.LayoutOrder
	orderLayout.Parent = order
	order.Parent = root
	-- portraits: a copy of each fighter's figure, framed on its face, made once per fight
	local portraits: { [string]: ViewportFrame } = {}
	portraitOf = function(id: string?, figure: Model?): ViewportFrame?
		if not id then
			return nil
		end
		if portraits[id] then
			return portraits[id]
		end
		local head = figure and figure:FindFirstChild("Head") :: BasePart?
		if not (figure and head) then
			return nil
		end
		local view = Instance.new("ViewportFrame")
		view.Name = "Portrait"
		view.BackgroundTransparency = 1
		view.Size = UDim2.fromScale(1, 1)
		view.Ambient = Color3.fromRGB(190, 176, 160)
		view.LightColor = Color3.fromRGB(255, 232, 200)
		view.LightDirection = Vector3.new(-0.4, -0.5, -1)
		figure.Archivable = true
		local copy = figure:Clone()
		local world = Instance.new("WorldModel")
		world.Parent = view
		copy.Parent = world
		local h = copy:FindFirstChild("Head") :: BasePart
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		-- in front of the face, a little above, the head filling the frame
		local front = h.CFrame.LookVector
		local size = h.Size.Y * (if figure:GetAttribute("Beast") then 2.2 else 1.9)
		local aim = h.Position - Vector3.new(0, size * 0.12, 0) -- the face, a little under the head's middle (hair, hats on top)
		cam.CFrame = CFrame.lookAt(aim + front * (size / math.tan(math.rad(15))) * 1.0 + Vector3.new(0, size * 0.06, 0), aim)
		cam.Parent = view
		view.CurrentCamera = cam
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 2)
		corner.Parent = view
		portraits[id] = view
		return view
	end
	function hud.setOrder(list: { OrderEntry })
		for _, c in order:GetChildren() do
			if c:IsA("GuiObject") then
				for _, d in c:GetDescendants() do
					if d:IsA("ViewportFrame") and d.Name == "Portrait" then
						d.Parent = nil -- kept for the next time
					end
				end
				c:Destroy()
			end
		end
		for i, who in list do
			local size = if who.current then 78 else 60
			local cell = Instance.new("Frame")
			cell.Name = "Turn" .. i
			cell.BackgroundTransparency = 1
			cell.Size = UDim2.fromOffset(size, size + 28)
			cell.LayoutOrder = i
			local box = frame(cell, "Box", UDim2.fromOffset(size, size), UDim2.new())
			box.BackgroundColor3 = if who.enemy then Color3.fromRGB(46, 16, 12) else Color3.fromRGB(22, 18, 14)
			UiKit.stroke(box, if who.current then THEME.brightGold elseif who.enemy then RED else THEME.dimBronze, if who.current then 2.5 else 1.2)
			-- the fighter's own face (a portrait of its figure); the race's symbol until it exists
			local view = portraitOf(who.id, who.figure)
			if view then
				view.Parent = box
			else
				local emblem = Instance.new("ImageLabel")
				emblem.BackgroundTransparency = 1
				emblem.AnchorPoint = Vector2.new(0.5, 0.5)
				emblem.Position = UDim2.fromScale(0.5, 0.5)
				emblem.Size = UDim2.fromScale(0.7, 0.7)
				emblem.Image = if who.enemy then "" else raceEmblem(who.race)
				emblem.ImageColor3 = THEME.gold
				emblem.Parent = box
				if emblem.Image == "" then
					local glyph = text(box, if who.enemy then "☠" else "?", size * 0.5, if who.enemy then RED else THEME.gold, THEME.arrowFont)
					glyph.Size = UDim2.fromScale(1, 1)
				end
			end
			local label = text(cell, who.name, if who.current then 22 else 18, if who.current then THEME.brightGold else THEME.text)
			label.Size = UDim2.new(1, 16, 0, 24)
			label.Position = UDim2.new(0, -8, 0, size + 2)
			label.TextTruncate = Enum.TextTruncate.AtEnd -- long names don't run into the next
			if who.down then
				cell.Visible = false
			end
			cell.Parent = order
		end
	end

	-- ------------------------------------------------------------ actions (bottom centre)
	local PER_PAGE, SLOT = 8, 64
	local GAP, NAME = 20, 40 -- between the actions; the names under them (up to two lines)
	local bar = Instance.new("Frame")
	bar.Name = "Skills"
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -18)
	bar.Size = UDim2.fromOffset(PER_PAGE * (SLOT + GAP) + 80, SLOT + NAME)
	bar.Visible = false
	bar.Parent = root
	local slots = Instance.new("Frame")
	slots.Name = "Slots"
	slots.BackgroundTransparency = 1
	slots.AnchorPoint = Vector2.new(0.5, 0)
	slots.Position = UDim2.new(0.5, 0, 0, 0)
	slots.Size = UDim2.fromOffset(PER_PAGE * (SLOT + GAP), SLOT + NAME)
	local slotsLayout = Instance.new("UIListLayout")
	slotsLayout.FillDirection = Enum.FillDirection.Horizontal
	slotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	slotsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotsLayout.Padding = UDim.new(0, GAP)
	slotsLayout.Parent = slots
	slots.Parent = bar
	local skillList: { SkillEntry } = {}
	local page = 1
	local selected: string? = nil
	local slotButtons: { [string]: TextButton } = {}
	hud.onPick = nil :: ((CombatRules.Skill?) -> ())?

	local function paintSlots()
		for id, b in slotButtons do
			local stroke = b:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if id == selected then THEME.brightGold else THEME.dimBronze
				stroke.Thickness = if id == selected then 2.5 else 1.2
			end
		end
	end
	local function renderPage()
		for _, c in slots:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		table.clear(slotButtons)
		local pages = math.max(1, math.ceil(#skillList / PER_PAGE))
		page = math.clamp(page, 1, pages)
		for i = (page - 1) * PER_PAGE + 1, math.min(#skillList, page * PER_PAGE) do
			local entry = skillList[i]
			local skill = entry.skill
			local cell = Instance.new("Frame")
			cell.Name = "Cell_" .. skill.id
			cell.BackgroundTransparency = 1
			cell.Size = UDim2.fromOffset(SLOT, SLOT + NAME)
			cell.LayoutOrder = i
			-- the action's icon (art/icons), or its glyph when it has none
			local icon = ActionIcons.Label(skill.id, not entry.usable)
			local b = UiKit.button(if icon then "" else skill.glyph, 1.08)
			b.Name = skill.id
			if icon then
				icon.Parent = b
			end
			b.FontFace = THEME.arrowFont
			b.TextSize = 32
			b.Size = UDim2.fromOffset(SLOT, SLOT)
			b.BackgroundColor3 = Color3.fromRGB(24, 19, 15)
			b.BackgroundTransparency = 0.1
			b.TextTransparency = if entry.usable then 0 else 0.65
			b.AutoButtonColor = entry.usable
			UiKit.stroke(b, THEME.dimBronze, 1.2)
			b.Parent = cell
			local badge = dieBadge(b, skill.die, 38)
			badge.AnchorPoint = Vector2.new(1, 1)
			badge.Position = UDim2.new(1, 10, 1, 8)
			if entry.uses then
				local n = text(b, "×" .. entry.uses, 20, THEME.text, THEME.bodyFont)
				n.AnchorPoint = Vector2.new(0, 0)
				n.Position = UDim2.fromOffset(4, 2)
				n.Size = UDim2.fromOffset(30, 22)
				n.TextXAlignment = Enum.TextXAlignment.Left
			end
			local label = text(cell, entry.req or skill.name, 18, if entry.req then Color3.fromRGB(200, 90, 70) elseif entry.usable then THEME.text else THEME.dimBronze, THEME.bodyFont)
			label.Size = UDim2.new(1, GAP + 6, 0, NAME - 4)
			label.Position = UDim2.new(0, -GAP / 2 - 3, 0, SLOT + 6)
			label.TextWrapped = true
			label.LineHeight = 0.85
			label.TextYAlignment = Enum.TextYAlignment.Top
			b.Activated:Connect(function()
				if not entry.usable then
					return
				end
				local pick = if selected == skill.id then nil else skill
				selected = pick and pick.id
				paintSlots()
				if hud.onPick then
					hud.onPick(pick)
				end
			end)
			slotButtons[skill.id] = b
			cell.Parent = slots
		end
		paintSlots()
	end
	for side, dir in { [-1] = -1, [1] = 1 } do
		local arrow = UiKit.button(if dir < 0 then "‹" else "›", 1.2)
		arrow.Name = if dir < 0 then "PrevPage" else "NextPage"
		arrow.BackgroundTransparency = 1
		arrow.FontFace = THEME.arrowFont
		arrow.TextSize = 34
		arrow.AnchorPoint = Vector2.new(0.5, 0)
		arrow.Position = UDim2.new(if side < 0 then 0 else 1, side * -18, 0, 10)
		arrow.Size = UDim2.fromOffset(30, 44)
		arrow.Parent = bar
		arrow.Activated:Connect(function()
			local pages = math.max(1, math.ceil(#skillList / PER_PAGE))
			page = (page - 1 + dir) % pages + 1
			renderPage()
		end)
	end
	-- nil hides the bar (not your turn, or busy)
	function hud.setSkills(list: { SkillEntry }?)
		bar.Visible = list ~= nil
		if list then
			skillList = list
			renderPage()
		end
	end
	function hud.select(id: string?)
		selected = id
		paintSlots()
	end

	-- ------------------------------------------------------------ the big die (centre)
	local center = Instance.new("Frame")
	center.Name = "BigDie"
	center.BackgroundTransparency = 1
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.42)
	center.Size = UDim2.fromOffset(300, 300)
	center.Visible = false
	center.Parent = root
	local skillName = text(center, "", 30, THEME.brightGold)
	skillName.Size = UDim2.new(1, 0, 0, 36)
	local dieButton = UiKit.button("", 1.06)
	dieButton.Name = "Roll"
	dieButton.BackgroundTransparency = 1
	dieButton.AnchorPoint = Vector2.new(0.5, 0)
	dieButton.Position = UDim2.new(0.5, 0, 0, 44)
	dieButton.Size = UDim2.fromOffset(170, 170)
	dieButton.Parent = center
	local bigDie: Frame? = nil
	local minLabel = text(center, "", 24, THEME.text)
	minLabel.Size = UDim2.new(1, 0, 0, 30)
	minLabel.Position = UDim2.new(0, 0, 0, 222)
	hud.onRoll = nil :: (() -> ())?
	dieButton.Activated:Connect(function()
		if hud.onRoll then
			hud.onRoll()
		end
	end)
	function hud.showDie(skill: CombatRules.Skill?, min: number?, targetName: string?)
		center.Visible = skill ~= nil
		if not skill then
			return
		end
		skillName.Text = if targetName and skill.target ~= "self" then `{skill.name} → {targetName}` else skill.name
		if bigDie then
			bigDie:Destroy()
		end
		local d = dieBadge(dieButton, skill.die, 170)
		d.ZIndex = 1
		bigDie = d
		minLabel.Text = `valor mínimo: {min or 1}`
	end

	-- beside the target (x, y in screen pixels), on the side given, never over it
	function hud.placeDie(x: number, y: number, side: number)
		local k = scale.Scale
		local w, h = root.Size.X.Offset, root.Size.Y.Offset
		local at = x / k + side * 190
		if at < 160 or at > w - 160 then
			at = x / k - side * 190
		end
		center.Position = UDim2.fromOffset(math.clamp(at, 160, w - 160), math.clamp(y / k, 260, h - 290))
	end

	-- the roll's outcome, a line above the actions
	local resultLabel = text(root, "", 30, GREEN)
	resultLabel.Name = "Result"
	resultLabel.AnchorPoint = Vector2.new(0.5, 1)
	resultLabel.Position = UDim2.new(0.5, 0, 1, -132)
	resultLabel.Size = UDim2.fromOffset(800, 36)
	function hud.result(s: string, ok: boolean?)
		resultLabel.Text = s
		resultLabel.TextColor3 = if ok == false then RED else GREEN
		resultLabel.TextTransparency = 0
		resultLabel.TextStrokeTransparency = 0.5
	end

	-- a big word in the middle (whose turn, victory, defeat)
	local banner = text(root, "", 54, THEME.brightGold)
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.36)
	banner.Size = UDim2.fromOffset(900, 70)
	banner.TextTransparency = 1
	banner.TextStrokeTransparency = 1
	local bannerId = 0
	function hud.banner(s: string, color: Color3?, hold: number?)
		bannerId += 1
		local mine = bannerId
		banner.Text = s
		banner.TextColor3 = color or THEME.brightGold
		banner.TextTransparency = 0
		banner.TextStrokeTransparency = 0.4
		banner.Size = UDim2.fromOffset(820, 64)
		tween(banner, 0.35, { Size = UDim2.fromOffset(900, 70) })
		task.delay(hold or 1.4, function()
			if bannerId == mine then
				tween(banner, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end)
	end

	-- ------------------------------------------------------------ the log (right)
	local log = Instance.new("Frame")
	log.Name = "Log"
	log.BackgroundTransparency = 1
	log.AnchorPoint = Vector2.new(1, 0)
	log.Position = UDim2.new(1, -18, 0, 120)
	log.Size = UDim2.fromOffset(390, 300)
	local logLayout = Instance.new("UIListLayout")
	logLayout.SortOrder = Enum.SortOrder.LayoutOrder
	logLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	logLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	logLayout.Padding = UDim.new(0, 4)
	logLayout.Parent = log
	log.Parent = root
	local logCount = 0
	function hud.log(s: string, color: Color3?)
		logCount += 1
		local band = Instance.new("Frame")
		band.Name = "Entry"
		band.BackgroundColor3 = Color3.new(0, 0, 0)
		band.BorderSizePixel = 0
		band.Size = UDim2.new(1, 0, 0, 30)
		band.LayoutOrder = -logCount -- newest on top
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.5),
			NumberSequenceKeypoint.new(1, 0.25),
		})
		fade.Parent = band
		local l = text(band, s, 20, color or THEME.text, THEME.bodyFont)
		l.Size = UDim2.new(1, -12, 1, 0)
		l.TextXAlignment = Enum.TextXAlignment.Right
		l.TextTruncate = Enum.TextTruncate.AtEnd
		band.Parent = log
		local entries = {}
		for _, c in log:GetChildren() do
			if c.Name == "Entry" then
				table.insert(entries, c)
			end
		end
		table.sort(entries, function(a, b)
			return (a :: Frame).LayoutOrder < (b :: Frame).LayoutOrder
		end)
		for i = 8, #entries do
			entries[i]:Destroy()
		end
	end

	-- ------------------------------------------------------------ equipment + stats (right)
	local sheet = frame(root, "Sheet", UDim2.fromOffset(470, 560), UDim2.new(1, -24, 0.47, 0), Vector2.new(1, 0.5))
	sheet.BackgroundColor3 = Color3.fromRGB(58, 38, 24)
	sheet.BackgroundTransparency = 0.05
	sheet.Visible = false
	sheet.ZIndex = 20
	UiKit.corner(sheet, 6)
	UiKit.stroke(sheet, THEME.gold, 1.5)
	local close = UiKit.button("×", 1.2)
	close.Name = "Close"
	close.BackgroundTransparency = 1
	close.FontFace = THEME.arrowFont
	close.TextSize = 30
	close.TextColor3 = THEME.brightGold
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -6, 0, 4)
	close.Size = UDim2.fromOffset(34, 34)
	close.ZIndex = 22
	close.Parent = sheet
	close.Activated:Connect(function()
		sheet.Visible = false
	end)
	local sheetName = text(sheet, myName, 28, THEME.brightGold)
	sheetName.Position = UDim2.fromOffset(20, 10)
	sheetName.Size = UDim2.new(1, -60, 0, 34)
	sheetName.TextXAlignment = Enum.TextXAlignment.Left
	sheetName.ZIndex = 21
	local sheetBody = Instance.new("Frame")
	sheetBody.Name = "Body"
	sheetBody.BackgroundTransparency = 1
	sheetBody.Size = UDim2.fromScale(1, 1)
	sheetBody.ZIndex = 21
	sheetBody.Parent = sheet
	-- the left of the sheet: attributes and the 3D figure (once); the equipment (setEquipment) below
	local equipBody = Instance.new("Frame")
	equipBody.Name = "Equipment"
	equipBody.BackgroundTransparency = 1
	equipBody.Size = UDim2.fromScale(1, 1)
	equipBody.ZIndex = 21
	equipBody.Parent = sheet
	hud.onEquip = nil :: ((string) -> ())?
	function hud.setSheet(stats: CombatRules.Stats, figure: Model?)
		sheetBody:ClearAllChildren()
		for i, key in CombatRules.ATTR_ORDER do
			local row = text(sheetBody, `{CombatRules.ATTR_NAMES[key]}  {(stats :: any)[key]}`, 22, THEME.text, THEME.bodyFont)
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.Position = UDim2.fromOffset(20, 56 + (i - 1) * 32)
			row.Size = UDim2.fromOffset(140, 30)
			row.ZIndex = 21
		end
		if figure then
			local view = Instance.new("ViewportFrame")
			view.Name = "Figure"
			view.BackgroundTransparency = 1
			view.Position = UDim2.fromOffset(250, 46)
			view.Size = UDim2.fromOffset(200, 260)
			view.Ambient = Color3.fromRGB(200, 186, 168)
			view.LightColor = Color3.fromRGB(255, 226, 190)
			view.LightDirection = Vector3.new(-0.5, -0.6, 1)
			view.ZIndex = 21
			view.Parent = sheetBody
			figure.Archivable = true
			local copy = figure:Clone()
			local world = Instance.new("WorldModel")
			world.Parent = view
			local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				root.Anchored = true
				copy:PivotTo(CFrame.Angles(0, math.rad(-20), 0) * root.CFrame:ToObjectSpace(copy:GetPivot()))
			end
			copy.Parent = world
			local fov = 30
			local fit = 3.2 * 1.3 / math.tan(math.rad(fov / 2))
			local cam = Instance.new("Camera")
			cam.FieldOfView = fov
			cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.3, -fit), Vector3.new(0, 0.3, 0))
			cam.Parent = view
			view.CurrentCamera = cam
		end
	end
	-- the weapon in hand (with its class) beside the attributes, and the weapons in the bag below:
	-- clicking one takes it in hand (hud.onEquip)
	local shownEquip = ""
	function hud.setEquipment(owned: { string }, equipped: string)
		local key = equipped .. "|" .. table.concat(owned, ",")
		if key == shownEquip then
			return
		end
		shownEquip = key
		equipBody:ClearAllChildren()
		local w = Equipment.WEAPONS[equipped]
		if w then
			local slot = Instance.new("Frame")
			slot.Name = "Weapon"
			slot.BackgroundColor3 = Color3.fromRGB(30, 20, 13)
			slot.Position = UDim2.fromOffset(176, 56)
			slot.Size = UDim2.fromOffset(64, 64)
			slot.ZIndex = 21
			UiKit.stroke(slot, THEME.brightGold, 2)
			slot.Parent = equipBody
			local g = text(slot, w.glyph, 34, THEME.brightGold, THEME.arrowFont)
			g.Size = UDim2.fromScale(1, 1)
			g.ZIndex = 22
			local n = text(equipBody, w.name, 20, THEME.brightGold, THEME.bodyFont)
			n.Position = UDim2.fromOffset(160, 124)
			n.Size = UDim2.fromOffset(96, 24)
			n.ZIndex = 21
			local c = text(equipBody, w.class, 18, THEME.text, THEME.bodyFont)
			c.Position = UDim2.fromOffset(160, 148)
			c.Size = UDim2.fromOffset(96, 22)
			c.ZIndex = 21
		end
		local bagScroll = Instance.new("ScrollingFrame")
		bagScroll.Name = "BagGrid"
		bagScroll.BackgroundTransparency = 1
		bagScroll.BorderSizePixel = 0
		bagScroll.Position = UDim2.fromOffset(14, 310)
		bagScroll.Size = UDim2.fromOffset(450, 3 * 78 + 6)
		bagScroll.CanvasSize = UDim2.fromOffset(0, 6 * 78 + 6)
		bagScroll.ScrollBarThickness = 6
		bagScroll.ScrollBarImageColor3 = THEME.gold
		bagScroll.ScrollingDirection = Enum.ScrollingDirection.Y
		bagScroll.ZIndex = 21
		bagScroll.Parent = equipBody
		for i = 1, 30 do
			local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
			local id = owned[i]
			local weapon = id and Equipment.WEAPONS[id]
			local slot: GuiObject
			if weapon then
				local b = UiKit.button(weapon.glyph, 1.08)
				b.FontFace = THEME.arrowFont
				b.TextSize = 28
				b.TextYAlignment = Enum.TextYAlignment.Top
				b.BackgroundColor3 = Color3.fromRGB(30, 20, 13)
				UiKit.stroke(b, if id == equipped then THEME.brightGold else THEME.gold, if id == equipped then 2.2 else 1.2)
				local name = text(b, weapon.name, 18, THEME.text, THEME.bodyFont)
				name.AnchorPoint = Vector2.new(0, 1)
				name.Position = UDim2.new(0, 0, 1, -2)
				name.Size = UDim2.new(1, 0, 0, 20)
				name.ZIndex = 23
				name.TextScaled = true -- the longest name shrinks to fit its slot
				local fit = Instance.new("UITextSizeConstraint")
				fit.MaxTextSize = 18
				fit.Parent = name
				b.Activated:Connect(function()
					if hud.onEquip and id ~= equipped then
						hud.onEquip(id)
					end
				end)
				slot = b
			else
				local f = Instance.new("Frame")
				f.BackgroundColor3 = Color3.fromRGB(30, 20, 13)
				f.BackgroundTransparency = 0.45
				UiKit.stroke(f, THEME.dimBronze, 1.2)
				slot = f
			end
			slot.Name = "Bag" .. i
			slot.Position = UDim2.fromOffset(4 + col * 88, 6 + row * 78)
			slot.Size = UDim2.fromOffset(82, 68)
			slot.ZIndex = 22
			slot.Parent = bagScroll
		end
	end
	local function toggleSheet()
		sheet.Visible = not sheet.Visible
	end

	-- ------------------------------------------------------------ the party's life (bottom left)
	local lifeList = Instance.new("Frame")
	lifeList.Name = "Life"
	lifeList.BackgroundTransparency = 1
	lifeList.AnchorPoint = Vector2.new(0, 1)
	lifeList.Position = UDim2.new(0, 14, 1, -16)
	lifeList.Size = UDim2.fromOffset(360, 0)
	lifeList.AutomaticSize = Enum.AutomaticSize.Y
	local lifeLayout = Instance.new("UIListLayout")
	lifeLayout.Padding = UDim.new(0, 6)
	lifeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	lifeLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	lifeLayout.Parent = lifeList
	lifeList.Parent = root
	local lifeBars: { [string]: { fill: Frame, numbers: TextLabel?, name: TextLabel } } = {}
	function hud.setLife(list: { LifeEntry })
		local same = true
		for _, m in list do
			if not lifeBars[m.name] then
				same = false
			end
		end
		if not same then
			for _, c in lifeList:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			table.clear(lifeBars)
			for i, m in list do
				local own = m.own
				local entry = Instance.new(if own then "TextButton" else "Frame") :: GuiObject
				entry.Name = if own then "Own" else "Member" .. i
				entry.BackgroundTransparency = 1
				entry.Size = UDim2.fromOffset(if own then 250 else 230, if own then 60 else 42)
				entry.LayoutOrder = if own then 100 else i
				if own then
					local button = entry :: TextButton
					button.Text = ""
					UiKit.animate(button, 1.03)
					button.Activated:Connect(toggleSheet)
				end
				local name = text(entry, m.name, if own then 26 else 22, if own then THEME.brightGold else THEME.text)
				name.TextXAlignment = Enum.TextXAlignment.Left
				name.Position = UDim2.fromOffset(6, 0)
				name.Size = UDim2.new(1, -6, 0, if own then 28 else 24)
				local barFrame = Instance.new("Frame")
				barFrame.Name = "Bar"
				barFrame.AnchorPoint = Vector2.new(0, 1)
				barFrame.Position = UDim2.new(0, 0, 1, 0)
				barFrame.Size = UDim2.new(1, 0, 0, if own then 28 else 14)
				barFrame.BackgroundColor3 = Color3.fromRGB(10, 22, 12)
				barFrame.BackgroundTransparency = 0.25
				UiKit.corner(barFrame, 12)
				UiKit.stroke(barFrame, Color3.fromRGB(122, 84, 50), if own then 2.2 else 1.6)
				local fill = Instance.new("Frame")
				fill.Name = "Fill"
				fill.BackgroundColor3 = Color3.fromRGB(28, 96, 44)
				fill.BorderSizePixel = 0
				UiKit.corner(fill, 12)
				local shine = Instance.new("UIGradient")
				shine.Color = ColorSequence.new(Color3.fromRGB(70, 150, 80), Color3.fromRGB(20, 70, 32))
				shine.Rotation = 90
				shine.Parent = fill
				fill.Parent = barFrame
				local numbers: TextLabel? = nil
				if own then
					numbers = text(barFrame, "", 24, Color3.new(1, 1, 1), THEME.bodyFont)
					;(numbers :: TextLabel).Size = UDim2.fromScale(1, 1)
					;(numbers :: TextLabel).ZIndex = 2
				end
				barFrame.Parent = entry
				entry.Parent = lifeList
				lifeBars[m.name] = { fill = fill, numbers = numbers, name = name }
			end
		end
		for _, m in list do
			local b = lifeBars[m.name]
			if b then
				tween(b.fill, 0.4, { Size = UDim2.fromScale(math.clamp(m.life / m.max, 0, 1), 1) })
				if b.numbers then
					b.numbers.Text = `{m.life} / {m.max}`
				end
				b.name.TextTransparency = if m.down then 0.6 else 0
			end
		end
	end

	-- ------------------------------------------------------------ bag and end turn (bottom right)
	local right = Instance.new("Frame")
	right.Name = "Turn"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 1)
	right.Position = UDim2.new(1, -18, 1, -18)
	right.Size = UDim2.fromOffset(270, 52)
	right.Parent = root
	local bagTile = Instance.new("Frame")
	bagTile.Name = "BagTile"
	bagTile.Size = UDim2.fromOffset(52, 52)
	bagTile.BackgroundColor3 = Color3.fromRGB(110, 70, 38)
	bagTile.BorderSizePixel = 0
	UiKit.corner(bagTile, 4)
	local tileBorder = UiKit.stroke(bagTile, Color3.fromRGB(70, 42, 20), 1.5)
	backpackIcon(bagTile)
	bagTile.Parent = right
	local bagButton = UiKit.button("", 1.1)
	bagButton.Name = "Bag"
	bagButton.BackgroundTransparency = 1
	bagButton.AnchorPoint = Vector2.new(0.5, 0.5)
	bagButton.Position = UDim2.fromScale(0.5, 0.5)
	bagButton.Size = UDim2.fromScale(1, 1)
	bagButton.ZIndex = 2
	bagButton.Parent = bagTile
	bagButton.MouseEnter:Connect(function()
		tileBorder.Color = THEME.brightGold
	end)
	bagButton.MouseLeave:Connect(function()
		tileBorder.Color = Color3.fromRGB(70, 42, 20)
	end)
	bagButton.Activated:Connect(toggleSheet)
	local endTurn = UiKit.button("Encerrar turno", 1.05)
	endTurn.Name = "EndTurn"
	endTurn.FontFace = THEME.titleFont
	endTurn.TextSize = 24
	endTurn.AnchorPoint = Vector2.new(1, 0)
	endTurn.Position = UDim2.new(1, 0, 0, 3)
	endTurn.Size = UDim2.fromOffset(200, 46)
	endTurn.Visible = false
	UiKit.stroke(endTurn, THEME.gold, 1.5)
	endTurn.Parent = right
	hud.onEnd = nil :: (() -> ())?
	endTurn.Activated:Connect(function()
		if hud.onEnd then
			hud.onEnd()
		end
	end)
	function hud.setEndTurn(visible: boolean)
		endTurn.Visible = visible
	end

	-- ------------------------------------------------------------ the turn's clock (top left)
	local clock = Instance.new("Frame")
	clock.Name = "TurnClock"
	clock.Position = UDim2.new(0, 22, 0, 66) -- under Roblox's own buttons
	clock.Size = UDim2.fromOffset(78, 78)
	clock.BackgroundColor3 = Color3.fromRGB(18, 14, 11)
	clock.BackgroundTransparency = 0.15
	clock.Visible = false
	UiKit.corner(clock, 39)
	clock.Parent = root
	local ring = UiKit.stroke(clock, THEME.brightGold, 4)
	local ringFade = Instance.new("UIGradient")
	ringFade.Rotation = -90
	ringFade.Parent = ring
	local seconds = text(clock, "", 34, THEME.brightGold, THEME.arrowFont)
	seconds.Size = UDim2.fromScale(1, 1)
	local deadline: number? = nil
	function hud.setClock(at: number?)
		deadline = at
		clock.Visible = at ~= nil
	end
	task.spawn(function()
		while gui.Parent ~= nil or not gui:GetAttribute("Closed") do
			if gui:GetAttribute("Closed") then
				break
			end
			if deadline then
				local left = math.max(0, deadline - workspace:GetServerTimeNow())
				local share = left / CombatRules.TURN_TIME
				seconds.Text = tostring(math.ceil(left))
				local color = if left <= 5 then RED else THEME.brightGold
				seconds.TextColor3 = color
				ring.Color = color
				ringFade.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(math.clamp(share, 0.001, 0.998), 0),
					NumberSequenceKeypoint.new(math.clamp(share + 0.001, 0.002, 0.999), 0.85),
					NumberSequenceKeypoint.new(1, 0.85),
				})
			end
			task.wait(0.1)
		end
	end)

	function hud.destroy()
		gui:SetAttribute("Closed", true)
		viewportConn:Disconnect()
		gui:Destroy()
	end

	gui.Parent = player:WaitForChild("PlayerGui")
	return hud
end

return CombatHud
