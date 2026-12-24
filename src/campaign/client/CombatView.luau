--!strict
-- The fight on this client (server/CombatService decides it): the field's light and fog, the
-- board's hexes drawn over the grass, the camera, the HUD (client/CombatHud), choosing where to
-- walk and what to do, and the close-ups.
--
--   your turn     the hexes you can walk to glow gold; click one to walk there (once). Pick an
--                 action: the targets in reach glow (red enemies, green friends); click one and
--                 the big die shows the minimum; click the die to roll. The roll ends the turn.
--   any action    first the 3D die is thrown on the board, seen from above, and the result shows
--                 (success or failure is known before anything moves); then everyone sees the same
--                 close-up from the side (client/CombatStage), both of them in it: the blow and how the
--                 other takes it, or how it goes wrong, with the number over its head (damage red,
--                 healing green, a miss grey), and back to the board.
--   the board     the camera looks over the field from the party's side, following whoever acts.
--                 Every enemy has its life over its head; whoever is under the mouse is outlined, and
--                 a target answers to a click anywhere on its body or its hex.
-- The figures are animated by client/CombatAnims: a guard for each weapon, the walk, each action,
-- each failure and each way of taking a blow.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local HexGrid = require(ReplicatedStorage.Shared.HexGrid)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local Audio = require(script.Parent.Audio)
local CombatAnims = require(script.Parent.CombatAnims)
local CombatHud = require(script.Parent.CombatHud)
local CombatMotions = require(ReplicatedStorage.Shared.CombatMotions)
local ArenaLooks = require(script.Parent.ArenaLooks)
local CombatSounds = require(script.Parent.CombatSounds)
local CombatStage = require(script.Parent.CombatStage)
local DiceRoller = require(script.Parent.DiceRoller)
local TravelView = require(script.Parent.TravelView)
local UiKit = require(script.Parent.UiKit)

local THEME = UiKit.THEME
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CombatView = {}
CombatView.active = false

local GOLD = Color3.fromRGB(240, 200, 110)
local RED = Color3.fromRGB(220, 70, 52)
local GREEN = Color3.fromRGB(110, 200, 100)
local POINTER = "rbxasset://SystemCursors/PointingHand"
local DOME = 300
-- the board camera: behind the party's side, high, looking down over the field
local BOARD_OFFSET = Vector3.new(0, 36, 42) -- far enough for the whole board to fit between the turn order and the actions

type Fighter = any
type State = any

local state: State = nil
local hud: any = nil
local origin = CFrame.identity
local folder: Folder? = nil
local discs: { [string]: Part } = {}
local savedLight: { [string]: any } = {}
local hiddenGuis: { ScreenGui } = {}
local mode = "board" -- board | roll (the die, over the board) | fx | intro
local DIE_ON_BOARD = 5 -- the die's size seen from the board camera (bigger than in a close-up)
local focus: Vector3? = nil
local picked: CombatRules.Skill? = nil
local aimed: Fighter? = nil
local reach: { [string]: number } = {}
local hovered: string? = nil
local hoveredFighter: string? = nil -- whose body (or hex) the mouse is on
local fxBusy = false
local fxCount = 0 -- the close-ups started: only the latest hands the screen back
local greet = false -- your turn began and "Sua vez" was not shown yet
local seenOver = false
local actionRemote: RemoteEvent
local travelWasSuspended = false
local sheetWeapon: string? = nil
local hideOthers: () -> ()
local refreshHud: () -> ()
local refreshBars: () -> ()
local arenaLook: any = ArenaLooks.campo -- the arena's light, fog and lines

-- ------------------------------------------------------------------ helpers
local function world(q: number, r: number): Vector3
	return origin:PointToWorldSpace(CombatRules.Local(q, r))
end

local function byId(id: string?): Fighter?
	if not (state and id) then
		return nil
	end
	for _, f in state.fighters do
		if f.id == id then
			return f
		end
	end
	return nil
end

local function mine(): Fighter?
	if not state then
		return nil
	end
	for _, f in state.fighters do
		if f.userId == player.UserId then
			return f
		end
	end
	return nil
end

local function myTurn(): boolean
	local me = mine()
	return me ~= nil and state.current == me.id and state.phase == "turn"
end

local function rootOf(f: Fighter?): BasePart?
	local fig = f and f.figure
	return if typeof(fig) == "Instance" then (fig :: Model):FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

