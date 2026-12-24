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
	raceBodyTypes: { [string]: { string } }?, -- extra body types allowed for some races
	-- catalog accessory fit on our heads: move (studs, head space; +Y = up), resize, thicken
	-- front to back and tilt (see AccessoryLibrary.Create)
	fit: { offset: Vector3?, scale: number?, depth: number?, tilt: number? }?,
	sleeves: boolean?, -- shirts: whether the arms take the shirt color
}

export type BodyType = { id: string, name: string, torsoAssetId: number, torsoMeshId: number }

-- A race has its own skin tones and may add colors only it can pick (e.g. silver elf hair)
-- on top of the shared hair and eye color lists.
export type Race = {
	id: string,
	name: string,
	skinTones: { ColorOption },
	hairColors: { ColorOption }?, -- extra hair colors for this race
	eyeColors: { ColorOption }?, -- extra eye colors for this race
	scale: number?, -- body size relative to a human (multiplies the height slider)
	-- Glow (Celestial): the eyes and the race's face marks shine with this color (emissive
	-- decals), and faceMarks is an extra face decal drawn over any face (art/races/).
	glow: Color3?,
	faceMarks: number?,
	-- Race screen (client/RaceSelect): emblem image (white, tinted by the UI), the color of
	-- the light over the race's figure and a few lines of lore (RichText; the attributes the
	-- race favors are in <b>bold</b>, using the game's six: Força, Agilidade, Vigor, Intelecto,
	-- Percepção, Carisma). A race favors classes, it never locks them. The lore text is a
	-- PLACEHOLDER: its story and traits are not approved design yet.
	symbol: number?,
	light: Color3,
	lore: string,
	-- The figures shown on the race screen, per body type: fields over the default look.
	showcase: { [string]: { [string]: any } },
}

export type Appearance = {
	name: string, -- the character's name, set (and text-filtered) by the server; "" = not named yet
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
	nivel: number?, -- the character's level (shared/Progression); 1 when absent
	pontos: { [string]: number }?, -- attribute points spent on levelling up, by attribute key
	arma: string?, -- the weapon in hand (shared/Equipment), which is the class
}

local CharacterOptions = {}

-- Uniform character scale for each step of the height slider; the middle one is default.
CharacterOptions.Heights = { 0.92, 0.96, 1, 1.04, 1.08 }
CharacterOptions.DefaultHeight = 3

