--!strict
-- Owns each player's character: spawns it from the player's saved appearance (never from
-- their Roblox avatar) and runs the server side of the character creator.
--
-- The rig type (R6) comes from Avatar Settings. The HumanoidDescription only carries the
-- torso and body colors (body part ids stay 0 for the classic block body). Face and facial
-- hair decals, hair and height are handled here, and a change only touches what it affects, so the
-- character doesn't flicker while the player edits it.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local TextService = game:GetService("TextService")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local ProfileStore = require(script.Parent.ProfileStore)
local AccessoryLibrary = require(script.Parent.AccessoryLibrary)

type Appearance = CharacterOptions.Appearance

type State = {
	appearance: Appearance,
	creating: boolean, -- true until the player has a finished character in the chosen slot
	canSave: boolean, -- false if loading failed, so we never overwrite data we couldn't read
	profile: ProfileStore.Profile,
	slot: number?, -- the character slot chosen on the slots screen (nil = still on the menu)
	applying: boolean,
	pending: Appearance?,
}

local LOOK_ATTRIBUTE = "LookAccessory"

local states: { [Player]: State } = {}
-- What is currently applied to each character, to apply only the differences.
local appliedLooks: { [Model]: Appearance } = setmetatable({}, { __mode = "k" }) :: any

local CharacterService = {}

local function colorOf(options: { CharacterOptions.ColorOption }, id: string): Color3
	local option = CharacterOptions.Find(options, id) or options[1]
	return option.color
end

local function assetIdOf(options: { CharacterOptions.StyleOption }, id: string): number
	local option = CharacterOptions.Find(options, id)
	return if option and option.assetId then option.assetId else 0
end

type BodyColors = { head: Color3, torso: Color3, arms: Color3, legs: Color3 }

local function bodyColorsOf(appearance: Appearance): BodyColors
	-- The outfit covers the body; whatever shows (hands, neck) is skin.
	local skin = colorOf(CharacterOptions.GetRace(appearance.race).skinTones, appearance.skinTone)
	return { head = skin, torso = skin, arms = skin, legs = skin }
end

function CharacterService.BuildDescription(appearance: Appearance): HumanoidDescription
	local colors = bodyColorsOf(appearance)
	local bodyType = CharacterOptions.Find(CharacterOptions.BodyTypes, appearance.bodyType)
		or CharacterOptions.BodyTypes[1]

	-- The face is drawn with our own decals (see applyFace), not a catalog face.
	local description = Instance.new("HumanoidDescription")
	description.Torso = bodyType.torsoAssetId
	description.HeadColor = colors.head
	description.TorsoColor = colors.torso
	description.LeftArmColor = colors.arms
	description.RightArmColor = colors.arms
	description.LeftLegColor = colors.legs
	description.RightLegColor = colors.legs
	return description
end

local RACE_ATTRIBUTE = "RacePart"

-- Recolors the body directly, without rebuilding anything. Race parts take the skin color
-- (elf ears) unless their template says Skin = false (dragonborn horns keep their own color).
local function paintBody(character: Model, appearance: Appearance)
	local colors = bodyColorsOf(appearance)
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and child:GetAttribute(RACE_ATTRIBUTE) and child:GetAttribute("Skin") ~= false then
			child.Color = colors.head
		end
	end
	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors.HeadColor3 = colors.head
		bodyColors.TorsoColor3 = colors.torso
		bodyColors.LeftArmColor3 = colors.arms
		bodyColors.RightArmColor3 = colors.arms
		bodyColors.LeftLegColor3 = colors.legs
		bodyColors.RightLegColor3 = colors.legs
	end
end

-- Hair and beard take the hair color as a flat color (texture removed), which is also
-- how the custom Blender hair will be colored.
local function tint(accessory: Accessory, color: Color3)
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

local function lookAccessories(character: Model): { Accessory }
	local result = {}
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child:GetAttribute(LOOK_ATTRIBUTE) then
			table.insert(result, child)
		end
	end
	return result
end

