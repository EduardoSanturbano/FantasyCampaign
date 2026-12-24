--!strict
-- The campaign place's session: who is the party, where the story is, and the scene. The party
-- arrives from the lobby's tavern with teleport data { leader, leaderSlot, members, slots }; the
-- first arrival's data decides the party and the campaign (CampaignStore, keyed by the leader's
-- character). Someone who arrives without it (testing in Studio) leads a party of their own with
-- their first filled slot.
--
-- The game starts where the lobby left off: the same tavern (server/Tavern, ServerStorage/
-- TavernProps), the party on its stools with their backs to the fixed camera. The story steps
-- (the guide coming through the door) come next; for now the scene is the tavern, "arrival".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CampaignStore = require(script.Parent.CampaignStore)
local Tavern = require(script.Parent.Tavern)
local Guide = require(script.Parent.Guide)
local Cutscene = require(script.Parent.Cutscene)
local Prologue = require(script.Parent.Story.Prologue)
local TravelService = require(script.Parent.TravelService)
local CombatService = require(script.Parent.CombatService)
local BrumavaleService = require(script.Parent.BrumavaleService)
local KhazDorunService = require(script.Parent.KhazDorunService)
local Chapter3Service = require(script.Parent.Chapter3Service)
local Chapter4Service = require(script.Parent.Chapter4Service)
local OpenScene = require(script.Parent.OpenScene)
local LevelService = require(script.Parent.LevelService)
local Camp = require(script.Parent.Camp)
local Portraits = require(script.Parent.Portraits)
local RunService = game:GetService("RunService")

local CampaignService = {}

local TAVERN_AT = CFrame.new(0, 40, 0)
local AUTOSAVE = 180 -- seconds

type Party = { leader: number, leaderSlot: number, members: { number }, slots: { [string]: number } }

local party: Party? = nil
local getAppearance: ((Player) -> any)? = nil
local setProgress: (Player, number, { [string]: number }) -> any
local scenery = false -- the tavern's figures are all built
local clientReady = false
local DUMMIES = {
	{ race = "Elf", bodyType = "Feminine", skinTone = "ElfPale", face = "F_Serene", hair = "BlondStraight", hairColor = "Platinum", eyeColor = "Violet", outfit = "F5_Huntress" },
	{ race = "Dwarf", bodyType = "Masculine", skinTone = "DwarfFair", face = "M_Broad", hair = "Messy", hairColor = "Copper", beard = "BraidedBeard", outfit = "M1_Worker" },
	{ race = "Dragonborn", bodyType = "Feminine", skinTone = "ScaleRed", face = "F_Resolute", hair = "Auburn", hairColor = "Black", outfit = "F2_Scout" },
}
local DUMMY_NAMES = { "Lyra", "Doran", "Mira" }
local progress: CampaignStore.Progress? = nil
local rehearsal = false -- Studio: a scene being tried out (DevCena); nothing is saved
local canSave = false
local dirty = false
local tavern: Model? = nil
local stateRemote: RemoteEvent
local buildFigure: (any, CFrame, Instance) -> Model?
local nameOf: (Player) -> string

local function joinData(player: Player): any
	local ok, data = pcall(function()
		return player:GetJoinData().TeleportData
	end)
	return if ok and type(data) == "table" then data else nil
end

-- The slot a player plays here: the one the lobby sent, else the first with a character.
function CampaignService.SlotFor(player: Player, profile: any): number?
	local data = joinData(player)
	local slot = data and type(data.slots) == "table" and data.slots[tostring(player.UserId)]
	if type(slot) == "number" and profile.slots[slot] then
		return slot
	end
	for i = 1, 3 do
		if profile.slots[i] then
			return i
		end
	end
	return nil
end

-- Story progress: change it through here so it gets saved.
function CampaignService.Set(field: "scene" | "step", value: string)
	if progress then
		(progress :: any)[field] = value
		dirty = true
	end
end

function CampaignService.SetFlag(name: string, value: any)
	if progress then
		progress.flags[name] = value
		dirty = true
		if name == "nivel" and type(value) == "number" and not rehearsal then -- a milestone: everyone levels up
			LevelService.OnCampaignLevel(value)
		end
	end
end

local function save()
	if progress and canSave and not rehearsal then
		dirty = false
		CampaignStore.Save(progress)
	end
end

