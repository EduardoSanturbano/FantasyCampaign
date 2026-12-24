--!strict
-- The tavern lobby: every player who finished their character sits at a bar in a party of their
-- own; they can invite the other players in the tavern, and whoever accepts moves to the
-- inviter's bar and sits on the next stool (at most Tavern.STOOLS per party). Each party has its
-- own copy of the tavern, far from the map, so parties never share stools.
--
-- Remotes (ReplicatedStorage/Remotes):
--   EnterTavern (RemoteEvent, client -> server): the client is ready (creator closed, screen
--     black); the server seats the character and sends the state.
--   PartyAction (RemoteEvent, client -> server): ("invite", userId) | ("accept", userId) |
--     ("decline", userId) | ("leave") | ("start": the leader takes the party to the campaign place).
--   PartyState (RemoteEvent, server -> client): what the tavern screen shows; see stateFor().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tavern = require(script.Parent.Tavern)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local TeleportService = game:GetService("TeleportService")

local PartyService = {}

type Party = {
	members: { Player }, -- members[1] is the leader, on stool 1
	tavern: Model,
	slot: number,
}

local TAVERN_ORIGIN = Vector3.new(0, 20, -3000)
local TAVERN_SPACING = 300

local partyOf: { [Player]: Party } = {}
local invitesTo: { [Player]: { Player } } = {} -- who invited each player, oldest first
local usedSlots: { [number]: boolean } = {}
local isReady: (Player) -> boolean = function()
	return false
end
local buildFigure: ((any, CFrame, Instance) -> Model?)? = nil
local nameOf: (Player) -> string = function(player)
	return player.DisplayName
end
local slotOf: (Player) -> number? = function()
	return nil
end
local starting: { [Party]: boolean } = {}
local returnToMenu: (Player) -> () = function() end
local stateRemote: RemoteEvent

local function freeSlot(): number
	local slot = 0
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true
	return slot
end

