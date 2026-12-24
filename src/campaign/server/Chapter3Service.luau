--!strict
-- Chapter 3 on the server: two places, in the order the party voted at the end of Chapter 2
-- (flag "capitulo3_primeiro"): the Ninho de Brasa (server/Ninho, Story/Ninho) and the forest of
-- Elarin (server/Elarin, Story/Elarin). The road runs between them on the travel board. The
-- place visited second is worse (the Ash's clock). After the second, Corvin's confession and the
-- vote whether to keep him (Story/Chapter3); then Chapter 4 (the Tower of the Bell, to do).
--
-- Saved: the places done ("cap3_feitos"), the clues, every choice, roll and fight.

local Elarin = require(script.Parent.Elarin)
local Guide = require(script.Parent.Guide)
local Looks = require(script.Parent.Looks)
local Ninho = require(script.Parent.Ninho)
local OpenScene = require(script.Parent.OpenScene)
local Final = require(script.Parent.Story.Chapter3)
local NinhoStory = require(script.Parent.Story.Ninho)
local ElarinStory = require(script.Parent.Story.Elarin)

local Chapter3Service = {}


local function done(): { [string]: boolean }
	local out = {}
	for _, id in (OpenScene.deps.getFlag("cap3_feitos") or {}) :: { string } do
		out[id] = true
	end
	return out
end

local function markDone(place: string)
	local d = done()
	d[place] = true
	local list = {}
	for id in d do
		table.insert(list, id)
	end
	OpenScene.deps.setFlag("cap3_feitos", list)
	OpenScene.deps.save()
end

local function guide(npcs: Folder, origin: CFrame, at: CFrame)
	local g = OpenScene.figure(Guide.LOOK, origin * at, npcs, "Guide")
	if g then
		Guide.Dress(g)
		g:SetAttribute("Life", "guide")
	end
end

local ninhoScene: Ninho.Scene? = nil
local function runNinho(second: boolean)
	local d = OpenScene.deps
	if not ninhoScene then
		ninhoScene = Ninho.Build()
		local s = ninhoScene :: Ninho.Scene
		task.spawn(function()
			OpenScene.figure(Looks.Sarkha, Ninho.AT * NinhoStory.SARKHA_AT, s.npcs, "Sarkha")
			guide(s.npcs, Ninho.AT, NinhoStory.GUIDE_AT)
		end)
		task.wait(1.5)
	end
	local s = ninhoScene :: Ninho.Scene
	local o = Ninho.AT
	OpenScene.enter(o, Ninho.SPAWN, "ninho")
	OpenScene.play(o, s.model, NinhoStory.SHOTS, NinhoStory.Arrival(second))
	OpenScene.clues(o, s.model, NinhoStory.SHOTS, s.clues, NinhoStory.CLUES, "pistas_ninho", nil, nil)
	OpenScene.play(o, s.model, NinhoStory.SHOTS, NinhoStory.WAKE)
	OpenScene.play(o, s.model, NinhoStory.SHOTS, NinhoStory.Fight(second))
	OpenScene.play(o, s.model, NinhoStory.SHOTS, NinhoStory.CHOICE)
	markDone("Ninho")
	if second then
		OpenScene.play(o, s.model, NinhoStory.SHOTS, Final.Final("sarkha", d.getFlag("nome_raspado") == true))
	end
end

local elarinScene: Elarin.Scene? = nil
local function runElarin(second: boolean)
	local d = OpenScene.deps
	if not elarinScene then
		elarinScene = Elarin.Build(if second then 0.85 else 0.5)
		local s = elarinScene :: Elarin.Scene
		task.spawn(function()
			OpenScene.figure(Looks.Aelwen, Elarin.AT * ElarinStory.AELWEN_AT, s.npcs, "Aelwen")
			for i, at in ElarinStory.GUARDS_AT do
				OpenScene.figure(Looks.ElfGuard, Elarin.AT * at, s.npcs, "Guarda" .. i)
			end
			guide(s.npcs, Elarin.AT, ElarinStory.GUIDE_AT)
		end)
		task.wait(1.5)
	end
	local s = elarinScene :: Elarin.Scene
	local o = Elarin.AT
	OpenScene.enter(o, Elarin.SPAWN, "elarin")
	OpenScene.play(o, s.model, ElarinStory.SHOTS, ElarinStory.Arrival(second))
	OpenScene.play(o, s.model, ElarinStory.SHOTS, ElarinStory.Trial(second))
	local passed = 0
	for i = 1, 3 do
		if d.getFlag("elarin_t" .. i) == "pass" then
			passed += 1
		end
	end
	OpenScene.play(o, s.model, ElarinStory.SHOTS, if passed >= 2 then ElarinStory.PASSED else ElarinStory.FAILED)
	OpenScene.play(o, s.model, ElarinStory.SHOTS, ElarinStory.Reveal(second))
	markDone("Elarin")
	if second then
		OpenScene.play(o, s.model, ElarinStory.SHOTS, Final.Final("aelwen", d.getFlag("nome_raspado") == true))
	end
end

-- Plays one of the chapter's places ("Ninho" | "Elarin"). Yields until it ends, then sets where
-- the campaign goes next: the road to the other place, or Chapter 4.
function Chapter3Service.Run(place: string)
	local d = OpenScene.deps
	local before = done()
	local second = next(before) ~= nil and not before[place]
	if place == "Ninho" then
		runNinho(second)
	else
		runElarin(second)
	end
	local after = done()
	if after.Ninho and after.Elarin then
		d.setScene("Capitulo4")
	else
		d.setScene("Viagem3b")
	end
	d.setStep("inicio")
	d.save()
	OpenScene.leave(true) -- a road comes next
end

-- the route of the chapter's next road, from the vote and the places done
function Chapter3Service.NextRoute(scene: string): string
	local d = OpenScene.deps
	if scene == "Capitulo3" then
		return if d.getFlag("capitulo3_primeiro") == "elarin" then "kd_elarin" else "kd_ninho"
	end
	return if done().Ninho then "ninho_elarin" else "elarin_ninho"
end

return Chapter3Service
