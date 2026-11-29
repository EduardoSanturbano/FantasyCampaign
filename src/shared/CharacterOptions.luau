--!strict
-- Every choice the character creator offers. Shared by server (validation, building the
-- character) and client (menus). Options are referenced by their string `id`, which is
-- what gets saved, so ids must never be renamed once players have saved them.
--
-- Faces and facial hair are our own decals (art/faces/generate_faces.py, bold ink for distance). A face is three
-- stacked images: base (eye whites), iris (white, tinted with the eye color) and ink.
-- Facial hair is a white decal tinted with the hair color.
-- Hair is still Roblox-made catalog items used as placeholders until the Blender hair
-- exists; it is recolored flat with the hair color.

export type ColorOption = { id: string, color: Color3 }

export type StyleOption = {
	id: string,
	name: string,
	assetId: number?, -- catalog/accessory asset; nil or 0 = nothing
	layers: { base: number, iris: number, ink: number }?, -- faces: decal image ids
	image: number?, -- facial hair: decal image id (nil = none)
	bodyTypes: { string }?, -- nil = available for every body type
	sleeves: boolean?, -- shirts: whether the arms take the shirt color
}

export type BodyType = { id: string, name: string, torsoAssetId: number, torsoMeshId: number }

export type Race = { id: string, name: string, skinTones: { ColorOption } }

export type Appearance = {
	race: string,
	bodyType: string,
	heightLevel: number, -- index into CharacterOptions.Heights
	skinTone: string,
	face: string,
	eyeColor: string,
	hair: string,
	hairColor: string,
	beard: string,
	shirt: string,
	shirtColor: string,
	pants: string,
	pantsColor: string,
	outfit: string,
	outfitPrimary: string, -- "Default" or a ClothColors id
	outfitSecondary: string,
}

local CharacterOptions = {}

-- Uniform character scale for each step of the height slider; the middle one is default.
CharacterOptions.Heights = { 0.92, 0.96, 1, 1.04, 1.08 }
CharacterOptions.DefaultHeight = 3

CharacterOptions.Races = {
	{
		id = "Human",
		name = "Humano",
		skinTones = {
			{ id = "Pale", color = Color3.fromRGB(234, 206, 180) },
			{ id = "Fair", color = Color3.fromRGB(218, 180, 145) },
			{ id = "Olive", color = Color3.fromRGB(190, 150, 110) },
			{ id = "Tan", color = Color3.fromRGB(160, 115, 80) },
			{ id = "Brown", color = Color3.fromRGB(120, 82, 55) },
			{ id = "Dark", color = Color3.fromRGB(80, 54, 38) },
		},
	},
} :: { Race }

-- The masculine body is the classic block. The feminine body uses Roblox's R6 "Roblox Girl"
-- torso (hourglass: full width at shoulders and hips, narrower waist), which still fits the
-- block arms and legs. Feminine clothing is modeled on that torso (art/clothes/scripts/
-- hourglass.py). torsoAssetId is the catalog body part (spawn); torsoMeshId its R6 mesh
-- (applied live when the body type changes in the creator).
CharacterOptions.BodyTypes = {
	{ id = "Masculine", name = "Masculino", torsoAssetId = 0, torsoMeshId = 0 },
	{ id = "Feminine", name = "Feminino", torsoAssetId = 48474356, torsoMeshId = 48112070 },
} :: { BodyType }

local MASC = { "Masculine" }
local FEM = { "Feminine" }

local function face(id: string, name: string, bodyTypes: { string }, base: number, iris: number, ink: number): StyleOption
	return { id = id, name = name, bodyTypes = bodyTypes, layers = { base = base, iris = iris, ink = ink } }
end

CharacterOptions.Faces = {
	face("M_Stoic", "Estoico", MASC, 86110178391257, 133200199979012, 131658955480731),
	face("M_Resolute", "Resoluto", MASC, 115476697670069, 121140959923603, 121277710131340),
	face("M_Wanderer", "Andarilho", MASC, 115275557258533, 130995744909769, 113515838412016),
	face("M_Youthful", "Jovem", MASC, 88852902117905, 72900987978396, 92750113277953),
	face("M_Keen", "Afiado", MASC, 82293391899252, 96968430837781, 87257245733372),
	face("M_Broad", "Largo", MASC, 93077591322638, 95952679402491, 122025795032006),
	face("F_Serene", "Serena", FEM, 70820633428961, 108271871573765, 85850518440996),
	face("F_Resolute", "Resoluta", FEM, 84980372382910, 119963179668329, 134752890103558),
	face("F_Melancholic", "Melancólica", FEM, 104267265912393, 102238268465125, 111037301334232),
	face("F_Bright", "Viva", FEM, 76196807896810, 89906099570049, 120716810551956),
	face("F_Fox", "Raposa", FEM, 103231214734750, 85716570694327, 110120449828296),
	face("F_Gentle", "Gentil", FEM, 138357619511661, 79190492162685, 78556868729979),
} :: { StyleOption }