-- ------------------------------------------------------------------ the board's hexes
local function part(size: Vector3, cf: CFrame, color: Color3, transparency: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = transparency
	p.Parent = parent
	return p
end

local function buildBoard()
	local f = Instance.new("Folder")
	f.Name = "CombatBoard"
	local edges = Instance.new("Folder")
	edges.Name = "Edges"
	edges.Parent = f
	local hexes = Instance.new("Folder")
	hexes.Name = "Hexes"
	hexes.Parent = f
	local R = CombatRules.R
	local seen: { [string]: boolean } = {}
	local y = 0.06
	for _, c in CombatRules.Cells() do
		local center = CombatRules.Local(c[1], c[2])
		-- outline: six edges, each shared edge drawn once
		for k = 0, 5 do
			local a1, a2 = math.rad(60 * k), math.rad(60 * (k + 1))
			local p1 = center + Vector3.new(math.cos(a1) * R, 0, math.sin(a1) * R)
			local p2 = center + Vector3.new(math.cos(a2) * R, 0, math.sin(a2) * R)
			local mid = (p1 + p2) / 2
			local key = `{math.round(mid.X * 10)},{math.round(mid.Z * 10)}`
			if not seen[key] then
				seen[key] = true
				local cf = origin * CFrame.lookAt(mid + Vector3.new(0, y, 0), p2 + Vector3.new(0, y, 0))
				part(Vector3.new(0.14, 0.04, R), cf, arenaLook.edge, arenaLook.edgeAlpha, edges)
			end
		end
		-- the disc that lights up (and that the mouse finds)
		local d = part(Vector3.new(0.06, R * 1.62, R * 1.62),
			origin * CFrame.new(center + Vector3.new(0, y + 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, 1, hexes)
		d.Shape = Enum.PartType.Cylinder
		d.Material = Enum.Material.Neon
		d.CanQuery = true
		d.Name = HexGrid.key(c[1], c[2])
		d:SetAttribute("Q", c[1])
		d:SetAttribute("R", c[2])
		discs[d.Name] = d
	end
	-- the dome: walls past the fog's end, painted by the fog (the far haze and the sky)
	local o = origin.Position
	for _, wall in {
		{ Vector3.new(DOME * 2, 600, 10), Vector3.new(0, 0, DOME) },
		{ Vector3.new(DOME * 2, 600, 10), Vector3.new(0, 0, -DOME) },
		{ Vector3.new(10, 600, DOME * 2), Vector3.new(DOME, 0, 0) },
		{ Vector3.new(10, 600, DOME * 2), Vector3.new(-DOME, 0, 0) },
		{ Vector3.new(DOME * 2, 10, DOME * 2), Vector3.new(0, 300, 0) },
	} do
		part(wall[1], CFrame.new(o + wall[2]), arenaLook.light.FogColor, 0, f)
	end
	f.Parent = workspace
	folder = f
end

local function paint(key: string, color: Color3?, transparency: number?)
	local d = discs[key]
	if d then
		d.Color = color or GOLD
		d.Transparency = transparency or 1
	end
end

local function occupied(q: number, r: number): boolean
	for _, f in state.fighters do
		if f.q == q and f.r == r and not (f.down and f.side == "enemy") then
			return true
		end
	end
	return false
end

local function targetsOf(me: Fighter, skill: CombatRules.Skill): { Fighter }
	local out = {}
	for _, t in state.fighters do
		local ok = false
		if skill.target == "self" then
			ok = t.id == me.id
		elseif not t.down then
			local side = if skill.target == "enemy" then t.side ~= me.side else t.side == me.side
			ok = side and HexGrid.distance(me.q, me.r, t.q, t.r) <= skill.range
		end
		if ok then
			table.insert(out, t)
		end
	end
	return out
end

-- the outlines round the figures: every target of the picked action, and whoever the mouse is on
local outlines: { [Model]: Highlight } = {}
local function outline(wanted: { [Model]: { color: Color3, strong: boolean } })
	for fig, h in outlines do
		if not wanted[fig] or not fig.Parent then
			h:Destroy()
			outlines[fig] = nil
		end
	end
	for fig, w in wanted do
		local h = outlines[fig]
		if not h then
			h = Instance.new("Highlight")
			h.Name = "TargetOutline"
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.Adornee = fig
			h.FillTransparency = 1
			h.OutlineTransparency = 1
			h.Parent = player.PlayerGui
			outlines[fig] = h
		end
		h.FillColor = w.color
		h.OutlineColor = if w.strong then w.color:Lerp(Color3.new(1, 1, 1), 0.45) else w.color
		TweenService:Create(h, TweenInfo.new(0.12), {
			FillTransparency = if w.strong then 0.62 else 0.92,
			OutlineTransparency = if w.strong then 0 else 0.35,
		}):Play()
	end
end

-- what glows: the current fighter's hex, then (on your turn) where you can walk or whom you can hit
local function refreshGlow()
	for key in discs do
		paint(key)
	end
	table.clear(reach)
	if refreshBars then
		refreshBars()
	end
	if not state or mode ~= "board" then
		outline({})
		UserInputService.MouseIcon = ""
		return
	end
	local lines: { [Model]: { color: Color3, strong: boolean } } = {}
	local clickable = false
	local function line(f: Fighter, color: Color3, strong: boolean)
		if typeof(f.figure) == "Instance" and f.figure.Parent and not f.down then
			lines[f.figure] = { color = color, strong = strong }
		end
	end
	local over = byId(hoveredFighter)
	if over then
		line(over, if over.side == "enemy" then RED else GOLD, false)
	end
	if picked and myTurn() then
		for _, t in targetsOf(mine() :: Fighter, picked) do
			local on = t.id == hoveredFighter
			clickable = clickable or on
			line(t, if picked.target == "enemy" then RED else GREEN, on or (aimed ~= nil and aimed.id == t.id))
		end
	end
	outline(lines)
	UserInputService.MouseIcon = if clickable then POINTER else ""
	local cur = byId(state.current)
	if cur and not cur.down then
		paint(HexGrid.key(cur.q, cur.r), if cur.side == "enemy" then RED else GOLD, 0.72)
	end
	if not myTurn() then
		return
	end
	local me = mine() :: Fighter
	if picked then
		for _, t in targetsOf(me, picked) do
			local key = HexGrid.key(t.q, t.r)
			local selected = (aimed and aimed.id == t.id) or t.id == hoveredFighter
			paint(key, if picked.target == "enemy" then RED else GREEN, if selected then 0.35 else 0.62)
		end
		return
	end
	if not state.moved then
		local blocked = {}
		for _, k in state.blocked do
			blocked[k] = true
		end
		reach = HexGrid.reach(me.q, me.r, me.move, function(q, r)
			return CombatRules.Inside(q, r) and not blocked[HexGrid.key(q, r)] and not occupied(q, r)
		end, function()
			return false
		end)
		for key, d in reach do
			if d > 0 then
				paint(key, GOLD, if key == hovered then 0.5 else 0.84)
			end
		end
		if hovered and (reach[hovered] or 0) > 0 then
			UserInputService.MouseIcon = POINTER
		end
	end
end

local function hexUnderMouse(): string?
	if not folder then
		return nil
	end
	local m = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { (folder :: Folder):FindFirstChild("Hexes") :: Instance }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	return if hit then hit.Instance.Name else nil
end

-- how far the mouse is from a figure on the screen, in studs at its distance (its whole height
-- counts, from the feet to over the head)
local function mouseOff(f: Fighter, m: Vector2): number
	local root = rootOf(f)
	if not root or f.down then
		return math.huge
	end
	local a, on = camera:WorldToViewportPoint(root.Position + Vector3.new(0, 2.4, 0))
	local b = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.8, 0))
	if not on then
		return math.huge
	end
	local top, foot = Vector2.new(a.X, a.Y), Vector2.new(b.X, b.Y)
	local along = foot - top
	local k = math.clamp((m - top):Dot(along) / math.max(1, along:Dot(along)), 0, 1)
	local perStud = camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2)) / math.max(1, a.Z)
	return (m - (top + along * k)).Magnitude / perStud
