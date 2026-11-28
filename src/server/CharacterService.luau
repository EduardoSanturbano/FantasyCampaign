--!strict
-- Owns each player's character: spawns it from the player's saved appearance (never from
-- their Roblox avatar) and runs the server side of the character creator.
-- The rig type (R6) comes from Avatar Settings; the classic blocky body comes from leaving
-- every body part id at 0 in the HumanoidDescription.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local AppearanceStore = require(script.Parent.AppearanceStore)

type Appearance = CharacterOptions.Appearance

type State = {
	appearance: Appearance,
	creating: boolean, -- true while the player is in the character creator
	canSave: boolean, -- false if loading failed, so we never overwrite data we couldn't read
	applying: boolean,
	pendingPreview: Appearance?,
}

local states: { [Player]: State } = {}

local CharacterService = {}

local function assetString(options: { CharacterOptions.AssetOption }, id: string): string
	local option = CharacterOptions.Find(options, id)
	if option and option.assetId ~= 0 then
		return tostring(option.assetId)
	end
	return ""
end

local function colorOf(options: { CharacterOptions.ColorOption }, id: string): Color3
	local option = CharacterOptions.Find(options, id) or options[1]
	return option.color
end

function CharacterService.BuildDescription(appearance: Appearance): HumanoidDescription
	local race = CharacterOptions.GetRace(appearance.race)
	local skin = colorOf(race.skinTones, appearance.skinTone)
	local tunic = colorOf(CharacterOptions.TunicColors, appearance.tunic)
	local trousers = colorOf(CharacterOptions.TrousersColors, appearance.trousers)

	-- A fresh description: body parts, clothing templates and animations all stay at 0.
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = skin
	description.TorsoColor = tunic
	description.LeftArmColor = tunic
	description.RightArmColor = tunic
	description.LeftLegColor = trousers
	description.RightLegColor = trousers

	local face = CharacterOptions.Find(CharacterOptions.Faces, appearance.face) or CharacterOptions.Faces[1]
	description.Face = face.assetId
	description.HairAccessory = assetString(CharacterOptions.Hair, appearance.hair)
	description.FaceAccessory = assetString(CharacterOptions.Beards, appearance.beard)
	description.HatAccessory = assetString(CharacterOptions.Headwear, appearance.headwear)
	description.BackAccessory = assetString(CharacterOptions.Capes, appearance.cape)
	return description
end

function CharacterService.Spawn(player: Player)
	local state = states[player]
	if not state or player.Parent ~= Players then
		return
	end
	player:LoadCharacterWithHumanoidDescription(CharacterService.BuildDescription(state.appearance))
end

-- Applies the latest preview to the live character. Clicks can arrive faster than
-- ApplyDescription finishes, so only the most recent request is applied.
local function applyPreview(player: Player, state: State)
	if state.applying then
		return
	end
	state.applying = true
	while state.pendingPreview do
		local appearance = state.pendingPreview :: Appearance
		state.pendingPreview = nil
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local ok, err = pcall(humanoid.ApplyDescription, humanoid, CharacterService.BuildDescription(appearance))
			if not ok then
				warn(`[CharacterService] ApplyDescription failed for {player.Name}: {err}`)
			end
		end
	end
	state.applying = false
end

-- Keeps the character in place while the creator is open.
local function setMovementLocked(humanoid: Humanoid, locked: boolean)
	local StarterPlayer = game:GetService("StarterPlayer")
	humanoid.WalkSpeed = if locked then 0 else StarterPlayer.CharacterWalkSpeed
	humanoid.JumpPower = if locked then 0 else StarterPlayer.CharacterJumpPower
	humanoid.JumpHeight = if locked then 0 else StarterPlayer.CharacterJumpHeight
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local state = states[player]
	if state and state.creating then
		setMovementLocked(humanoid, true)
	end
	humanoid.Died:Once(function()
		task.wait(Players.RespawnTime)
		-- Only respawn if this is still the player's current character.
		if player.Character == character then
			CharacterService.Spawn(player)
		end
	end)
end

local function onPlayerAdded(player: Player)
	local loaded, saved = AppearanceStore.Load(player)
	if player.Parent ~= Players then
		return
	end
	states[player] = {
		appearance = saved or CharacterOptions.Default(),
		creating = saved == nil,
		canSave = loaded,
		applying = false,
		pendingPreview = nil,
	}
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	CharacterService.Spawn(player)
end

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"

	local getState = Instance.new("RemoteFunction")
	getState.Name = "GetCreatorState"
	getState.Parent = folder

	local preview = Instance.new("RemoteEvent")
	preview.Name = "PreviewAppearance"
	preview.Parent = folder

	local confirm = Instance.new("RemoteFunction")
	confirm.Name = "ConfirmAppearance"
	confirm.Parent = folder

	getState.OnServerInvoke = function(player)
		-- The client may ask before the player's data has loaded.
		local deadline = os.clock() + 30
		while not states[player] and player.Parent == Players and os.clock() < deadline do
			task.wait(0.1)
		end
		local state = states[player]
		if not state then
			return nil
		end
		return { appearance = state.appearance, creating = state.creating }
	end

	preview.OnServerEvent:Connect(function(player, input)
		local state = states[player]
		if not state or not state.creating then
			return
		end
		state.pendingPreview = CharacterOptions.Sanitize(input)
		task.spawn(applyPreview, player, state)
	end)

	confirm.OnServerInvoke = function(player, input)
		local state = states[player]
		if not state or not state.creating then
			return false
		end
		local appearance = CharacterOptions.Sanitize(input)
		state.appearance = appearance
		state.creating = false
		if state.canSave then
			AppearanceStore.Save(player, appearance)
		else
			warn(`[CharacterService] Not saving {player.Name}'s appearance: their data failed to load.`)
		end
		state.pendingPreview = appearance
		task.spawn(applyPreview, player, state)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			setMovementLocked(humanoid, false)
		end
		return true
	end

	folder.Parent = ReplicatedStorage
end

function CharacterService.Start()
	-- We spawn characters ourselves so they never appear with the player's Roblox avatar.
	Players.CharacterAutoLoads = false
	createRemotes()

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return CharacterService