-- Multiplied over the white iris layer (Decal.Color3).
CharacterOptions.EyeColors = {
	{ id = "Black", color = Color3.fromRGB(34, 28, 26) },
	{ id = "Brown", color = Color3.fromRGB(96, 62, 38) },
	{ id = "DeadBlue", color = Color3.fromRGB(120, 140, 156) },
	{ id = "Pale", color = Color3.fromRGB(190, 184, 168) },
	{ id = "Hazel", color = Color3.fromRGB(110, 112, 66) },
} :: { ColorOption }

-- Only classic rigid hair: newer catalog items (e.g. braids) don't attach to R6.
-- The first style available for a body type is its fallback, so "None" goes last.
CharacterOptions.Hair = {
	{ id = "BrownSwept", name = "Penteado", assetId = 376548738, bodyTypes = MASC },
	{ id = "BlackShort", name = "Curto", assetId = 63690008, bodyTypes = MASC },
	{ id = "Messy", name = "Bagunçado", assetId = 26658141, bodyTypes = MASC },
	{ id = "Headband", name = "Longo com faixa", assetId = 13745548, bodyTypes = FEM },
	{ id = "BlondStraight", name = "Liso", assetId = 376526888, bodyTypes = FEM },
	{ id = "Auburn", name = "Liso longo", assetId = 3814481268, bodyTypes = FEM },
	{ id = "RedLong", name = "Ondulado", assetId = 2956239660, bodyTypes = FEM },
	{ id = "None", name = "Careca", assetId = 0 },
} :: { StyleOption }

-- Facial hair decals, tinted with the hair color.
CharacterOptions.Beards = {
	{ id = "None", name = "Nenhuma" },
	{ id = "Stubble", name = "Por fazer", image = 97938003629268, bodyTypes = MASC },
	{ id = "Wanderer", name = "Andarilho", image = 85421570023964, bodyTypes = MASC },
	{ id = "Goatee", name = "Cavanhaque", image = 97068011186942, bodyTypes = MASC },
	{ id = "Moustache", name = "Bigode", image = 98418331208983, bodyTypes = MASC },
} :: { StyleOption }