-- Hair and 3D beards are catalog accessories (placeholders until the Blender ones exist), both
-- tinted with the hair color. Decal beards are drawn by applyFace instead.
local function rebuildHair(character: Model, humanoid: Humanoid, appearance: Appearance)
	for _, accessory in lookAccessories(character) do
		accessory:Destroy()
	end
	local color = colorOf(CharacterOptions.ColorsFor(appearance.race, "hairColors"), appearance.hairColor)
	local picks = {
		CharacterOptions.Find(CharacterOptions.Hair, appearance.hair),
		CharacterOptions.Find(CharacterOptions.Beards, appearance.beard),
	}
	for _, option in picks do
		local assetId = option and option.assetId or 0
		if assetId ~= 0 then
			local accessory = AccessoryLibrary.Create(assetId, CharacterOptions.ScaleFor(appearance), option.fit)
			if accessory then
				accessory:SetAttribute(LOOK_ATTRIBUTE, true)
				tint(accessory, color)
				humanoid:AddAccessory(accessory)
			end
		end
	end
end

-- Face layers stacked on the front of the head, bottom to top.
local FACE_DECALS = { "FaceBase", "FaceIris", "FaceInk", "FacialHair", "RaceMarks" }

-- Decals on the Head itself get baked into the character's low-resolution texture
-- (sharp only once the camera enters the head). They live on a separate invisible
-- head-shaped shell welded over the Head instead, which renders at full resolution.
local FACE_SHELL = "FaceShell"
local SHELL_INFLATE = 1.01

local function faceShell(character: Model, head: BasePart): BasePart
	local shell = character:FindFirstChild(FACE_SHELL)
	if shell and shell:IsA("BasePart") then
		return shell
	end
	local headMesh = head:FindFirstChildOfClass("SpecialMesh")
	local part = Instance.new("Part")
	part.Name = FACE_SHELL
	part.Size = head.Size
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = head.CFrame
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = (if headMesh then headMesh.Scale else Vector3.new(1.25, 1.25, 1.25)) * SHELL_INFLATE
	mesh.Parent = part
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = character
	return part
end

local function faceDecal(shell: BasePart, name: string, zIndex: number): Decal
	local decal = shell:FindFirstChild(name)
	if not (decal and decal:IsA("Decal")) then
		decal = Instance.new("Decal")
		decal.Name = name
		decal.Face = Enum.NormalId.Front
		decal.ZIndex = zIndex
		decal.Parent = shell
	end
	return decal :: Decal
end

local function image(id: number?): string
	return if id and id ~= 0 then `rbxassetid://{id}` else ""
end

-- Draws the face (three layers, iris tinted with the eye color) and the facial hair
-- (tinted with the hair color) as decals on the head.
local function applyFace(character: Model, appearance: Appearance)
	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	-- Roblox's default face would show through our layers.
	local default = head:FindFirstChild("face")
	if default then
		default:Destroy()
	end
	local face = CharacterOptions.Find(CharacterOptions.Faces, appearance.face) or CharacterOptions.Faces[1]
	local beard = CharacterOptions.Find(CharacterOptions.Beards, appearance.beard)
	local layers = face.layers
	local shell = faceShell(character, head)
	local decals = {}
	for i, name in FACE_DECALS do
		local stale = head:FindFirstChild(name)
		if stale then
			stale:Destroy()
		end
		-- rebuilt every time: a glowing (PBR) decal can't be turned back into a plain one
		local old = shell:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		decals[name] = faceDecal(shell, name, i)
	end
	decals.FaceBase.Texture = image(layers and layers.base)
	decals.FaceIris.Texture = image(layers and layers.iris)
	decals.FaceIris.Color3 = colorOf(CharacterOptions.ColorsFor(appearance.race, "eyeColors"), appearance.eyeColor)
	decals.FaceInk.Texture = image(layers and layers.ink)
	decals.FacialHair.Texture = image(beard and beard.image)
	decals.FacialHair.Color3 = colorOf(CharacterOptions.ColorsFor(appearance.race, "hairColors"), appearance.hairColor)

	-- Glowing races: the iris and the race's marks are emissive decals. Game scripts can't set
	-- a decal's emissive mask, so the glowing versions are made in Studio
	-- (art/races/build_glow_decals.luau -> ServerStorage/GlowDecals) and cloned here; the
	-- runtime only tints them (Color3), and the glow takes that color.
	local race = CharacterOptions.GetRace(appearance.race)
	local glowDecals = game:GetService("ServerStorage"):FindFirstChild("GlowDecals")
	local function useGlow(name: string, templateName: string, color: Color3)
		local template = glowDecals and glowDecals:FindFirstChild(templateName)
		if not (template and template:IsA("Decal")) then
			return
		end
		local plain = decals[name]
		local glowing = template:Clone()
		glowing.Name = name
		glowing.Face = Enum.NormalId.Front
		glowing.ZIndex = plain.ZIndex
		glowing.Color3 = color
		plain:Destroy()
		glowing.Parent = shell
	end
	if race.glow then
		useGlow("FaceIris", `Iris_{face.id}`, decals.FaceIris.Color3)
		useGlow("RaceMarks", `Marks_{race.id}`, race.glow)
	end
