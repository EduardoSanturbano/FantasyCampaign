local CharacterService = require(script.CharacterService)
local PartyService = require(script.PartyService)

CharacterService.Start()
PartyService.Start(CharacterService.IsReady, CharacterService.BuildFigure, CharacterService.GetName, CharacterService.GetSlot, CharacterService.ReturnToMenu)