-- Casual outfits modeled in Blender (art/clothes). Their pieces live in
-- ServerStorage/Outfits/<id>: MeshParts named after the R6 part they belong to, with an
-- "Offset" from that part, a color "Slot", a "DefaultColor" and a "Shade" (tone relative to
-- the slot's main color). The player recolors the primary and secondary slots; the shared
-- fabric texture (SurfaceAppearance, Overlay) lets the MeshPart Color show through.
-- primary/secondary here are each outfit's original slot colors, for the "Default" swatch.
CharacterOptions.Outfits = {
	{ id = "M1_Worker", name = "Estudioso", bodyTypes = MASC, primary = Color3.fromHex("#aa9e86"), secondary = Color3.fromHex("#624e3c") },
	{ id = "M2_Shepherd", name = "Pastor", bodyTypes = MASC, primary = Color3.fromHex("#806850"), secondary = Color3.fromHex("#68625a") },
	{ id = "M3_Veteran", name = "Veterano", bodyTypes = MASC, primary = Color3.fromHex("#80684d"), secondary = Color3.fromHex("#504a3c") },
	{ id = "M4_Pilgrim", name = "Peregrino", bodyTypes = MASC, primary = Color3.fromHex("#968f7f"), secondary = Color3.fromHex("#706350") },
	{ id = "F1_Miller", name = "Moleira", bodyTypes = FEM, primary = Color3.fromHex("#5e6248"), secondary = Color3.fromHex("#b0a68e") },
	{ id = "F2_Scout", name = "Batedora", bodyTypes = FEM, primary = Color3.fromHex("#767a68"), secondary = Color3.fromHex("#604d3c") },
	{ id = "F3_Brawler", name = "Brigona", bodyTypes = FEM, primary = Color3.fromHex("#6c4e3a"), secondary = Color3.fromHex("#a69a82") },
	{ id = "F4_Healer", name = "Curandeira", bodyTypes = FEM, primary = Color3.fromHex("#5e4e58"), secondary = Color3.fromHex("#b4aa92") },
	-- F4_Exile ("Exilada", winter) is archived in ServerStorage/ArchivedOutfits as a future mythic reward.
} :: { any }

CharacterOptions.Shirts = {
	{ id = "Tunic", name = "Túnica", sleeves = true },
	{ id = "Vest", name = "Colete", sleeves = false },
} :: { StyleOption }

CharacterOptions.Pants = {
	{ id = "Trousers", name = "Calças" },
} :: { StyleOption }

-- Natural hair colors, darkest to lightest. Unusual colors (e.g. for elves or magical
-- races) can later be added with a race restriction.
CharacterOptions.HairColors = {
	{ id = "Black", color = Color3.fromRGB(22, 20, 20) },
	{ id = "SoftBlack", color = Color3.fromRGB(40, 33, 30) },
	{ id = "DarkBrown", color = Color3.fromRGB(62, 42, 30) },
	{ id = "Chestnut", color = Color3.fromRGB(88, 54, 34) },
	{ id = "Brown", color = Color3.fromRGB(110, 76, 48) },
	{ id = "LightBrown", color = Color3.fromRGB(140, 104, 70) },
	{ id = "Auburn", color = Color3.fromRGB(122, 52, 32) },
	{ id = "Copper", color = Color3.fromRGB(160, 78, 40) },
	{ id = "Red", color = Color3.fromRGB(184, 92, 52) },
	{ id = "Strawberry", color = Color3.fromRGB(196, 136, 96) },
	{ id = "Blond", color = Color3.fromRGB(205, 170, 110) },
	{ id = "Ash", color = Color3.fromRGB(176, 164, 140) },
	{ id = "Gray", color = Color3.fromRGB(130, 128, 125) },
	{ id = "White", color = Color3.fromRGB(225, 222, 215) },
} :: { ColorOption }

CharacterOptions.ClothColors = {
	{ id = "Linen", color = Color3.fromRGB(196, 178, 140) },
	{ id = "Sand", color = Color3.fromRGB(160, 138, 100) },
	{ id = "Leather", color = Color3.fromRGB(105, 72, 45) },
	{ id = "DarkLeather", color = Color3.fromRGB(70, 48, 32) },
	{ id = "Forest", color = Color3.fromRGB(52, 74, 46) },
	{ id = "Moss", color = Color3.fromRGB(88, 96, 60) },
	{ id = "Wine", color = Color3.fromRGB(105, 32, 36) },
	{ id = "Rust", color = Color3.fromRGB(130, 66, 40) },
	{ id = "Navy", color = Color3.fromRGB(38, 48, 78) },
	{ id = "Slate", color = Color3.fromRGB(60, 66, 74) },
	{ id = "Ash", color = Color3.fromRGB(88, 88, 92) },
	{ id = "Black", color = Color3.fromRGB(28, 26, 28) },
} :: { ColorOption }

-- Menu layout. `side` is which panel the row lives in.
-- kind: "style" = arrows through a StyleOption list (optionally with a color swatch),
--       "color" = inline swatches, "slider" = stepped value, "body" = arrows through BodyTypes,
--       "palette" = one swatch that opens a palette (for long color lists).
export type Row = {
	field: string,
	label: string,
	side: "left" | "right",
	kind: "style" | "color" | "slider" | "body" | "palette",
	options: { any }?,
	colorField: string?,
	colors: { ColorOption }?,
	perRace: boolean?, -- colors come from the race's skin tones
	outfitSlot: string?, -- colors are the cloth palette plus the outfit's original color for this slot
	colorField2: string?, -- optional second color on the same row
	outfitSlot2: string?,
}

CharacterOptions.Rows = {
	{ field = "bodyType", label = "Corpo", side = "left", kind = "body" },
	{ field = "height", label = "Altura", side = "left", kind = "slider" },
	{ field = "skinTone", label = "Pele", side = "left", kind = "color", perRace = true },
	{
		field = "face",
		label = "Rosto",
		side = "left",
		kind = "style",
		options = CharacterOptions.Faces,
		colorField = "eyeColor",
		colors = CharacterOptions.EyeColors,
	},
	{
		field = "outfit",
		label = "Roupa",
		side = "right",
		kind = "style",
		options = CharacterOptions.Outfits,
		colorField = "outfitPrimary",
		outfitSlot = "primary",
		colorField2 = "outfitSecondary", -- second swatch on the same row
		outfitSlot2 = "secondary",
	},
	{
		field = "hair",
		label = "Cabelo",
		side = "right",
		kind = "style",
		options = CharacterOptions.Hair,
		colorField = "hairColor",
		colors = CharacterOptions.HairColors,
	},
	{ field = "beard", label = "Barba", side = "right", kind = "style", options = CharacterOptions.Beards },
} :: { Row }

function CharacterOptions.Find(options: { any }, id: string): any?
	for _, option in options do
		if option.id == id then
			return option
		end
	end
	return nil
end

function CharacterOptions.GetRace(id: string): Race
	return CharacterOptions.Find(CharacterOptions.Races, id) or CharacterOptions.Races[1]
end

local function availableFor(option: StyleOption, bodyType: string): boolean
	return option.bodyTypes == nil or table.find(option.bodyTypes, bodyType) ~= nil
end

-- Style options a row offers for the current appearance (filters by body type).
function CharacterOptions.GetStyles(row: Row, appearance: Appearance): { any }
	if row.kind == "body" then
		return CharacterOptions.BodyTypes
	end
	local result = {}
	for _, option in row.options :: { StyleOption } do
		if availableFor(option, appearance.bodyType) then
			table.insert(result, option)
		end
	end
	return result
end

-- Color list for a row (its own swatch, or the race's skin tones).
function CharacterOptions.GetColors(row: Row, appearance: Appearance, second: boolean?): { ColorOption }
	if row.perRace then
		return CharacterOptions.GetRace(appearance.race).skinTones
	end
	local slot = if second then row.outfitSlot2 else row.outfitSlot
	if slot then
		local outfit = CharacterOptions.Find(CharacterOptions.Outfits, appearance.outfit) or CharacterOptions.Outfits[1]
		local colors = { { id = "Default", color = outfit[slot] } }
		for _, option in CharacterOptions.ClothColors do
			table.insert(colors, option)
		end
		return colors
	end
	return row.colors :: { ColorOption }
end

function CharacterOptions.ScaleFor(heightLevel: number): number
	return CharacterOptions.Heights[heightLevel] or 1
end

function CharacterOptions.Default(): Appearance
	return {
		race = "Human",
		bodyType = "Masculine",
		heightLevel = CharacterOptions.DefaultHeight,
		skinTone = "Fair",
		outfit = "M1_Worker",
		outfitPrimary = "Default",
		outfitSecondary = "Default",
		face = "M_Stoic",
		eyeColor = "Brown",
		hair = "BrownSwept",
		hairColor = "DarkBrown",
		beard = "None",
		shirt = "Tunic",
		shirtColor = "Linen",
		pants = "Trousers",
		pantsColor = "DarkLeather",
	}
end

-- Returns a clean Appearance from untrusted input (client requests, old saves).
-- Unknown values, or styles not available for the chosen body type, fall back to a valid one.
function CharacterOptions.Sanitize(input: any): Appearance
	local result = CharacterOptions.Default()
	if type(input) ~= "table" then
		return result
	end

	if type(input.race) == "string" and CharacterOptions.Find(CharacterOptions.Races, input.race) then
		result.race = input.race
	end
	if type(input.bodyType) == "string" and CharacterOptions.Find(CharacterOptions.BodyTypes, input.bodyType) then
		result.bodyType = input.bodyType
	end
	if type(input.heightLevel) == "number" and CharacterOptions.Heights[input.heightLevel] then
		result.heightLevel = input.heightLevel
	end

	for _, row in CharacterOptions.Rows do
		if row.kind == "style" then
			local styles = CharacterOptions.GetStyles(row, result)
			local value = input[row.field]
			if type(value) == "string" and CharacterOptions.Find(styles, value) then
				(result :: any)[row.field] = value
			elseif not CharacterOptions.Find(styles, (result :: any)[row.field]) then
				(result :: any)[row.field] = styles[1].id
			end
		end
		local colorFields = {}
		if row.kind == "color" or row.kind == "palette" or row.colorField then
			table.insert(colorFields, { row.colorField or row.field, false })
		end
		if row.colorField2 then
			table.insert(colorFields, { row.colorField2, true })
		end
		for _, entry in colorFields do
			local field, second = entry[1], entry[2]
			local colors = CharacterOptions.GetColors(row, result, second)
			local value = input[field]
			if type(value) == "string" and CharacterOptions.Find(colors, value) then
				(result :: any)[field] = value
			elseif not CharacterOptions.Find(colors, (result :: any)[field]) then
				(result :: any)[field] = colors[1].id
			end
		end
	end
	return result
end

return CharacterOptions