end

-- Keeps the character in place while the creator is open.
local function setMovementLocked(humanoid: Humanoid, locked: boolean)
	humanoid.WalkSpeed = if locked then 0 else StarterPlayer.CharacterWalkSpeed
	humanoid.JumpPower = if locked then 0 else StarterPlayer.CharacterJumpPower
	humanoid.JumpHeight = if locked then 0 else StarterPlayer.CharacterJumpHeight
end

-- Swaps the torso shape for the body type directly (an R6 CharacterMesh), without rebuilding
-- the character, so the creator doesn't flicker.
local function setTorsoMesh(character: Model, appearance: Appearance)
	for _, child in character:GetChildren() do
		if child:IsA("CharacterMesh") and child.BodyPart == Enum.BodyPart.Torso then
			child:Destroy()
		end
	end
	local bodyType = CharacterOptions.Find(CharacterOptions.BodyTypes, appearance.bodyType)
	if bodyType and bodyType.torsoMeshId ~= 0 then
		local mesh = Instance.new("CharacterMesh")
		mesh.Name = "BodyTypeTorso"
		mesh.BodyPart = Enum.BodyPart.Torso
		mesh.MeshId = bodyType.torsoMeshId
		mesh.Parent = character
	end
end

local OUTFIT_ATTRIBUTE = "OutfitPiece"
local buildPortraits: (Player, any) -> ()