end

-- whoever is under the mouse: on their body (with room to spare), or on their hex. With an action
-- picked, only its targets count, so a friend in front never gets in the way.
local function fighterUnderMouse(hex: string?): string?
	if not state then
		return nil
	end
	local m = UserInputService:GetMouseLocation()
	local list = if picked and myTurn() then targetsOf(mine() :: Fighter, picked) else state.fighters
	local best, bestOff = nil, 1.7
	for _, f in list do
		local off = mouseOff(f, m)
		if off < bestOff then
			best, bestOff = f.id, off
		end
	end
	if not best and hex then
		for _, f in list do
			if not f.down and HexGrid.key(f.q, f.r) == hex then
				best = f.id
			end
		end
	end
	return best
end

-- ------------------------------------------------------------------ the figures' life
local bodies: { [Model]: CombatAnims.Body } = setmetatable({}, { __mode = "k" }) :: any

local function bodyOf(fig: Model): CombatAnims.Body
	local b = bodies[fig]
	if not b then
		b = { action = nil, seed = math.random() * 10 }
		bodies[fig] = b
	end
	return b
end

-- the close-up playing now, stepped after the bodies are posed
local stage: CombatStage.Stage? = nil

-- every frame: each standing figure in its weapon's guard, walking or acting (client/CombatAnims)
local function animate()
	if not state then
		return
	end
	local now = os.clock()
	for _, f in state.fighters do
		local fig = f.figure
		if typeof(fig) == "Instance" and fig.Parent then
			-- in the shadows: half seen
			local fade = if f.status and f.status.furtivo and not f.down then 0.6 else 0
			local model = fig :: Model
			if model:GetAttribute("Fade") ~= fade then
				model:SetAttribute("Fade", fade)
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") or d:IsA("Decal") then
						(d :: any).LocalTransparencyModifier = fade
					end
				end
			end
		end
		if typeof(fig) == "Instance" and fig.Parent then
			CombatAnims.Pose(fig :: Model, bodyOf(fig :: Model), CombatAnims.Guard(f.weapon, f.kind), fig:GetAttribute("Moving") == true, now)
		end
	end
end

-- ------------------------------------------------------------------ the close-ups
local function floorUnder(p: Vector3): Vector3
	return Vector3.new(p.X, origin.Position.Y + 0.02, p.Z)
end

