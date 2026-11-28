--!strict
-- Spawns every player's character from a HumanoidDescription built on the server.
-- The rig type (R6) comes from Avatar Settings; this module controls the look:
-- body part meshes are stripped so everyone has the classic blocky body.
-- The character customization feature will plug in here by changing BuildDescription.

local Players = game:GetService("Players")

local CharacterService = {}

-- Body part slots that change the R6 silhouette (packages, bundles). 0 = classic block.
local BODY_PART_FIELDS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

local baseDescriptions: { [Player]: HumanoidDescription } = {}

local function fetchAvatarDescription(player: Player): HumanoidDescription
	-- Studio test players have non-positive UserIds and no web avatar.
	if player.UserId > 0 then
		local ok, result = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, player.UserId)
		if ok then
			return result
		end
		warn(`[CharacterService] Could not load avatar for {player.Name}: {result}`)
	end
	return Instance.new("HumanoidDescription")
end

function CharacterService.BuildDescription(player: Player): HumanoidDescription
	local base = baseDescriptions[player]
	if not base then
		base = fetchAvatarDescription(player)
		baseDescriptions[player] = base
	end

	local description = base:Clone()
	for _, field in BODY_PART_FIELDS do
		(description :: any)[field] = 0
	end
	return description
end

function CharacterService.Spawn(player: Player)
	if player.Parent ~= Players then
		return
	end
	player:LoadCharacterWithHumanoidDescription(CharacterService.BuildDescription(player))
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		task.wait(Players.RespawnTime)
		-- Only respawn if this is still the player's current character.
		if player.Character == character then
			CharacterService.Spawn(player)
		end
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	CharacterService.Spawn(player)
end

function CharacterService.Start()
	-- We spawn characters ourselves so they never appear with the unfiltered avatar first.
	Players.CharacterAutoLoads = false

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		baseDescriptions[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return CharacterService
