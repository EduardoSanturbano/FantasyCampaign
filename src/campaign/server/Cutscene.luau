--!strict
-- Runs a cutscene: a list of steps (a story script, e.g. server/Story/Prologue) played the same
-- for every player. The server keeps the time and moves the actors; each client (client/
-- CutscenePlayer) shows the camera shots, the letterbox, the dialogue and the choices.
--
-- Positions in a script are in TAVERN space (the scene's origin); the camera shots are named and
-- defined by the script (`shots`). Every player sees the same shot: the party sits in fixed
-- places (the stools), so a shot frames the same people for everyone.
--
-- Steps (tables, `kind` first):
--   { "shot", name, ease? }               cut (or ease over `ease` seconds) to a named shot
--   { "say", speaker, text, hold? }       a line of dialogue; waits until read (or `hold` s)
--   { "wait", seconds }
--   { "door", open, seconds? }            swings the tavern door open or shut
--   { "place", actor, cframe }            puts an actor somewhere at once (feet at cframe)
--   { "walk", actor, { points }, speed? } walks an actor through points (feet), turning to them
--   { "face", actor, point }              turns an actor toward a point
--   { "choice", id, prompt, { options }, branches, timeout? }
--        options = { { id, label } }; everyone votes; majority wins (ties: luck); the winning
--        option's branch (a list of steps) plays next; the choice is saved as a flag
--   { "flag", name, value }
--   { "progress", step }                   saves how far the story is (CampaignService)
--   { "party", { spots }, lookAt }         puts the players' characters on spots (scene space)
--   { "hide", actor, hidden }             makes an actor invisible (or visible again)
--   { "show", group, on }                 turns a group of the scene's props on or off (SceneKit)
--   { "check", attr, die, min, { pass = steps, fail = steps }, flag? }
--        the party member with the most of `attr` rolls die + attr against `min`; everyone
--        sees the numbers; the outcome's branch plays (and is saved in `flag`)
--   { "combat", id, { win = steps, lose = steps }, spec? }   (spec: CombatService.Spec)
--        a fight on the board; the scene steps aside and comes back with the outcome's branch
--        (saved as the flag "combate_<id>")
-- Actors are figures in the scene by name (the Guide...), found under the tavern's NPCs.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local SceneKit = require(script.Parent.SceneKit)

local Cutscene = {}

export type Context = {
	origin: CFrame, -- the scene's origin (tavern pivot)
	scene: Model, -- the tavern
	shots: { [string]: { from: Vector3, at: Vector3?, follow: string?, fov: number? } },
	setFlag: (string, any) -> (),
	setStep: (string) -> (),
	names: () -> { [number]: string }, -- userId -> character name (for the vote list)
	vars: { [string]: any }?, -- story variables for {name} in lines
	party: (() -> { Model })?, -- the players' characters (for "party")
	best: ((string) -> (string, number))?, -- who in the party has the most of an attribute
}

local event: RemoteEvent
local voteRemote: RemoteEvent
local currentChoice: { id: string, options: { any }, votes: { [Player]: string } }? = nil

local CHOICE_TIME = 20

local function send(payload: { [string]: any })
	event:FireAllClients(payload)
end

local function actor(ctx: Context, name: string): Model?
	local npcs = ctx.scene:FindFirstChild("NPCs")
	local m = npcs and npcs:FindFirstChild(name)
	return if m and m:IsA("Model") then m else nil
end

local function rootOf(m: Model): BasePart?
	return m:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Moves a figure so its root lands on `target` (the rest of the model keeps its place relative
-- to the root).
local function moveRoot(m: Model, target: CFrame)
	local root = rootOf(m)
	if root then
		m:PivotTo(target * root.CFrame:ToObjectSpace(m:GetPivot()))
	end
end

-- feet position (tavern space) -> the root's world CFrame facing `look` (world)
local function stand(ctx: Context, m: Model, feet: Vector3, look: Vector3?): CFrame
	local world = ctx.origin:PointToWorldSpace(feet)
	local up = Vector3.new(0, 3 * m:GetScale(), 0)
	if look and (Vector3.new(look.X, 0, look.Z) - Vector3.new(world.X, 0, world.Z)).Magnitude > 0.01 then
		return CFrame.lookAt(world + up, Vector3.new(look.X, world.Y, look.Z) + up)
	end
	local root = rootOf(m)
	return CFrame.new(world + up) * (if root then root.CFrame.Rotation else CFrame.identity)
end

local function readingTime(text: string): number
	return 1.4 + utf8.len(text) :: number * 0.05
end

-- The door: rotates its leaf (wood and iron) around the hinge on its left side, inward, as far
-- as it goes without hitting the bench of the table beside it.
local DOOR_OPEN = 76
local doorClosed: { [BasePart]: CFrame } = {}
local leafClosed: { [Model]: CFrame } = {}
local function swingDoor(ctx: Context, open: boolean, seconds: number)
	-- the light in the doorways (Tavern "Light", the church's "DoorLight"): on as the leaves start
	-- to part, off once they have shut
	for _, glow in ctx.scene:GetDescendants() do
		if glow:IsA("BasePart") and (glow.Name == "DoorLight" or (glow.Name == "Light" and glow.Parent and glow.Parent.Name == "Door")) then
			if open then
				glow.Transparency = 0
			else
				task.delay(seconds, function()
					glow.Transparency = 1
				end)
			end
		end
	end
	-- hinged leaves (a model whose pivot is its hinge, with its "Swing" angle in degrees)
	for _, leaf in ctx.scene:GetDescendants() do
		local swing = leaf:GetAttribute("Swing")
		if leaf:IsA("Model") and type(swing) == "number" then
			local closed = leafClosed[leaf] or leaf:GetPivot()
			leafClosed[leaf] = closed
			local from = leaf:GetPivot()
			local goal = if open then closed * CFrame.Angles(0, math.rad(swing), 0) else closed
			task.spawn(function()
				local t = 0
				while t < seconds do
					t += RunService.Heartbeat:Wait()
					local a = TweenService:GetValue(math.min(1, t / seconds), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
					leaf:PivotTo(from:Lerp(goal, a))
				end
			end)
		end
	end
	local door: Model? = nil
	for _, m in ctx.scene:GetChildren() do
		if m.Name == "Door" and m:IsA("Model") then
			door = m
		end
	end
	if not door then
		return
	end
	local pivot = door:GetPivot()
	local hinge = pivot * CFrame.new(-2.5, 0, 0) -- the leaf's left edge
	for _, p in door:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Wood" or p.Name == "Iron") then
			if not doorClosed[p] then
				doorClosed[p] = p.CFrame
			end
			local closed = doorClosed[p]
			local goal = if open then hinge * CFrame.Angles(0, math.rad(-DOOR_OPEN), 0) * hinge:ToObjectSpace(closed) else closed
			TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = goal }):Play()
		end
	end
end

local function walk(ctx: Context, m: Model, points: { Vector3 }, speed: number)
	local root = rootOf(m)
	if not root then
		return
	end
	CollectionService:AddTag(m, "Strider") -- the clients swing its legs while it walks
	m:SetAttribute("Walking", true)
	for _, p in points do
		local from = root.CFrame
		local goal = stand(ctx, m, p, ctx.origin:PointToWorldSpace(p))
		local distance = (goal.Position - from.Position).Magnitude
		if distance > 0.05 then
			local facing = CFrame.lookAt(from.Position, Vector3.new(goal.Position.X, from.Position.Y, goal.Position.Z))
			local t, total = 0, distance / speed
			while t < total do
				t += RunService.Heartbeat:Wait()
				local a = math.min(1, t / total)
				local pos = from.Position:Lerp(goal.Position, a)
				-- turn toward the way during the first moment of each leg
				local turn = math.min(1, t / 0.25)
				moveRoot(m, CFrame.new(pos) * from.Rotation:Lerp(facing.Rotation, turn))
			end
		end
	end
	m:SetAttribute("Walking", false)
end

local function vote(choice: { id: string, options: { any }, votes: { [Player]: string } }, ctx: Context)
	local counts, voters = {}, {}
	local names = ctx.names()
	for player, option in choice.votes do
		counts[option] = (counts[option] or 0) + 1
		voters[option] = voters[option] or {}
		table.insert(voters[option], names[player.UserId] or player.DisplayName)
	end
	send({ op = "votes", id = choice.id, counts = counts, voters = voters })
end

local runStep: (ctx: Context, step: { any }) -> ()

local function runSteps(ctx: Context, steps: { { any } })
	for _, step in steps do
		runStep(ctx, step)
	end
end

runStep = function(ctx: Context, step: { any })
	local kind = step[1]
	if kind == "shot" then
		local shot = ctx.shots[step[2]]
		assert(shot, "no shot " .. tostring(step[2]))
		local follow = shot.follow and actor(ctx, shot.follow)
		send({
			op = "shot",
			from = ctx.origin:PointToWorldSpace(shot.from),
			at = if shot.at then ctx.origin:PointToWorldSpace(shot.at) else nil,
			follow = follow,
			fov = shot.fov or 60,
			ease = step[3] or 0,
		})
	elseif kind == "say" then
		-- {name} in a line is a story variable (ctx.vars), e.g. who has the most Carisma
		local text = (step[3] :: string):gsub("{(%w+)}", function(name)
			local v = ctx.vars and ctx.vars[name]
			return if v ~= nil then tostring(v) else "{" .. name .. "}"
		end)
		send({ op = "say", speaker = step[2], text = text })
		task.wait(step[4] or readingTime(text))
	elseif kind == "wait" then
		task.wait(step[2])
	elseif kind == "door" then
		swingDoor(ctx, step[2], step[3] or 1.2)
		task.wait(step[3] or 1.2)
	elseif kind == "place" then
		local m = actor(ctx, step[2])
		if m then
			local cf: CFrame = step[3]
			moveRoot(m, stand(ctx, m, cf.Position, ctx.origin:PointToWorldSpace(cf.Position + cf.LookVector)))
		end
	elseif kind == "walk" then
		local m = actor(ctx, step[2])
		if m then
			walk(ctx, m, step[3], step[4] or 4)
		end
	elseif kind == "face" then
		local m = actor(ctx, step[2])
		local root = m and rootOf(m)
		if m and root then
			local look = ctx.origin:PointToWorldSpace(step[3])
			local start = root.CFrame
			local goal = CFrame.lookAt(root.Position, Vector3.new(look.X, root.Position.Y, look.Z))
			for k = 1, 12 do
				moveRoot(m, start:Lerp(goal, k / 12))
				task.wait(0.03)
			end
		end
	elseif kind == "choice" then
		local id, prompt, options, branches = step[2], step[3], step[4], step[5]
		local timeout = step[6] or CHOICE_TIME
		local choice = { id = id, options = options, votes = {} }
		currentChoice = choice
		send({ op = "choice", id = id, prompt = prompt, options = options, timeout = timeout })
		local started = os.clock()
		while os.clock() - started < timeout do
			local voted = 0
			for _ in choice.votes do
				voted += 1
			end
			if voted >= #Players:GetPlayers() and voted > 0 then
				task.wait(0.8) -- let everyone see the last vote land
				break
			end
			task.wait(0.1)
		end
		currentChoice = nil
		-- majority; ties (and no votes at all) by luck among the most voted
		local counts = {}
		for _, option in choice.votes do
			counts[option] = (counts[option] or 0) + 1
		end
		local best, top = {}, 0
		for _, o in options do
			local c = counts[o[1]] or 0
			if c > top then
				best, top = { o[1] }, c
			elseif c == top then
				table.insert(best, o[1])
			end
		end
		local winner = best[math.random(1, #best)]
		send({ op = "result", id = id, option = winner })
		ctx.setFlag(id, winner)
		task.wait(1.2)
		if branches and branches[winner] then
			runSteps(ctx, branches[winner])
		end
	elseif kind == "combat" then
		-- the scene steps aside for the fight (server/CombatService), then goes on with the
		-- branch of its outcome
		local fight = Cutscene.combat
		if fight then
			send({ op = "end" })
			local outcome = fight(step[2], step[4])
			ctx.setFlag("combate_" .. tostring(step[2]), outcome)
			send({ op = "begin" })
			task.wait(0.8)
			local branches = step[3]
			if branches and branches[outcome] then
				runSteps(ctx, branches[outcome])
			end
		end
	elseif kind == "check" then
		-- whoever has the most of the attribute rolls for the party, everyone sees the numbers
		local attr, die, min, branches = step[2], step[3], step[4], step[5]
		local name, bonus = "", 0
		if ctx.best then
			name, bonus = ctx.best(attr)
		end
		local roll = math.random(1, die)
		local total = roll + bonus
		local ok = total >= min
		local attrNames = { str = "Força", agi = "Agilidade", vig = "Vigor", int = "Intelecto", per = "Percepção", cha = "Carisma" }
		send({ op = "say", speaker = "", text = `{name} rola o d{die}: {roll} + {bonus} {attrNames[attr] or attr} = {total}  (mínimo {min})` })
		task.wait(2.6)
		local outcome = if ok then "pass" else "fail"
		if step[6] then
			ctx.setFlag(step[6], outcome)
		end
		if branches and branches[outcome] then
			runSteps(ctx, branches[outcome])
		end
	elseif kind == "party" then
		-- the players' characters to these spots (scene space), facing a point
		local spots: { Vector3 } = step[2]
		local look = ctx.origin:PointToWorldSpace(step[3])
		for i, character in (if ctx.party then ctx.party() else {}) :: { Model } do
			local spot = spots[(i - 1) % #spots + 1]
			local feet = ctx.origin:PointToWorldSpace(spot)
			local up = Vector3.new(0, 3 * character:GetScale(), 0)
			character:PivotTo(CFrame.lookAt(feet + up, Vector3.new(look.X, feet.Y, look.Z) + up))
		end
	elseif kind == "hide" then
		-- an actor out of sight (or back): `{ "hide", actor, true|false }`
		local m = actor(ctx, step[2])
		if m then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.Transparency = if step[3] then 1 elseif d.Name == "HumanoidRootPart" then 1 else 0
				end
			end
		end
	elseif kind == "show" then
		-- a group of the scene's props (SceneKit `group`) on or off
		SceneKit.show(ctx.scene, step[2], step[3] ~= false)
	elseif kind == "flag" then
		ctx.setFlag(step[2], step[3])
	elseif kind == "progress" then
		ctx.setStep(step[2])
	end
end

function Cutscene.Play(ctx: Context, steps: { { any } })
	send({ op = "begin" })
	task.wait(0.8)
	runSteps(ctx, steps)
	send({ op = "end" })
end

function Cutscene.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	event = Instance.new("RemoteEvent")
	event.Name = "Cutscene"
	event.Parent = remotes
	voteRemote = Instance.new("RemoteEvent")
	voteRemote.Name = "CutsceneVote"
	voteRemote.Parent = remotes
	voteRemote.OnServerEvent:Connect(function(player, id, option)
		local choice = currentChoice
		if not choice or choice.id ~= id or type(option) ~= "string" then
			return
		end
		for _, o in choice.options do
			if o[1] == option then
				choice.votes[player] = option
			end
		end
		-- live votes for everyone (names go through the game's own name lookup)
		vote(choice, Cutscene.context :: Context)
	end)
end

Cutscene.context = nil :: Context?
-- plays a fight by id and returns "win" or "lose" (set by CampaignService: CombatService.Run)
Cutscene.combat = nil :: ((string, any) -> string)?

return Cutscene
