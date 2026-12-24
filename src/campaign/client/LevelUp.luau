--!strict
-- The level-up screen (server/LevelService): when your character reaches a new level, once no
-- scene and no fight has the screen, it fills it: your character in front of the race's symbol, the
-- six attributes at the sides, the points to spend as gems, and the road of levels below with the
-- race's actions (the new one lit). Clicking an attribute puts a gem in it; with none left, clicking
-- one that has a gem takes it back, and clicking another moves it there. Beside an attribute, the
-- next action it opens on the weapon in hand, lighting up when reached. Nothing is spent until
-- "Confirmar", which shows once every gem is placed. (docs/proposals/menu_nivel)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ActionIcons = require(ReplicatedStorage.Shared.ActionIcons)
local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Progression = require(ReplicatedStorage.Shared.Progression)
local UiKit = require(script.Parent.UiKit)

local THEME = UiKit.THEME
local HEX = "rbxassetid://80727804626103" -- art/ui/export/LevelHex.png: the filled hexagon, then its ring
local RAYS = "rbxassetid://116212568676786" -- art/ui/export/LevelRays.png
local RING = Color3.fromRGB(185, 138, 69)
local PALE = Color3.fromRGB(255, 227, 160)
local GREEN = Color3.fromRGB(143, 224, 122)
local MINT = Color3.fromRGB(185, 255, 226)
local DARK = Color3.fromRGB(36, 27, 23)
local W, H = 1280, 720
local GEM_AT = UDim2.fromOffset(W / 2, 515)
local player = Players.LocalPlayer

local LevelUp = {}

local function busy(): boolean
	local pg = player.PlayerGui
	local cut = pg:FindFirstChild("Cutscene") :: ScreenGui?
	return (cut ~= nil and cut.Enabled) or pg:FindFirstChild("CombatHud") ~= nil
end

local function tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad), props):Play()
end

local function text(parent: Instance, s: string, size: number, color: Color3, at: UDim2, box: UDim2): TextLabel
	local l = UiKit.label(s, THEME.titleFont, size, color)
	l.Position = at
	l.Size = box
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.TextStrokeTransparency = 0.6
	l.Parent = parent
	return l
end

local function image(parent: Instance, id: string, color: Color3): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = id
	i.ImageColor3 = color
	i.Size = UDim2.fromScale(1, 1)
	i.Parent = parent
	return i
end

-- A copy of your character standing still, whatever they are doing in the world: every part is
-- placed from the joints' rest pose (a seat or an animation only bends them).
local function standing(): Model?
	local character = player.Character
	local source = character and character:FindFirstChild("HumanoidRootPart")
	if not (character and source) then
		return nil
	end
	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	local links: { [BasePart]: { { to: BasePart, offset: CFrame } } } = {}
	local function link(a: BasePart?, b: BasePart?, offset: CFrame)
		if a and b then
			links[a] = links[a] or {}
			links[b] = links[b] or {}
			table.insert(links[a], { to = b, offset = offset })
			table.insert(links[b], { to = a, offset = offset:Inverse() })
		end
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("JointInstance") then
			link(d.Part0, d.Part1, d.C0 * d.C1:Inverse())
		elseif d:IsA("WeldConstraint") and d.Part0 and d.Part1 then
			link(d.Part0, d.Part1, d.Part0.CFrame:ToObjectSpace(d.Part1.CFrame))
		end
	end
	local place: { [BasePart]: CFrame } = { [root] = CFrame.identity }
	local queue = { root }
	while #queue > 0 do
		local p = table.remove(queue, 1) :: BasePart
		for _, l in links[p] or {} do
			if not place[l.to] then
				place[l.to] = place[p] * l.offset
				table.insert(queue, l.to)
			end
		end
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local at = place[d]
			if at and d:IsDescendantOf(copy) then
				d.Anchored = true
				d.CFrame = at
			end
		elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") and not place[d] then
			d:Destroy()
		end
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return copy
end

