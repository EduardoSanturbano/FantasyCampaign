--!strict
-- How the story's people look (the players' look code, shared/CharacterOptions), in one place: the
-- scenes build them from here and so do their portraits in the dialogue (Portraits). The Guide is
-- in Guide.LOOK and the enemies (the priest, Thrain, the Herald, the grey hoods) in Enemies.

local Looks = {}

-- Lia, the girl hidden in Brumavale's cellar (built at 0.72 scale)
Looks.Lia = {
	race = "Human", bodyType = "Feminine", skinTone = "Fair", face = "F_Bright", eyeColor = "Brown",
	hair = "BlondStraight", hairColor = "Auburn", outfit = "F2_Scout", outfitPrimary = "Linen", outfitSecondary = "Leather",
}

-- Khaz-Dorun: the gate's guards, Hilda the scout, old Borin
Looks.DwarfGuard = {
	race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Stoic", eyeColor = "Brown",
	hair = "Cropped", hairColor = "Copper", beard = "BraidedBeard", outfit = "M3_Veteran", outfitPrimary = "Slate", outfitSecondary = "Black",
}
Looks.Hilda = {
	race = "Dwarf", bodyType = "Feminine", skinTone = "DwarfFair", face = "F_Resolute", eyeColor = "Brown",
	hair = "Auburn", hairColor = "Copper", outfit = "F2_Scout", outfitPrimary = "Leather", outfitSecondary = "DarkLeather",
}
Looks.Borin = {
	race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Broad", eyeColor = "Brown",
	hair = "Messy", hairColor = "White", beard = "BraidedBeard", outfit = "M4_Pilgrim", outfitPrimary = "Wine", outfitSecondary = "DarkLeather",
}

-- the people of the city: smiths, a trader, an old woman...
Looks.DWARVES = {
	{ race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Broad", eyeColor = "Brown",
		hair = "Cropped", hairColor = "Auburn", beard = "BraidedBeard", outfit = "M5_Woodcutter", outfitPrimary = "Rust", outfitSecondary = "DarkLeather" },
	{ race = "Dwarf", bodyType = "Feminine", skinTone = "DwarfFair", face = "F_Bright", eyeColor = "Hazel",
		hair = "BraidBack", hairColor = "Copper", outfit = "F5_Huntress", outfitPrimary = "Wine", outfitSecondary = "Leather" },
	{ race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Stoic", eyeColor = "Brown",
		hair = "Messy", hairColor = "Gray", beard = "BraidedBeard", outfit = "M2_Shepherd", outfitPrimary = "Ash", outfitSecondary = "DarkLeather" },
	{ race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Keen", eyeColor = "Brown",
		hair = "Cropped", hairColor = "Black", beard = "Goatee", outfit = "M4_Pilgrim", outfitPrimary = "Slate", outfitSecondary = "Leather" },
	{ race = "Dwarf", bodyType = "Feminine", skinTone = "DwarfFair", face = "F_Resolute", eyeColor = "Brown",
		hair = "BraidBack", hairColor = "Gray", outfit = "F2_Scout", outfitPrimary = "Forest", outfitSecondary = "DarkLeather" },
}

-- Chapter 3: Sarkha of the Ninho, Aelwen and the guards of Elarin
Looks.Sarkha = {
	race = "Dragonborn", bodyType = "Feminine", skinTone = "ScaleRed", face = "F_Resolute", eyeColor = "Brown",
	hair = "Auburn", hairColor = "Black", outfit = "F2_Scout", outfitPrimary = "Rust", outfitSecondary = "DarkLeather",
}
Looks.Aelwen = {
	race = "Elf", bodyType = "Feminine", skinTone = "ElfPale", face = "F_Serene", eyeColor = "Violet",
	hair = "BlondStraight", hairColor = "Platinum", outfit = "F5_Huntress", outfitPrimary = "Linen", outfitSecondary = "Forest",
}
Looks.ElfGuard = {
	race = "Elf", bodyType = "Masculine", skinTone = "ElfPale", face = "M_Keen", eyeColor = "Hazel",
	hair = "BlondStraight", hairColor = "Blond", outfit = "M2_Shepherd", outfitPrimary = "Forest", outfitSecondary = "Leather",
}

-- The road's people (Story/Travel, Travel2): the old pedlar whose cart broke (dressed with his
-- cap, pack and purse: NpcParts/Merchant, art/npc/merchant.py) and the refugee from Vau-do-Corvo
Looks.Merchant = {
	race = "Human", bodyType = "Masculine", skinTone = "Tan", face = "M_Wanderer", eyeColor = "Brown",
	hair = "None", hairColor = "Gray", beard = "Wanderer", outfit = "M5_Woodcutter", outfitPrimary = "Wine", outfitSecondary = "Leather",
}
Looks.Refugee = {
	race = "Human", bodyType = "Masculine", skinTone = "Olive", face = "M_Stoic", eyeColor = "Brown",
	hair = "Messy", hairColor = "SoftBlack", beard = "Stubble", outfit = "M2_Shepherd", outfitPrimary = "Ash", outfitSecondary = "DarkLeather",
}

return Looks
