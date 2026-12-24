--!strict
-- Travel on the board (TravelBoard): the party is one piece; each turn the leader rolls a d4
-- (everyone sees the same 3D die) and picks a hex within that many steps; the piece hops there.
-- Reaching an event totem plays its scene (Story/Travel, votes for everyone); entering Brumavale
-- ends the trip. Each turn is a part of the day (morning, afternoon, night). The position, the
-- turn and the events already met are saved in the campaign (flag "viagem").
--
-- Remotes: TravelState (server -> client, see send()) and TravelAction ("roll" | "move", q, r).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HexGrid = require(ReplicatedStorage.Shared.HexGrid)
local TravelBoard = require(script.Parent.TravelBoard)
local Cutscene = require(script.Parent.Cutscene)
local Camp = require(script.Parent.Camp)
local StoryFolder = script.Parent.Story
local Story: any = nil -- the route's scenes (Story/<route.story>)

local TravelService = {}

local PERIODS = { "Manhã", "Tarde", "Noite" }
local HOP = 0.3 -- seconds per hex
local SIGHT = 4 -- hexes the party sees around itself (the clouds clear that far: a whole d4)

export type Hooks = {
	context: () -> any, -- a Cutscene context (flags, names...)
	getFlag: (string) -> any,
	setFlag: (string, any) -> (),
	setScene: (string) -> (),
	save: () -> (),
	leader: () -> Player?,
	looks: () -> { any },
	guideLook: any,
	build: (any, CFrame, Instance) -> Model?,
	dress: (Model) -> (),
	onArrive: (() -> ())?, -- the trip is over: the next chapter starts
	route: string?, -- a TravelBoard.ROUTES id (default: the Prologue's road)
}

type State = { q: number, r: number, turn: number, done: { [string]: boolean }, arrived: boolean? }

local board: TravelBoard.Board
local hooks: Hooks
local state: State
local phase = "roll" -- roll | move | moving | event | camp | arrived
local moves = 0
local rollId = 0
local stateRemote: RemoteEvent
local joinedConnection: RBXScriptConnection? = nil

local seen: { [string]: boolean } = {} -- hexes cleared of clouds, on any road (flag "mapa_visto")

local function look(q: number, r: number)
	for _, k in TravelBoard.Reveal(board, q, r, SIGHT) do
		seen[k] = true
	end
end

local function save()
	local done = {}
	for id in state.done do
		table.insert(done, id)
	end
	local seenList = {}
	for k in seen do
		table.insert(seenList, k)
	end
	hooks.setFlag("mapa_visto", seenList)
	hooks.setFlag("viagem_turno", state.turn) -- the campaign's clock, carried to the next road
	hooks.setFlag(board.route.flag, { q = state.q, r = state.r, turn = state.turn, done = done, arrived = state.arrived })
	hooks.save()
end

local function send()
	local leader = hooks.leader()
	stateRemote:FireAllClients({
		phase = phase,
		q = state.q,
		r = state.r,
		moves = moves,
		rollId = rollId,
		leader = leader and leader.UserId or 0,
		day = math.floor((state.turn - 1) / 3) + 1,
		period = PERIODS[(state.turn - 1) % 3 + 1],
		periodIndex = (state.turn - 1) % 3 + 1,
		board = board.model,
		token = board.token,
	})
end

local function tile(q: number, r: number)
	return board.tiles[HexGrid.key(q, r)]
end

local function passable(q: number, r: number): boolean
	local t = tile(q, r)
	return t ~= nil and t.passable
end

local function stops(q: number, r: number): boolean
	local t = tile(q, r)
	return t ~= nil and t.model:GetAttribute("Stop") == true
end

-- the piece hops along the path, hex by hex
local function hop(path: { { number } })
	local base = board.tokenBase
	for _, step in path do
		local from = base.CFrame
		local to = board.world(step[1], step[2])
		local goal = CFrame.new(to + Vector3.new(0, 0.2, 0)) * from.Rotation
		local t = 0
		while t < HOP do
			t += RunService.Heartbeat:Wait()
			local a = math.min(1, t / HOP)
			local eased = a * a * (3 - 2 * a)
			local arc = math.sin(math.pi * a) * 1.1
			base.CFrame = from:Lerp(goal, eased) + Vector3.new(0, arc, 0)
		end
		base.CFrame = goal
		look(step[1], step[2])
	end
end

local function playScene(steps: { any })
	local ctx = hooks.context()
	local extra = 0
	local setFlag = ctx.setFlag
	ctx.setFlag = function(name, value)
		if name == "_turnos" then
			extra += value
		else
			setFlag(name, value)
		end
	end
	ctx.shots = {}
	Cutscene.context = ctx
	Cutscene.Play(ctx, steps)
	return extra
end

local function isNight(): boolean
	return (state.turn - 1) % 3 + 1 == 3
end

-- the night: no roll; the party camps (Camp) and it is morning
local function camp()
	phase = "camp"
	send()
	Camp.Night(hooks.context(), hooks.looks(), hooks.guideLook, hooks.build, hooks.dress)
	state.turn += 1
end

local function nextTurn(extra: number?)
	state.turn += 1 + (extra or 0)
	moves = 0
	if isNight() then
		save()
		camp()
	end
	phase = "roll"
	save()
	send()
end

local function arrive(q: number, r: number)
	local t = tile(q, r)
	local event = t and t.model:GetAttribute("Event")
	if type(event) == "string" and not state.done[event] then
		phase = "event"
		send()
		local extra = playScene(Story.EVENTS[event])
		state.done[event] = true
		t.model:SetAttribute("Stop", false)
		local marker = board.markers[event]
		if marker then
			marker:Destroy()
		end
		nextTurn(extra)
	elseif q == board.tiles[board.key(board.route.goal[1], board.route.goal[2])].q
		and r == board.tiles[board.key(board.route.goal[1], board.route.goal[2])].r then
		phase = "event"
		send()
		playScene(Story[board.route.arrivalKey or "ARRIVAL"])
		state.arrived = true
		phase = "arrived"
		hooks.setScene(board.route.arriveScene)
		save()
		send()
		if hooks.onArrive then
			task.spawn(hooks.onArrive)
		end
	else
		nextTurn()
	end
end

local function onAction(player: Player, action: unknown, q: unknown, r: unknown)
	if player ~= hooks.leader() then
		return
	end
	if action == "roll" and phase == "roll" then
		moves = math.random(1, 4) -- a d4: short steps, a slow trip
		rollId += 1
		phase = "move"
		send()
	elseif action == "move" and phase == "move" and type(q) == "number" and type(r) == "number" then
		local dist, prev = HexGrid.reach(state.q, state.r, moves, passable, stops)
		local d = dist[HexGrid.key(q, r)]
		if not d or d == 0 then
			return
		end
		local path = HexGrid.path(prev, q, r)
		phase = "moving"
		send()
		hop(path)
		state.q, state.r = q, r
		arrive(q, r)
	end
end

-- Starts (or resumes) the trip. Yields only while building.
function TravelService.Begin(h: Hooks)
	hooks = h
	if not stateRemote then
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		stateRemote = Instance.new("RemoteEvent")
		stateRemote.Name = "TravelState"
		stateRemote.Parent = remotes
		local actions = Instance.new("RemoteEvent")
		actions.Name = "TravelAction"
		actions.Parent = remotes
		actions.OnServerEvent:Connect(onAction)
		remotes:WaitForChild("CampaignReady").OnServerEvent:Connect(function()
			if board then
				task.defer(send)
			end
		end)
	end
	if board then
		board.model:Destroy() -- the board of a road already travelled
	end
	local route = TravelBoard.ROUTES[h.route or "estrada_norte"]
	Story = require(StoryFolder:FindFirstChild(route.story) :: ModuleScript)
	phase = "roll"
	moves = 0
	board = TravelBoard.Build(route)
	local saved = h.getFlag(route.flag)
	local sq, sr = HexGrid.fromOffset(route.start[1], route.start[2])
	-- a new road starts on the morning after the last one ended: the days go on counting through
	-- the whole campaign (each road used to start again on day 1)
	local last = h.getFlag("viagem_turno")
	local firstTurn = if type(last) == "number" then (math.floor((last - 1) / 3) + 1) * 3 + 1 else 1
	state = { q = sq, r = sr, turn = firstTurn, done = {} }
	local fresh = true
	if type(saved) == "table" and type(saved.q) == "number" then
		fresh = false
		state.q, state.r, state.turn = saved.q, saved.r, saved.turn or 1
		state.arrived = saved.arrived
		for _, id in saved.done or {} do
			state.done[id] = true
		end
	end
	for id in state.done do
		local c = route.events[id]
		local t = c and board.tiles[board.key(c[1], c[2])]
		if t then
			t.model:SetAttribute("Stop", false)
		end
		if board.markers[id] then
			board.markers[id]:Destroy()
		end
	end
	-- the clouds: what was seen on earlier roads stays clear, and the party sees around itself
	table.clear(seen)
	for _, k in (h.getFlag("mapa_visto") or {}) :: { string } do
		seen[k] = true
		TravelBoard.Clear(board, k)
	end
	for _, k in TravelBoard.Reveal(board, state.q, state.r, SIGHT, true) do
		seen[k] = true
	end
	TravelBoard.Token(board, h.looks(), h.guideLook, h.build, h.dress, board.world(state.q, state.r))
	phase = if state.arrived then "arrived" else "roll"
	task.wait(1)
	send()
	if state.arrived then -- the road was finished before: on to what comes after it
		hooks.setScene(route.arriveScene)
		save()
		if hooks.onArrive then
			task.spawn(hooks.onArrive)
		end
		return
	end
	if fresh then
		task.wait(1.5)
		phase = "event"
		send()
		playScene(Story[board.route.startKey or "START"])
		phase = "roll"
		save()
		send()
	elseif isNight() then -- saved at night: the camp first
		task.wait(1.5)
		camp()
		phase = "roll"
		save()
		send()
	end
	if not joinedConnection then
		joinedConnection = Players.PlayerAdded:Connect(function()
			task.wait(2)
			send()
		end)
	end
end

return TravelService
