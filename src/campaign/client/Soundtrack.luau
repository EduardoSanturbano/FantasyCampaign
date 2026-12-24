--!strict
-- The campaign's music, one for each place (docs/DESIGN.md, "Trilha sonora"). Every half second
-- it looks at where the party is: in a fight (CombatView), on the travel board (TravelView), or
-- else at the scene nearest the camera (the scenes are built far apart: server/*Scene). When the
-- place changes, the old music fades out and the new one fades in. The tavern's playlist and the
-- crowd's murmur (client/TavernLife) are only heard in the tavern. Both play in the SoundGroup
-- SoundService/Background, which the dialogue (CutscenePlayer) lowers while someone talks.
-- All tracks are free Creator Store audio from official distributors (APM, DistroKid).

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local CombatView = require(script.Parent.CombatView)
local TravelView = require(script.Parent.TravelView)

local Soundtrack = {}

local VOLUME = 0.32
local MIX = 0.6 -- all the music, against the voices and the world (every volume here is scaled by it)
local FADE = 2.5
local CROWD_VOLUME = 0.6 -- client/TavernLife's murmur, in the tavern (its own volume)

-- each place's music: a list played in turn (looping), with its own volume if it needs one
type Place = { tracks: { number }, volume: number? }
local PLACES: { [string]: Place } = {
	taverna = { tracks = { 117317104791371, 138384771239589 } }, -- The Bard Who Never Left the Tavern, Cozy Tavern Ambience VII
	tabuleiro = { tracks = { 1846124410, 107944726678769 } }, -- Chominciamento (Italy ca. 1400), Willow's Grove
	acampamento = { tracks = { 140171777982083 } }, -- The Campfire's Secret
	brumavale = { tracks = { 9042042278 }, volume = 0.4 }, -- Watercolours (mist, drones)
	cripta = { tracks = { 71207032544256 } }, -- Catacombs
	khazdorun = { tracks = { 9045749841 } }, -- In the Hall of the Mountain King
	ninho = { tracks = { 1843821342 }, volume = 0.36 }, -- Tension Repeat Drones
	elarin = { tracks = { 134740061953608 } }, -- Magical Elven Forest
	torre = { tracks = { 91938431576046 } }, -- Cathedral
	-- the fights
	luta = { tracks = { 137177134668386 }, volume = 0.26 }, -- Medieval Battle Blaze (the field)
	luta_cripta = { tracks = { 9043602056 }, volume = 0.26 }, -- Ghost Ship
	luta_mina = { tracks = { 107569496460725 }, volume = 0.26 }, -- Clash of Ancient Shields
	luta_ninho = { tracks = { 1835323368 }, volume = 0.26 }, -- Villain's Lair
	luta_torre = { tracks = { 135339179182074 }, volume = 0.28 }, -- The Last Guardian's Oath
}

-- where each scene is built (server: Tavern, TravelBoard, Camp, CombatArena, the chapters' scenes
-- and their fight rooms); `fight` is the music when a fight happens there
local SPOTS: { { at: Vector3, place: string, fight: string } } = {
	{ at = Vector3.new(0, 40, 0), place = "taverna", fight = "luta" },
	{ at = Vector3.new(0, 40, 420), place = "tabuleiro", fight = "luta" },
	{ at = Vector3.new(0, 40, 1100), place = "acampamento", fight = "luta" },
	{ at = Vector3.new(0, 40, -700), place = "luta", fight = "luta" },
	{ at = Vector3.new(700, 40, 700), place = "luta", fight = "luta" }, -- the snowy pass
	{ at = Vector3.new(0, 40, -1400), place = "torre", fight = "luta_cripta" }, -- the grey road
	{ at = Vector3.new(1400, 40, 1300), place = "elarin", fight = "luta" },
	{ at = Vector3.new(700, 40, 0), place = "brumavale", fight = "luta" },
	{ at = Vector3.new(700, 40, -500), place = "cripta", fight = "luta_cripta" },
	{ at = Vector3.new(-700, 40, 0), place = "khazdorun", fight = "luta_mina" },
	{ at = Vector3.new(-700, 40, -500), place = "khazdorun", fight = "luta_mina" },
	{ at = Vector3.new(-700, 40, -800), place = "khazdorun", fight = "luta_mina" },
	{ at = Vector3.new(1400, 40, 0), place = "ninho", fight = "luta_ninho" },
	{ at = Vector3.new(1400, 40, -800), place = "ninho", fight = "luta_ninho" },
	{ at = Vector3.new(1400, 40, 600), place = "elarin", fight = "luta" },
	{ at = Vector3.new(-1400, 40, 0), place = "torre", fight = "luta_torre" },
	{ at = Vector3.new(-1400, 40, -500), place = "torre", fight = "luta_torre" },
}

local function nearest(pos: Vector3)
	local best, bestD = SPOTS[1], math.huge
	for _, s in SPOTS do
		local d = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(s.at.X, 0, s.at.Z)).Magnitude
		if d < bestD then
			best, bestD = s, d
		end
	end
	return best
end

-- the place the party is in now
function Soundtrack.Where(): string
	local camera = workspace.CurrentCamera
	local spot = nearest(camera.CFrame.Position)
	if CombatView.active then
		return spot.fight
	end
	if TravelView.active and not TravelView.suspended then
		return "tabuleiro"
	end
	return spot.place
end

-- the group the background sounds play in (the dialogue lowers its volume)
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

local current: string? = nil
local playing: Sound? = nil
local turn = 0 -- bumps when the place changes (stops the old playlist's loop)

local function fadeOut(s: Sound)
	local tween = TweenService:Create(s, TweenInfo.new(FADE), { Volume = 0 })
	tween.Completed:Connect(function()
		s:Destroy()
	end)
	tween:Play()
end

local function play(name: string)
	turn += 1
	local mine = turn
	if playing then
		fadeOut(playing)
		playing = nil
	end
	local place = PLACES[name]
	if not place then
		return
	end
	local s = Instance.new("Sound")
	s.Name = "Music"
	s.Volume = 0
	s.SoundGroup = background()
	s.Parent = SoundService
	playing = s
	task.spawn(function()
		local i = 1
		while turn == mine and s.Parent do
			s.SoundId = "rbxassetid://" .. place.tracks[i]
			s.TimePosition = 0
			s:Play()
			TweenService:Create(s, TweenInfo.new(FADE), { Volume = (place.volume or VOLUME) * MIX }):Play()
			s.Ended:Wait()
			i = i % #place.tracks + 1
		end
	end)
end

-- the crowd's murmur (made by TavernLife once, looping forever): heard only in the tavern
local function crowdTo(on: boolean)
	local crowd = SoundService:FindFirstChild("Crowd")
	if crowd and crowd:IsA("Sound") then
		crowd.SoundGroup = background()
		TweenService:Create(crowd, TweenInfo.new(FADE), { Volume = if on then CROWD_VOLUME else 0 }):Play()
	end
end

local started = false
function Soundtrack.Start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			local where = Soundtrack.Where()
			if where ~= current then
				current = where
				play(where)
			end
			crowdTo(where == "taverna")
			task.wait(0.5)
		end
	end)
end

return Soundtrack
