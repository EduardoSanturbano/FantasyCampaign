--!strict
-- The grey hoods (the road's bandits, docs/HISTORIA.md): built with the players' look code in
-- plain dark clothes, then dressed with their own pieces (art/npc/bandits.py, imported into
-- ServerStorage/NpcParts/Bandits by art/npc/import_bandits.luau): the grey hood with the bell
-- and the mantle for all of them, and the weapon that makes the kind: a short sword (Bandido) or
-- a bow and quiver (Arqueiro). Two generic models; their faces and skin vary.

local ServerStorage = game:GetService("ServerStorage")

local CombatRules = require(game:GetService("ReplicatedStorage").Shared.CombatRules)

local Enemies = {}

local SKINS = { "Fair", "Olive", "Tan", "Brown", "Pale" }
local FACES = { "M_Stoic", "M_Resolute", "M_Broad", "M_Keen" }
local OUTFITS = { "M1_Worker", "M3_Veteran", "M5_Woodcutter" }
local CLOTH = { "Black", "Slate", "DarkLeather", "Ash" }

-- what each kind of enemy wears, by its weapon (CombatRules.ENEMIES): pieces from the grey hoods'
-- gear (NpcParts/Bandits) and from the weapons (NpcParts/Weapons)
local WEAR = {
	Sword = { "Hood", "Mantle", "Sword" },
	Bow = { "Hood", "Mantle", "Quiver", "Bow" },
	Robe = { "Hood", "Mantle" },
	Hammer = { "Martelo" }, -- the dwarves' war hammer
	ElfBow = { "Arco", "Quiver" }, -- the elves' recurve bow and a quiver
}

function Enemies.Look(rng: Random, kind: string?): any
	if kind == "padre" then
		return Enemies.PRIEST
	elseif kind == "thrain" then
		return Enemies.THRAIN
	elseif kind == "arauto" then
		return Enemies.HERALD
	elseif kind == "elfo_tomado" then
		-- an elf of Elarin taken by the Ash: the hunter's clothes gone grey
		return {
			race = "Elf",
			bodyType = "Masculine",
			skinTone = "ElfPale",
			face = "M_Keen",
			eyeColor = "Pale",
			hair = "BlondStraight",
			hairColor = "Gray",
			beard = "None",
			outfit = "M2_Shepherd",
			outfitPrimary = "Ash",
			outfitSecondary = "Slate",
		}
	elseif kind == "anao_tomado" then
		-- a dwarf of the hold taken by the Ash: grey, pale-eyed, a miner's clothes
		return {
			race = "Dwarf",
			bodyType = "Masculine",
			skinTone = "DwarfFair",
			face = "M_Broad",
			eyeColor = "Pale",
			hair = "Messy",
			hairColor = "Gray",
			beard = if rng:NextNumber() < 0.5 then "BraidedBeard" else "None",
			outfit = "M1_Worker",
			outfitPrimary = "Ash",
			outfitSecondary = "Slate",
		}
	elseif kind == "tomado" then
		-- a townsman taken by the Ash: grey, pale-eyed, in his everyday clothes
		return {
			race = "Human",
			bodyType = "Masculine",
			skinTone = "Pale",
			face = FACES[rng:NextInteger(1, #FACES)],
			eyeColor = "Pale",
			hair = "Messy",
			hairColor = "Gray",
			beard = "None",
			outfit = OUTFITS[rng:NextInteger(1, #OUTFITS)],
			outfitPrimary = "Ash",
			outfitSecondary = "Slate",
		}
	end
	return {
		race = "Human",
		bodyType = "Masculine",
		skinTone = SKINS[rng:NextInteger(1, #SKINS)],
		face = FACES[rng:NextInteger(1, #FACES)],
		eyeColor = "Black",
		hair = "None",
		beard = "None",
		outfit = OUTFITS[rng:NextInteger(1, #OUTFITS)],
		outfitPrimary = CLOTH[rng:NextInteger(1, #CLOTH)],
		outfitSecondary = "Black",
	}
end

-- Father Anselmo, the priest of Brumavale: kind face, black cassock, grey hair
Enemies.PRIEST = {
	race = "Human",
	bodyType = "Masculine",
	skinTone = "Fair",
	face = "M_Wanderer",
	eyeColor = "DeadBlue",
	hair = "Cropped",
	hairColor = "Gray",
	beard = "None",
	outfit = "M4_Pilgrim",
	outfitPrimary = "Black",
	outfitSecondary = "Black",
}

-- The Grey Herald: no face of its own (a pale, still one), grey robes under the grey hood
Enemies.HERALD = {
	race = "Human",
	bodyType = "Masculine",
	skinTone = "Pale",
	face = "M_Stoic",
	eyeColor = "Pale",
	hair = "None",
	beard = "None",
	outfit = "M4_Pilgrim",
	outfitPrimary = "Ash",
	outfitSecondary = "Ash",
}

-- Councillor Thrain of Khaz-Dorun, taken by the Ash: a grey-bearded dwarf in black and slate
Enemies.THRAIN = {
	race = "Dwarf",
	bodyType = "Masculine",
	skinTone = "DwarfFair",
	face = "M_Stoic",
	eyeColor = "Pale",
	hair = "Cropped",
	hairColor = "Gray",
	beard = "BraidedBeard",
	outfit = "M3_Veteran",
	outfitPrimary = "Black",
	outfitSecondary = "Slate",
}

-- Beasts are not built with the players' look code: the Ash's wolf (art/npc/lobo.py, imported into
-- ServerStorage/NpcParts/Lobo by art/npc/import_lobo.luau) is a body of ten limbs on joints, moved
-- by client/WolfAnims. Like a figure, it has a HumanoidRootPart 3 studs over its feet (invisible,
-- anchored) and a Head (invisible, at the skull).
Enemies.BEASTS = { lobo = true }
-- limb = { the limb it hangs from, the joint in the standing wolf's space (feet at 0, facing -Z) }.
-- F/T front and back legs, E/D its two sides, 2 the paw's half
local WOLF: { { any } } = {
	{ "Corpo", nil, Vector3.new(0, 2.5, 0.2) },
	{ "Cabeca", "Corpo", Vector3.new(0, 3.05, -1.75) },
	{ "Boca", "Cabeca", Vector3.new(0, 3.3, -3.0) },
	{ "Cauda", "Corpo", Vector3.new(0, 2.7, 2.1) },
	{ "FE", "Corpo", Vector3.new(0.55, 2.6, -1.25) },
	{ "FE2", "FE", Vector3.new(0.6, 1.25, -1.1) },
	{ "FD", "Corpo", Vector3.new(-0.55, 2.6, -1.25) },
	{ "FD2", "FD", Vector3.new(-0.6, 1.25, -1.1) },
	{ "TE", "Corpo", Vector3.new(0.5, 2.6, 1.55) },
	{ "TE2", "TE", Vector3.new(0.6, 1.15, 2.1) },
	{ "TD", "Corpo", Vector3.new(-0.5, 2.6, 1.55) },
	{ "TD2", "TD", Vector3.new(-0.6, 1.15, 2.1) },
}
local FEET = Vector3.new(0, -3, 0) -- the ground, from the root

function Enemies.BuildBeast(kind: string, at: CFrame, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = kind
	local function hidden(name: string, size: number, cf: CFrame): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.one * size
		p.CFrame = cf
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Massless = true
		p.Parent = m
		return p
	end
	local function weld(a: BasePart, b: BasePart, offset: CFrame)
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = a, b, offset
		w.Parent = b
	end
	local root = hidden("HumanoidRootPart", 1, at * CFrame.new(0, 3, 0))
	root.Anchored = true
	-- the joints: an unseen part at each, turned by its Motor6D
	local limbs: { [string]: { part: Part, joint: Vector3 } } = {}
	for _, l in WOLF do
		local name, over, joint = l[1], l[2], l[3]
		local p = hidden("L_" .. name, 0.2, at * CFrame.new(joint))
		local from = over and limbs[over]
		local motor = Instance.new("Motor6D")
		motor.Name = "J_" .. name
		motor.Part0 = if from then from.part else root
		motor.Part1 = p
		motor.C0 = CFrame.new(if from then joint - from.joint else joint + FEET)
		motor:SetAttribute("Rest", motor.C0) -- what client/WolfAnims turns it from
		motor.Parent = p
		limbs[name] = { part = p, joint = joint }
	end
	local head = hidden("Head", 1.35, at * CFrame.new(0, 3.55, -2.7))
	weld(limbs.Cabeca.part, head, CFrame.new(Vector3.new(0, 3.55, -2.7) - limbs.Cabeca.joint))
	local folder = ServerStorage:FindFirstChild("NpcParts")
	local pieces = folder and folder:FindFirstChild("Lobo")
	if not pieces then
		warn("[Enemies] ServerStorage/NpcParts/Lobo is missing (art/npc/import_lobo.luau)")
	end
	for _, t in (if pieces then pieces:GetChildren() else {}) do
		local limb = limbs[t:GetAttribute("Limb") :: any]
		local offset = t:GetAttribute("Offset")
		if t:IsA("BasePart") and limb and typeof(offset) == "CFrame" then
			local p = t:Clone()
			p.Anchored = false
			p.CFrame = at * offset
			p.Parent = m
			weld(limb.part, p, offset - limb.joint)
		end
	end
	m:SetAttribute("Beast", true)
	m.PrimaryPart = root
	m.Parent = parent
	return m
end

-- Puts pieces from `folder` on a figure (standing pose, before it moves): every template whose
-- "Piece" attribute is in `wear`, welded to the R6 part named by its "Part" at its "Offset".
-- The bows are modelled lying along the arm; turned a quarter about the hand, they stand upright
-- when the arm is held out to shoot (client/CombatAnims), the string toward the archer.
local HAND = CFrame.new(0, -1, 0)
local GRIP_TURN: { [string]: CFrame } = {
	Arco = HAND * CFrame.Angles(-math.pi / 2, 0, 0) * HAND:Inverse(),
	Bow = HAND * CFrame.Angles(-math.pi / 2, 0, 0) * HAND:Inverse(),
}

function Enemies.Wear(figure: Model, folder: Instance, wear: { [string]: boolean })
	local scale = figure:GetScale()
	for _, template in folder:GetChildren() do
		local piece = template:GetAttribute("Piece")
		local partName = template:GetAttribute("Part")
		local offset = template:GetAttribute("Offset")
		local part = type(partName) == "string" and figure:FindFirstChild(partName)
		if template:IsA("BasePart") and wear[piece] and part and part:IsA("BasePart") and typeof(offset) == "CFrame" then
			if GRIP_TURN[piece :: any] then
				offset = GRIP_TURN[piece :: any] * offset
			elseif piece == "Quiver" and wear.Mantle then
				offset += Vector3.new(0, 0, 0.45) -- over the mantle, not through it
			end
			local p = template:Clone()
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.Size *= scale
			p.CFrame = part.CFrame * (offset - offset.Position + offset.Position * scale)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = p
			weld.Parent = p
			p.Parent = figure
		end
	end
end

-- The party's kit in a fight (art/combat/weapons.py, ServerStorage/NpcParts/Weapons): the weapon
-- equipped (`piece`, see shared/Equipment) and the throwing knives on the hip. Any weapon worn
-- before is taken off first (changing weapons mid-fight).
local WEAPON_PIECES = { Espada = true, Runica = true, Adaga = true, Machado = true, Maca = true, Martelo = true, Cajado = true, Arco = true, Faca = true }
function Enemies.Arm(figure: Model, piece: string)
	local folder = ServerStorage:FindFirstChild("NpcParts")
	local weapons = folder and folder:FindFirstChild("Weapons")
	if not weapons then
		warn("[Enemies] ServerStorage/NpcParts/Weapons is missing (art/combat/import_weapons.luau)")
		return
	end
	for _, d in figure:GetChildren() do
		if d:IsA("BasePart") and WEAPON_PIECES[d:GetAttribute("Piece") :: any] then
			d:Destroy()
		end
	end
	Enemies.Wear(figure, weapons, { [piece] = true, Faca = true })
end

-- Puts the kind's pieces on a figure built from Enemies.Look (standing pose, before it moves).
function Enemies.Dress(figure: Model, kind: string)
	local folder = ServerStorage:FindFirstChild("NpcParts")
	local def = CombatRules.ENEMIES[kind]
	if not def or not WEAR[def.weapon] then
		return -- no gear of its own (the priest, the taken townsfolk, beasts)
	end
	if not folder then
		warn("[Enemies] ServerStorage/NpcParts is missing (art/npc/import_bandits.luau, art/combat/import_weapons.luau)")
		return
	end
	local wear = {}
	for _, p in WEAR[def.weapon] or {} do
		wear[p] = true
	end
	for _, name in { "Bandits", "Weapons" } do
		local pieces = folder:FindFirstChild(name)
		if pieces then
			Enemies.Wear(figure, pieces, wear)
		end
	end
	if not wear.Hood then
		return
	end
	-- the hood covers the head: anything worn on it (hats from the outfit) would poke through
	for _, a in figure:GetChildren() do
		if a:IsA("Accessory") then
			local h = a:FindFirstChild("Handle")
			local w = h and h:FindFirstChildOfClass("Weld")
			if w and (w.Part1 and w.Part1.Name == "Head" or w.Part0 and w.Part0.Name == "Head") then
				a:Destroy()
			end
		end
	end
end

return Enemies