local function newParty(player: Player): Party
	local slot = freeSlot()
	local tavern = Tavern.Build(CFrame.new(TAVERN_ORIGIN + Vector3.new(slot * TAVERN_SPACING, 0, 0)))
	tavern.Name = "Tavern_" .. slot
	tavern.Parent = workspace
	-- the patrons and the barkeep (built with the players' look code; a few frames each)
	local origin = tavern:GetPivot()
	task.spawn(function()
		local npcs = Instance.new("Folder")
		npcs.Name = "NPCs"
		npcs.Parent = tavern
		for _, npc in Tavern.NPCS do
			if not tavern.Parent or not buildFigure then
				return
			end
			local at = origin * npc.at
			local figure = buildFigure(npc.look, at, npcs)
			if figure then
				figure.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- reaches clients whole
				Tavern.Pose(figure, npc.pose, at)
				figure:SetAttribute("Life", npc.life or npc.pose)
			end
		end
	end)
	local party = { members = { player }, tavern = tavern, slot = slot }
	partyOf[player] = party
	return party
end

local function dissolve(party: Party)
	usedSlots[party.slot] = nil
	party.tavern:Destroy()
end

-- Holds the character still on its stool: no walking or jumping off it.
local function lockInPlace(humanoid: Humanoid)
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
end

local function seat(player: Player, party: Party)
	local index = table.find(party.members, player)
	local stool = index and party.tavern:FindFirstChild("Stool" .. index)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (stool and stool:IsA("Seat") and character and humanoid and root) then
		return
	end
	lockInPlace(humanoid)
	if stool.Occupant == humanoid then
		return
	end
	if humanoid.SeatPart then
		humanoid.Sit = false
		task.wait()
	end
	root.Anchored = false
	character:PivotTo(stool.CFrame * CFrame.new(0, 3, 0))
	stool:Sit(humanoid)
end

-- Everyone keeps their own order: after a change, reseat each member on their stool.
local function reseat(party: Party)
	for _, member in party.members do
		task.spawn(seat, member, party)
	end
end

local function inTavern(player: Player): boolean
	return partyOf[player] ~= nil
end

-- What one player's tavern screen shows.
local function stateFor(player: Player)
	local party = partyOf[player]
	if not party then
		return nil
	end
	local members = {}
	for _, member in party.members do
		table.insert(members, { userId = member.UserId, name = nameOf(member) })
	end
	local invites = {}
	for _, from in invitesTo[player] or {} do
		table.insert(invites, { userId = from.UserId, name = nameOf(from) })
	end
	-- players you can invite: in the tavern, not in your party, not already invited by you
	local others = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and inTavern(other) and partyOf[other] ~= party then
			local pending = table.find(invitesTo[other] or {}, player) ~= nil
			table.insert(others, { userId = other.UserId, name = nameOf(other), invited = pending })
		end
	end
	return {
		members = members,
		leader = party.members[1].UserId,
		max = Tavern.STOOLS,
		invites = invites,
		players = others,
		camera = party.tavern:GetPivot() * Tavern.CAMERA,
		tavern = party.tavern,
		walkPath = Tavern.WALK_PATH,
		-- the leader can start the campaign once its place exists
		canStart = GameConfig.CAMPAIGN_PLACE_ID ~= 0 and party.members[1] == player,
		starting = starting[party] == true,
	}
end

local function broadcast()
	for player in partyOf do
		stateRemote:FireClient(player, stateFor(player))
	end
end

local function removeFromParty(player: Player)
	local party = partyOf[player]
	if not party then
		return
	end
	partyOf[player] = nil
	local index = table.find(party.members, player)
	if index then
		table.remove(party.members, index)
	end
	if #party.members == 0 then
		dissolve(party)
	else
		reseat(party)
	end
end

local function dropInvites(player: Player)
	invitesTo[player] = nil
	for _, list in invitesTo do
		local i = table.find(list, player)
		if i then
			table.remove(list, i)
		end
	end
end

-- The player sits at the bar: in their party if they have one, else in a new party of their own.
function PartyService.Enter(player: Player)
	if not isReady(player) then
		return
	end
	local party = partyOf[player] or newParty(player)
	seat(player, party)
	broadcast()
end

local function onAction(player: Player, action: unknown, userId: unknown)
	local party = partyOf[player]
	if not party or type(action) ~= "string" then
		return
	end
	local other = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	if action == "invite" and other and other ~= player and inTavern(other) and partyOf[other] ~= party then
		if #party.members >= Tavern.STOOLS then
			return
		end
		local list = invitesTo[other] or {}
		invitesTo[other] = list
		if not table.find(list, player) then
			table.insert(list, player)
		end
	elseif action == "accept" and other then
		local list = invitesTo[player] or {}
		local i = table.find(list, other)
		local target = partyOf[other]
		if not i or not target or target == party then
			return
		end
		table.remove(list, i)
		if #target.members >= Tavern.STOOLS then
			broadcast()
			return
		end
		removeFromParty(player)
		table.insert(target.members, player)
		partyOf[player] = target
		seat(player, target)
	elseif action == "decline" and other then
		local list = invitesTo[player] or {}
		local i = table.find(list, other)
		if i then
			table.remove(list, i)
		end
	elseif action == "start" and party.members[1] == player and GameConfig.CAMPAIGN_PLACE_ID ~= 0 and not starting[party] then
		-- the whole party goes to a private server of the campaign place; the destination reads
		-- who is in the party and which character slot each one plays from the teleport data
		starting[party] = true
		broadcast()
		local members = table.clone(party.members)
		local slots = {}
		for _, member in members do
			slots[tostring(member.UserId)] = slotOf(member)
		end
		task.spawn(function()
			local ok, err = pcall(function()
				local code = TeleportService:ReserveServer(GameConfig.CAMPAIGN_PLACE_ID)
				local options = Instance.new("TeleportOptions")
				options.ReservedServerAccessCode = code
				options:SetTeleportData({
					leader = members[1].UserId,
					leaderSlot = slotOf(members[1]),
					members = (function()
						local ids = {}
						for _, m in members do
							table.insert(ids, m.UserId)
						end
						return ids
					end)(),
					slots = slots,
				})
				TeleportService:TeleportAsync(GameConfig.CAMPAIGN_PLACE_ID, members, options)
			end)
			if not ok then
				warn(`[PartyService] Teleport failed: {err}`)
				starting[party] = nil
				broadcast()
			end
		end)
		return
	elseif action == "leave" and #party.members > 1 then
		removeFromParty(player)
		local own = newParty(player)
		seat(player, own)
	else
		return
	end
	broadcast()
end

-- `ready(player)` tells whether the player has a finished character (not in the creator);
-- `figure(look, at, parent)` builds an NPC with the game's look code (CharacterService.BuildFigure);
-- `name(player)` is the name shown for a player (their character's name).
function PartyService.Start(ready: (Player) -> boolean, figure: (any, CFrame, Instance) -> Model?, name: (Player) -> string, slot: (Player) -> number?, back: (Player) -> ())
	returnToMenu = back
	isReady = ready
	buildFigure = figure
	nameOf = name
	slotOf = slot
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local enter = Instance.new("RemoteEvent")
	enter.Name = "EnterTavern"
	enter.Parent = remotes
	local actions = Instance.new("RemoteEvent")
	actions.Name = "PartyAction"
	actions.Parent = remotes
	stateRemote = Instance.new("RemoteEvent")
	stateRemote.Name = "PartyState"
	stateRemote.Parent = remotes

	enter.OnServerEvent:Connect(PartyService.Enter)
	-- the tavern's back arrow: out of the party and the tavern, back to the menu
	local leaveTavern = Instance.new("RemoteFunction")
	leaveTavern.Name = "LeaveTavern"
	leaveTavern.Parent = remotes
	leaveTavern.OnServerInvoke = function(player)
		local party = partyOf[player]
		if not party or starting[party] then
			return false
		end
		dropInvites(player)
		removeFromParty(player)
		returnToMenu(player)
		broadcast()
		return true
	end
	actions.OnServerEvent:Connect(onAction)
	Players.PlayerRemoving:Connect(function(player)
		dropInvites(player)
		removeFromParty(player)
		broadcast()
	end)
	-- a respawned character goes back to its stool
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			local party = partyOf[player]
			if party then
				task.wait(0.5)
				seat(player, party)
			end
		end)
	end)
end

return PartyService