CharacterOptions.Races = {
	{
		id = "Human",
		name = "Humano",
		symbol = 75901022592363, -- art/races/symbols.py
		skinTones = {
			{ id = "Pale", color = Color3.fromRGB(234, 206, 180) },
			{ id = "Fair", color = Color3.fromRGB(218, 180, 145) },
			{ id = "Olive", color = Color3.fromRGB(190, 150, 110) },
			{ id = "Tan", color = Color3.fromRGB(160, 115, 80) },
			{ id = "Brown", color = Color3.fromRGB(120, 82, 55) },
			{ id = "Dark", color = Color3.fromRGB(80, 54, 38) },
		},
		light = Color3.fromRGB(255, 214, 160),
		lore = "Vivem pouco e por isso querem muito. Erguem reinos, cruzam mares e aprendem qualquer ofício que lhes dê vantagem. Nenhum dom os define: são a raça <b>mais equilibrada</b>, crescem em <b>qualquer atributo</b> que escolherem e servem bem a qualquer caminho, da espada ao grimório, ainda que nunca cheguem tão longe quanto um especialista de outra raça.",
		showcase = {
			Masculine = { skinTone = "Olive", face = "M_Resolute", hair = "BlackShort", hairColor = "SoftBlack", beard = "Stubble", outfit = "M3_Veteran" },
			Feminine = { skinTone = "Fair", face = "F_Resolute", hair = "Auburn", hairColor = "Chestnut", outfit = "F2_Scout" },
		},
	},
	{
		id = "Elf",
		name = "Elfo",
		symbol = 140511527130788, -- art/races/symbols.py
		skinTones = {
			{ id = "ElfPale", color = Color3.fromRGB(237, 215, 195) },
			{ id = "ElfFair", color = Color3.fromRGB(226, 197, 172) },
			{ id = "ElfOlive", color = Color3.fromRGB(207, 177, 148) },
			{ id = "ElfTan", color = Color3.fromRGB(186, 153, 127) },
			{ id = "ElfBrown", color = Color3.fromRGB(159, 131, 110) },
			{ id = "ElfDark", color = Color3.fromRGB(132, 112, 99) },
		},
		hairColors = {
			{ id = "Silver", color = Color3.fromRGB(196, 198, 204) },
			{ id = "Platinum", color = Color3.fromRGB(232, 226, 204) },
			{ id = "Moonlight", color = Color3.fromRGB(178, 196, 214) },
		},
		eyeColors = {
			{ id = "Green", color = Color3.fromRGB(70, 124, 78) },
			{ id = "Violet", color = Color3.fromRGB(118, 84, 150) },
			{ id = "Gold", color = Color3.fromRGB(196, 156, 70) },
			{ id = "Ice", color = Color3.fromRGB(160, 200, 220) },
		},
		light = Color3.fromRGB(200, 232, 214),
		lore = "Antigos como as florestas onde nasceram, vivem séculos e não dormem: meditam em transe sob as estrelas. A magia corre no sangue élfico como a seiva nas árvores, e por isso se destacam em <b>Intelecto</b> e <b>Agilidade</b>. Um elfo guerreiro é raro, mas nunca luta só com o aço: encanta a própria lâmina antes do golpe.",
		showcase = {
			Masculine = { skinTone = "ElfFair", face = "M_Keen", hair = "Auburn", hairColor = "Silver", eyeColor = "Green", outfit = "M4_Pilgrim" },
			Feminine = { skinTone = "ElfPale", face = "F_Serene", hair = "BlondStraight", hairColor = "Platinum", eyeColor = "Violet", outfit = "F5_Huntress" },
		},
	},
	{
		id = "Dwarf",
		name = "Anão",
		symbol = 80144772990297, -- art/races/symbols.py
		scale = 0.8,
		skinTones = {
			{ id = "DwarfPale", color = Color3.fromRGB(234, 206, 180) },
			{ id = "DwarfFair", color = Color3.fromRGB(218, 180, 145) },
			{ id = "DwarfOlive", color = Color3.fromRGB(190, 150, 110) },
			{ id = "DwarfTan", color = Color3.fromRGB(160, 115, 80) },
			{ id = "DwarfBrown", color = Color3.fromRGB(120, 82, 55) },
			{ id = "DwarfDark", color = Color3.fromRGB(80, 54, 38) },
		},
		light = Color3.fromRGB(255, 164, 96),
		lore = "Nascidos sob as montanhas, teimosos como a pedra que escavam. Passam a vida entre forjas e túneis, e o corpo endurecido lhes dá <b>Vigor</b> e <b>Força</b> acima das outras raças. Para um anão, a palavra dada vale mais que ouro, e um machado bem forjado passa de pai para filho por gerações.",
		showcase = {
			Masculine = { skinTone = "DwarfFair", face = "M_Broad", hair = "Messy", hairColor = "Copper", beard = "BraidedBeard", outfit = "M1_Worker" },
			Feminine = { skinTone = "DwarfOlive", face = "F_Bright", hair = "RedLong", hairColor = "Auburn", outfit = "F3_Brawler" },
		},
	},
	{
		id = "Dragonborn",
		name = "Draconato",
		symbol = 131920683129781, -- art/races/symbols.py
		-- Scales: red is the natural color; more pigment darkens it toward brown. It stops short of
		-- black so the face's black ink lines still read.
		skinTones = {
			{ id = "ScaleRed", color = Color3.fromRGB(162, 50, 40) },
			{ id = "ScaleCrimson", color = Color3.fromRGB(140, 42, 34) },
			{ id = "ScaleOxblood", color = Color3.fromRGB(120, 40, 34) },
			{ id = "ScaleMaroon", color = Color3.fromRGB(104, 44, 38) },
			{ id = "ScaleUmber", color = Color3.fromRGB(94, 52, 42) },
			{ id = "ScaleBrown", color = Color3.fromRGB(86, 58, 48) },
		},
		light = Color3.fromRGB(255, 120, 80),
		lore = "Filhos dos dragões, carregam nas escamas a cor do sangue ancestral, do vermelho vivo ao quase negro. Do peito sai o sopro de seus antepassados, e do porte vêm <b>Força</b> e <b>Carisma</b>: um draconato impõe respeito antes de dizer uma palavra. Vivem pela honra do clã e jamais esquecem uma dívida.",
		showcase = {
			Masculine = { skinTone = "ScaleRed", face = "M_Stoic", hair = "BlackShort", hairColor = "SoftBlack", outfit = "M5_Woodcutter" },
			Feminine = { skinTone = "ScaleOxblood", face = "F_Resolute", hair = "Auburn", hairColor = "Black", outfit = "F5_Huntress" },
		},
	},
	{
		id = "Celestial",
		name = "Celestial",
		-- Mana in the skin tints it from light blue to white; it also lights their eyes and the
		-- marks on their face. The aura (light motes, soft light) is a race part in
		-- ServerStorage/RaceParts/Celestial.
		glow = Color3.fromRGB(150, 215, 255),
		faceMarks = 98257208395587, -- art/races/celestial_marks.py
		symbol = 92575079398085, -- art/races/symbols.py
		skinTones = {
			{ id = "ManaSky", color = Color3.fromRGB(150, 186, 226) },
			{ id = "ManaBlue", color = Color3.fromRGB(174, 202, 234) },
			{ id = "ManaFrost", color = Color3.fromRGB(198, 218, 240) },
			{ id = "ManaMist", color = Color3.fromRGB(218, 230, 244) },
			{ id = "ManaPearl", color = Color3.fromRGB(234, 240, 248) },
			{ id = "ManaWhite", color = Color3.fromRGB(246, 248, 252) },
		},
		hairColors = {
			{ id = "Radiant", color = Color3.fromRGB(240, 210, 130) },
			{ id = "Pearl", color = Color3.fromRGB(236, 232, 222) },
		},
		eyeColors = {
			{ id = "Gold", color = Color3.fromRGB(214, 172, 74) },
			{ id = "Silver", color = Color3.fromRGB(200, 204, 212) },
		},
		light = Color3.fromRGB(255, 240, 200),
		lore = "Mortais tocados pelos céus. A mana corre tão forte em suas veias que tinge a pele, do azul pálido ao branco. Ouvem a voz dos planos superiores e se destacam em <b>Percepção</b> e <b>Carisma</b>; quando chamam seu poder, asas de luz se abrem às suas costas.",
		showcase = {
			Masculine = { skinTone = "ManaBlue", face = "M_Youthful", hair = "BrownSwept", hairColor = "Radiant", eyeColor = "Gold", outfit = "M5_Woodcutter" },
			Feminine = { skinTone = "ManaMist", face = "F_Gentle", hair = "BlondStraight", hairColor = "Pearl", eyeColor = "Silver", outfit = "F4_Healer" },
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
	-- also open to masculine elves and celestials (long hair suits them)
	{ id = "Auburn", name = "Liso longo", assetId = 3814481268, bodyTypes = FEM, raceBodyTypes = { Elf = MASC, Celestial = MASC } },
	{ id = "RedLong", name = "Ondulado", assetId = 2956239660, bodyTypes = FEM },
	-- More catalog placeholders (Roblox-made, so InsertService can load them), picked to fit a
	-- medieval look: no glasses, bows, neon or anime spikes.
	{ id = "Parted", name = "Repartido", assetId = 12270145, bodyTypes = MASC },
	{ id = "LongBrown", name = "Longo", assetId = 12819292, bodyTypes = MASC },
	{ id = "Cropped", name = "Rente", assetId = 13655562, bodyTypes = MASC },
	{ id = "ManBun", name = "Coque", assetId = 343584973, bodyTypes = MASC },
	{ id = "Ponytail", name = "Rabo de cavalo", assetId = 376527350 },
	{ id = "BraidBack", name = "Trança", assetId = 2222561889, bodyTypes = FEM },
	{ id = "MessyBun", name = "Coque", assetId = 81688919, bodyTypes = FEM },
	{ id = "None", name = "Careca", assetId = 0 },
} :: { StyleOption }

-- Facial hair decals, tinted with the hair color.
CharacterOptions.Beards = {
	{ id = "None", name = "Nenhuma" },
	{ id = "Stubble", name = "Por fazer", image = 97938003629268, bodyTypes = MASC },
	{ id = "Wanderer", name = "Andarilho", image = 85421570023964, bodyTypes = MASC },
	{ id = "Goatee", name = "Cavanhaque", image = 97068011186942, bodyTypes = MASC },
	{ id = "Moustache", name = "Bigode", image = 98418331208983, bodyTypes = MASC },
	-- 3D beards: catalog accessories (assetId), tinted with the hair color like hair.
	-- Beards are thin plates that hang flat against the chest, so the outfits (0.06-0.18 in front
	-- of the torso) swallowed most of them. Tilted forward from the chin and thickened, they rest
	-- on the clothes: no visible part of either beard sits under any masculine outfit (checked
	-- against M1-M5 in Blender with the catalog meshes).
	{ id = "BraidedBeard", name = "Trançada", assetId = 461491285, bodyTypes = MASC, fit = { offset = Vector3.new(0, -0.14, -0.05), depth = 2.2, tilt = -14 } },
	{ id = "PointedGoatee", name = "Cavanhaque pontudo", assetId = 3711336972, bodyTypes = MASC, fit = { offset = Vector3.new(0, 0, -0.05), scale = 1.1, depth = 1.6, tilt = -10 } },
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
	-- bare forearms, so the race skins show
	{ id = "M5_Woodcutter", name = "Lenhador", bodyTypes = MASC, primary = Color3.fromHex("#96886c"), secondary = Color3.fromHex("#5c4432") },
	{ id = "F1_Miller", name = "Moleira", bodyTypes = FEM, primary = Color3.fromHex("#5e6248"), secondary = Color3.fromHex("#b0a68e") },
	{ id = "F2_Scout", name = "Batedora", bodyTypes = FEM, primary = Color3.fromHex("#767a68"), secondary = Color3.fromHex("#604d3c") },
	{ id = "F3_Brawler", name = "Brigona", bodyTypes = FEM, primary = Color3.fromHex("#6c4e3a"), secondary = Color3.fromHex("#a69a82") },
	{ id = "F4_Healer", name = "Curandeira", bodyTypes = FEM, primary = Color3.fromHex("#5e4e58"), secondary = Color3.fromHex("#b4aa92") },
	-- bare arms (archer's bracer on the left forearm only), so the race skins show
	{ id = "F5_Huntress", name = "Caçadora", bodyTypes = FEM, primary = Color3.fromHex("#565c42"), secondary = Color3.fromHex("#a89c82") },
	-- F4_Exile ("Exilada", winter) is archived in ServerStorage/ArchivedOutfits as a future mythic reward.
} :: { any }

CharacterOptions.Shirts = {
	{ id = "Tunic", name = "Túnica", sleeves = true },
	{ id = "Vest", name = "Colete", sleeves = false },
} :: { StyleOption }

CharacterOptions.Pants = {
	{ id = "Trousers", name = "Calças" },
} :: { StyleOption }

-- Natural hair colors, darkest to lightest. Unusual colors (silver elf hair...) live on
-- the race (Race.hairColors) and are appended for that race only.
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
	raceExtra: ("hairColors" | "eyeColors")?, -- `colors` plus the race's extra colors of this kind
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
		raceExtra = "eyeColors",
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
		raceExtra = "hairColors",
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

-- Hair or eye colors a race can pick: the shared list followed by the race's own extras.
function CharacterOptions.ColorsFor(raceId: string, kind: "hairColors" | "eyeColors"): { ColorOption }
	local shared = if kind == "hairColors" then CharacterOptions.HairColors else CharacterOptions.EyeColors
	local extra = (CharacterOptions.GetRace(raceId) :: any)[kind] :: { ColorOption }?
	if not extra then
		return shared
	end
	local result = table.clone(shared)
	table.move(extra, 1, #extra, #result + 1, result)
	return result
end

local function availableFor(option: StyleOption, bodyType: string, race: string): boolean
	if option.bodyTypes == nil or table.find(option.bodyTypes, bodyType) ~= nil then
		return true
	end
	local extra = option.raceBodyTypes and option.raceBodyTypes[race]
	return extra ~= nil and table.find(extra, bodyType) ~= nil
end

-- Style options a row offers for the current appearance (filters by body type).
function CharacterOptions.GetStyles(row: Row, appearance: Appearance): { any }
	if row.kind == "body" then
		return CharacterOptions.BodyTypes
	end
	local result = {}
	for _, option in row.options :: { StyleOption } do
		if availableFor(option, appearance.bodyType, appearance.race) then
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
	if row.raceExtra then
		return CharacterOptions.ColorsFor(appearance.race, row.raceExtra)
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

-- Character scale: the height slider step times the race's size (dwarves are smaller).
function CharacterOptions.ScaleFor(appearance: Appearance): number
	local race = CharacterOptions.GetRace(appearance.race)
	return (CharacterOptions.Heights[appearance.heightLevel] or 1) * (race.scale or 1)
end

-- The look a race's figure wears on the race screen, also where the creator starts for it.
function CharacterOptions.Showcase(raceId: string, bodyType: string): Appearance
	local look = CharacterOptions.Default() :: any
	look.race = raceId
	look.bodyType = bodyType
	look.outfit = if bodyType == "Feminine" then "F1_Miller" else "M1_Worker"
	look.face = if bodyType == "Feminine" then "F_Serene" else "M_Stoic"
	local fields = CharacterOptions.GetRace(raceId).showcase[bodyType]
	if fields then
		for field, value in fields do
			look[field] = value
		end
	end
	return CharacterOptions.Sanitize(look)
end

function CharacterOptions.Default(): Appearance
	return {
		name = "",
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

-- Character names: 2 to NAME_MAX letters (accents included), spaces, apostrophes and hyphens.
CharacterOptions.NAME_MIN = 2
CharacterOptions.NAME_MAX = 20

-- The name as it would be stored, or nil if it is not a valid character name.
function CharacterOptions.CleanName(input: unknown): string?
	if type(input) ~= "string" then
		return nil
	end
	local name = input:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	local length = utf8.len(name)
	if not length or length < CharacterOptions.NAME_MIN or length > CharacterOptions.NAME_MAX then
		return nil
	end
	for _, code in utf8.codes(name) do
		local letter = (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or (code >= 192 and code ~= 215 and code ~= 247)
		if not (letter or code == 32 or code == 39 or code == 45) then
			return nil
		end
	end
	return name
end

-- Returns a clean Appearance from untrusted input (client requests, old saves).
-- Unknown values, or styles not available for the chosen body type, fall back to a valid one.
function CharacterOptions.Sanitize(input: any): Appearance
	local result = CharacterOptions.Default()
	if type(input) ~= "table" then
		return result
	end

	-- the name is only kept here (it was filtered when it was set; clients can't change it this way)
	if type(input.name) == "string" then
		result.name = input.name:sub(1, CharacterOptions.NAME_MAX * 2)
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
	-- the level and the points spent (only the server changes them: CharacterService.SetProgress)
	if type(input.nivel) == "number" and input.nivel >= 1 and input.nivel <= 20 then
		result.nivel = math.floor(input.nivel)
	end
	if type(input.pontos) == "table" then
		local pontos = {}
		for _, key in { "str", "agi", "vig", "int", "per", "cha" } do
			local v = input.pontos[key]
			if type(v) == "number" and v > 0 and v <= 40 then
				pontos[key] = math.floor(v)
			end
		end
		result.pontos = pontos
	end
	if type(input.arma) == "string" and #input.arma <= 20 then
		result.arma = input.arma -- checked against the weapons owned where it is used (shared/Equipment)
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
