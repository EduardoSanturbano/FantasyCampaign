--!strict
-- Owns each player's character: spawns it from the player's saved appearance (never from
-- their Roblox avatar) and runs the server side of the character creator.
--
-- The rig type (R6) comes from Avatar Settings. The HumanoidDescription only carries the
-- torso and body colors (body part ids stay 0 for the classic block body). Face and facial
-- hair decals, hair and height are handled here, and a change only touches what it affects, so the
-- character doesn't flicker while the player edits it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local CharacterOptions = require(ReplicatedStorage.Shared.CharacterOptions)
local AppearanceStore = require(script.Parent.AppearanceStore)
local AccessoryLibrary = require(script.Parent.AccessoryLibrary)

type Appearance = CharacterOptions.Appearance

type State = {
	appearance: Appearance,
	creating: boolean, -- true while the player is in the character creator
	canSave: boolean, -- false if loading failed, so we never overwrite data we couldn't read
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

-- Recolors the body directly, without rebuilding anything. Race parts (elf ears...) are skin.
local function paintBody(character: Model, appearance: Appearance)
	local colors = bodyColorsOf(appearance)
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and child:GetAttribute(RACE_ATTRIBUTE) then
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

local function rebuildHair(character: Model, humanoid: Humanoid, appearance: Appearance)
	for _, accessory in lookAccessories(character) do
		accessory:Destroy()
	end
	local assetId = assetIdOf(CharacterOptions.Hair, appearance.hair)
	if assetId ~= 0 then
		local accessory = AccessoryLibrary.Create(assetId, CharacterOptions.ScaleFor(appearance))
		if accessory then
			accessory:SetAttribute(LOOK_ATTRIBUTE, true)
			tint(accessory, colorOf(CharacterOptions.ColorsFor(appearance.race, "hairColors"), appearance.hairColor))
			humanoid:AddAccessory(accessory)
		end
	end
end

-- Face layers stacked on the front of the head, bottom to top.
local FACE_DECALS = { "FaceBase", "FaceIris", "FaceInk", "FacialHair" }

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
		decals[name] = faceDecal(shell, name, i)
	end
	decals.FaceBase.Texture = image(layers and layers.base)
	decals.FaceIris.Texture = image(layers and layers.iris)
	decals.FaceIris.Color3 = colorOf(CharacterOptions.ColorsFor(appearance.race, "eyeColors"), appearance.eyeColor)
	decals.FaceInk.Texture = image(layers and layers.ink)
	decals.FacialHair.Texture = image(beard and beard.image)
	decals.FacialHair.Color3 = colorOf(CharacterOptions.ColorsFor(appearance.race, "hairColors"), appearance.hairColor)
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

	if changed("hair") then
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
			applyLook(model, humanoid, appearance, true)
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

local function onPlayerAdded(player: Player)
	local loaded, saved = AppearanceStore.Load(player)
	if player.Parent ~= Players then
		return
	end
	states[player] = {
		appearance = saved or CharacterOptions.Default(),
		-- In Studio the creator always opens, starting from the default look, for testing.
		creating = saved == nil or RunService:IsStudio(),
		canSave = loaded,
		applying = false,
		pending = nil,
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
		-- New characters always start from the default look.
		local start = if RunService:IsStudio() then CharacterOptions.Default() else state.appearance
		return { appearance = start, creating = state.creating }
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
		requestLook(player, state, appearance)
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
	-- Otherwise Roblox loads the player's own avatar (hats, shirts, body meshes) onto the
	-- character in the background, on top of the look we build.
	game:GetService("StarterPlayer").LoadCharacterAppearance = false
	createRemotes()
	task.spawn(buildShowcases)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return CharacterService