local function popNumber(f: Fighter, s: string, color: Color3)
	local fig = f.figure
	local head = typeof(fig) == "Instance" and (fig :: Model):FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "CombatNumber"
	bb.Adornee = head
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(200, 70)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.9, 0) -- over the life bar
	local l = UiKit.label(s, THEME.titleFont, 52, color)
	l.Size = UDim2.fromScale(1, 1)
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.TextStrokeTransparency = 0.2
	l.Parent = bb
	bb.Parent = player.PlayerGui
	TweenService:Create(bb, TweenInfo.new(1.6, Enum.EasingStyle.Quad), { StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0) }):Play()
	task.delay(0.9, function()
		TweenService:Create(l, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	task.delay(1.8, function()
		bb:Destroy()
	end)
end

local function shotFront(who: BasePart, from: Vector3?): CFrame
	-- facing the fighter, a little to the side: from `from`'s direction if given
	local dir = if from then (Vector3.new(from.X, who.Position.Y, from.Z) - who.Position) else who.CFrame.LookVector
	dir = if dir.Magnitude > 0.1 then dir.Unit else who.CFrame.LookVector
	if from then
		-- turned off the line to the attacker, so the attacker doesn't stand in the way
		dir = CFrame.Angles(0, math.rad(60), 0):VectorToWorldSpace(dir)
	end
	local right = dir:Cross(Vector3.yAxis).Unit
	local cam = who.Position + dir * 7 + right * 2.2 + Vector3.new(0, 1.8, 0)
	return CFrame.lookAt(cam, who.Position + Vector3.new(0, 0.9, 0))
end

-- the camera moving in on the one acting while the die rolls (the close-up)
local function pushIn(from: CFrame, studs: number, time: number)
	camera.CFrame = from
	TweenService:Create(camera, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = from + from.LookVector * studs }):Play()
end

local GOLDEN = Color3.fromRGB(255, 214, 120)
local BLUE = Color3.fromRGB(120, 180, 255)

-- what appears over someone an action reached
local function showHit(skill: CombatRules.Skill, f: Fighter, h: any)
	if not h.ok then
		popNumber(f, "falhou", Color3.fromRGB(200, 196, 186))
		return
	end
	if skill.kind == "attack" then
		popNumber(f, "-" .. h.amount, RED)
	elseif skill.kind == "heal" then
		popNumber(f, "+" .. h.amount, GREEN)
	end
	local st = h.status and CombatRules.STATUS[h.status]
	if st then
		task.delay(if skill.kind == "buff" then 0 else 0.45, popNumber, f, st.glyph, if skill.kind == "attack" then GOLDEN else BLUE)
	end
end

local function logOf(fx: any, skill: CombatRules.Skill, f: Fighter, h: any): (string, Color3)
	local who = f.name
	if not h.ok then
		return `{fx.actorName}: {skill.name} falhou` .. (if who ~= fx.actorName and skill.target ~= "self" then ` em {who}` else ""), THEME.text
	end
	local st = h.status and CombatRules.STATUS[h.status]
	local tail = if st then ` ({st.name})` else ""
	if skill.kind == "attack" then
		return `{fx.actorName}: {skill.name} em {who}, {h.amount} de dano{tail}`, RED
	elseif skill.kind == "heal" then
		return `{fx.actorName}: {skill.name}, {who} +{h.amount}`, GREEN
	end
	return `{fx.actorName}: {skill.name}, {who}{tail}`, BLUE
end

-- the close-up is over: back to the board, with everything your turn needs (it may have begun
-- while the close-up was still on, and nothing else would bring the actions back)
local function handBack(id: number)
	if id ~= fxCount or not state then
		return
	end
	mode = "board"
	fxBusy = false
	refreshHud()
	refreshGlow()
end

-- where the die lands: an open spot of the board, in view, clear of every figure (and of what a
-- figure hides), a different one each time
local function landing(): Vector3?
	local view = camera.ViewportSize
	local blocked = {}
	for _, k in state.blocked do
		blocked[k] = true
	end
	local good: { Vector3 } = {}
	local best, bestClear = nil, -math.huge
	for _, c in CombatRules.Cells() do
		if blocked[HexGrid.key(c[1], c[2])] or occupied(c[1], c[2]) then
			continue
		end
		local at = floorUnder(world(c[1], c[2]))
		local s = camera:WorldToViewportPoint(at + Vector3.new(0, 2, 0))
		local x, y = s.X / view.X, s.Y / view.Y
		if x < 0.2 or x > 0.78 or y < 0.3 or y > 0.72 then
			continue -- under the HUD
		end
		-- room to spare round the die, and round the number floating over it
		local n = camera:WorldToViewportPoint(at + Vector3.new(0, 2 + DIE_ON_BOARD * 1.15, 0))
		local clear = math.huge
		for _, f in state.fighters do
			clear = math.min(clear, mouseOff(f, Vector2.new(s.X, s.Y)) - DIE_ON_BOARD, mouseOff(f, Vector2.new(n.X, n.Y)) - DIE_ON_BOARD * 0.7)
			if f.q and f.down then
				clear = math.min(clear, (world(f.q, f.r) - at).Magnitude - DIE_ON_BOARD)
			end
		end
		if clear > bestClear then
			best, bestClear = at, clear
		end
		if clear >= 0 then
			table.insert(good, at)
		end
	end
	return if #good > 0 then good[math.random(#good)] else best
end

-- a state hurting at the start of someone's turn (bleeding, burning) or a lost turn (stunned)
local function playTick(fx: any)
	local f = byId(fx.target)
	local root = rootOf(f)
	if not (f and root) then
		return
	end
	local st = CombatRules.STATUS[fx.status]
	fxCount += 1
	local id = fxCount
	fxBusy = true
	mode = "fx"
	refreshGlow()
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 46
	pushIn(shotFront(root), 1.2, 1.3)
	CombatSounds.Tick(fx.status)
	if fx.amount > 0 then
		CombatAnims.Act(bodyOf(f.figure), "react", if fx.status == "queimando" then "burn" else "stab", os.clock())
		popNumber(f, "-" .. fx.amount, RED)
	end
	if st then
		task.delay(0.3, popNumber, f, st.glyph, GOLDEN)
		if hud then
			hud.log(if fx.amount > 0 then `{fx.targetName}: {st.name}, {fx.amount} de dano` else `{fx.targetName}: {st.name}, perde a vez`, if fx.amount > 0 then RED else THEME.text)
		end
	end
	task.wait(1.3)
	handBack(id)
end

local function playFx(fx: any)
	if fx.tick then
		playTick(fx)
		return
	end
	local actor = byId(fx.actor)
	local target = byId(fx.target)
	local skill = CombatRules.SKILLS[fx.skill]
	local aRoot, tRoot = rootOf(actor), rootOf(target)
	if not (actor and target and skill and aRoot and tRoot) then
		return
	end
	fxCount += 1
	local id = fxCount
	fxBusy = true
	mode = "fx"
	picked, aimed = nil, nil
	refreshGlow()
	if hud then
		hud.setSkills(nil)
		hud.showDie(nil)
		hud.setClock(nil)
		hud.setEndTurn(false)
		hud.result("")
	end
	local self = actor.id == target.id
	local hits = fx.hits or { { id = target.id, ok = fx.ok, amount = fx.amount } }
	local toward = if self then aRoot.CFrame.LookVector else (Vector3.new(tRoot.Position.X, aRoot.Position.Y, tRoot.Position.Z) - aRoot.Position).Unit
	-- first the die, seen from above on the board (the camera stays over the field): whether it
	-- works is known before anyone moves
	mode = "roll"
	local back = camera.CFrame.Position - aRoot.Position
	back = Vector3.new(back.X, 0, back.Z)
	back = if back.Magnitude > 0.1 then back.Unit else -toward
	local land = landing() or floorUnder(aRoot.Position + back * 4 + back:Cross(Vector3.yAxis).Unit * 2)
	DiceRoller.Roll(fx.die, fx.roll, CFrame.new(land), land + back * 6 + Vector3.new(0, 9, 0), DIE_ON_BOARD, true)
	local bonusText = if fx.bonusName ~= "" then `{fx.bonus} {fx.bonusName}` else tostring(fx.bonus)
	if hud then
		hud.result(`{skill.name}:  {fx.roll} + {bonusText} = {fx.total}   (mínimo {fx.min})`, fx.ok)
	end
	task.wait(0.9)
	DiceRoller.Clear()
	-- then the close-up: from the side, both of them in it (client/CombatStage), whatever the motion the
	-- server picked: the action's, or how it went wrong
	mode = "fx"
	camera.CameraType = Enum.CameraType.Scriptable
	local landed = false
	local targets, avoid = {}, {}
	for _, h in hits do
		landed = landed or h.ok
		local f = byId(h.id)
		if f and f.figure then
			table.insert(targets, { figure = f.figure, body = bodyOf(f.figure), ok = h.ok, push = h.push ~= nil })
		end
	end
	for _, f in state.fighters do
		local r = rootOf(f)
		if r and f.id ~= actor.id and f.id ~= target.id then
			table.insert(avoid, r.Position)
		end
	end
	local strike, length = CombatMotions.Times(fx.motion, skill.kind)
	local calm = skill.kind ~= "attack" -- healing and guarding: seen from the front
	if stage then
		stage.stop()
		stage = nil
	end
	if calm then
		camera.FieldOfView = 46
		pushIn(shotFront(aRoot), 1.1, 1.9)
	end
	local mine = if fx.motion then CombatStage.Play(actor.figure, bodyOf(actor.figure), fx.motion, skill, targets, avoid, calm) else nil
	stage = mine
	if mine then
		task.wait(strike)
	elseif calm then
		CombatAnims.Act(bodyOf(actor.figure), "support", CombatAnims.Support(skill.id, skill.kind), os.clock())
		task.wait(strike - 0.25)
		CombatSounds.Cast(skill, landed)
		task.wait(0.25)
	else -- the wolf
		-- from the side, the two of them in it, on the side with fewer fighters in the way
		CombatAnims.Act(bodyOf(actor.figure), "motion", "bite", os.clock() + strike)
		local mid = (aRoot.Position + tRoot.Position) / 2
		local across = toward:Cross(Vector3.yAxis).Unit
		local crowd = 0
		for _, p in avoid do
			if (p - mid).Magnitude < 14 then
				crowd += math.sign((p - mid):Dot(across))
			end
		end
		if crowd > 0 then
			across = -across
		end
		camera.FieldOfView = 46
		pushIn(CFrame.lookAt(mid + across * 11.5 - toward * 2.5 + Vector3.new(0, 1.6, 0), mid + Vector3.new(0, -0.4, 0)), 1.6, strike)
		for _, t in targets do
			CombatAnims.Act(t.body, "react", if t.ok then "stab" else "dodge", os.clock() + strike)
		end
		task.wait(strike)
		CombatSounds.Land(skill, landed)
	end
	-- whom a blessing reached
	if calm and landed then
		if not self then
			camera.CFrame = shotFront(tRoot)
		elseif #hits > 1 then -- an aura: back a little, to see the allies around
			local shot = shotFront(aRoot)
			camera.CFrame = shot - shot.LookVector * 5 + Vector3.new(0, 2, 0)
		end
	end
	for _, h in hits do
		local f = byId(h.id)
		if f then
			showHit(skill, f, h)
			if hud then
				local line, color = logOf(fx, skill, f, h)
				hud.log(line, color)
			end
		end
	end
	task.wait(length - strike)
	if hud and id == fxCount then
		hud.result("")
	end
	handBack(id)
end

-- the enemies' life, over their heads: a bar with the number; when it drops, what was lost
-- stays pale a moment before it goes
type Bar = { gui: BillboardGui, fill: Frame, ghost: Frame, number: TextLabel, border: UIStroke, scale: UIScale, life: number }
local bars: { [string]: Bar } = {}
refreshBars = function()
	local seen = {}
	for _, f in (state and state.fighters) or {} do
		local fig = f.figure
		local head = f.side == "enemy" and typeof(fig) == "Instance" and ((fig :: Model):FindFirstChild("Head") or (fig :: Model):FindFirstChild("HumanoidRootPart")) :: BasePart?
		if not head or (f.down and not bars[f.id]) then
			continue
		end
		seen[f.id] = true
		local b = bars[f.id]
		if not b then
			local k = math.clamp(camera.ViewportSize.Y / 720, 0.7, 1.6)
			local gui = Instance.new("BillboardGui")
			gui.Name = "EnemyLife"
			gui.AlwaysOnTop = true
			gui.LightInfluence = 0
			gui.Size = UDim2.fromOffset(150 * k, 40 * k)
			gui.StudsOffsetWorldSpace = Vector3.new(0, 1.7, 0)
			gui.Adornee = head
			local box = Instance.new("Frame")
			box.Name = "Bar"
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			box.Position = UDim2.fromScale(0.5, 0.5)
			box.Size = UDim2.fromOffset(96, 22)
			box.BackgroundColor3 = Color3.fromRGB(30, 14, 12)
			box.BorderSizePixel = 0
			UiKit.corner(box, 6)
			local border = UiKit.stroke(box, Color3.fromRGB(16, 8, 6), 2)
			local scale = Instance.new("UIScale")
			scale.Scale = k
			scale.Parent = box
			local function strip(name: string, color: Color3): Frame
				local s = Instance.new("Frame")
				s.Name = name
				s.BorderSizePixel = 0
				s.BackgroundColor3 = color
				s.Size = UDim2.fromScale(math.clamp(f.life / f.max, 0, 1), 1)
				UiKit.corner(s, 6)
				s.Parent = box
				return s
			end
			local ghost = strip("Lost", Color3.fromRGB(255, 226, 190))
			local fill = strip("Fill", Color3.fromRGB(196, 48, 38))
			local number = UiKit.label("", THEME.titleFont, 19, Color3.fromRGB(255, 244, 230))
			number.Name = "Number"
			number.Size = UDim2.fromScale(1, 1)
			number.TextStrokeColor3 = Color3.new(0, 0, 0)
			number.TextStrokeTransparency = 0.3
			number.Parent = box
			box.Parent = gui
			gui.Parent = player.PlayerGui
			b = { gui = gui, fill = fill, ghost = ghost, number = number, border = border, scale = scale, life = f.life }
			bars[f.id] = b
		end
		local share = UDim2.fromScale(math.clamp(f.life / f.max, 0, 1), 1)
		b.number.Text = `{math.max(0, f.life)} / {f.max}`
		if b.life ~= f.life then
			b.life = f.life
			TweenService:Create(b.fill, TweenInfo.new(0.15), { Size = share }):Play()
			TweenService:Create(b.ghost, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.45), { Size = share }):Play()
		end
		local on = mode == "board" and (f.id == hoveredFighter or (aimed ~= nil and aimed.id == f.id))
		b.border.Color = if on then THEME.brightGold else Color3.fromRGB(16, 8, 6)
		TweenService:Create(b.scale, TweenInfo.new(0.12), { Scale = math.clamp(camera.ViewportSize.Y / 720, 0.7, 1.6) * (if on then 1.25 else 1) }):Play()
		if f.down then -- fallen: the empty bar is seen, then goes
			seen[f.id] = nil
			bars[f.id] = nil
			task.delay(1.1, function()
				b.gui:Destroy()
			end)
		end
	end
	for id, b in bars do
		if not seen[id] then
			b.gui:Destroy()
			bars[id] = nil
		end
	end
