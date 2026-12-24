--!strict
-- Shows the cutscenes the server runs (server/Cutscene): black bars top and bottom, the camera
-- shots (cut or eased; "follow" shots keep the actor's head in frame), the dialogue (the speaker's
-- face in a framed window at the left, from ReplicatedStorage/Portraits (server/Portraits), their
-- name in gold over the line, typed out with a little voice of blips pitched for each speaker,
-- on a dark band at the bottom, the music and the room's murmur lowered while someone talks) and
-- the choices (the options with who voted for each, and the time left; your vote is lit). The
-- rest of the game's interface hides while a cutscene plays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)

local THEME = UiKit.THEME
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CutscenePlayer = {}

local BAR = 0.11 -- letterbox height, screen fraction
local TYPE_SPEED = 45 -- characters per second
local BLIP = 71109858334110 -- art/sfx/voice_blip.py: a short soft tone
local BLIP_EVERY = 2 -- letters per blip
local BLIP_VOLUME = 0.35
local DUCKED = 0.35 -- the background's volume (music, murmur) while someone talks
-- each voice's pitch (PlaybackSpeed); anyone else gets one from their name
local PITCH: { [string]: number } = {
	Corvin = 0.82,
	["Padre Anselmo"] = 0.95,
	Lia = 1.55,
	Hilda = 1.18,
	Aelwen = 1.3,
	Sarkha = 1.06,
	Guarda = 0.78,
	["Conselheiro Thrain"] = 0.72,
	Ignarth = 0.5,
	["Arauto Cinzento"] = 0.62,
	["Arauto (com a voz de Thrain)"] = 0.62,
	["Arauto (com a voz de Brumavale)"] = 0.62,
	Mercador = 0.9,
	Refugiado = 0.98,
	Bandido = 0.85,
}
local function pitchOf(name: string): number
	if PITCH[name] then
		return PITCH[name]
	end
	local h = 0
	for i = 1, #name do
		h = (h * 31 + string.byte(name, i)) % 1000
	end
	return 0.8 + (h / 1000) * 0.5
end

-- The background's sound group (client/Soundtrack puts the music and the murmur in it).
local function background(): SoundGroup
	local g = SoundService:FindFirstChild("Background")
	if not (g and g:IsA("SoundGroup")) then
		local ng = Instance.new("SoundGroup")
		ng.Name = "Background"
		ng.Parent = SoundService
		g = ng
	end
	return g :: SoundGroup
end

local function tween(o: Instance, seconds: number, props: { [string]: any })
	local t = TweenService:Create(o, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

function CutscenePlayer.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local event = remotes:WaitForChild("Cutscene") :: RemoteEvent
	local voteRemote = remotes:WaitForChild("CutsceneVote") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "Cutscene"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local function bar(top: boolean): Frame
		local b = Instance.new("Frame")
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.AnchorPoint = Vector2.new(0, if top then 0 else 1) -- grows inward from each edge
		b.Position = UDim2.fromScale(0, if top then 0 else 1)
		b.Size = UDim2.fromScale(1, BAR)
		b.Parent = gui
		return b
	end
	local topBar, bottomBar = bar(true), bar(false)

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

	-- dialogue: a dark band fading up from the bottom, the speaker's name and the line
	local band = Instance.new("Frame")
	band.Name = "Dialogue"
	band.AnchorPoint = Vector2.new(0.5, 1)
	band.Position = UDim2.new(0.5, 0, 1 - BAR, -6) -- inside the picture, above the bottom bar
	band.Size = UDim2.new(1, -40, 0, 150)
	local bandWidth = Instance.new("UISizeConstraint")
	bandWidth.MaxSize = Vector2.new(1120, math.huge)
	bandWidth.Parent = band
	band.BackgroundColor3 = Color3.new(0, 0, 0)
	band.BorderSizePixel = 0
	band.Visible = false
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 0.35),
		NumberSequenceKeypoint.new(0.82, 0.35), NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = band
	band.Parent = root
	local speaker = UiKit.label("", THEME.titleFont, 30, THEME.brightGold)
	speaker.AnchorPoint = Vector2.new(0.5, 0)
	speaker.Position = UDim2.new(0.5, 0, 0, 12)
	speaker.Size = UDim2.new(1, -360, 0, 34)
	speaker.TextStrokeTransparency = 0.4
	speaker.Parent = band
	local line = UiKit.label("", THEME.bodyFont, 28, THEME.text)
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.new(0.5, 0, 0, 52)
	line.Size = UDim2.new(1, -360, 0, 92) -- the same room left on both sides: the face's
	line.TextWrapped = true
	line.TextYAlignment = Enum.TextYAlignment.Top
	line.TextStrokeTransparency = 0.6
	line.Parent = band

	-- the speaker's face at the band's left: just the figure, no frame and no backdrop
	local portrait = Instance.new("Frame")
	portrait.Name = "Portrait"
	portrait.AnchorPoint = Vector2.new(0, 0.5)
	portrait.Position = UDim2.new(0, 26, 0.5, 0)
	portrait.Size = UDim2.fromOffset(132, 132)
	portrait.BackgroundTransparency = 1
	portrait.BorderSizePixel = 0
	portrait.Visible = false
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(150, 140, 130)
	view.LightColor = Color3.fromRGB(255, 236, 210)
	view.LightDirection = Vector3.new(-0.6, -0.5, -1)
	view.Parent = portrait
	local viewCamera = Instance.new("Camera")
	viewCamera.FieldOfView = 30
	viewCamera.Parent = view
	view.CurrentCamera = viewCamera
	portrait.Parent = band

	local blips: { Sound } = {}
	for i = 1, 3 do
		local b = Instance.new("Sound")
		b.Name = "VoiceBlip"
		b.SoundId = "rbxassetid://" .. BLIP
		b.Volume = BLIP_VOLUME
		b.Parent = SoundService
		blips[i] = b
	end
	local nextBlip = 1
	local voicePitch = 1
	local voiced = false
	local spoken = 0 -- letters typed so far in this line
	local sinceBlip = 0

	local function duck(on: boolean)
		TweenService:Create(background(), TweenInfo.new(if on then 0.35 else 0.8), { Volume = if on then DUCKED else 1 }):Play()
	end

	-- the figure for a speaker: their portrait, or (for one who has none: the dragon) the scene's
	-- own model by that name
	local shown: Model? = nil
	local function figureFor(name: string): Model?
		local folder = ReplicatedStorage:FindFirstChild("Portraits")
		local entry = folder and folder:FindFirstChild(name)
		if entry and entry:IsA("StringValue") then
			entry = (folder :: Instance):FindFirstChild(entry.Value)
		end
		if entry and entry:IsA("Model") then
			return entry
		end
		local live = workspace:FindFirstChild(name, true)
		if live and live:IsA("Model") and live:FindFirstChild("Head") then
			return live
		end
		return nil
	end
	local function showPortrait(name: string): boolean
		if shown and shown.Name == name then
			return true
		end
		if shown then
			shown:Destroy()
			shown = nil
		end
		local source = if name ~= "" then figureFor(name) else nil
		local head = source and source:FindFirstChild("Head") :: BasePart?
		if not (source and head) then
			return false
		end
		local copy = source:Clone()
		for _, d in copy:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		copy.Name = name
		copy.Parent = view
		shown = copy
		-- head and shoulders, seen from a little to the side, the eyes in the upper third
		local h = head :: BasePart
		local size = math.max(h.Size.X, h.Size.Y, h.Size.Z)
		local front = h.CFrame.LookVector
		local right = h.CFrame.RightVector
		local at = h.Position - Vector3.new(0, size * 0.28, 0)
		viewCamera.CFrame = CFrame.lookAt(at + front * size * 3.3 + right * size * 0.9 + Vector3.new(0, size * 0.25, 0), at)
		return true
	end

	-- choice: the prompt, the options side by side, the voters under each, the time left
	local choiceFrame = Instance.new("Frame")
	choiceFrame.Name = "Choice"
	choiceFrame.BackgroundTransparency = 1
	choiceFrame.AnchorPoint = Vector2.new(0.5, 1)
	choiceFrame.Position = UDim2.new(0.5, 0, 1 - BAR, -10)
	choiceFrame.Size = UDim2.fromOffset(900, 190)
	choiceFrame.Visible = false
	choiceFrame.Parent = root
	local prompt = UiKit.label("", THEME.titleFont, 28, THEME.text)
	prompt.Size = UDim2.new(1, 0, 0, 36)
	prompt.TextStrokeTransparency = 0.4
	prompt.Parent = choiceFrame
	local clock = UiKit.label("", THEME.arrowFont, 26, THEME.brightGold)
	clock.AnchorPoint = Vector2.new(0.5, 0)
	clock.Position = UDim2.new(0.5, 0, 0, 38)
	clock.Size = UDim2.fromOffset(80, 30)
	clock.TextStrokeTransparency = 0.4
	clock.Parent = choiceFrame
	local optionsRow = Instance.new("Frame")
	optionsRow.Name = "Options"
	optionsRow.BackgroundTransparency = 1
	optionsRow.Position = UDim2.fromOffset(0, 78)
	optionsRow.Size = UDim2.new(1, 0, 0, 110)
	local optionsLayout = Instance.new("UIListLayout")
	optionsLayout.FillDirection = Enum.FillDirection.Horizontal
	optionsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	optionsLayout.Padding = UDim.new(0, 24)
	optionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	optionsLayout.Parent = optionsRow
	optionsRow.Parent = choiceFrame

	local follow: Model? = nil
	local typing = 0
	local choiceId: string? = nil
	local choiceEnds = 0
	local myVote: string? = nil
	local optionButtons: { [string]: { button: TextButton, voters: TextLabel } } = {}

	local hidden: { ScreenGui } = {}
	-- each scene's number: a scene that ends while the next is already starting (the chapters
	-- play several in a row) must not close the new one when its closing tween finishes
	local session = 0
	local function begin()
		session += 1
		gui.Enabled = true
		for _, g in player.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "Freecam" then
				g.Enabled = false
				table.insert(hidden, g)
			end
		end
		topBar.Size = UDim2.fromScale(1, 0)
		bottomBar.Size = UDim2.fromScale(1, 0)
		tween(topBar, 0.7, { Size = UDim2.fromScale(1, BAR) })
		tween(bottomBar, 0.7, { Size = UDim2.fromScale(1, BAR) })
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local function finish()
		local mine = session
		band.Visible = false
		choiceFrame.Visible = false
		duck(false)
		follow = nil
		tween(topBar, 0.6, { Size = UDim2.fromScale(1, 0) })
		tween(bottomBar, 0.6, { Size = UDim2.fromScale(1, 0) }).Completed:Wait()
		if session ~= mine then
			return -- the next scene began meanwhile: it keeps the screen
		end
		gui.Enabled = false
		for _, g in hidden do
			g.Enabled = true
		end
		table.clear(hidden)
	end

	local function shot(data: any)
		local goal: CFrame
		follow = if typeof(data.follow) == "Instance" then data.follow else nil
		local look = data.at or (follow and (follow :: any):FindFirstChild("Head") and ((follow :: any).Head :: BasePart).Position) or data.from + Vector3.new(0, 0, -1)
		goal = CFrame.lookAt(data.from, look)
		if data.ease and data.ease > 0 then
			tween(camera, data.ease, { CFrame = goal, FieldOfView = data.fov })
		else
			camera.CFrame = goal
			camera.FieldOfView = data.fov
		end
		CutscenePlayer.lastFrom = data.from
	end

	local function say(data: any)
		choiceFrame.Visible = false
		band.Visible = true
		speaker.Text = data.speaker
		line.Text = data.text
		line.MaxVisibleGraphemes = 0
		typing = os.clock()
		-- a person talking: their face, their voice, and the background lowered
		-- (the name and the line stay in the middle of the screen, with a face or without)
		portrait.Visible = showPortrait(data.speaker or "")
		voiced = data.speaker ~= nil and data.speaker ~= ""
		voicePitch = pitchOf(data.speaker or "")
		spoken = 0
		sinceBlip = BLIP_EVERY -- the first letter speaks
		duck(voiced)
	end

	local function paintOption(id: string)
		for oid, o in optionButtons do
			local stroke = o.button:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if oid == id then THEME.brightGold else THEME.gold
				stroke.Thickness = if oid == id then 2.5 else 1.5
			end
			o.button.TextColor3 = if oid == id then THEME.brightGold else THEME.gold
		end
	end

	local function choice(data: any)
		band.Visible = false
		duck(false)
		choiceFrame.Visible = true
		prompt.Text = data.prompt
		choiceId = data.id
		myVote = nil
		choiceEnds = os.clock() + data.timeout
		for _, c in optionsRow:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		table.clear(optionButtons)
		for i, option in data.options do
			local id, label = option[1], option[2]
			local cell = Instance.new("Frame")
			cell.Name = "Cell_" .. id
			cell.BackgroundTransparency = 1
			cell.Size = UDim2.fromOffset(230, 110)
			cell.LayoutOrder = i
			local b = UiKit.button(label, 1.05)
			b.Name = id
			b.Size = UDim2.fromOffset(230, 50)
			b.FontFace = THEME.titleFont
			b.TextSize = 26
			b.BackgroundTransparency = 0.15
			UiKit.stroke(b, THEME.gold, 1.5)
			b.Parent = cell
			local voters = UiKit.label("", THEME.bodyFont, 22, THEME.text)
			voters.Position = UDim2.fromOffset(0, 56)
			voters.Size = UDim2.new(1, 0, 0, 50)
			voters.TextWrapped = true
			voters.TextYAlignment = Enum.TextYAlignment.Top
			voters.TextStrokeTransparency = 0.5
			voters.Parent = cell
			cell.Parent = optionsRow
			optionButtons[id] = { button = b, voters = voters }
			b.Activated:Connect(function()
				if choiceId == data.id then
					myVote = id
					paintOption(id)
					voteRemote:FireServer(data.id, id)
				end
			end)
		end
	end

	RunService.RenderStepped:Connect(function()
		if not gui.Enabled then
			return
		end
		-- a follow shot keeps the actor's head in frame
		if follow and follow.Parent and CutscenePlayer.lastFrom then
			local head = follow:FindFirstChild("Head") :: BasePart?
			if head then
				camera.CFrame = CFrame.lookAt(CutscenePlayer.lastFrom, head.Position - Vector3.new(0, 0.6, 0))
			end
		end
		if band.Visible then
			local n = math.floor((os.clock() - typing) * TYPE_SPEED)
			line.MaxVisibleGraphemes = n
			-- the voice: a blip every few letters as they appear (spaces and marks are silent)
			local total = utf8.len(line.Text) or 0
			if voiced and n > spoken and spoken < total then
				local last = math.min(n, total)
				for k = spoken + 1, last do
					local first = utf8.offset(line.Text, k)
					local nextAt = utf8.offset(line.Text, k + 1) or (#line.Text + 1)
					local ch = if first then string.sub(line.Text, first, nextAt - 1) else " "
					if string.match(ch, "[%s%p]") == nil then
						sinceBlip += 1
						if sinceBlip >= BLIP_EVERY then
							sinceBlip = 0
							local b = blips[nextBlip]
							nextBlip = nextBlip % #blips + 1
							b.PlaybackSpeed = voicePitch * (0.94 + math.random() * 0.12)
							b.TimePosition = 0
							b:Play()
						end
					end
				end
				spoken = last
			end
		end
		if choiceFrame.Visible and choiceId then
			local left = math.max(0, choiceEnds - os.clock())
			clock.Text = tostring(math.ceil(left))
			clock.TextColor3 = if left <= 5 then Color3.fromRGB(210, 80, 64) else THEME.brightGold
		end
	end)

	event.OnClientEvent:Connect(function(data: any)
		if data.op == "begin" then
			begin()
		elseif data.op == "shot" then
			shot(data)
		elseif data.op == "say" then
			say(data)
		elseif data.op == "choice" then
			choice(data)
		elseif data.op == "votes" and data.id == choiceId then
			for id, o in optionButtons do
				local names = (data.voters or {})[id]
				o.voters.Text = if names then table.concat(names, ", ") else ""
			end
		elseif data.op == "result" and data.id == choiceId then
			choiceId = nil
			paintOption(data.option)
			for id, o in optionButtons do
				if id ~= data.option then
					tween(o.button, 0.4, { TextTransparency = 0.7, BackgroundTransparency = 0.7 })
				end
			end
		elseif data.op == "end" then
			finish()
		end
	end)
end

CutscenePlayer.lastFrom = nil :: Vector3?

return CutscenePlayer