-- Colors the outfit pieces: the primary and secondary slots take the player's colors
-- (multiplied by each piece's Shade, so darker patches stay darker); everything else, and
-- "Default", keeps the color it was designed with.
local function paintOutfit(character: Model, appearance: Appearance)
	local chosen = {
		primary = CharacterOptions.Find(CharacterOptions.ClothColors, appearance.outfitPrimary),
		secondary = CharacterOptions.Find(CharacterOptions.ClothColors, appearance.outfitSecondary),
	}
	for _, piece in character:GetChildren() do
		if piece:IsA("BasePart") and piece:GetAttribute(OUTFIT_ATTRIBUTE) then
			local pick = chosen[piece:GetAttribute("Slot") :: string]
			local shade = piece:GetAttribute("Shade")
			if pick and typeof(shade) == "Color3" then
				piece.Color = Color3.new(
					math.min(pick.color.R * shade.R, 1),
					math.min(pick.color.G * shade.G, 1),
					math.min(pick.color.B * shade.B, 1)
				)
			else
				piece.Color = piece:GetAttribute("DefaultColor") or piece.Color
			end
		end
	end
end

-- Dresses the character in an outfit from ServerStorage/Outfits: each MeshPart is named after
-- the R6 part it belongs to and carries its "Offset" from that part. Pieces are scaled to the
-- character's current scale and welded, so later ScaleTo calls carry them along.
local function dressOutfit(character: Model, appearance: Appearance)
	for _, child in character:GetChildren() do
		if child:GetAttribute(OUTFIT_ATTRIBUTE) then
			child:Destroy()
		end
	end
	local outfits = game:GetService("ServerStorage"):FindFirstChild("Outfits")
	local outfit = outfits and outfits:FindFirstChild(appearance.outfit)
	if not outfit then
		return
	end
	local scale = character:GetScale()
	for _, template in outfit:GetChildren() do
		local part = character:FindFirstChild(template.Name)
		local offset = template:GetAttribute("Offset")
		if template:IsA("BasePart") and part and part:IsA("BasePart") and typeof(offset) == "CFrame" then
			local piece = template:Clone()
			piece.Name = "Outfit_" .. template.Name
			piece:SetAttribute(OUTFIT_ATTRIBUTE, true)
			piece.Size *= scale
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			piece.CFrame = part.CFrame * (offset - offset.Position + offset.Position * scale)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = piece
			weld.Parent = piece
			piece.Parent = character
		end
	end
end

-- Adds the race's own body parts (elf ears...) from ServerStorage/RaceParts/<race id>: MeshParts
-- named after the R6 part they belong to, with their "Offset" from it, like outfit pieces.
local function dressRace(character: Model, appearance: Appearance)
	for _, child in character:GetChildren() do
		if child:GetAttribute(RACE_ATTRIBUTE) then
			child:Destroy()
		end
	end
	local raceParts = game:GetService("ServerStorage"):FindFirstChild("RaceParts")
	local folder = raceParts and raceParts:FindFirstChild(appearance.race)
	if not folder then
		return
	end
	local scale = character:GetScale()
	for _, template in folder:GetChildren() do
		local part = character:FindFirstChild(template.Name)
		local offset = template:GetAttribute("Offset")
		if template:IsA("BasePart") and part and part:IsA("BasePart") and typeof(offset) == "CFrame" then
			local piece = template:Clone()
			piece.Name = "Race_" .. template.Name
			piece:SetAttribute(RACE_ATTRIBUTE, true)
			piece.Size *= scale
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			piece.CFrame = part.CFrame * (offset - offset.Position + offset.Position * scale)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = piece
			weld.Parent = piece
			piece.Parent = character
		end
	end
end

-- Brings the character from its applied look to `appearance`, touching only what changed.
local function applyLook(character: Model, humanoid: Humanoid, appearance: Appearance, locked: boolean)
	local previous = appliedLooks[character]
	local function changed(...: string): boolean
		if not previous then
			return true
		end
		for _, field in { ... } do
			if (previous :: any)[field] ~= (appearance :: any)[field] then
				return true
			end
		end
		return false
	end

	if changed("bodyType") then
		setTorsoMesh(character, appearance)
	end
	if changed("race") then
		dressRace(character, appearance)
	end
	if changed("race", "skinTone") then
		paintBody(character, appearance)
	end
	if changed("race", "face", "eyeColor", "beard", "hairColor") then
		applyFace(character, appearance)
	end

	if changed("race", "heightLevel") then
		-- Existing accessories scale along with the body.
		character:ScaleTo(CharacterOptions.ScaleFor(appearance))
		-- ScaleTo also scales walk speed and jump; height must not change movement.
		setMovementLocked(humanoid, locked)
	end

	if changed("outfit") then
		dressOutfit(character, appearance)
		paintOutfit(character, appearance)
	elseif changed("outfitPrimary", "outfitSecondary") then
		paintOutfit(character, appearance)
	end

	if changed("hair", "beard") then
		rebuildHair(character, humanoid, appearance)
	elseif changed("race", "hairColor") then
		local color = colorOf(CharacterOptions.ColorsFor(appearance.race, "hairColors"), appearance.hairColor)
		for _, accessory in lookAccessories(character) do
			tint(accessory, color)
		end
	end

	appliedLooks[character] = table.clone(appearance)
end

-- Applies the newest requested look. Requests can arrive faster than a rebuild finishes,
-- so only the most recent one is applied.
-- Figures for the race screen: one per race and body type, built with the same look code
-- as players (so they show exactly what the creator makes), published in
-- ReplicatedStorage/RaceShowcase/<race>_<bodyType> once all are ready. They are built in the
-- workspace (accessories and welds need it), out of sight, frozen, then moved.
local function buildShowcases()
	local stage = Instance.new("Folder")
	stage.Name = "RaceShowcaseBuild"
	stage.Parent = workspace
	local built = {}
	for i, race in CharacterOptions.Races do
		for j, bodyType in CharacterOptions.BodyTypes do
			local appearance = CharacterOptions.Showcase(race.id, bodyType.id)
			local ok, model = pcall(function()
				return Players:CreateHumanoidModelFromDescription(
					CharacterService.BuildDescription(appearance),
					Enum.HumanoidRigType.R6
				)
			end)
			if not ok then
				warn(`[CharacterService] Showcase {race.id}_{bodyType.id} failed: {model}`)
				continue
			end
			model.Name = `{race.id}_{bodyType.id}`
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
			root.Anchored = true
			model:PivotTo(CFrame.new(i * 12, -400, j * 12))
			model.Parent = stage
			local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			-- one broken look must not leave the race screen without figures
			local looked, err = pcall(applyLook, model, humanoid, appearance, true)
			if not looked then
				warn(`[CharacterService] Showcase {model.Name} look failed: {err}`)
			end
			table.insert(built, model)
		end
	end
	task.wait(0.5) -- let welds settle before freezing the pose
	local folder = Instance.new("Folder")
	folder.Name = "RaceShowcase"
	for _, model in built do
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
		model.Parent = folder
	end
	stage:Destroy()
	folder.Parent = ReplicatedStorage
end

local function processPending(player: Player, state: State)
	if state.applying then
		return
	end
	state.applying = true
	while state.pending do
		local appearance = state.pending :: Appearance
		state.pending = nil
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and humanoid and humanoid.Health > 0 then
			applyLook(character, humanoid, appearance, state.creating)
		end
	end
	state.applying = false
end

local function requestLook(player: Player, state: State, appearance: Appearance)
	state.pending = appearance
	task.spawn(processPending, player, state)
end

function CharacterService.Spawn(player: Player)
	local state = states[player]
	if not state or player.Parent ~= Players then
		return
	end
	player:LoadCharacterWithHumanoidDescription(CharacterService.BuildDescription(state.appearance))
end

-- True for anything on the character that isn't part of our look: the player's Roblox avatar
-- items (accessories, classic clothing, package body meshes) must never show up.
local function isForeignAppearance(child: Instance): boolean
	if child:IsA("Accessory") then
		return not child:GetAttribute(LOOK_ATTRIBUTE)
	elseif child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") then
		return true
	elseif child:IsA("CharacterMesh") then
		-- ours: the body-type torso (from the spawn description or swapped in by setTorsoMesh)
		if child.BodyPart ~= Enum.BodyPart.Torso then
			return true
		end
		for _, bodyType in CharacterOptions.BodyTypes do
			if bodyType.torsoMeshId ~= 0 and child.MeshId == bodyType.torsoMeshId then
				return false
			end
		end
		return true
	end
	return false
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	-- no Roblox name over the head: the game shows character names its own way
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local state = states[player]
	if not state then
		return
	end
	setMovementLocked(humanoid, state.creating)
	local function strip(child: Instance)
		if child.Parent == character and isForeignAppearance(child) then
			child:Destroy()
		end
	end
	for _, child in character:GetChildren() do
		strip(child)
	end
	character.ChildAdded:Connect(function(child)
		task.defer(strip, child)   -- after the engine finishes parenting it
	end)
	-- The spawn description already has the torso and colors at scale 1; mark them as
	-- applied so only height, face decals and hair are added.
	local base = table.clone(state.appearance)
	base.heightLevel = -1 -- always run ScaleTo on a fresh character
	base.hair = ""
	base.face = "" -- the spawned head still has Roblox's default face
	base.outfit = ""
	base.beard = ""
	appliedLooks[character] = base
	requestLook(player, state, state.pending or state.appearance)

	humanoid.Died:Once(function()
		task.wait(Players.RespawnTime)
		-- Only respawn if this is still the player's current character.
		if player.Character == character then
			CharacterService.Spawn(player)
		end
	end)
end

-- A slot's campaign (the story's progress, saved by the campaign place's CampaignStore under
-- Campaign_v1 / campaign_<userId>_<slot>) belongs to the character in it: a new character in the
-- slot starts the story from the beginning.
local function forgetCampaign(player: Player, slot: number)
	task.spawn(function()
		local ok, err = pcall(function()
			DataStoreService:GetDataStore("Campaign_v1"):RemoveAsync(`campaign_{player.UserId}_{slot}`)
		end)
		if not ok then
			warn(`[CharacterService] could not clear the campaign of slot {slot}: {err}`)
		end
	end)
