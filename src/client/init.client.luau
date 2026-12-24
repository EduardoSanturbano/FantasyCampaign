-- Client entry point. The title screen (ReplicatedFirst/Title) shows while the game loads; then
-- the menu (Começar, then the character slots). A slot with a character goes to the tavern; an
-- empty one to the race screen, then the creator (its back arrow returns to the race screen;
-- picking the same race again keeps the look the player had built; confirming asks the name),
-- then the tavern lobby. The tavern's back arrow returns to the menu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local CharacterCreator = require(script.CharacterCreator)
local RaceSelect = require(script.RaceSelect)
local TavernScreen = require(script.TavernScreen)
local Audio = require(script.Audio)
local NamePrompt = require(script.NamePrompt)
local Menu = require(script.Menu)
local UiKit = require(script.UiKit)

local player = Players.LocalPlayer

local play: () -> ()

local function toTavern(cover: UiKit.Blackout)
	TavernScreen.Open(cover, play)
end

local function chooseRace(current: CharacterOptions.Appearance?)
	RaceSelect.Open(current and current.race, function(raceId, bodyType)
		local start = if current and current.race == raceId then current else CharacterOptions.Showcase(raceId, bodyType)
		CharacterCreator.Open(start, chooseRace, toTavern)
	end)
end

play = function()
	local choice, cover = Menu.Open()
	-- the creator's camera (or the tavern) needs the character
	if not player.Character then
		player.CharacterAdded:Wait()
	end
	if choice.creating then
		chooseRace(nil)
		cover.fadeOut()
	else
		-- characters saved before names existed get one now
		if choice.name == "" then
			cover.fadeOut()
			NamePrompt.Ask(nil)
			cover = UiKit.blackout(player:WaitForChild("PlayerGui"))
		end
		toTavern(cover)
	end
end

Audio.startMusic()
play()
