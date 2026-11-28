--!strict
-- Every choice the character creator offers. Shared by server (validation, building the
-- HumanoidDescription) and client (menu). Options are referenced by their string `id`,
-- which is what gets saved, so ids must never be renamed once players have saved them.
--
-- Accessories and faces are Roblox-made catalog items used as placeholders until the
-- custom Blender assets exist; swapping one is just changing its assetId here.

export type ColorOption = { id: string, name: string, color: Color3 }
export type AssetOption = { id: string, name: string, assetId: number }

export type Race = {
	id: string,
	name: string,
	skinTones: { ColorOption },
}

export type Appearance = {
	race: string,
	skinTone: string,
	face: string,
	hair: string,
	beard: string,
	headwear: string,
	cape: string,
	tunic: string,
	trousers: string,
}

local NONE: AssetOption = { id = "None", name = "Nenhum", assetId = 0 }

local CharacterOptions = {}

CharacterOptions.Races = {
	{
		id = "Human",
		name = "Humano",
		skinTones = {
			{ id = "Pale", name = "Pálido", color = Color3.fromRGB(234, 206, 180) },
			{ id = "Fair", name = "Claro", color = Color3.fromRGB(218, 180, 145) },
			{ id = "Olive", name = "Oliva", color = Color3.fromRGB(190, 150, 110) },
			{ id = "Tan", name = "Moreno", color = Color3.fromRGB(160, 115, 80) },
			{ id = "Brown", name = "Castanho", color = Color3.fromRGB(120, 82, 55) },
			{ id = "Dark", name = "Escuro", color = Color3.fromRGB(80, 54, 38) },
		},
	},
} :: { Race }

CharacterOptions.Faces = {
	{ id = "Smile", name = "Sorriso", assetId = 144075659 },
	{ id = "Stare", name = "Olhar fixo", assetId = 8560971 },
	{ id = "Cool", name = "Sereno", assetId = 7074764 },
	{ id = "Freckles", name = "Sardas", assetId = 12145366 },
	{ id = "Grin", name = "Riso largo", assetId = 209995366 },
	{ id = "Fang", name = "Canino", assetId = 7317765 },
} :: { AssetOption }

CharacterOptions.Hair = {
	NONE,
	-- Only classic rigid hair: newer items (e.g. the braids) don't attach to R6.
	{ id = "BrownSwept", name = "Castanho penteado", assetId = 376548738 },
	{ id = "BlackShort", name = "Preto curto", assetId = 63690008 },
	{ id = "BlondShort", name = "Loiro curto", assetId = 14030252 },
	{ id = "Messy", name = "Bagunçado", assetId = 26658141 },
	{ id = "MessyBrown", name = "Castanho bagunçado", assetId = 323476364 },
	{ id = "Headband", name = "Longo com faixa", assetId = 13745548 },
	{ id = "BlondStraight", name = "Loiro liso", assetId = 376526888 },
	{ id = "Auburn", name = "Acaju liso", assetId = 3814481268 },
	{ id = "RedLong", name = "Ruivo longo", assetId = 2956239660 },
} :: { AssetOption }

CharacterOptions.Beards = {
	NONE,
	{ id = "Short", name = "Curta", assetId = 158066137 },
	{ id = "Blond", name = "Loira", assetId = 323418594 },
	{ id = "RedBraided", name = "Ruiva trançada", assetId = 461491285 },
	{ id = "Goatee", name = "Cavanhaque", assetId = 3711336972 },
	{ id = "Wizard", name = "Ancestral", assetId = 461493477 },
} :: { AssetOption }

CharacterOptions.Headwear = {
	NONE,
	{ id = "MysteryHood", name = "Capuz medieval", assetId = 617605556 },
	{ id = "DruidHood", name = "Capuz de druida", assetId = 54925475 },
} :: { AssetOption }

CharacterOptions.Capes = {
	NONE,
	{ id = "BlackIron", name = "Ferro negro", assetId = 2163546691 },
	{ id = "Sinister", name = "Sinistra", assetId = 1772350677 },
	{ id = "Midnight", name = "Meia-noite", assetId = 878915975 },
	{ id = "Violet", name = "Violeta", assetId = 346678359 },
} :: { AssetOption }

