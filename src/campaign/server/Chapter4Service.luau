--!strict
-- Chapter 4 on the server: the Tower of the Bell (server/Torre, Story/Torre), the end of the
-- campaign. The party walks up to the tower; the Grey Herald speaks with the voices of their
-- choices; the allies they earned come; the last fight; who pays the pact's price; the epilogue.
-- At the end the campaign's scene is "Fim" and the party goes back to the tavern.

local Enemies = require(script.Parent.Enemies)
local Guide = require(script.Parent.Guide)
local Looks = require(script.Parent.Looks)
local OpenScene = require(script.Parent.OpenScene)
local Torre = require(script.Parent.Torre)
local Story = require(script.Parent.Story.Torre)

local Chapter4Service = {}

-- the people who may come to help, as they looked before
local ALLY_LOOKS = {
	Lia = { look = Looks.Lia, scale = 0.72 },
	Hilda = { look = Looks.Hilda },
	Aelwen = { look = Looks.Aelwen },
}
local FLAGS = {
	"brumavale_salva", "thrain_fugiu", "dragao_livre", "confia_em_corvin", "arma_runica",
	"elarin_t1", "elarin_t2", "elarin_t3", "torre_atrasados", "final",
}

local scene: Torre.Scene? = nil

local function flags(): Story.Flags
	local f = {}
	for _, name in FLAGS do
		f[name] = OpenScene.deps.getFlag(name)
	end
	return f
end

-- Plays Chapter 4. Yields until the campaign ends.
function Chapter4Service.Run()
	local d = OpenScene.deps
	local f = flags()
	local allies = Story.AllyList(f)
	if not scene then
		scene = Torre.Build()
		local s = scene :: Torre.Scene
		task.spawn(function()
			local herald = OpenScene.figure(Enemies.HERALD, Torre.AT * Story.HERALD_AT, s.npcs, "Arauto")
			if herald then
				Enemies.Dress(herald, "arauto")
				OpenScene.setVisible(herald, false)
			end
			if f.confia_em_corvin ~= "nao" then -- he only comes if the party kept him
				local g = OpenScene.figure(Guide.LOOK, Torre.AT * Story.GUIDE_AT, s.npcs, "Guide")
				if g then
					Guide.Dress(g)
					g:SetAttribute("Life", "guide")
				end
			end
			for name, ally in ALLY_LOOKS do
				if table.find(allies, name) then
					local m = OpenScene.figure(ally.look, Torre.AT * Story.ALLY_AT[name], s.npcs, name, ally.scale)
					OpenScene.setVisible(m, false)
				end
			end
		end)
		task.wait(2)
	end
	local s = scene :: Torre.Scene
	local o = Torre.AT
	OpenScene.enter(o, Torre.SPAWN, "torre")
	OpenScene.play(o, s.model, Story.SHOTS, Story.ARRIVAL)
	OpenScene.play(o, s.model, Story.SHOTS, Story.Voices(f))
	OpenScene.play(o, s.model, Story.SHOTS, Story.Allies(allies))

	-- the Herald and his taken: five of them, less one for each ally; caught unready if the
	-- party came late or without Corvin
	local enemies = { "arauto" }
	local taken = { "tomado", "anao_tomado", "elfo_tomado", "tomado", "anao_tomado" }
	for i = 1, math.max(1, #taken - #allies) do
		table.insert(enemies, taken[i])
	end
	local ambush = f.confia_em_corvin == "nao" or f.torre_atrasados == true
	OpenScene.play(o, s.model, Story.SHOTS, Story.Fight(enemies, ambush))

	if d.getFlag("combate_torre") == "win" then
		OpenScene.play(o, s.model, Story.SHOTS, Story.Price(f.confia_em_corvin ~= "nao"))
	else
		OpenScene.play(o, s.model, Story.SHOTS, Story.FORCED)
	end
	OpenScene.play(o, s.model, Story.SHOTS, Story.Epilogue(flags()))

	d.setScene("Fim")
	d.setStep("fim")
	d.save()
	OpenScene.leave()
end

return Chapter4Service
