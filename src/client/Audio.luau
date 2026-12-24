--!strict
-- Background music and UI sounds for this place (the lobby). Free Creator Store audio from
-- official distributors (DistrokidOfficial); the click is a short wooden UI sound.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Audio = {}

-- Played in turn, looping the list: calm instrumental tavern music.
local PLAYLIST = {
	117317104791371, -- The Bard Who Never Left the Tavern
	138384771239589, -- Cozy Tavern Ambience VII
}
local MUSIC_VOLUME = 0.2
local CLICK = 82714919253928 -- UI wood_click
local CLICK_VOLUME = 0.6

local started = false

function Audio.startMusic()
	if started then
		return
	end
	started = true
	local music = Instance.new("Sound")
	music.Name = "Music"
	music.Volume = 0
	music.Parent = SoundService
	task.spawn(function()
		local i = 1
		while music.Parent do
			music.SoundId = "rbxassetid://" .. PLAYLIST[i]
			music.TimePosition = 0
			music:Play()
			TweenService:Create(music, TweenInfo.new(3), { Volume = MUSIC_VOLUME }):Play()
			music.Ended:Wait()
			music.Volume = 0
			i = i % #PLAYLIST + 1
		end
	end)
end

local click: Sound? = nil
function Audio.click()
	if not click then
		local s = Instance.new("Sound")
		s.Name = "Click"
		s.SoundId = "rbxassetid://" .. CLICK
		s.Volume = CLICK_VOLUME
		s.Parent = SoundService
		click = s
	end
	SoundService:PlayLocalSound(click :: Sound)
end

return Audio