end

-- Set by Start: in the campaign place, which slot each arriving player plays (from the teleport
-- data); nil in the lobby, where the menu picks it.
local slotForPlayer: ((Player, any) -> number?)? = nil

local function onPlayerAdded(player: Player)
	local loaded, profile = ProfileStore.Load(player)
	if player.Parent ~= Players then
		return
	end
	-- campaign place: the character arrives finished, from its slot (first filled slot when the
	-- player came in some other way, e.g. testing the place in Studio)
	local slot = if slotForPlayer then slotForPlayer(player, profile) else nil
	local saved = slot and profile.slots[slot]
	states[player] = {
		appearance = if saved then table.clone(saved) else CharacterOptions.Default(),
		-- lobby: nothing is played until a slot is chosen on the menu (ChooseSlot)
		creating = saved == nil,
		canSave = loaded,
		profile = profile,
		slot = if saved then slot else nil,
		applying = false,
		pending = nil,
	}
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	CharacterService.Spawn(player)
end

-- Writes the playing character into its slot of the profile and saves the profile.
local function saveSlot(player: Player, state: State)
	if not state.slot then
		return
	end
	state.profile.slots[state.slot] = table.clone(state.appearance)
	if state.canSave then
		ProfileStore.Save(player, state.profile)
	else
		warn(`[CharacterService] Not saving {player.Name}'s profile: their data failed to load.`)
	end
