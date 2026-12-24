--!strict
-- The tavern lobby screen: the character sits at the bar with its back to a fixed camera, the
-- party menu on the right. The server (PartyService) seats everyone and sends the state; this
-- screen only shows it and sends the player's choices. No instructional text: section names,
-- player names and icon buttons only (+ invite, ✓ accept, ✕ decline / leave).
--
-- The same look on both sides, no boxes: a gold title and each name on a black band that fades
-- out toward the middle of the screen; buttons are bare gold glyphs next to the names.
-- Left: Grupo, the party in stool order (yours first). Right: Convidar (players in the tavern
-- you can invite), then Convites (invitations you received).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local UiKit = require(script.Parent.UiKit)
local TavernLife = require(script.Parent.TavernLife)

local THEME = UiKit.THEME
local player = Players.LocalPlayer

local DESIGN_HEIGHT = 620
local MIN_UI_SCALE, MAX_UI_SCALE = 0.85, 1.8
local BAND_WIDTH = 320
local BAND_HEIGHT = 46
local ICON = 34

-- Warm interior light while the player is in the tavern (the room is closed, so the sky and
-- the outdoor haze are set aside).
local INTERIOR = {
	ClockTime = 20,
	Brightness = 0.5,
	Ambient = Color3.fromRGB(78, 60, 46),
	OutdoorAmbient = Color3.fromRGB(60, 46, 36),
	EnvironmentDiffuseScale = 0.2,
	EnvironmentSpecularScale = 0.2,
	FogEnd = 100000,
}

local TavernScreen = {}

type Entry = { userId: number, name: string, invited: boolean? }
type State = {
	members: { Entry },
	leader: number,
	max: number,
	invites: { Entry },
	players: { Entry },
	camera: CFrame,
}

-- A bare glyph button (no box): gold, it brightens and grows on hover like every button.
local function iconButton(text: string): TextButton
	local b = UiKit.button(text, 1.25)
	b.Size = UDim2.new(0, ICON, 0, ICON)
	b.BackgroundTransparency = 1
	b.FontFace = THEME.arrowFont
	b.TextSize = 28
	b.TextStrokeColor3 = Color3.new(0, 0, 0)
	b.TextStrokeTransparency = 0.5
	return b
end

type Side = "left" | "right"

-- A column of names along one edge of the screen: a gold title, then the bands under it.
local function column(gui: Instance, side: Side, y: number): Frame
	local col = Instance.new("Frame")
	col.Name = if side == "left" then "Left" else "Right"
	col.BackgroundTransparency = 1
	col.AnchorPoint = Vector2.new(if side == "left" then 0 else 1, 0.5)
	col.Position = UDim2.new(if side == "left" then 0 else 1, 0, y, 0)
	col.Size = UDim2.new(0, BAND_WIDTH, 0, 0)
	col.AutomaticSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = if side == "left" then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right
	layout.Parent = col
	col.Parent = gui
	return col
end

local function title(col: Frame, side: Side, text: string, order: number)
	-- the titles must read above the names: bigger, bright gold, a firm outline and a rule under
	local t = UiKit.label(text, THEME.titleFont, 34, THEME.brightGold)
	t.Name = "Title"
	t.TextStrokeColor3 = Color3.fromRGB(20, 10, 4)
	t.TextStrokeTransparency = 0
	local rule = Instance.new("Frame")
	rule.AnchorPoint = Vector2.new(if side == "left" then 0 else 1, 1)
	rule.Position = UDim2.new(if side == "left" then 0 else 1, 0, 1, 2)
	rule.Size = UDim2.new(0.75, 0, 0, 2)
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = THEME.brightGold
	local ruleFade = Instance.new("UIGradient")
	ruleFade.Transparency = NumberSequence.new(0, 1)
	ruleFade.Rotation = if side == "left" then 0 else 180
	ruleFade.Parent = rule
	rule.Parent = t
	t.Size = UDim2.new(1, 0, 0, 44)
	t.TextXAlignment = if side == "left" then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	t.LayoutOrder = order
	local pad = Instance.new("UIPadding")
	if side == "left" then
		pad.PaddingLeft = UDim.new(0, 22)
	else
		pad.PaddingRight = UDim.new(0, 22)
	end
	pad.Parent = t
	t.Parent = col
end