-- Classic blocky clothing: the tunic colors torso and arms, trousers color the legs.
CharacterOptions.TunicColors = {
	{ id = "Linen", name = "Linho", color = Color3.fromRGB(196, 178, 140) },
	{ id = "Leather", name = "Couro", color = Color3.fromRGB(105, 72, 45) },
	{ id = "Forest", name = "Floresta", color = Color3.fromRGB(52, 74, 46) },
	{ id = "Wine", name = "Vinho", color = Color3.fromRGB(105, 32, 36) },
	{ id = "Navy", name = "Anil", color = Color3.fromRGB(38, 48, 78) },
	{ id = "Ash", name = "Cinza", color = Color3.fromRGB(88, 88, 92) },
	{ id = "Black", name = "Negro", color = Color3.fromRGB(28, 26, 28) },
} :: { ColorOption }

CharacterOptions.TrousersColors = {
	{ id = "Leather", name = "Couro", color = Color3.fromRGB(80, 56, 38) },
	{ id = "Linen", name = "Linho", color = Color3.fromRGB(170, 152, 118) },
	{ id = "Ash", name = "Cinza", color = Color3.fromRGB(70, 70, 74) },
	{ id = "Forest", name = "Floresta", color = Color3.fromRGB(42, 58, 38) },
	{ id = "Black", name = "Negro", color = Color3.fromRGB(24, 22, 24) },
} :: { ColorOption }

-- Menu order and how each Appearance field maps to its option list.
-- `perRace` fields read their list from the selected race.
export type Category = {
	field: string,
	label: string,
	kind: "color" | "asset" | "race",
	options: { any }?,
	perRace: string?,
}

CharacterOptions.Categories = {
	{ field = "race", label = "Raça", kind = "race" },
	{ field = "skinTone", label = "Pele", kind = "color", perRace = "skinTones" },
	{ field = "face", label = "Rosto", kind = "asset", options = CharacterOptions.Faces },
	{ field = "hair", label = "Cabelo", kind = "asset", options = CharacterOptions.Hair },
	{ field = "beard", label = "Barba", kind = "asset", options = CharacterOptions.Beards },
	{ field = "headwear", label = "Cabeça", kind = "asset", options = CharacterOptions.Headwear },
	{ field = "tunic", label = "Túnica", kind = "color", options = CharacterOptions.TunicColors },
	{ field = "trousers", label = "Calças", kind = "color", options = CharacterOptions.TrousersColors },
	{ field = "cape", label = "Capa", kind = "asset", options = CharacterOptions.Capes },
} :: { Category }

function CharacterOptions.GetRace(id: string): Race
	for _, race in CharacterOptions.Races do
		if race.id == id then
			return race
		end
	end
	return CharacterOptions.Races[1]
end

-- The option list for a category, given the current appearance (for per-race lists).
function CharacterOptions.GetOptions(category: Category, appearance: Appearance): { any }
	if category.kind == "race" then
		return CharacterOptions.Races
	elseif category.perRace then
		return (CharacterOptions.GetRace(appearance.race) :: any)[category.perRace]
	end
	return category.options :: { any }
end

function CharacterOptions.Find(options: { any }, id: string): any?
	for _, option in options do
		if option.id == id then
			return option
		end
	end
	return nil
end

function CharacterOptions.Default(): Appearance
	local race = CharacterOptions.Races[1]
	return {
		race = race.id,
		skinTone = race.skinTones[2].id,
		face = CharacterOptions.Faces[1].id,
		hair = "BrownSwept",
		beard = NONE.id,
		headwear = NONE.id,
		cape = NONE.id,
		tunic = CharacterOptions.TunicColors[1].id,
		trousers = CharacterOptions.TrousersColors[1].id,
	}
end

-- Returns a clean Appearance from untrusted input (client requests, old saves):
-- unknown or missing values fall back to the default for that field.
function CharacterOptions.Sanitize(input: any): Appearance
	local result = CharacterOptions.Default()
	if type(input) ~= "table" then
		return result
	end
	-- Race first, since other lists can depend on it.
	for _, category in CharacterOptions.Categories do
		local value = input[category.field]
		if type(value) == "string" then
			local options = CharacterOptions.GetOptions(category, result)
			if CharacterOptions.Find(options, value) then
				(result :: any)[category.field] = value
				if category.kind == "race" then
					-- The default skin tone must belong to the chosen race.
					result.skinTone = CharacterOptions.GetRace(value).skinTones[1].id
				end
			end
		end
	end
	return result
end

return CharacterOptions