-- The order of the stools: the leader first, then the party as the lobby sent it, then anyone else.
local function seatOrder(): { Player }
	local order = {}
	local seen = {}
	if party then
		for _, id in party.members do
			local p = Players:GetPlayerByUserId(id)
			if p and not seen[p] then
				table.insert(order, p)
				seen[p] = true
			end
		end
	end
	for _, p in Players:GetPlayers() do
		if not seen[p] then
			table.insert(order, p)
			seen[p] = true
		end
	end
	return order
end

local function seat(player: Player, index: number)
	local model = tavern
	local stool = model and model:FindFirstChild("Stool" .. index)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (stool and stool:IsA("Seat") and character and humanoid) then
		return
	end
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	if stool.Occupant == humanoid then
		return
	end
	if humanoid.SeatPart then
		humanoid.Sit = false
		task.wait()
	end
	character:PivotTo(stool.CFrame * CFrame.new(0, 3, 0))
	stool:Sit(humanoid)
end

-- `keepCamera`: the clients leave their camera where it is (a road comes next, see OpenScene.leave)
local function broadcast(keepCamera: boolean?)
	local model = tavern
	if not model then
		return
	end
	local members = {}
	for i, p in seatOrder() do
		if i <= Tavern.STOOLS then
			table.insert(members, { userId = p.UserId, name = nameOf(p) })
		end
	end
	for _, p in Players:GetPlayers() do
		stateRemote:FireClient(p, {
			camera = model:GetPivot() * Tavern.CAMERA,
			tavern = model,
			walkPath = Tavern.WALK_PATH,
			members = members,
			scene = progress and progress.scene,
			step = progress and progress.step,
			keepCamera = keepCamera == true,
		})
	end
end

local function reseat(keepCamera: boolean?)
	if OpenScene.exploring then -- the party is walking in a chapter's place, not at the bar
		broadcast(keepCamera)
		return
	end
	for i, p in seatOrder() do
		if i <= Tavern.STOOLS then
			task.spawn(seat, p, i)
		end
	end
	broadcast(keepCamera)
end

local function buildTavern()
	local model = Tavern.Build(TAVERN_AT)
	model.Name = "Tavern"
	model.Parent = workspace
	tavern = model
	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	task.spawn(function()
		for _, npc in Tavern.NPCS do
			local at = TAVERN_AT * npc.at
			local figure = buildFigure(npc.look, at, npcs)
			if figure then
				figure.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				Tavern.Pose(figure, npc.pose, at)
				figure:SetAttribute("Life", npc.life or npc.pose)
			end
		end
		-- the Guide, waiting by the door (the opening cutscene starts from here)
		Guide.Build(buildFigure, TAVERN_AT, npcs)
		-- Studio: three stand-ins on the other stools, so camera shots are judged with a full
		-- party of four
		if RunService:IsStudio() then
			for i, look in DUMMIES do
				local stool = model:FindFirstChild("Stool" .. (i + 1))
				if stool and stool:IsA("BasePart") then
					local at = stool.CFrame * CFrame.new(0, 0.15, 0)
					local figure = buildFigure(look, at, npcs)
					if figure then
						figure.Name = "Dummy" .. i
						Tavern.Pose(figure, "sit", at)
						figure:SetAttribute("Life", "member")
					end
				end
			end
		end
		scenery = true
	end)
end

-- The first arrival decides the party and loads the campaign.
local function begin(first: Player)
	local data = joinData(first)
	if data and type(data.leader) == "number" then
		party = {
			leader = data.leader,
			leaderSlot = if type(data.leaderSlot) == "number" then data.leaderSlot else 1,
			members = if type(data.members) == "table" then data.members else { data.leader },
			slots = if type(data.slots) == "table" then data.slots else {},
		}
	else
		party = { leader = first.UserId, leaderSlot = 1, members = { first.UserId }, slots = {} }
	end
	local p = party :: Party
	local ok, loaded = CampaignStore.Load(p.leader, p.leaderSlot)
	canSave = ok
	-- Studio: with the attribute ResetCampaign on the Workspace, the campaign starts over (the
	-- fresh progress is saved over the old one)
	if RunService:IsStudio() and workspace:GetAttribute("ResetCampaign") == true then
		loaded = CampaignStore.Fresh(p.leader, p.leaderSlot)
		print("[Campaign] ResetCampaign: starting over")
	end
	progress = loaded
	loaded.sessions += 1
	loaded.members = table.clone(p.members)
	dirty = true
	save()
	print(`[Campaign] {p.leader}/{p.leaderSlot}: scene {loaded.scene}, step {loaded.step}, session {loaded.sessions}`)
end