end

-- Portrait figures for the slots screen (see GetProfile).
buildPortraits = function(player: Player, state: State)
	local name = "SlotFigures_" .. player.UserId
	local old = workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Model")
	folder.Name = name
	folder.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	folder.Parent = workspace
	folder:AddPersistentPlayer(player)
	for i, slot in state.profile.slots do
		local figure = CharacterService.BuildFigure(slot, CFrame.new(-2000 - i * 20, 400, -2000), folder)
		if figure then
			figure.Name = "Slot" .. i
			task.wait(0.3) -- let accessories weld into place before freezing
			for _, part in figure:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = true
				end
			end
		end
	end
end

-- Back to the menu from the tavern: the slot is put down (the menu can pick it again) and the
-- character waits at the spawn, still.
function CharacterService.ReturnToMenu(player: Player)
	local state = states[player]
	if not state then
		return
	end
	state.slot = nil
	state.creating = true
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid then
		humanoid.Sit = false
		setMovementLocked(humanoid, true)
		local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
		task.defer(function()
			character:PivotTo(if spawn then spawn.CFrame * CFrame.new(0, 4, 0) else CFrame.new(0, 5, 0))
		end)
	end
end

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"

	local getProfile = Instance.new("RemoteFunction")
	getProfile.Name = "GetProfile"
	getProfile.Parent = folder

	local chooseSlot = Instance.new("RemoteFunction")
	chooseSlot.Name = "ChooseSlot"
	chooseSlot.Parent = folder

	local deleteSlot = Instance.new("RemoteFunction")
	deleteSlot.Name = "DeleteSlot"
	deleteSlot.Parent = folder

	local preview = Instance.new("RemoteEvent")
	preview.Name = "PreviewAppearance"
	preview.Parent = folder

	local confirm = Instance.new("RemoteFunction")
	confirm.Name = "ConfirmAppearance"
	confirm.Parent = folder

	local function waitForState(player: Player): State?
		-- The client may ask before the player's data has loaded.
		local deadline = os.clock() + 30
		while not states[player] and player.Parent == Players and os.clock() < deadline do
			task.wait(0.1)
		end
		return states[player]
	end

	-- The slots screen: what each slot holds, how many there are and how many are open. Each
	-- filled slot also gets a portrait figure (built with the look code, far from the map, only
	-- streamed to this player) in workspace/SlotFigures_<userId>/Slot<i>, which the menu clones
	-- into a ViewportFrame.
	getProfile.OnServerInvoke = function(player)
		local state = waitForState(player)
		if not state then
			return nil
		end
		task.spawn(buildPortraits, player, state)
		return {
			slots = ProfileStore.Summary(state.profile),
			maxSlots = ProfileStore.MAX_SLOTS,
			openSlots = ProfileStore.OPEN_SLOTS,
		}
	end

	-- Plays a slot: its character if it has one (then the tavern), else a new one (the creator).
	chooseSlot.OnServerInvoke = function(player, index)
		local state = waitForState(player)
		if not state or state.slot ~= nil or type(index) ~= "number" or index % 1 ~= 0 then
			return nil
		end
		if index < 1 or index > ProfileStore.OPEN_SLOTS then
			return nil
		end
		local saved = state.profile.slots[index]
		state.slot = index
		local portraits = workspace:FindFirstChild("SlotFigures_" .. player.UserId)
		if portraits then
			portraits:Destroy()
		end
		state.appearance = if saved then table.clone(saved) else CharacterOptions.Default()
		state.creating = saved == nil
		if not saved and state.canSave then
			forgetCampaign(player, index) -- a new character: its story starts over
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			setMovementLocked(humanoid, state.creating)
		end
		requestLook(player, state, state.appearance)
		return { creating = state.creating, appearance = state.appearance, name = state.appearance.name }
	end

	-- Deletes the character in a slot (only from the menu, before a slot is played).
	deleteSlot.OnServerInvoke = function(player, index)
		local state = waitForState(player)
		if not state or state.slot ~= nil or type(index) ~= "number" or not state.profile.slots[index] then
			return nil
		end
		state.profile.slots[index] = nil
		if state.canSave then
			ProfileStore.Save(player, state.profile)
			forgetCampaign(player, index)
		end
		local folder = workspace:FindFirstChild("SlotFigures_" .. player.UserId)
		local figure = folder and folder:FindFirstChild("Slot" .. index)
		if figure then
			figure:Destroy()
		end
		return ProfileStore.Summary(state.profile)
	end

	-- The character's name, asked when the look is confirmed (before ConfirmAppearance, so it can
	-- be cancelled): validated and passed through Roblox's text filter (others see it). A new
	-- character keeps it until confirmed; a finished one (saved before names) saves it now.
	-- Returns (true, name) or (false, reason).
	local setName = Instance.new("RemoteFunction")
	setName.Name = "SetCharacterName"
	setName.Parent = folder
	setName.OnServerInvoke = function(player, input)
		local state = states[player]
		if not state or not state.slot then
			return false, "noslot"
		end
		local name = CharacterOptions.CleanName(input)
		if not name then
			return false, "invalid"
		end
		local ok, filtered = pcall(function()
			local result = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
			return result:GetNonChatStringForBroadcastAsync()
		end)
		if not ok then
			return false, "unavailable"
		end
		if filtered ~= name then
			return false, "filtered"
		end
		state.appearance.name = name
		if not state.creating then
			saveSlot(player, state)
		end
		return true, name
	end

	preview.OnServerEvent:Connect(function(player, input)
		local state = states[player]
		if not state or not state.creating then
			return
		end
		requestLook(player, state, CharacterOptions.Sanitize(input))
	end)

	confirm.OnServerInvoke = function(player, input)
		local state = states[player]
		if not state or not state.creating or not state.slot then
			return false
		end
		local appearance = CharacterOptions.Sanitize(input)
		appearance.name = state.appearance.name -- only SetCharacterName changes the name
		appearance.nivel = state.appearance.nivel -- and only SetProgress the level and points
		appearance.pontos = state.appearance.pontos
		appearance.arma = state.appearance.arma -- and only SetWeapon the weapon
		state.appearance = appearance
		state.creating = false
		if state.canSave then
			saveSlot(player, state)
		else
			warn(`[CharacterService] Not saving {player.Name}'s appearance: their data failed to load.`)
		end
		requestLook(player, state, appearance)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			setMovementLocked(humanoid, false)
		end
		return true
	end

	folder.Parent = ReplicatedStorage
