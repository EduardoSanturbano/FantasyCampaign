-- Client entry point. A new character goes through the race screen, then the creator; the
-- creator's back arrow returns to the race screen. Picking the same race again keeps the
-- look the player had built; another race starts from that race's showcase look.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local CharacterCreator = require(script.CharacterCreator)
local RaceSelect = require(script.RaceSelect)

local player = Players.LocalPlayer
local getState = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GetCreatorState") :: RemoteFunction

local function chooseRace(current: CharacterOptions.Appearance?)
	RaceSelect.Open(current and current.race, function(raceId, bodyType)
		local start = if current and current.race == raceId then current else CharacterOptions.Showcase(raceId, bodyType)
		CharacterCreator.Open(start, chooseRace)
	end)
end

local state = getState:InvokeServer()
if state and state.creating then
	-- Wait for the first character so the creator's camera has something to look at.
	if not player.Character then
		player.CharacterAdded:Wait()
	end
	chooseRace(nil)
end