function LevelUp.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local progress = remotes:WaitForChild("Progress", 600) :: RemoteEvent
	local spend = remotes:WaitForChild("ProgressSpend") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "LevelUp"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local back = Instance.new("TextButton") -- (a button: clicks don't reach what is behind)
	back.Name = "Back"
	back.AutoButtonColor = false
	back.Text = ""
	back.Modal = true
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(22, 15, 11)
	back.Parent = gui

	-- everything is laid out on a 1280 x 720 stage, scaled to fit the screen
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromOffset(W, H)
	stage.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = stage
	local camera = workspace.CurrentCamera
	local function fit(): number
		local v = camera.ViewportSize
		return math.max(0.3, math.min(v.X / W, v.Y / H))
	end
	scale.Scale = fit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		scale.Scale = fit()
	end)

	local rays = image(stage, RAYS, THEME.brightGold)
	rays.Name = "Rays"
	rays.ImageTransparency = 0.84
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(W / 2, 300)
	rays.Size = UDim2.fromOffset(1300, 1300)
	local symbol = image(stage, "", THEME.gold)
	symbol.Name = "Race"
	symbol.ImageTransparency = 0.62
	symbol.AnchorPoint = Vector2.new(0.5, 0.5)
	symbol.Position = UDim2.fromOffset(W / 2, 300)
	symbol.Size = UDim2.fromOffset(430, 430)
	local view = Instance.new("ViewportFrame")
	view.Name = "Hero"
	view.BackgroundTransparency = 1
	view.AnchorPoint = Vector2.new(0.5, 0)
	view.Position = UDim2.fromOffset(W / 2, 132)
	view.Size = UDim2.fromOffset(350, 318)
	view.Ambient = Color3.fromRGB(160, 146, 130)
	view.LightColor = Color3.fromRGB(255, 232, 200)
	view.LightDirection = Vector3.new(0.6, -0.7, 1)
	view.Parent = stage
	local viewCamera = Instance.new("Camera")
	viewCamera.FieldOfView = 25
	viewCamera.Parent = view
	view.CurrentCamera = viewCamera

	text(stage, "Nível", 32, THEME.brightGold, UDim2.fromOffset(0, 12), UDim2.fromOffset(W, 36))
	local number = text(stage, "", 92, PALE, UDim2.fromOffset(0, 44), UDim2.fromOffset(W, 88))
	local life = text(stage, "", 28, Color3.fromRGB(255, 154, 138), UDim2.fromOffset(0, 446), UDim2.fromOffset(W, 32))

	local open: any = nil -- the state on the screen while it is up (nil once closed)
	local chosen: { [string]: number } = {}
	local order: { string } = {} -- the gems placed, oldest first
	local sent = false
	local render: () -> ()

	-- the attributes
	type Row = { hex: ImageLabel, ring: ImageLabel, value: TextLabel, title: TextLabel, left: boolean, race: ImageLabel, slot: Frame, need: TextLabel, border: UIStroke, icon: ImageLabel?, skill: string?, at: UDim2 }
	local rows: { [string]: Row } = {}
	for i, key in CombatRules.ATTR_ORDER do
		local left = i <= 3
		local y = 132 + (i - 1) % 3 * 122
		local b = UiKit.button("", 1.05)
		b.Name = "Attr_" .. key
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromOffset(if left then 255 else W - 255, y + 56)
		b.Size = UDim2.fromOffset(410, 84)
		b.BackgroundColor3 = Color3.fromRGB(26, 18, 12)
		local fade = Instance.new("UIGradient")
		fade.Rotation = if left then 0 else 180
		fade.Transparency = NumberSequence.new(0.05, 1)
		fade.Parent = b
		b.Parent = stage
		local x = if left then 0 else 1 -- the side the hexagon is on
		local medal = Instance.new("Frame")
		medal.BackgroundTransparency = 1
		medal.AnchorPoint = Vector2.new(x, 0.5)
		medal.Position = UDim2.fromScale(x, 0.5)
		medal.Size = UDim2.fromOffset(96, 96)
		medal.Parent = b
		local hex = image(medal, HEX, Color3.fromRGB(51, 36, 26))
		hex.ImageRectSize = Vector2.new(256, 256)
		local ring = image(medal, HEX, RING)
		ring.ImageRectOffset = Vector2.new(256, 0)
		ring.ImageRectSize = Vector2.new(256, 256)
		local value = text(medal, "", 50, Color3.fromRGB(255, 243, 214), UDim2.new(), UDim2.fromScale(1, 1))
		local race = image(b, "", THEME.brightGold)
		race.AnchorPoint = Vector2.new(0.5, 0.5)
		race.Position = UDim2.new(x, if left then 94 else -94, 0, 4)
		race.Size = UDim2.fromOffset(32, 32)
		local l = text(b, CombatRules.ATTR_NAMES[key], 32, THEME.text, UDim2.new(x, if left then 112 else -112, 0, 0), UDim2.new(0, 220, 1, 0))
		l.Name = "Title"
		l.RichText = true
		l.AnchorPoint = Vector2.new(x, 0)
		l.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		local slot = Instance.new("Frame")
		slot.Name = "Opens"
		slot.BackgroundColor3 = DARK
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Position = UDim2.new(1 - x, if left then -42 else 42, 0.5, 0)
		slot.Size = UDim2.fromOffset(68, 68)
		slot.Parent = b
		UiKit.corner(slot, 8)
		local border = UiKit.stroke(slot, THEME.dimBronze, 2)
		local need = text(slot, "", 24, THEME.brightGold, UDim2.new(1, 10, 1, 10), UDim2.fromOffset(34, 34))
		need.AnchorPoint = Vector2.new(1, 1)
		need.BackgroundTransparency = 0
		need.BackgroundColor3 = Color3.fromRGB(26, 18, 12)
		need.ZIndex = 3
		UiKit.corner(need, 17)
		UiKit.stroke(need, RING, 2)
		rows[key] = {
			hex = hex, ring = ring, value = value, title = l, left = left, race = race, slot = slot, need = need, border = border,
			at = UDim2.fromOffset(if left then 98 else W - 98, y + 56),
		}
		b.Activated:Connect(function()
			if not open or sent or open.unspent <= 0 then
				return
			end
			if #order < open.unspent then
				table.insert(order, key)
			else
				local mine = table.find(order, key)
				table.remove(order, mine or 1)
				if not mine then
					table.insert(order, key)
				end
			end
			render()
		end)
	end

	-- the gems (one per point) and the button that takes their place once all are set
	local gems: { Frame } = {}
	local function buildGems(n: number)
		for _, g in gems do
			g:Destroy()
		end
		table.clear(gems)
		for i = 1, n do
			local g = Instance.new("Frame")
			g.Name = "Gem"
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.Rotation = 45
			g.Position = GEM_AT
			g.Size = UDim2.fromOffset(44, 44)
			g.BackgroundColor3 = Color3.new(1, 1, 1)
			g.ZIndex = 5
			local shine = Instance.new("UIGradient")
			shine.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 242, 196)),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(232, 168, 60)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(154, 92, 20)),
			})
			shine.Parent = g
			UiKit.stroke(g, Color3.fromRGB(255, 240, 192), 2).LineJoinMode = Enum.LineJoinMode.Miter
			g.Parent = stage
			gems[i] = g
		end
	end
	local confirm = UiKit.confirmButton()
	confirm.AnchorPoint = Vector2.new(0.5, 0.5)
	confirm.Position = GEM_AT
	confirm.Size = UDim2.fromOffset(230, 58)
	confirm.TextSize = 30
	confirm.ZIndex = 6
	confirm.Visible = false
	confirm.Parent = stage

	-- the road of levels
	local road = Instance.new("Frame")
	road.Name = "Road"
	road.BorderSizePixel = 0
	road.BackgroundColor3 = THEME.dimBronze
	road.Position = UDim2.fromOffset(190, 632)
	road.Size = UDim2.fromOffset(W - 380, 4)
	road.Parent = stage
	local function buildRoad(s: any)
		road:ClearAllChildren()
		local last = Progression.MAX_LEVEL
		local done = Instance.new("Frame")
		done.BorderSizePixel = 0
		done.BackgroundColor3 = THEME.brightGold
		done.Size = UDim2.fromScale(math.clamp((s.nivel - 1) / (last - 1), 0, 1), 1)
		done.Parent = road
		local skills: { [number]: string } = {}
		for _, entry in Progression.RACE_SKILLS[s.race] or {} do
			skills[entry.level] = entry.skill
		end
		for n = 1, last do
			local skill = skills[n]
			local reached = n <= s.nivel
			local fresh = skill ~= nil and table.find(s.newSkills, skill) ~= nil
			local size = if fresh then 82 elseif skill then 60 else 26
			local dot = Instance.new("Frame")
			dot.Name = "Level_" .. n
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale((n - 1) / (last - 1), 0.5)
			dot.Size = UDim2.fromOffset(size, size)
			dot.BackgroundColor3 = if skill then DARK elseif reached then THEME.brightGold else Color3.fromRGB(28, 20, 16)
			dot.ZIndex = if fresh then 3 else 2
			UiKit.corner(dot, if skill then 10 else 13)
			UiKit.stroke(dot, if fresh then MINT elseif reached then THEME.brightGold else THEME.dimBronze, if fresh then 3 else 2)
			dot.Parent = road
			local icon = if skill then ActionIcons.Label(skill, not reached, 10) else nil
			if icon then
				icon.ZIndex = 4
				icon.Parent = dot
			end
			if fresh then
				local info = CombatRules.SKILLS[skill]
				local l = text(dot, if info then info.name else "", 28, MINT, UDim2.new(0.5, 0, 0, -6), UDim2.fromOffset(300, 34))
				l.AnchorPoint = Vector2.new(0.5, 1)
				dot.Size = UDim2.fromOffset(30, 30)
				tween(dot, 0.6, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Back)
			else
				local l = text(dot, tostring(n), 22, if reached then THEME.brightGold else THEME.muted, UDim2.new(0.5, 0, 1, 2), UDim2.fromOffset(40, 26))
				l.AnchorPoint = Vector2.new(0.5, 0)
			end
		end
	end

	-- the weapon's next action each attribute opens
	local function buildOpens(s: any)
		local weapon = Equipment.WEAPONS[s.weapon]
		for key, r in rows do
			if r.icon then
				r.icon:Destroy()
				r.icon = nil
			end
			local best: any = nil
			for _, w in if weapon then weapon.skills else {} do
				if w.attr == key and w.min and w.min > s.stats[key] and (not best or w.min < best.min) then
					best = w
				end
			end
			r.slot.Visible = best ~= nil
			r.skill = best and best.id
			if best then
				r.need.Text = tostring(best.min)
				local icon = ActionIcons.Label(best.id)
				if icon then
					icon.Parent = r.slot
					r.icon = icon
				end
			end
		end
	end

	render = function()
		local s = open
		if not s then
			return
		end
		table.clear(chosen)
		local free = 0
		for i, g in gems do
			local key = order[i]
			if key then
				chosen[key] = (chosen[key] or 0) + 1
			else
				free += 1
			end
		end
		local slotIndex = 0
		for i, g in gems do
			local key = order[i]
			if key then
				tween(g, 0.4, { Position = rows[key].at, Size = UDim2.fromOffset(10, 10) })
				task.delay(0.4, function()
					if order[i] == key and g.Parent then
						g.Visible = false
					end
				end)
			else
				slotIndex += 1
				g.Visible = true
				tween(g, 0.4, { Position = GEM_AT + UDim2.fromOffset((slotIndex - (free + 1) / 2) * 76, 0), Size = UDim2.fromOffset(44, 44) })
			end
		end
		local affinity = Progression.AFFINITY[s.race] or {}
		for key, r in rows do
			local extra = chosen[key] or 0
			local value = s.stats[key] + extra
			local won = extra + (if table.find(affinity, key) then s.gained else 0)
			r.value.Text = tostring(value)
			local name = CombatRules.ATTR_NAMES[key]
			local plus = if won > 0 then `<font size="28" color="#{GREEN:ToHex()}">+{won}</font>` else ""
			r.title.Text = if won <= 0 then name elseif r.left then `{name}  {plus}` else `{plus}  {name}`
			r.race.Visible = table.find(affinity, key) ~= nil
			tween(r.hex, 0.3, { ImageColor3 = if extra > 0 then Color3.fromRGB(125, 79, 23) else Color3.fromRGB(51, 36, 26) })
			tween(r.ring, 0.3, { ImageColor3 = if extra > 0 then PALE else RING })
			if r.skill then
				local lit = value >= (tonumber(r.need.Text) or math.huge)
				r.need.Visible = not lit
				tween(r.border, 0.3, { Color = if lit then PALE else THEME.dimBronze })
				tween(r.slot, 0.3, { Size = if lit then UDim2.fromOffset(78, 78) else UDim2.fromOffset(68, 68) }, Enum.EasingStyle.Back)
				if r.icon then
					tween(r.icon, 0.3, { ImageColor3 = if lit then Color3.new(1, 1, 1) else Color3.fromRGB(84, 74, 66) })
				end
			end
		end
		life.Text = `♥ {s.life + 3 * (chosen.vig or 0)}`
		confirm.Visible = free == 0 and not sent
	end

	local function show(s: any)
		open = s
		sent = false
		table.clear(order)
		number.Text = tostring(s.nivel)
		for _, race in CharacterOptions.Races do
			if race.id == s.race then
				local id = if race.symbol then `rbxassetid://{race.symbol}` else ""
				symbol.Image = id
				for _, r in rows do
					r.race.Image = id
				end
			end
		end
		buildGems(s.unspent)
		buildRoad(s)
		buildOpens(s)
		for _, c in view:GetChildren() do
			if c:IsA("Model") then
				c:Destroy()
			end
		end
		local hero = standing()
		if hero then
			hero.Parent = view
			-- the whole body, seen from the front and a little to the side
			local body = hero:FindFirstChild("Torso") :: BasePart?
			local k = if body then body.Size.Y / 2 else 1
			viewCamera.CFrame = CFrame.lookAt(Vector3.new(2.6, 1.2, -14.5) * k, Vector3.new(0, -0.05, 0) * k)
		end
		render()
		gui.Enabled = true
		scale.Scale = fit() * 0.92
		tween(scale, 0.4, { Scale = fit() }, Enum.EasingStyle.Back)
		back.BackgroundTransparency = 1
		tween(back, 0.3, { BackgroundTransparency = 0.04 })
	end
	local function close()
		open = nil
		gui.Enabled = false
	end

	local shownLevel = 0
	local pending: any = nil
	confirm.Activated:Connect(function()
		if not open or sent then
			return
		end
		if open.unspent <= 0 then
			close()
			return
		end
		sent = true
		confirm.Visible = false
		spend:FireServer(table.clone(chosen))
		-- no answer: the gems come back
		local waiting = open
		task.delay(6, function()
			if open == waiting and sent then
				sent = false
				render()
			end
		end)
	end)
	progress.OnClientEvent:Connect(function(s)
		if open then
			if sent and s.unspent <= 0 then
				close()
			elseif s.nivel ~= open.nivel or s.unspent ~= open.unspent then
				show(s)
			end
		elseif pending and pending.nivel == s.nivel then
			-- (the same level again, before it was shown: what is new stays new)
			s.newSkills = pending.newSkills
			s.gained = pending.gained
			pending = s
		elseif s.nivel > 1 and (s.unspent > 0 or #s.newSkills > 0) and s.nivel ~= shownLevel then
			pending = s -- shown once nothing else has the screen
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if gui.Enabled then
			rays.Rotation = (rays.Rotation + dt * 4) % 360
		end
	end)
	-- the screen waits for a quiet moment (no scene and no fight for a while: between the end of a
	-- chapter and the next road's first scene the screen changes hands several times), and steps
	-- aside if a scene starts while it is open, coming back after
	local quiet = 0
	task.spawn(function()
		while true do
			task.wait(0.5)
			if busy() then
				quiet = 0
				if gui.Enabled and open then
					pending = if sent then nil else open
					close()
				end
			else
				quiet += 0.5
			end
			if pending and quiet >= 2.5 then
				local s = pending
				pending = nil
				shownLevel = s.nivel
				show(s)
			end
		end
	end)
end

return LevelUp