end

-- Builds a still figure (an NPC) with the same look code as players: an R6 model wearing
-- `appearance` (outfit, hair, face, race parts), placed with its root at `at`, inside `parent`
-- (which must be in the workspace: accessories and welds need it). The root is anchored; the
-- limbs keep their joints so callers can pose them. Returns nil if the build failed.
function CharacterService.BuildFigure(appearance: Appearance, at: CFrame, parent: Instance): Model?
	local look = CharacterOptions.Sanitize(appearance)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(CharacterService.BuildDescription(look), Enum.HumanoidRigType.R6)
	end)
	if not ok or not model then
		warn(`[CharacterService] Figure failed: {model}`)
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	model:PivotTo(at)
	model.Parent = parent
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local looked, err = pcall(applyLook, model, humanoid, look, true)
	if not looked then
		warn(`[CharacterService] Figure look failed: {err}`)
	end
	-- the scale changed the root's height around its pivot: put it back where it was asked
	model:PivotTo(at)
	return model
end

-- The character's level and spent points (shared/Progression), saved in its slot. Returns the
-- appearance with them (nil if the player has no character playing).
function CharacterService.SetProgress(player: Player, nivel: number, pontos: { [string]: number }): any
	local state = states[player]
	if not state or state.creating or not state.slot then
		return nil
	end
	state.appearance.nivel = nivel
	state.appearance.pontos = pontos
	saveSlot(player, state)
	return state.appearance
