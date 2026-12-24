--!strict
-- The travel board on this client (server/TravelService): the camera high over the table,
-- following the party's piece; the light of the time of day; the day and its part at the top.
-- The leader has the roll button; when the d4 is rolled, the same 3D die lands on the board for
-- everyone, then the hexes within reach light up. Hovering one shows the path, numbered hex by
-- hex; the leader clicks to go.

local Lighting = game:GetService("Lighting")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HexGrid = require(ReplicatedStorage.Shared.HexGrid)
local UiKit = require(script.Parent.UiKit)
local DiceRoller = require(script.Parent.DiceRoller)

local THEME = UiKit.THEME
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local TravelView = {}
TravelView.active = false
-- true while a fight (client/CombatView) has the camera and the light; the board waits
TravelView.suspended = false

local CAMERA_OFFSET = Vector3.new(0, 34, 30)
local PAN_SPEED = 40 -- studs per second with the keys
local DRAG_START = 6 -- pixels before a press becomes a drag (a shorter one is a click)
local LIGHT = {
	{ ClockTime = 9.5, Brightness = 2.4, Ambient = Color3.fromRGB(120, 110, 100), OutdoorAmbient = Color3.fromRGB(150, 138, 120) },
	{ ClockTime = 16.5, Brightness = 2.2, Ambient = Color3.fromRGB(128, 100, 80), OutdoorAmbient = Color3.fromRGB(160, 120, 92) },
	{ ClockTime = 21.5, Brightness = 0.8, Ambient = Color3.fromRGB(64, 70, 100), OutdoorAmbient = Color3.fromRGB(80, 86, 120) },
}
local GLYPH = { "☀", "☀", "☾" }

type Hex = Model

local function overlay(hex: Hex, color: Color3, transparency: number, glow: boolean?): Model
	local m = Instance.new("Model")
	m.Name = "Glow"
	local top = hex:GetAttribute("Top") :: number
	local p = hex:GetPivot().Position
	local R = 4 * 0.86
	for i = 0, 2 do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = color
		part.Transparency = transparency
		part.Size = Vector3.new(R, 0.08, R * math.sqrt(3))
		part.CFrame = CFrame.new(p.X, top + 0.05, p.Z) * CFrame.Angles(0, math.rad(60 * i), 0)
		part.Parent = m
	end
	m.Parent = workspace
	return m
end

-- how many steps to a hex, standing over it and facing the camera (lying flat on the hex it was
-- small and squashed); `last` = the hex under the mouse, whose number is the biggest
local function numberOn(hex: Hex, n: number, last: boolean): Part
	local top = hex:GetAttribute("Top") :: number
	local p = hex:GetPivot().Position
	local part = Instance.new("Part")
	part.Name = "StepNumber"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.CFrame = CFrame.new(p.X, top + 1, p.Z)
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromScale(if last then 6.4 else 4.8, if last then 6.4 else 4.8)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = THEME.titleFont
	l.TextScaled = true
	l.Text = tostring(n)
	l.TextColor3 = if last then Color3.fromRGB(255, 226, 140) else Color3.fromRGB(255, 248, 230)
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(50, 28, 12)
	edge.Thickness = if last then 4 else 3
	edge.Parent = l
	l.Parent = gui
	gui.Parent = part
	part.Parent = workspace
	return part
end