end

-- the states over each standing fighter's head (glyphs only)
local marks: { [string]: BillboardGui } = {}
local function refreshMarks()
	local seen = {}
	for _, f in (state and state.fighters) or {} do
		local fig = f.figure
		local head = typeof(fig) == "Instance" and (fig :: Model):FindFirstChild("Head") :: BasePart?
		local glyphs = {}
		if head and not f.down then
			for _, id in CombatRules.STATUS_ORDER do
				if f.status and f.status[id] then
					table.insert(glyphs, CombatRules.STATUS[id].glyph)
				end
			end
		end
		if #glyphs == 0 then
			continue
		end
		seen[f.id] = true
		local bb = marks[f.id]
		if not bb or not bb.Parent then
			bb = Instance.new("BillboardGui")
			bb.Name = "StatusMarks"
			bb.AlwaysOnTop = true
			bb.Size = UDim2.fromOffset(160, 30)
			bb.StudsOffsetWorldSpace = Vector3.new(0, if f.side == "enemy" then 3.1 else 2.2, 0) -- (over the enemies' life)
			local l = UiKit.label("", THEME.bodyFont, 24, THEME.text)
			l.Name = "Glyphs"
			l.Size = UDim2.fromScale(1, 1)
			l.Parent = bb
			bb.Parent = player.PlayerGui
			marks[f.id] = bb
		end
		bb.Adornee = head
		local glyphLabel = bb:FindFirstChild("Glyphs") :: TextLabel
		glyphLabel.Text = table.concat(glyphs, " ")
	end
	for id, bb in marks do
		if not seen[id] then
			bb:Destroy()
			marks[id] = nil
		end
	end
end

-- ------------------------------------------------------------------ the HUD from the state
local function lifeEntries(): { any }
	local out = {}
	local me = mine()
	for _, f in state.fighters do
		if f.side == "party" then
			table.insert(out, { name = f.name, life = f.life, max = f.max, own = me ~= nil and f.id == me.id, down = f.down })
		end
	end
	return out
end

local function orderEntries(): { any }
	-- from whoever acts now, around the order
	local list = state.fighters
	local start = 1
	for i, f in list do
		if f.id == state.current then
			start = i
		end
	end
	local out = {}
	for k = 0, #list - 1 do
		local f = list[(start - 1 + k) % #list + 1]
		if not f.down then
			table.insert(out, { id = f.id, name = f.name, race = f.race, enemy = f.side == "enemy", current = f.id == state.current, down = false,
				figure = if typeof(f.figure) == "Instance" then f.figure else nil })
		end
	end
	return out
end

local function skillEntries(me: Fighter): { any }
	local out = {}
	for _, id in me.skills do
		local s = CombatRules.SKILLS[id]
		if s then
			local uses = if s.uses then (me.uses[id] or 0) else nil
			local usable = (uses == nil or uses > 0) and #targetsOf(me, s) > 0
			table.insert(out, { skill = s, usable = usable, uses = uses })
		end
	end
	-- the weapon's actions the attributes don't reach yet: shown, with what they ask
	for _, l in me.locked or {} do
		local s = CombatRules.SKILLS[l.id]
		if s then
			table.insert(out, { skill = s, usable = false, req = `{CombatRules.ATTR_NAMES[l.attr]} {l.min}` })
		end
	end
	return out
end

refreshHud = function()
	if not hud then
		return
	end
	hideOthers()
	hud.setOrder(orderEntries())
	hud.setLife(lifeEntries())
	refreshMarks()
	refreshBars()
	local me = mine()
	if greet and mode == "board" then
		greet = false
		if myTurn() then
			hud.banner("Sua vez", nil, 1)
			picked, aimed = nil, nil
			hud.select(nil)
			hud.showDie(nil)
		end
	end
	if me and me.owned then
		hud.setEquipment(me.owned, me.weapon or "espada")
		if me.weapon ~= sheetWeapon then -- the 3D figure in the sheet holds the new weapon too
			sheetWeapon = me.weapon
			hud.setSheet(me.stats, if typeof(me.figure) == "Instance" then me.figure else nil)
		end
	end
	if myTurn() and mode == "board" and me then
		hud.setSkills(skillEntries(me))
		hud.setClock(state.deadline)
		hud.setEndTurn(true)
	else
		hud.setSkills(nil)
		hud.showDie(nil)
		hud.setClock(if state.phase == "turn" and state.deadline > 0 and not fxBusy then state.deadline else nil)
		hud.setEndTurn(false)
		picked, aimed = nil, nil
	end
end

-- ------------------------------------------------------------------ start and end
-- the travel board's and the party's screens step aside (a scene ending just before the fight
-- may turn them back on a moment later, so this runs again with every state)
hideOthers = function()
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and (g.Name == "Travel" or g.Name == "Party") then
			g.Enabled = false
			if not table.find(hiddenGuis, g) then
				table.insert(hiddenGuis, g)
			end
		end
	end
end

local function begin(s: State)
	CombatView.active = true
	CombatSounds.Preload()
	travelWasSuspended = TravelView.suspended
	TravelView.suspended = true
	origin = s.origin
	seenOver = false
	arenaLook = ArenaLooks[s.look or ""] or ArenaLooks.campo
	local light = arenaLook.light
	for key in light do
		savedLight[key] = (Lighting :: any)[key]
	end
	for key, value in light do
		(Lighting :: any)[key] = value
	end
	hideOthers()
	buildBoard()
	local me = mine()
	hud = CombatHud.new(if me then me.name else player.DisplayName)
	hud.onPick = function(skill)
		picked = skill
		aimed = nil
		hud.showDie(nil)
		local m = mine()
		if skill and m and skill.target == "self" then
			aimed = m
			hud.showDie(skill, skill.min, nil)
		end
		refreshGlow()
	end
	hud.onRoll = function()
		if picked and aimed and myTurn() then
			actionRemote:FireServer("act", picked.id, aimed.id)
			hud.showDie(nil)
		end
	end
	hud.onEnd = function()
		if myTurn() then
			actionRemote:FireServer("end")
		end
	end
	if me then
		hud.setSheet(me.stats, if typeof(me.figure) == "Instance" then me.figure else nil)
		hud.setEquipment(me.owned or {}, me.weapon or "espada")
		sheetWeapon = me.weapon
	end
	-- another weapon in hand, from the sheet's bag (on your turn, before acting)
	hud.onEquip = function(id)
		if myTurn() then
			actionRemote:FireServer("equip", id)
		end
	end
	-- the intro: from high over the trees down to the board
	mode = "intro"
	local center = origin.Position
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(center + origin:VectorToWorldSpace(Vector3.new(-40, 46, 60)), center)
	local goal = CFrame.lookAt(center + origin:VectorToWorldSpace(BOARD_OFFSET), center)
	TweenService:Create(camera, TweenInfo.new(2.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = goal }):Play()
	focus = center
	task.delay(2.3, function()
		if mode == "intro" then
			mode = "board"
			hud.banner("Combate!", nil, 1.2)
			refreshHud()
			refreshGlow()
		end
	end)
end

local function finish()
	CombatView.active = false
	if hud then
		hud.destroy()
		hud = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(discs)
	DiceRoller.Clear()
	for key, value in savedLight do
		(Lighting :: any)[key] = value
	end
	for _, g in hiddenGuis do
		g.Enabled = true
	end
	table.clear(hiddenGuis)
	TravelView.suspended = travelWasSuspended
	state = nil
	hoveredFighter, hovered, greet = nil, nil, false
	refreshMarks() -- no state: every mark goes
	refreshBars()
	outline({})
	UserInputService.MouseIcon = ""
	mode = "board"
end

-- ------------------------------------------------------------------
function CombatView.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("CombatState", 600) :: RemoteEvent
	local fxRemote = remotes:WaitForChild("CombatFx") :: RemoteEvent
	actionRemote = remotes:WaitForChild("CombatAction") :: RemoteEvent

	stateRemote.OnClientEvent:Connect(function(s: State)
		if not s.active then
			if CombatView.active then
				finish()
			end
			return
		end
		local before = state and state.current
		local first = not CombatView.active
		state = s
		if first then
			begin(s)
			return
		end
		if s.phase == "over" and not seenOver then
			seenOver = true
			hud.banner(if s.result == "win" then "Vitória" else "Derrota", if s.result == "win" then GOLD else RED, 3)
		end
		if s.current ~= before then
			greet = myTurn() -- said once the board is on screen (refreshHud)
		end
		if mode ~= "intro" then
			refreshHud()
			refreshGlow()
		end
	end)
	fxRemote.OnClientEvent:Connect(function(fx)
		if state then
			task.spawn(playFx, fx)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if not CombatView.active or not state then
			return
		end
		animate()
		if stage then
			stage.step(os.clock())
		end
		if mode ~= "board" and mode ~= "roll" then
			return
		end
		-- the board camera follows whoever acts (only a little: every fighter stays on screen, clear
		-- of the turn order and of the actions)
		local cur = byId(state.current)
		local root = rootOf(cur)
		local target = origin.Position
		if root then
			local p = origin:PointToObjectSpace(root.Position)
			target = origin:PointToWorldSpace(Vector3.new(math.clamp(p.X, -5, 5), 0, math.clamp(p.Z, -3, 0.5)))
		end
		focus = if focus then focus:Lerp(target, math.min(1, dt * 2.5)) else target
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 50
		camera.CFrame = CFrame.lookAt((focus :: Vector3) + origin:VectorToWorldSpace(BOARD_OFFSET), focus :: Vector3)
		-- the mouse over the board, on your turn
		if mode == "board" then
			local k = hexUnderMouse()
			local who = fighterUnderMouse(k)
			if k ~= hovered or who ~= hoveredFighter then
				hovered, hoveredFighter = k, who
				refreshGlow()
			end
			-- the big die stands beside its target, on the side with fewer other targets
			local tRoot = rootOf(aimed)
			if aimed and picked and tRoot and hud then
				local at = camera:WorldToViewportPoint(tRoot.Position)
				local lean = 0
				for _, t in targetsOf(mine() :: Fighter, picked) do
					local r = rootOf(t)
					if r and t.id ~= aimed.id then
						lean += if camera:WorldToViewportPoint(r.Position).X > at.X then 1 else -1
					end
				end
				hud.placeDie(at.X, at.Y, if lean > 0 then -1 else 1)
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if not (CombatView.active and mode == "board" and myTurn()) then
			return
		end
		local k = hexUnderMouse()
		local me = mine() :: Fighter
		if picked then
			local who = fighterUnderMouse(k)
			for _, t in targetsOf(me, picked) do
				if t.id == who then
					aimed = t
					Audio.click()
					hud.showDie(picked, CombatRules.MinAgainst(picked, t), t.name)
					refreshGlow()
					return
				end
			end
		elseif k and reach[k] and reach[k] > 0 and not state.moved then
			local d = discs[k]
			actionRemote:FireServer("move", d:GetAttribute("Q"), d:GetAttribute("R"))
			table.clear(reach)
			refreshGlow()
		end
	end)
end

return CombatView
