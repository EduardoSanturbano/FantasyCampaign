--!strict
-- Server entry point of the campaign place ("Campanha", place 127591997166067). The party arrives
-- here from the lobby's tavern. The characters come from the players' profiles (the same
-- CharacterService and ProfileStore as the lobby, mapped into this place by
-- campaign.project.json); the campaign's progress is saved by CampaignService/CampaignStore.

local CharacterService = require(script.CharacterService)
local CampaignService = require(script.CampaignService)

CharacterService.Start({ slotFor = CampaignService.SlotFor })
CampaignService.Start(CharacterService.BuildFigure, CharacterService.GetName, CharacterService.GetAppearance, CharacterService.SetProgress,
	CharacterService.SetWeapon)