function TravelView.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("TravelState", 600) :: RemoteEvent
	local actions = remotes:WaitForChild("TravelAction") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "Travel"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.Parent = gui
	local function layout()
		local vp = camera.ViewportSize
		local k = math.clamp(vp.Y / 720, 0.7, 1.6)
		scale.Scale = k
		root.Size = UDim2.fromOffset(vp.X / k, vp.Y / k)
	end
	layout()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

	-- the day, top centre
	local dayLabel = UiKit.label("", THEME.titleFont, 30, THEME.brightGold)
	dayLabel.Name = "Day"
	dayLabel.AnchorPoint = Vector2.new(0.5, 0)
	dayLabel.Position = UDim2.new(0.5, 0, 0, 16)
	dayLabel.Size = UDim2.fromOffset(400, 40)
	dayLabel.TextStrokeColor3 = Color3.fromRGB(30, 16, 6)
	dayLabel.TextStrokeTransparency = 0.1
	dayLabel.Parent = root

	-- the leader's roll button, bottom centre
	local roll = UiKit.button("Rolar", 1.06)
	roll.Name = "Roll"
	roll.AnchorPoint = Vector2.new(0.5, 1)
	roll.Position = UDim2.new(0.5, 0, 1, -30)
	roll.Size = UDim2.fromOffset(220, 54)
	roll.FontFace = THEME.titleFont
	roll.TextSize = 30
	UiKit.stroke(roll, THEME.gold, 1.5)
	roll.Visible = false
	roll.Parent = root
	roll.Activated:Connect(function()
		roll.Visible = false
		actions:FireServer("roll")
	end)

	local state: any = nil
	local token: Model? = nil
	local hexes: { [string]: Hex } = {}
	local reach: { [string]: number } = {}
	local prev: { [string]: { number } } = {}
	local glows: { Model } = {}
	local pathMarks: { Instance } = {}
	local hovered: string? = nil
	local shownRoll = 0
	local focus: Vector3? = nil
	local pan = Vector3.zero -- the look-around offset from the piece
	local bounds = { minX = -40, maxX = 40, minZ = -36, maxZ = 30 } -- the hexes' extent (board space)
	local keys = { x = 0, z = 0 }
	local held: { [Enum.KeyCode]: boolean } = {}
	local press: Vector2? = nil -- where the mouse went down
	local dragging = false

	local function clearPath()
		for _, m in pathMarks do
			m:Destroy()
		end
		table.clear(pathMarks)
		hovered = nil
	end
	local function clearReach()
		clearPath()
		for _, g in glows do
			g:Destroy()
		end
		table.clear(glows)
		table.clear(reach)
	end

	local indexed: Instance? = nil
	local function indexBoard(board: Model)
		table.clear(hexes)
		local folder = board:WaitForChild("Hexes")
		local center = board:GetPivot().Position
		local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
		for _, h in folder:GetChildren() do
			if h:IsA("Model") then
				hexes[HexGrid.key(h:GetAttribute("Q") :: number, h:GetAttribute("R") :: number)] = h
				local p = h:GetPivot().Position - center
				minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
				minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
			end
		end
		if minX < maxX then
			-- the view's centre stays over the land and the near sea; the clouds hide the rest
			bounds = { minX = minX + 10, maxX = maxX - 10, minZ = minZ + 4, maxZ = maxZ - 14 }
		end
	end

	local function showReach()
		clearReach()
		local function passable(q: number, r: number): boolean
			local h = hexes[HexGrid.key(q, r)]
			return h ~= nil and h:GetAttribute("Passable") == true
		end
		local function stops(q: number, r: number): boolean
			local h = hexes[HexGrid.key(q, r)]
			return h ~= nil and h:GetAttribute("Stop") == true
		end
		local dist
		dist, prev = HexGrid.reach(state.q, state.r, state.moves, passable, stops)
		for k, d in dist do
			if d > 0 and hexes[k] then
				reach[k] = d
				-- a place (a town, an event) in reach glows orange; any other hex, pale yellow
				local h = hexes[k]
				local place = h:GetAttribute("Stop") == true or h:GetAttribute("Place") == true
				table.insert(glows, if place then overlay(h, Color3.fromRGB(255, 132, 48), 0.55, true)
					else overlay(h, Color3.fromRGB(255, 214, 130), 0.86, true))
			end
		end
	end

	local function showPath(k: string)
		clearPath()
		local h = hexes[k]
		if not h then
			return
		end
		hovered = k
		local path = HexGrid.path(prev, h:GetAttribute("Q") :: number, h:GetAttribute("R") :: number)
		for i, step in path do
			local sh = hexes[HexGrid.key(step[1], step[2])]
			if sh then
				table.insert(pathMarks, overlay(sh, if i == #path then Color3.fromRGB(110, 200, 96) else Color3.fromRGB(250, 236, 206), 0.5))
				table.insert(pathMarks, numberOn(sh, i, i == #path))
			end
		end
	end

	local function hexUnderMouse(): string?
		local m = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(m.X, m.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		local board = state and state.board
		local folder = board and board:FindFirstChild("Hexes")
		if not folder then
			return nil
		end
		params.FilterDescendantsInstances = { folder }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
		local h = hit and hit.Instance.Parent
		if h and h:IsA("Model") then
			return HexGrid.key(h:GetAttribute("Q") :: number, h:GetAttribute("R") :: number)
		end
		return nil
	end

	local function isLeader(): boolean
		return state ~= nil and state.leader == player.UserId
	end

	local function setLight(index: number)
		for key, value in LIGHT[index] do
			(Lighting :: any)[key] = value
		end
	end

	RunService.RenderStepped:Connect(function(dt)
		if not TravelView.active or TravelView.suspended then
			return
		end
		local cutscene = player.PlayerGui:FindFirstChild("Cutscene") :: ScreenGui?
		-- the camera follows the piece (also under a road scene's black bars), except at the
		-- night's camp, whose scene has its own shots
		if token and token.PrimaryPart and not (state and state.phase == "camp") then
			-- the piece plus the look-around, kept over the board, so the view never shows past
			-- its clouds
			local board = state and state.board
			local center = if board then (board :: Model):GetPivot().Position else token.PrimaryPart.Position
			if keys.x ~= 0 or keys.z ~= 0 then
				pan += Vector3.new(keys.x, 0, keys.z).Unit * PAN_SPEED * dt
			end
			local p = token.PrimaryPart.Position - center + pan
			local cx = math.clamp(p.X, bounds.minX, bounds.maxX)
			local cz = math.clamp(p.Z, bounds.minZ, bounds.maxZ)
			pan = Vector3.new(cx, 0, cz) - Vector3.new((token.PrimaryPart.Position - center).X, 0, (token.PrimaryPart.Position - center).Z)
			local target = center + Vector3.new(cx, token.PrimaryPart.Position.Y - center.Y, cz)
			local looking = dragging or keys.x ~= 0 or keys.z ~= 0
			focus = if focus then focus:Lerp(target, math.min(1, dt * (if looking then 14 else 3))) else target
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = 42
			camera.CFrame = CFrame.lookAt((focus :: Vector3) + CAMERA_OFFSET, (focus :: Vector3) + Vector3.new(0, 0, -3))
		end
		-- the path under the mouse while choosing
		if state and state.phase == "move" and next(reach) and not (cutscene and cutscene.Enabled) then
			local k = hexUnderMouse()
			if k ~= hovered then
				if k and reach[k] then
					showPath(k)
				else
					clearPath()
				end
			end
		end
	end)

	-- looking around: a press that moves far enough drags the map; a short one is a click
	local function lookable(): boolean
		local cutscene = player.PlayerGui:FindFirstChild("Cutscene") :: ScreenGui?
		return TravelView.active and not TravelView.suspended and not (state and state.phase == "camp")
			and not (cutscene and cutscene.Enabled)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
			press = UserInputService:GetMouseLocation()
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement or not press or not lookable() then
			return
		end
		local now = UserInputService:GetMouseLocation()
		if not dragging and (now - (press :: Vector2)).Magnitude >= DRAG_START then
			dragging = true
		end
		if dragging then
			-- the map follows the hand: studs per pixel at the board's distance
			local d = input.Delta
			local k = 2 * CAMERA_OFFSET.Magnitude * math.tan(math.rad(camera.FieldOfView / 2)) / camera.ViewportSize.Y
			pan -= Vector3.new(d.X * k, 0, d.Y * k * 1.3)
		end
	end)
	UserInputService.InputEnded:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.MouseButton2 then
			return
		end
		local wasDrag = dragging
		press = nil
		dragging = false
		if processed or wasDrag or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if state and state.phase == "move" and isLeader() and hovered and reach[hovered] then
			local h = hexes[hovered]
			actions:FireServer("move", h:GetAttribute("Q"), h:GetAttribute("R"))
			clearReach()
		end
	end)
	-- the keys pan the view while the board is up (and don't walk the seated character)
	local PAN_KEYS = {
		[Enum.KeyCode.W] = { 0, -1 }, [Enum.KeyCode.Up] = { 0, -1 },
		[Enum.KeyCode.S] = { 0, 1 }, [Enum.KeyCode.Down] = { 0, 1 },
		[Enum.KeyCode.A] = { -1, 0 }, [Enum.KeyCode.Left] = { -1, 0 },
		[Enum.KeyCode.D] = { 1, 0 }, [Enum.KeyCode.Right] = { 1, 0 },
	}
	local function recount()
		local x, z = 0, 0
		for code, down in held do
			if down then
				x += PAN_KEYS[code][1]
				z += PAN_KEYS[code][2]
			end
		end
		keys.x, keys.z = math.sign(x), math.sign(z)
	end
	local bound = false
	local function bindKeys(on: boolean)
		if on == bound then
			return
		end
		bound = on
		if on then
			local codes = {}
			for code in PAN_KEYS do
				table.insert(codes, code)
			end
			ContextActionService:BindActionAtPriority("TravelLook", function(_, inputState, input)
				held[input.KeyCode] = inputState == Enum.UserInputState.Begin
				recount()
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value, table.unpack(codes))
		else
			ContextActionService:UnbindAction("TravelLook")
			table.clear(held)
			recount()
		end
	end
	RunService.Heartbeat:Connect(function()
		bindKeys(lookable())
	end)

	stateRemote.OnClientEvent:Connect(function(s: any)
		state = s
		if s.phase == "arrived" then
			-- the road is over: the board lets go of the camera (the next scene takes it)
			TravelView.active = false
			gui.Enabled = false
			clearReach()
			return
		end
		if not TravelView.active then
			TravelView.active = true
			gui.Enabled = true
		end
		if s.board ~= indexed then -- a new road: a new board
			indexed = s.board
			indexBoard(s.board)
			focus = nil
			pan = Vector3.zero
		end
		token = s.token
		if TravelView.suspended then
			return
		end
		setLight(s.periodIndex)
		dayLabel.Text = `{GLYPH[s.periodIndex]}  Dia {s.day} · {s.period}`
		roll.Visible = s.phase == "roll" and isLeader()
		if s.phase ~= "move" then
			clearReach()
		end
		if s.phase == "move" and s.rollId ~= shownRoll then
			shownRoll = s.rollId
			-- the die lands on the board beside the piece, toward the camera
			local base = token and token.PrimaryPart
			if base then
				local spot = base.Position + Vector3.new(4, 0, -3) -- beside the piece, inside the view
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { s.board:FindFirstChild("Hexes") }
				local hit = workspace:Raycast(spot + Vector3.new(0, 20, 0), Vector3.new(0, -40, 0), params)
				local ground = if hit then hit.Position else spot
				DiceRoller.Roll(4, s.moves, CFrame.new(ground), ground + Vector3.new(1, 7, 7))
				task.wait(0.4)
			end
			if state == s then
				showReach()
			end
		elseif s.phase == "moving" then
			DiceRoller.Clear()
			pan = Vector3.zero -- back to the piece as it goes
		end
	end)
end

return TravelView
