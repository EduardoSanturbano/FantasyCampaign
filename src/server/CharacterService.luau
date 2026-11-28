--!strict
-- Owns each player's character: spawns it from the player's saved appearance (never from
-- their Roblox avatar) and runs the server side of the character creator.
-- The rig type (R6) comes from Avatar Settings; the classic blocky body comes from leaving
-- body part ids at 0 in the HumanoidDescription (except the body type's torso).
-- Hair color and height can't be expressed in a HumanoidDescription and are applied after.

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

local function assetString(options: { CharacterOptions.StyleOption }, id: string): string
	local option = CharacterOptions.Find(options, id)
	if option and option.assetId and option.assetId ~= 0 then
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
	local shirtColor = colorOf(CharacterOptions.ClothColors, appearance.shirtColor)
	local pantsColor = colorOf(CharacterOptions.ClothColors, appearance.pantsColor)
	local shirt = CharacterOptions.Find(CharacterOptions.Shirts, appearance.shirt) or CharacterOptions.Shirts[1]
	local armColor = if shirt.sleeves then shirtColor else skin
	local bodyType = CharacterOptions.Find(CharacterOptions.BodyTypes, appearance.bodyType)
		or CharacterOptions.BodyTypes[1]

	-- A fresh description: other body parts, clothing templates and animations stay at 0.
	local description = Instance.new("HumanoidDescription")
	description.Torso = bodyType.torsoAssetId
	description.HeadColor = skin
	description.TorsoColor = shirtColor
	description.LeftArmColor = armColor
	description.RightArmColor = armColor
	description.LeftLegColor = pantsColor
	description.RightLegColor = pantsColor

	local face = CharacterOptions.Find(CharacterOptions.Faces, appearance.face) or CharacterOptions.Faces[1]
	description.Face = face.assetId or 0
	description.HairAccessory = assetString(CharacterOptions.Hair, appearance.hair)
	description.FaceAccessory = assetString(CharacterOptions.Beards, appearance.beard)
	return description
end

-- Hair and beard take the chosen hair color as a flat color (texture removed), which is
-- also how the custom Blender hair will be colored.
local function tintAccessory(accessory: Accessory, color: Color3)
	if accessory.AccessoryType ~= Enum.AccessoryType.Hair and accessory.AccessoryType ~= Enum.AccessoryType.Face then
		return
	end
	local handle = accessory:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		handle.Color = color
		local mesh = handle:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.TextureId = ""
		elseif handle:IsA("MeshPart") then
			handle.TextureID = ""
		end
	end
end

-- Keeps the character in place while the creator is open.
local function setMovementLocked(humanoid: Humanoid, locked: boolean)
	local StarterPlayer = game:GetService("StarterPlayer")
	humanoid.WalkSpeed = if locked then 0 else StarterPlayer.CharacterWalkSpeed
	humanoid.JumpPower = if locked then 0 else StarterPlayer.CharacterJumpPower
	humanoid.JumpHeight = if locked then 0 else StarterPlayer.CharacterJumpHeight
end

local function expectedAccessoryCount(appearance: Appearance): number
	local count = 0
	if assetString(CharacterOptions.Hair, appearance.hair) ~= "" then
		count += 1
	end
	if assetString(CharacterOptions.Beards, appearance.beard) ~= "" then
		count += 1
	end
	return count
end

-- Applies what the HumanoidDescription can't: hair color and height.
local function finishLook(character: Model, appearance: Appearance, locked: boolean)
	local hairColor = colorOf(CharacterOptions.HairColors, appearance.hairColor)
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") then
			tintAccessory(child, hairColor)
		end
	end
	character:ScaleTo(CharacterOptions.ScaleFor(appearance.height))
	-- ScaleTo also scales walk speed and jump; height must not change movement.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		setMovementLocked(humanoid, locked)
	end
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
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and humanoid then
			-- Accessories attach at the current scale, so rebuild at scale 1 then rescale.
			character:ScaleTo(1)
			local ok, err = pcall(humanoid.ApplyDescription, humanoid, CharacterService.BuildDescription(appearance))
			if not ok then
				warn(`[CharacterService] ApplyDescription failed for {player.Name}: {err}`)
			end
			finishLook(character, appearance, state.creating)
		end
	end
	state.applying = false
end

local function countAccessories(character: Model): number
	local count = 0
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") then
			count += 1
		end
	end
	return count
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local state = states[player]
	if not state then
		return
	end
	setMovementLocked(humanoid, state.creating)
	task.spawn(function()
		-- Accessories arrive after the character; color and scale must wait for them.
		local expected = expectedAccessoryCount(state.appearance)
		local deadline = os.clock() + 10
		while countAccessories(character) < expected and os.clock() < deadline do
			task.wait(0.1)
		end
		-- Skip if a preview is already restyling this character.
		if player.Character == character and not state.applying then
			finishLook(character, state.appearance, state.creating)
		end
	end)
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
		-- In Studio the creator always opens (prefilled with the saved look) for testing.
		creating = saved == nil or game:GetService("RunService"):IsStudio(),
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