-- `figure` builds an NPC with the game's look code; `name` is a player's character name.
function CampaignService.Start(figure: (any, CFrame, Instance) -> Model?, name: (Player) -> string, appearance: ((Player) -> any)?,
	progressSetter: ((Player, number, { [string]: number }) -> any)?, weaponSetter: ((Player, string) -> any)?)
	buildFigure = figure
	task.spawn(Portraits.Build, figure) -- the speakers' faces for the dialogue
	setProgress = progressSetter or function()
		return nil
	end
	nameOf = name
	getAppearance = appearance
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	stateRemote = Instance.new("RemoteEvent")
	stateRemote.Name = "CampaignState"
	stateRemote.Parent = remotes
	local ready = Instance.new("RemoteEvent")
	ready.Name = "CampaignReady"
	ready.Parent = remotes

	buildTavern()

	local function onPlayer(player: Player)
		if not party then
			begin(player)
		end
		player.CharacterAdded:Connect(function()
			task.wait(1) -- the look is applied first (CharacterService)
			reseat()
		end)
		if player.Character then
			reseat()
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(reseat)
	end)
	-- the client asks once its screen is set up
	ready.OnServerEvent:Connect(function()
		-- the tavern may still be building (the scenes are built at start): without it the
		-- client never gets its first state and its black arrival cover never lifts
		while not tavern do
			task.wait(0.1)
		end
		broadcast()
		clientReady = true
	end)

	-- the story, by scene: the Prologue's opening in the tavern (while it hasn't happened yet; in
	-- Studio it replays as long as the campaign is still in the tavern), then the trip on the
	-- travel board, which resumes where it was saved
	Cutscene.Start()
	local function context(shots: any): Cutscene.Context
		return {
			origin = TAVERN_AT,
			scene = tavern :: Model,
			shots = shots,
			setFlag = CampaignService.SetFlag,
			setStep = function(step)
				CampaignService.Set("step", step)
				save()
			end,
			names = function()
				local names = {}
				for _, pl in Players:GetPlayers() do
					names[pl.UserId] = nameOf(pl)
				end
				return names
			end,
		}
	end
	-- fights on the board: the party is who sits at the bar (and, in Studio, the stand-ins)
	CombatService.Start({
		party = function()
			local members = {}
			for i, pl in seatOrder() do
				local look = getAppearance and getAppearance(pl)
				if look and i <= Tavern.STOOLS then
					table.insert(members, { name = nameOf(pl), look = look, userId = pl.UserId })
				end
			end
			if RunService:IsStudio() then
				for i, look in DUMMIES do
					if #members < Tavern.STOOLS then
						table.insert(members, { name = DUMMY_NAMES[i], look = look })
					end
				end
			end
			return members
		end,
		build = buildFigure,
		getFlag = function(name)
			return progress and progress.flags[name]
		end,
		setWeapon = function(userId, weapon)
			local pl = Players:GetPlayerByUserId(userId)
			if pl and weaponSetter then
				weaponSetter(pl, weapon)
			end
		end,
	})
	Cutscene.combat = CombatService.Run
	-- Studio: the Workspace attribute DevNivel sets the campaign's and the characters' level
	-- exactly (to test levelling up; set it back to 1 to undo)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevNivel"):Connect(function()
			local n = workspace:GetAttribute("DevNivel")
			if type(n) == "number" then
				LevelService.Force(math.floor(n))
				CampaignService.SetFlag("nivel", math.floor(n))
			end
		end)
	end
	LevelService.Start({
		appearance = function(pl)
			return getAppearance and getAppearance(pl)
		end,
		setProgress = setProgress,
		campaignLevel = function()
			local n = progress and progress.flags.nivel
			return if type(n) == "number" then n else 1
		end,
		runic = function()
			return progress ~= nil and progress.flags.arma_runica == true
		end,
	})
	OpenScene.Start({
		build = buildFigure,
		players = function()
			local out = {}
			for i, pl in seatOrder() do
				if i <= Tavern.STOOLS then
					table.insert(out, pl)
				end
			end
			return out
		end,
		appearance = function(pl)
			return getAppearance and getAppearance(pl)
		end,
		nameOf = nameOf,
		getFlag = function(name)
			return progress and progress.flags[name]
		end,
		setFlag = CampaignService.SetFlag,
		getStep = function()
			return progress and progress.step or ""
		end,
		setStep = function(step)
			CampaignService.Set("step", step)
		end,
		setScene = function(scene)
			CampaignService.Set("scene", scene)
		end,
		save = save,
		names = function()
			local names = {}
			for _, pl in Players:GetPlayers() do
				names[pl.UserId] = nameOf(pl)
			end
			return names
		end,
		backToTavern = function(onward)
			reseat(onward)
		end,
	})
	local follow: () -> ()
	-- Studio: the Workspace attribute DevAcampamento (any change) plays a night at the camp
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevAcampamento"):Connect(function()
			local looks = {}
			for i, pl in seatOrder() do
				local look = getAppearance and getAppearance(pl)
				if look and i <= Tavern.STOOLS then
					table.insert(looks, look)
				end
			end
			for _, look in DUMMIES do
				if #looks < Tavern.STOOLS then
					table.insert(looks, look)
				end
			end
			task.spawn(Camp.Night, context({}), looks, Guide.LOOK, buildFigure, Guide.Dress)
		end)
	end
	local function travel(route: string)
		local looks = {}
		for i, pl in seatOrder() do
			local look = getAppearance and getAppearance(pl)
			if look and i <= Tavern.STOOLS then
				table.insert(looks, look)
			end
		end
		if RunService:IsStudio() then -- a full party of four to look at
			for _, look in DUMMIES do
				if #looks < Tavern.STOOLS then
					table.insert(looks, look)
				end
			end
		end
		TravelService.Begin({
			context = function()
				return context({})
			end,
			getFlag = function(name)
				return progress and progress.flags[name]
			end,
			setFlag = CampaignService.SetFlag,
			setScene = function(scene)
				CampaignService.Set("scene", scene)
			end,
			save = save,
			leader = function()
				return seatOrder()[1]
			end,
			looks = function()
				return looks
			end,
			guideLook = Guide.LOOK,
			build = buildFigure,
			dress = Guide.Dress,
			route = route,
			onArrive = function()
				follow()
			end,
		})
	end
	-- the story goes on from the scene saved: the road, a chapter, the next road...
	follow = function()
		local p = progress :: CampaignStore.Progress
		if p.scene == "KhazDorun" and p.step == "fim_capitulo_1" and p.flags.viagem2 == nil then
			-- saves from before the second road existed
			CampaignService.Set("scene", "Viagem2")
			CampaignService.Set("step", "inicio")
		end
		if p.scene == "Travel" then
			travel("estrada_norte")
		elseif p.scene == "Brumavale" then
			BrumavaleService.Run() -- Chapter 1, from where it was left
			follow()
		elseif p.scene == "Viagem2" then
			travel("khazdorun")
		elseif p.scene == "KhazDorun" then
			KhazDorunService.Run() -- Chapter 2
			follow()
		elseif p.scene == "Capitulo3" or p.scene == "Viagem3b" then
			travel(Chapter3Service.NextRoute(p.scene)) -- Chapter 3's roads
		elseif p.scene == "Ninho" or p.scene == "Elarin" then
			Chapter3Service.Run(p.scene)
			follow()
		elseif p.scene == "Capitulo4" then
			-- the last road starts where Chapter 3 ended: the place visited second
			local last = if p.flags.capitulo3_primeiro == "elarin" then "Ninho" else "Elarin"
			travel(if last == "Ninho" then "ninho_torre" else "elarin_torre")
		elseif p.scene == "Torre" then
			Chapter4Service.Run() -- the end of the campaign
			follow()
		else
			broadcast() -- back to the tavern's own camera
		end
	end
	task.spawn(function()
		while not (scenery and clientReady and progress) do
			task.wait(0.2)
		end
		task.wait(2.5)
		local p = progress :: CampaignStore.Progress
		if p.scene == "Tavern" and (p.step == "arrival" or RunService:IsStudio()) then
			local ctx = context(Prologue.SHOTS)
			Cutscene.context = ctx
			Cutscene.Play(ctx, Prologue.STEPS)
			CampaignService.Set("scene", "Travel")
			save()
		end
		follow()
	end)

	-- Studio: the Workspace attribute DevCena, "Scene/step/flag/flag=a+b..." (true, or a list), plays the
	-- story from there without touching the save: nothing is saved from then on, until the next playtest
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevCena"):Connect(function()
			local value = workspace:GetAttribute("DevCena")
			if type(value) ~= "string" or rehearsal or not progress then
				return
			end
			rehearsal = true
			local words = value:split("/")
			local copy = table.clone(progress)
			copy.flags = table.clone(progress.flags)
			copy.scene, copy.step = words[1], words[2] or ""
			for i = 3, #words do
				local name, items = words[i]:match("^(.-)=(.+)$")
				copy.flags[name or words[i]] = if items then items:split("+") else true
			end
			progress = copy
			follow()
		end)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			if dirty then
				save()
			end
		end
	end)
	game:BindToClose(save)
end

return CampaignService
