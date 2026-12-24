--!strict
-- Chapter 2 on the server: Khaz-Dorun (server/KhazDorun) and its story (Story/KhazDorun).
--
-- The party arrives at the closed gate on foot (an open scene, server/OpenScene) and the gate
-- scene plays: by the gate (convinced or shown the bell) or by the old mines (a fight). Then they
-- walk the hall inside; the three clues of the Old Forge bring the council's scene, the fight
-- with Councillor Thrain, the runic blade and the vote for where Chapter 3 begins.
-- Saved: the way in ("kd_entrada"), the clues ("pistas_kd"), each choice and fight, and the
-- step "kd_dentro" once inside (coming back starts inside the hall).

local Enemies = require(script.Parent.Enemies)
local Guide = require(script.Parent.Guide)
local Looks = require(script.Parent.Looks)
local KhazDorun = require(script.Parent.KhazDorun)
local OpenScene = require(script.Parent.OpenScene)
local Story = require(script.Parent.Story.KhazDorun)

local KhazDorunService = {}

local scene: KhazDorun.Scene? = nil

local THRAIN_CALM = table.clone(Enemies.THRAIN)
THRAIN_CALM.eyeColor = "Pale"

local guide: Model? = nil

local function buildScene()
	if scene then
		return
	end
	local s = KhazDorun.Build()
	scene = s
	local o = KhazDorun.AT
	task.spawn(function()
		local looks = { Guarda1 = Looks.DwarfGuard, Guarda2 = Looks.DwarfGuard, Hilda = Looks.Hilda, Thrain = THRAIN_CALM, Borin = Looks.Borin }
		for _, npc in Story.NPCS do
			OpenScene.figure(looks[npc.name], o * npc.at, s.npcs, npc.name)
		end
		for i, t in Story.TOWNSFOLK do
			OpenScene.figure(Looks.DWARVES[t.look], o * t.at, s.npcs, "Anao" .. i)
		end
		local g = OpenScene.figure(Guide.LOOK, o * Story.GUIDE_OUT, s.npcs, "Guide")
		if g then
			Guide.Dress(g)
			g:SetAttribute("Life", "guide")
		end
		guide = g
	end)
end

local function moveGuide(at: CFrame)
	local g = guide
	local root = g and g:FindFirstChild("HumanoidRootPart") :: BasePart?
	if g and root then
		g:PivotTo(KhazDorun.AT * at * CFrame.new(0, 3 * g:GetScale(), 0) * root.CFrame:ToObjectSpace(g:GetPivot()))
	end
end

-- Plays Chapter 2 from where it was left. Yields until the chapter ends.
function KhazDorunService.Run()
	local d = OpenScene.deps
	buildScene()
	local s = scene :: KhazDorun.Scene
	task.wait(1.5) -- the figures
	local o = KhazDorun.AT
	if d.getStep() ~= "kd_dentro" then
		OpenScene.enter(o, KhazDorun.SPAWN_OUT, "khazdorun")
		OpenScene.play(o, s.model, Story.SHOTS, Story.Gate(d.getFlag("pano_do_sino") == true))
		if d.getFlag("kd_entrada") == "minas" then
			OpenScene.play(o, s.model, Story.SHOTS, Story.MINES)
		else
			KhazDorun.OpenGate(true)
			OpenScene.play(o, s.model, Story.SHOTS, Story.OPEN_GATE)
		end
		d.setStep("kd_dentro")
		d.save()
	end
	KhazDorun.OpenGate(true)
	moveGuide(Story.GUIDE_IN)
	OpenScene.enter(o, KhazDorun.SPAWN_IN, "khazdorun_dentro")
	OpenScene.play(o, s.model, Story.SHOTS, Story.HALL)
	OpenScene.clues(o, s.model, Story.SHOTS, s.clues, Story.CLUES, "pistas_kd", nil, nil)

	-- Corvin warns them in time only if he trusts them (they didn't haggle in the Prologue)
	local warned = d.getFlag("prologo_oferta") ~= "negociar"
	OpenScene.play(o, s.model, Story.SHOTS, Story.Council(warned))
	OpenScene.play(o, s.model, Story.SHOTS, Story.Fight(warned))
	OpenScene.play(o, s.model, Story.SHOTS, Story.ENDING)

	-- Chapter 3 (the dragon's nest or the elves' forest) does not exist yet
	d.setScene("Capitulo3")
	d.save()
	OpenScene.leave(true) -- a road comes next
end

return KhazDorunService