-- One name on a black band that fades out toward the middle of the screen; `icons` sit at the
-- band's inner end. Every band is tagged so render() can clear them.
local function band(col: Frame, side: Side, order: number, name: string, dim: boolean?, icons: { TextButton }?): Frame
	local b = Instance.new("Frame")
	b.Name = "Band"
	b.Size = UDim2.new(1, 0, 0, BAND_HEIGHT)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BorderSizePixel = 0
	b.LayoutOrder = order
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.55, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Rotation = if side == "left" then 0 else 180
	fade.Parent = b
	local l = UiKit.label(name, THEME.titleFont, 24, if dim then THEME.muted else THEME.text)
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.TextStrokeTransparency = 0.6
	l.Size = UDim2.new(1, -44 - #(icons or {}) * (ICON + 4), 1, 0)
	l.AnchorPoint = Vector2.new(if side == "left" then 0 else 1, 0)
	l.Position = UDim2.new(if side == "left" then 0 else 1, if side == "left" then 22 else -22, 0, 0)
	l.TextXAlignment = if side == "left" then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = b
	-- icons at the inner end of the band, the side facing the middle of the screen
	local count = #(icons or {})
	for k, icon in icons or {} do
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		local offset = BAND_WIDTH - 30 - (count - k) * (ICON + 4)
		icon.Position = UDim2.new(if side == "left" then 0 else 1, if side == "left" then offset else -offset, 0.5, 0)
		icon.Parent = b
	end
	b.Parent = col
	return b
end

local function clearBands(col: Frame)
	for _, child in col:GetChildren() do
		if child.Name == "Band" then
			child:Destroy()
		end
	end
end

-- Opens the tavern. `cover` is the black screen from the creator (nil for a returning player):
-- it is lifted once the character is seated and the camera is in place.
-- `onBack` runs after the back arrow took the player out of the tavern (screen black, light restored).
function TavernScreen.Open(cover: UiKit.Blackout?, onBack: (() -> ())?)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local enter = remotes:WaitForChild("EnterTavern") :: RemoteEvent
	local actions = remotes:WaitForChild("PartyAction") :: RemoteEvent
	local stateRemote = remotes:WaitForChild("PartyState") :: RemoteEvent
	local leaveTavern = remotes:WaitForChild("LeaveTavern") :: RemoteFunction
	local camera = workspace.CurrentCamera

	-- light and Roblox UI: interior light, everything hidden but the chat; all restored on leaving
	local savedLight: { [string]: any } = {}
	for key, value in INTERIOR do
		savedLight[key] = (Lighting :: any)[key]
		;(Lighting :: any)[key] = value
	end
	local setAside: { Instance } = {}
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("Sky") then
			table.insert(setAside, child)
			child.Parent = nil
		end
	end
	UiKit.setCoreGuiVisible(false)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "Tavern"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- left: the party; right: who you can invite, then the invitations you received
	local left = column(gui, "left", 0.42)
	title(left, "left", "Grupo", 0)
	local right = column(gui, "right", 0.42)
	title(right, "right", "Convidar", 0)
	local gap = Instance.new("Frame")
	gap.Name = "Gap"
	gap.BackgroundTransparency = 1
	gap.Size = UDim2.new(1, 0, 0, 14)
	gap.LayoutOrder = 100
	gap.Parent = right
	title(right, "right", "Convites", 101)
	-- the leader's start button, bottom centre (only once the campaign place exists)
	local startButton = UiKit.button("Iniciar", 1.08)
	startButton.Name = "Start"
	startButton.BackgroundTransparency = 1
	startButton.FontFace = THEME.titleFont
	startButton.TextSize = 36
	startButton.TextStrokeColor3 = Color3.new(0, 0, 0)
	startButton.TextStrokeTransparency = 0.35
	startButton.AnchorPoint = Vector2.new(0.5, 1)
	startButton.Position = UDim2.new(0.5, 0, 1, -30)
	startButton.Size = UDim2.fromOffset(220, 56)
	startButton.Visible = false
	local startLine = Instance.new("Frame")
	startLine.AnchorPoint = Vector2.new(0.5, 1)
	startLine.Position = UDim2.new(0.5, 0, 1, 0)
	startLine.Size = UDim2.new(0.7, 0, 0, 1)
	startLine.BorderSizePixel = 0
	startLine.BackgroundColor3 = THEME.gold
	local startFade = Instance.new("UIGradient")
	startFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
	})
	startFade.Parent = startLine
	startLine.Parent = startButton
	local startScale = Instance.new("UIScale")
	startScale.Parent = startButton
	startButton.Parent = gui
	startButton.Activated:Connect(function()
		actions:FireServer("start")
	end)
	local leaving: UiKit.Blackout? = nil
	local connections: { RBXScriptConnection } = {}
	local stopLife: { () -> () } = {}

	-- back to the menu (top left, like the creator's)
	local back = UiKit.button("‹")
	back.Name = "Back"
	back.FontFace = THEME.arrowFont
	back.TextSize = 30
	back.Position = UDim2.new(0, 20, 0, 72) -- below Roblox's top bar
	back.Size = UDim2.new(0, 44, 0, 44)
	UiKit.stroke(back, THEME.gold, 1.5)
	back.Parent = gui
	local goingBack = false
	back.Activated:Connect(function()
		if goingBack or leaving then
			return
		end
		goingBack = true
		local blackout = UiKit.blackout(player:WaitForChild("PlayerGui"))
		local ok, left = pcall(leaveTavern.InvokeServer, leaveTavern)
		if not (ok and left) then
			blackout.fadeOut()
			goingBack = false
			return
		end
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, stop in stopLife do
			stop()
		end
		gui:Destroy()
		for key, value in savedLight do
			(Lighting :: any)[key] = value
		end
		for _, child in setAside do
			child.Parent = Lighting
		end
		TavernLife.Stop()
		if onBack then
			task.spawn(onBack)
		end
		task.wait(0.6)
		blackout.fadeOut()
	end)

	for _, col in { left, right } do
		local k = Instance.new("UIScale")
		k.Parent = col
	end

	local function layoutScale()
		local k = math.clamp(camera.ViewportSize.Y / DESIGN_HEIGHT, MIN_UI_SCALE, MAX_UI_SCALE)
		for _, col in { left, right } do
			(col:FindFirstChildOfClass("UIScale") :: UIScale).Scale = k
		end
		startScale.Scale = k
	end
	layoutScale()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutScale)

	local function render(state: State)
		local s = state :: any
		startButton.Visible = s.canStart == true and not s.starting
		-- the party is leaving for the campaign: the screen goes black until the teleport
		if s.starting and not leaving then
			task.spawn(function()
				leaving = UiKit.blackout(player:WaitForChild("PlayerGui"))
			end)
		elseif not s.starting and leaving then -- the teleport failed: back to the tavern
			leaving.fadeOut()
			leaving = nil
		end
		clearBands(left)
		clearBands(right)
		for i, member in state.members do
			local icons = {}
			if member.userId == player.UserId and #state.members > 1 then
				local leave = iconButton("×")
				leave.Name = "Leave"
				leave.Activated:Connect(function()
					actions:FireServer("leave")
				end)
				table.insert(icons, leave)
			end
			band(left, "left", i, member.name, false, icons)
		end
		local full = #state.members >= state.max
		for i, other in state.players do
			local icons = {}
			if not other.invited and not full then
				local invite = iconButton("+")
				invite.Name = "Invite"
				invite.Activated:Connect(function()
					actions:FireServer("invite", other.userId)
				end)
				table.insert(icons, invite)
			end
			band(right, "right", i, other.name, other.invited, icons)
		end
		for i, from in state.invites do
			local accept = iconButton("✓")
			accept.Name = "Accept"
			accept.Activated:Connect(function()
				actions:FireServer("accept", from.userId)
			end)
			local decline = iconButton("×")
			decline.Name = "Decline"
			decline.Activated:Connect(function()
				actions:FireServer("decline", from.userId)
			end)
			band(right, "right", 101 + i, from.name, false, { accept, decline })
		end
	end

	local placed = false
	local lively: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local breathing: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	table.insert(connections, stateRemote.OnClientEvent:Connect(function(state: State?)
		if not state then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = state.camera
		render(state)
		-- each tavern the player sits in comes alive once (joining a party moves you to another)
		local tavern = (state :: any).tavern
		if typeof(tavern) == "Instance" and tavern:IsA("Model") and not lively[tavern] then
			lively[tavern] = true
			task.spawn(TavernLife.Start, tavern, (state :: any).walkPath or {})
		end
		-- the party's own characters breathe and look around on their stools
		for _, member in state.members do
			local other = Players:GetPlayerByUserId(member.userId)
			local character = other and other.Character
			if character and not breathing[character] then
				breathing[character] = true
				table.insert(stopLife, TavernLife.Breathe(character))
			end
		end
		if not placed then
			placed = true
			gui.Parent = player:WaitForChild("PlayerGui")
			if cover then
				task.wait(0.4) -- let the character settle on the stool under the cover
				cover.fadeOut()
			end
		end
	end))
	enter:FireServer()
end

return TavernScreen