end

-- The weapon in the character's hand (shared/Equipment), saved in its slot.
function CharacterService.SetWeapon(player: Player, weapon: string): any
	local state = states[player]
	if not state or state.creating or not state.slot then
		return nil
	end
	state.appearance.arma = weapon
	saveSlot(player, state)
	return state.appearance
end

-- The name others see for the player: their character's name, or their Roblox display name
-- until they name it.
function CharacterService.GetName(player: Player): string
	local state = states[player]
	local name = state and state.appearance.name
	return if name and name ~= "" then name else player.DisplayName
end

-- The character slot the player is playing (nil while on the menu).
function CharacterService.GetSlot(player: Player): number?
	local state = states[player]
	return state and state.slot
end

-- Whether the player has a finished character (loaded and not in the creator): the tavern
-- only seats those.
function CharacterService.IsReady(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.slot ~= nil and not state.creating
end

-- The player's saved profile (read-only use: the campaign reads the slots).
function CharacterService.GetAppearance(player: Player): Appearance?
	local state = states[player]
	return if state and not state.creating then state.appearance else nil
end

-- `options.slotFor(player, profile)` turns on the campaign mode: no character creator showcases,
-- and each player plays the slot it returns.
function CharacterService.Start(options: { slotFor: ((Player, any) -> number?)? }?)
	slotForPlayer = options and options.slotFor
	-- We spawn characters ourselves so they never appear with the player's Roblox avatar.
	Players.CharacterAutoLoads = false
	-- Otherwise Roblox loads the player's own avatar (hats, shirts, body meshes) onto the
	-- character in the background, on top of the look we build.
	game:GetService("StarterPlayer").LoadCharacterAppearance = false
	createRemotes()
	if not slotForPlayer then
		task.spawn(buildShowcases)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return CharacterService
