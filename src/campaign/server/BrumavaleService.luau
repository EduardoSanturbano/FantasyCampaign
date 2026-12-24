--!strict
-- Chapter 1 on the server: Brumavale (server/Brumavale) and its story (Story/Brumavale).
--
-- The party gets up from the tavern's stools and walks into the village with their own
-- characters (an open scene, server/OpenScene). Clicking a clue plays its little scene for
-- everyone; after the three, the cellar hatch holds Lia, and from there the chapter plays as one
-- sequence of scenes: the priest, the split, the crypt, the fight, the bell and the ending.
-- Clues found and the step reached are saved; coming back mid-chapter starts the walk again with
-- the clues already found. At the end the road to Khaz-Dorun opens (scene "Viagem2").

local Brumavale = require(script.Parent.Brumavale)
local CombatArena = require(script.Parent.CombatArena)
local Enemies = require(script.Parent.Enemies)
local Guide = require(script.Parent.Guide)
local Looks = require(script.Parent.Looks)
local OpenScene = require(script.Parent.OpenScene)
local Story = require(script.Parent.Story.Brumavale)

local BrumavaleService = {}

local scene: Brumavale.Scene? = nil
local crypt: Model? = nil

local VILLAGERS = 8

-- a thread of ash from a sleeper's chest up to the bell (group "Fios")
local function thread(parent: Instance, sleeper: Model, bell: Vector3)
	local torso = sleeper:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart")) then
		return
	end
	local holder = Instance.new("Part")
	holder.Name = "Fio"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.2
	holder.Position = bell
	holder:SetAttribute("Unseen", true)
	local group = Instance.new("Model")
	group.Name = "Fio"
	group:SetAttribute("Group", "Fios")
	holder.Parent = group
	local top = Instance.new("Attachment")
	top.CFrame = CFrame.Angles(0, 0, math.rad(90))
	top.Parent = holder
	local chest = Instance.new("Attachment")
	chest.Position = Vector3.new(0, 0.6, -0.5)
	chest.Parent = holder
	chest.WorldPosition = torso.CFrame * Vector3.new(0, 0.6, -0.5)
	for k = 1, 2 do -- two strands, crossing
		local b = Instance.new("Beam")
		b.Attachment0 = chest
		b.Attachment1 = top
		b.CurveSize0 = if k == 1 then 5 else -3
		b.CurveSize1 = if k == 1 then -4 else 3
		b.Width0 = 0.1
		b.Width1 = 0.16
		b.Segments = 24
		b.FaceCamera = true
		b.LightInfluence = 0.4
		b.Color = ColorSequence.new(Color3.fromRGB(196, 190, 182))
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.55) })
		b.Parent = holder
	end
	group.Parent = parent
end

local function buildScene()
	if scene then
		return
	end
	local s = Brumavale.Build()
	scene = s
	local o = Brumavale.AT
	local figure = OpenScene.figure
	task.spawn(function()
		local lia = figure(Looks.Lia, o * Story.LIA_HIDDEN, s.npcs, "Lia", 0.72)
		local priest = figure(Enemies.PRIEST, o * Story.PRIEST_HIDDEN, s.npcs, "Padre")
		local guide = figure(Guide.LOOK, o * Story.GUIDE_AT, s.npcs, "Guide")
		if guide then
			Guide.Dress(guide)
			guide:SetAttribute("Life", "guide")
		end
		OpenScene.setVisible(lia, false)
		OpenScene.setVisible(priest, false)
	end)
	-- the crypt's own actors: the priest, the guide, and the townsfolk asleep along the walls
	local arena = CombatArena.Get("cripta")
	crypt = arena.model
	local npcs = arena.model:FindFirstChild("NPCs") :: Folder
	local c = CombatArena.CRYPT_AT
	task.spawn(function()
		figure(Enemies.PRIEST, c * CFrame.lookAt(Vector3.new(0, 0, -8), Vector3.new(0, 0, 10)), npcs, "Padre")
		local g = figure(Guide.LOOK, c * CFrame.lookAt(Vector3.new(-6, 0, 14), Vector3.new(0, 0, -8)), npcs, "Guide")
		if g then
			Guide.Dress(g)
		end
		local rng = Random.new(3)
		for i = 1, VILLAGERS do
			local side = if i % 2 == 0 then 1 else -1
			local z = -24 + math.floor((i - 1) / 2) * 12
			local at = c * CFrame.lookAt(Vector3.new(side * 29, 0, z), Vector3.new(0, 0, z))
			local m = figure(Enemies.Look(rng, "tomado"), at, npcs, "Morador" .. i)
			if m then
				m:SetAttribute("Group", "Moradores")
				thread(arena.model, m, c * Vector3.new(side * 1.5, 9.5, -27))
			end
		end
	end)
end

-- Plays Chapter 1 from where it was left. Yields until the chapter ends.
function BrumavaleService.Run()
	local d = OpenScene.deps
	buildScene()
	local s = scene :: Brumavale.Scene
	task.wait(1.5) -- the figures
	local o = Brumavale.AT
	OpenScene.enter(o, Brumavale.SPAWN, "brumavale")
	if d.getStep() ~= "brumavale_pistas" then
		OpenScene.play(o, s.model, Story.SHOTS, Story.CHEGADA)
		d.setStep("brumavale_pistas")
		d.save()
	end
	OpenScene.clues(o, s.model, Story.SHOTS, s.clues, Story.CLUES, "pistas", Story.ALL_CLUES, "porao")

	-- from Lia on, one scene after the other
	OpenScene.play(o, s.model, Story.SHOTS, Story.LIA)
	OpenScene.play(o, s.model, Story.SHOTS, Story.SPLIT)
	local c = CombatArena.CRYPT_AT
	local cryptModel = crypt :: Model
	OpenScene.play(c, cryptModel, Story.CRYPT_SHOTS, Story.REVEAL)
	OpenScene.play(c, cryptModel, Story.CRYPT_SHOTS, Story.FIGHT)
	OpenScene.play(c, cryptModel, Story.CRYPT_SHOTS, Story.ENDING)

	-- the road goes on: to Khaz-Dorun on the travel board
	d.setScene("Viagem2")
	d.setStep("inicio")
	d.save()
	OpenScene.leave(true) -- a road comes next
end

return BrumavaleService
