--!strict
-- A fight on the board (docs/DESIGN.md, "Combate"): the party against the grey hoods on the
-- combat field (CombatArena). The server decides everything (order, rolls, damage); each client
-- (client/CombatView) shows the board, lets its player move and pick actions, and plays the
-- close-ups and the 3D dice.
--
-- Rules (shared/CombatRules): the order is by Agilidade plus a hidden d6. On your turn you may
-- move once (up to your move, around rocks and people) and then do ONE action, which ends the
-- turn; or end it yourself; or the 20 seconds run out. An action is one roll: its die plus its
-- attribute; at or above the minimum it works, and the total is the damage (or the life healed).
-- At 0 life a fighter falls. The fight ends when one side has nobody standing.
-- Party members with no player (the Studio stand-ins) and the enemies are played by the server.
--
-- Remotes: CombatState (server -> clients, see send()), CombatFx (an action to play:
-- see resolve()), CombatAction ("move", q, r | "act", skillId, targetId | "end") and, in Studio,
-- CombatTest (F6 starts a practice fight).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HexGrid = require(ReplicatedStorage.Shared.HexGrid)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local CombatMotions = require(ReplicatedStorage.Shared.CombatMotions)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local CombatArena = require(script.Parent.CombatArena)
local Enemies = require(script.Parent.Enemies)
local Tavern = require(script.Parent.Tavern)

local CombatService = {}

local STEP_TIME = 0.32 -- seconds per hex when walking
local ENEMY_ORDER = { "bandido", "arqueiro", "bandido", "bandido" }

export type Member = { name: string, look: any, userId: number? }
export type Hooks = {
	party: () -> { Member },
	build: (any, CFrame, Instance) -> Model?,
	getFlag: (string) -> any,
	setWeapon: ((number, string) -> ())?, -- keeps a player's weapon choice on their character
}

type Fighter = {
	id: string,
	name: string,
	side: "party" | "enemy",
	kind: string?, -- enemy kind
	race: string?,
	userId: number?,
	stats: CombatRules.Stats,
	life: number,
	max: number,
	defense: number,
	move: number,
	skills: { string },
	uses: { [string]: number },
	q: number,
	r: number,
	down: boolean,
	figure: Model?,
	weapon: string?, -- the party's: the weapon in hand (shared/Equipment)
	locked: { any }?, -- the weapon's actions its attributes don't reach yet
	extra: { string }?, -- the actions that don't come from the weapon (knives, race, balm)
	status: { [string]: CombatRules.Status }, -- the states actions left on it (CombatRules.STATUS)
}

local hooks: Hooks
local stateRemote: RemoteEvent
local fxRemote: RemoteEvent
local fighters: { [string]: Fighter } = {}
local order: { string } = {}
local current: string? = nil
local phase = "idle" -- idle | turn | moving | acting | over
local moved = false
local turnDone = false
local busy = false
local deadline = 0
local result: string? = nil
local running = false
local arena: CombatArena.Arena
local rng = Random.new()

-- ------------------------------------------------------------------ state
local function publicFighter(f: Fighter): any
	return {
		id = f.id, name = f.name, side = f.side, race = f.race, userId = f.userId, kind = f.kind,
		life = f.life, max = f.max, defense = f.defense, move = f.move, stats = f.stats,
		skills = f.skills, uses = f.uses, q = f.q, r = f.r, down = f.down, figure = f.figure,
		weapon = f.weapon, locked = f.locked, status = f.status,
		owned = if f.side == "party" then Equipment.Owned(hooks.getFlag("arma_runica") == true) else nil,
	}
end

local function send()
	local list = {}
	for _, id in order do
		table.insert(list, publicFighter(fighters[id]))
	end
	local blocked = {}
	for k in arena.blocked do
		table.insert(blocked, k)
	end
	stateRemote:FireAllClients({
		active = phase ~= "idle",
		origin = arena.origin,
		look = arena.kind,
		blocked = blocked,
		fighters = list,
		current = current,
		phase = phase,
		moved = moved,
		deadline = deadline,
		result = result,
	})
end

-- ------------------------------------------------------------------ the board
local function occupant(q: number, r: number): Fighter?
	for _, f in fighters do
		if f.q == q and f.r == r and not (f.down and f.side == "enemy") then
			return f
		end
	end
	return nil
end

local function reachOf(f: Fighter): ({ [string]: number }, { [string]: { number } })
	return HexGrid.reach(f.q, f.r, f.move, function(q, r)
		return CombatRules.Inside(q, r) and not arena.blocked[HexGrid.key(q, r)] and occupant(q, r) == nil
	end, function()
		return false
	end)
end

local function rootOf(f: Fighter): BasePart?
	local fig = f.figure
	return fig and fig:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function standAt(f: Fighter, pos: Vector3, look: Vector3)
	local root = rootOf(f)
	local fig = f.figure
	if not (root and fig) then
		return
	end
	local up = Vector3.new(0, 3 * fig:GetScale(), 0)
	local flatLook = Vector3.new(look.X, pos.Y, look.Z)
	if (flatLook - pos).Magnitude < 0.01 then
		flatLook = pos + root.CFrame.LookVector
	end
	root.CFrame = CFrame.lookAt(pos + up, flatLook + up)
end

local function face(f: Fighter, toward: Vector3)
	local root = rootOf(f)
	local fig = f.figure
	if not (root and fig) then
		return
	end
	local start = root.CFrame
	local flat = Vector3.new(toward.X, start.Position.Y, toward.Z)
	if (flat - start.Position).Magnitude < 0.01 then
		return
	end
	local goal = CFrame.lookAt(start.Position, flat)
	for k = 1, 8 do
		root.CFrame = start:Lerp(goal, k / 8)
		task.wait(0.02)
	end
end

local function walk(f: Fighter, path: { { number } })
	local root = rootOf(f)
	local fig = f.figure
	if not (root and fig) then
		return
	end
	fig:SetAttribute("Moving", true)
	local up = Vector3.new(0, 3 * fig:GetScale(), 0)
	for _, step in path do
		local from = root.CFrame
		local to = arena.world(step[1], step[2]) + up
		local facing = CFrame.lookAt(from.Position, Vector3.new(to.X, from.Position.Y, to.Z))
		local t = 0
		while t < STEP_TIME do
			t += RunService.Heartbeat:Wait()
			local a = math.min(1, t / STEP_TIME)
			root.CFrame = CFrame.new(from.Position:Lerp(to, a)) * from.Rotation:Lerp(facing.Rotation, math.min(1, a * 3))
		end
		f.q, f.r = step[1], step[2]
	end
	fig:SetAttribute("Moving", false)
end

-- pushed to the next hex, still facing whoever pushed
local function shove(f: Fighter, step: { number })
	local root = rootOf(f)
	local fig = f.figure
	if not (root and fig) then
		return
	end
	f.q, f.r = step[1], step[2]
	local from, to = root.Position, arena.world(step[1], step[2]) + Vector3.new(0, 3 * fig:GetScale(), 0)
	local t = 0
	while t < 0.5 do
		t += RunService.Heartbeat:Wait()
		local a = 1 - (1 - math.min(1, t / 0.5)) ^ 2
		root.CFrame = root.CFrame.Rotation + from:Lerp(to, a)
	end
end

local function fall(f: Fighter)
	local root = rootOf(f)
	local fig = f.figure
	if not (root and fig) then
		return
	end
	fig:SetAttribute("Down", true)
	local start = root.CFrame
	if fig:GetAttribute("Beast") then -- a beast rolls on its side where it stands
		local side = start * CFrame.new(0, -2.05, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.new(0, 0.7, 0)
		for k = 1, 12 do
			root.CFrame = start:Lerp(side, k / 12)
			task.wait(0.03)
		end
		return
	end
	local floor = arena.world(f.q, f.r)
	-- on the back, the feet toward where it stood facing
	local goal = CFrame.new(floor + Vector3.new(0, 0.55 * fig:GetScale(), 0)) * start.Rotation * CFrame.Angles(math.rad(90), 0, 0)
		* CFrame.new(0, 0, 0)
	for k = 1, 12 do
		root.CFrame = start:Lerp(goal, k / 12)
		task.wait(0.03)
	end
end

-- ------------------------------------------------------------------ actions
local function skillOf(id: string): CombatRules.Skill?
	return CombatRules.SKILLS[id]
end

local function canTarget(f: Fighter, skill: CombatRules.Skill, t: Fighter): boolean
	if skill.target == "self" then
		return t == f
	end
	if t.down then
		return false
	end
	if skill.target == "enemy" and t.side == f.side then
		return false
	end
	if skill.target == "ally" and t.side ~= f.side then
		return false
	end
	return HexGrid.distance(f.q, f.r, t.q, t.r) <= skill.range
end

local function hasUse(f: Fighter, skill: CombatRules.Skill): boolean
	return skill.uses == nil or (f.uses[skill.id] or 0) > 0
end

local function list(): { Fighter }
	local out = {}
	for _, id in order do
		table.insert(out, fighters[id])
	end
	return out
end

local function blockedAt(q: number, r: number): boolean
	return not CombatRules.Inside(q, r) or arena.blocked[HexGrid.key(q, r)] == true or occupant(q, r) ~= nil
end

-- where a push sends the target: the next hex straight away from the one pushing (nil: something
-- is in the way)
local function pushTo(f: Fighter, t: Fighter): { number }?
	local d = HexGrid.distance(f.q, f.r, t.q, t.r)
	local best, bestScore = nil, -math.huge
	for _, dir in HexGrid.DIRS do
		local q, r = t.q + dir[1], t.r + dir[2]
		if HexGrid.distance(f.q, f.r, q, r) > d then
			-- the most in line: the same step as from the pusher to the target
			local score = -math.abs((t.q - f.q) - dir[1] * d) - math.abs((t.r - f.r) - dir[2] * d)
			if score > bestScore then
				best, bestScore = { q, r }, score
			end
		end
	end
	if best and not blockedAt(best[1], best[2]) then
		return best
	end
	return nil
end

local function giveStatus(t: Fighter, id: string, turns: number, value: number?, by: string)
	t.status[id] = { turns = turns, value = value, by = by }
end

local function knockDown(t: Fighter)
	t.down = true
	table.clear(t.status)
	task.spawn(fall, t)
end

-- who has something to stop a blade with
local PARRY = { bandido = true, anao_tomado = true, thrain = true }
local function canParry(t: Fighter): boolean
	if t.kind then
		return PARRY[t.kind] == true
	end
	return t.weapon ~= "arco"
end

-- One action: the roll is decided here; every client plays it (close-up on whoever acts, the 3D
-- die, the strike, the numbers over everyone it reaches), then the lives and states change and
-- the turn ends. One roll for everyone reached; each is measured against its own minimum.
local function resolve(f: Fighter, skill: CombatRules.Skill, t: Fighter)
	phase = "acting"
	send()
	if t ~= f then
		face(f, arena.world(t.q, t.r))
	end
	if skill.uses then
		f.uses[skill.id] = (f.uses[skill.id] or 0) - 1
	end
	local all = list()
	local roll = rng:NextInteger(1, skill.die)
	local bonus = CombatRules.RollBonus(skill, f, t, all)
	local total = roll + bonus
	local min = CombatRules.MinAgainst(skill, t)
	local ok = total >= min
	-- what the roll spent: inspiration, and the shadows when striking from them
	f.status.inspirado = nil
	if skill.kind == "attack" then
		f.status.furtivo = nil
	end
	local hits = {}
	for _, o in CombatRules.Reached(skill, f, t, all) do
		local m = if o == t then min else CombatRules.MinAgainst(skill, o)
		local hit = total >= m
		local entry: any = { id = o.id, ok = hit, amount = if hit and skill.kind ~= "buff" then total else 0, status = nil }
		if hit then
			if skill.status then
				entry.status = skill.status.id
			end
			if skill.stunOver and total >= m + skill.stunOver then
				entry.status = "atordoado"
			end
			if skill.push and o == t then
				local to = pushTo(f, o)
				if to then
					entry.push = to
				else
					entry.status = "atordoado" -- pushed into something
				end
			end
		end
		table.insert(hits, entry)
	end
	-- how it looks (shared/CombatMotions): the blow, or what goes wrong; the ones attacked turn to it
	local reached = false
	for _, h in hits do
		reached = reached or h.ok
		local o = fighters[h.id]
		if skill.kind == "attack" and o and o ~= f then
			task.spawn(face, o, arena.world(f.q, f.r))
		end
	end
	local beast = f.figure ~= nil and f.figure:GetAttribute("Beast") == true
	local motion = CombatMotions.Choose(skill, reached, roll, min - total, canParry(t), beast, rng)
	local strikeAt, length = CombatMotions.Times(motion, skill.kind)
	fxRemote:FireAllClients({
		motion = motion, actor = f.id, target = t.id, skill = skill.id, die = skill.die, roll = roll, bonus = bonus,
		bonusName = CombatRules.BonusName(skill), total = total, min = min, ok = ok, amount = hits[1].amount,
		actorName = f.name, targetName = t.name, hits = hits,
	})
	task.wait(CombatMotions.ROLL + strikeAt)
	for _, h in hits do
		local o = fighters[h.id]
		if not (o and h.ok) then
			continue
		end
		if skill.kind == "attack" then
			o.life = math.max(0, o.life - h.amount)
		elseif skill.kind == "heal" then
			o.life = math.min(o.max, o.life + h.amount)
		end
		if o.life <= 0 then
			knockDown(o)
			continue
		end
		if h.status == "atordoado" then
			giveStatus(o, "atordoado", 1, nil, f.id)
		end
		if skill.status then
			giveStatus(o, skill.status.id, skill.status.turns, skill.status.value, f.id)
		end
		if h.push then
			task.spawn(shove, o, h.push)
		end
	end
	send()
	task.wait(length - strikeAt)
end

-- The start of a fighter's turn: bleeding and burning hurt, then the states count one turn down.
-- Returns whether it can act (not stunned, still standing) and whether it can walk (not held).
local function startTurn(f: Fighter): (boolean, boolean, string?)
	for _, id in { "sangrando", "queimando" } do
		local st = f.status[id]
		if st and not f.down then
			local v = st.value or 1
			fxRemote:FireAllClients({ tick = true, target = f.id, amount = v, status = id, targetName = f.name })
			task.wait(0.9)
			f.life = math.max(0, f.life - v)
			if f.life <= 0 then
				knockDown(f)
			end
			send()
			task.wait(0.5)
		end
	end
	if f.down then
		return false, false, nil
	end
	local stunned = f.status.atordoado ~= nil
	local held = f.status.preso ~= nil
	local taunt = f.status.provocado and f.status.provocado.by
	for id, st in f.status do
		st.turns -= 1
		if st.turns <= 0 then
			f.status[id] = nil
		end
	end
	if stunned then
		fxRemote:FireAllClients({ tick = true, target = f.id, amount = 0, status = "atordoado", targetName = f.name })
		task.wait(1.2)
	end
	return not stunned, not held, taunt
end

local function sideAlive(side: string): boolean
	for _, f in fighters do
		if f.side == side and not f.down then
			return true
		end
	end
	return false
end

-- ------------------------------------------------------------------ the server's own fighters
local function opponents(f: Fighter, taunt: string?): { Fighter }
	local by = taunt and fighters[taunt]
	if by and not by.down then
		return { by } -- provoked: only the one who provoked it
	end
	local out, hidden = {}, {}
	for _, o in fighters do
		if o.side ~= f.side and not o.down then
			table.insert(if o.status.furtivo then hidden else out, o)
		end
	end
	return if #out > 0 then out else hidden -- the ones in the shadows only when nobody else is left
end

local function ai(f: Fighter, canWalk: boolean, taunt: string?)
	-- a party stand-in low on life catches its breath
	if f.side == "party" and f.life < f.max * 0.4 then
		local s = skillOf("folego")
		if s and table.find(f.skills, "folego") then
			resolve(f, s, f)
			return
		end
	end
	local opp = opponents(f, taunt)
	if #opp == 0 then
		return
	end
	local dist, prev = reachOf(f)
	if not canWalk then -- held: only where it stands
		dist, prev = { [HexGrid.key(f.q, f.r)] = 0 }, {}
	end
	local all = list()
	local best: { score: number, q: number, r: number, skill: CombatRules.Skill, target: Fighter }? = nil
	for _, c in CombatRules.Cells() do
		local k = HexGrid.key(c[1], c[2])
		local steps = dist[k]
		if steps then
			for _, sid in f.skills do
				local s = skillOf(sid)
				if s and s.kind == "attack" and hasUse(f, s) then
					for _, o in opp do
						local d = HexGrid.distance(c[1], c[2], o.q, o.r)
						if d <= s.range then
							-- the most damage expected, finishing whoever is weakest; archers keep
							-- their distance; walk little
							local expected = CombatRules.Expected(s, f.stats, CombatRules.MinAgainst(s, o))
							local reached = 1
							if s.area or s.sweep then -- more than one: counted from where it would stand
								reached = 0
								for _, x in CombatRules.Reached(s, { id = f.id, q = c[1], r = c[2], side = f.side }, o, all) do
									if x.side ~= f.side then
										reached += 1
									end
								end
							end
							local score = expected * 2 * reached + (if expected >= o.life then 4 else 0) - o.life * 0.1 - steps * 0.2
								+ (if s.range > 1 and d >= 2 then 1.5 else 0) + (if s.range > 1 and d == 1 then -3 else 0)
								+ rng:NextNumber(0, 0.4)
							if not best or score > best.score then
								best = { score = score, q = c[1], r = c[2], skill = s, target = o }
							end
						end
					end
				end
			end
		end
	end
	if best then
		if best.q ~= f.q or best.r ~= f.r then
			phase = "moving"
			send()
			walk(f, HexGrid.path(prev, best.q, best.r))
			phase = "turn"
			send()
			task.wait(0.3)
		end
		resolve(f, best.skill, best.target)
		return
	end
	-- nobody in reach: walk toward the closest
	local goalQ, goalR, goalD = f.q, f.r, math.huge
	for _, c in CombatRules.Cells() do
		local steps = dist[HexGrid.key(c[1], c[2])]
		if steps then
			for _, o in opp do
				local d = HexGrid.distance(c[1], c[2], o.q, o.r) + steps * 0.01
				if d < goalD then
					goalQ, goalR, goalD = c[1], c[2], d
				end
			end
		end
	end
	if goalQ ~= f.q or goalR ~= f.r then
		phase = "moving"
		send()
		walk(f, HexGrid.path(prev, goalQ, goalR))
		phase = "turn"
		send()
	end
	task.wait(0.4)
end

-- ------------------------------------------------------------------ the players' requests
local function onAction(player: Player, action: unknown, a: unknown, b: unknown)
	local f = current and fighters[current]
	if not f or f.userId ~= player.UserId or phase ~= "turn" or busy or turnDone then
		return
	end
	if action == "move" and not moved and type(a) == "number" and type(b) == "number" then
		local dist, prev = reachOf(f)
		local d = dist[HexGrid.key(a, b)]
		if not d or d == 0 then
			return
		end
		busy = true
		moved = true
		phase = "moving"
		send()
		walk(f, HexGrid.path(prev, a, b))
		phase = "turn"
		busy = false
		send()
	elseif action == "act" and type(a) == "string" and type(b) == "string" then
		local s = skillOf(a)
		local t = fighters[b]
		if not (s and t and table.find(f.skills, a) and hasUse(f, s) and canTarget(f, s, t)) then
			return
		end
		busy = true
		resolve(f, s, t)
		busy = false
		turnDone = true
	elseif action == "equip" and type(a) == "string" then
		-- another weapon in hand (and with it the class): free, on your own turn, before acting
		local runic = hooks.getFlag("arma_runica") == true
		if not table.find(Equipment.Owned(runic), a) or f.weapon == a then
			return
		end
		f.weapon = a
		local usable, locked = Equipment.Skills(a, f.stats)
		local own = table.clone(usable)
		for _, id in f.extra or {} do
			table.insert(own, id)
		end
		f.skills = own
		f.locked = locked
		if f.figure then
			Enemies.Arm(f.figure, Equipment.WEAPONS[a].piece)
		end
		send()
		if hooks.setWeapon and f.userId then
			task.spawn(hooks.setWeapon, f.userId, a) -- saved on the character (a DataStore write: not waited for)
		end
	elseif action == "end" then
		turnDone = true
	end
end

-- ------------------------------------------------------------------ setting up
local function addFigure(f: Fighter, look: any, at: Vector3, toward: Vector3)
	local fig = if f.kind and Enemies.BEASTS[f.kind] then Enemies.BuildBeast(f.kind, CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z)), arena.fighters)
		else hooks.build(look, CFrame.new(at), arena.fighters)
	if not fig then
		return
	end
	fig.Name = f.id
	fig.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	if not fig:GetAttribute("Beast") then
		Tavern.Pose(fig, "stand", CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z)))
	end
	fig:SetAttribute("Fighter", f.id)
	f.figure = fig
	if f.kind then
		Enemies.Dress(fig, f.kind)
	else
		local w = Equipment.WEAPONS[f.weapon or Equipment.DEFAULT]
		Enemies.Arm(fig, w.piece)
	end
	standAt(f, at, toward)
end

local function setup(enemyKinds: { string }?, ambush: boolean?, strong: boolean?)
	table.clear(fighters)
	table.clear(order)
	local members = hooks.party()
	local partyUses: { [string]: number } = {}
	local skills = table.clone(CombatRules.PARTY_SKILLS)
	local runic = hooks.getFlag("arma_runica") == true
	if hooks.getFlag("balsamo") then
		table.insert(skills, "balsamo")
		partyUses.balsamo = 1
	end
	local north = arena.origin:VectorToWorldSpace(Vector3.new(0, 0, -100))
	for i, m in members do
		local cell = CombatArena.PARTY_START[i]
		if not cell then
			break
		end
		local q, r = HexGrid.fromOffset(cell[1], cell[2])
		local look = if type(m.look) == "table" then table.clone(m.look) else {}
		if not m.userId then -- a stand-in has the campaign's level
			look.nivel = hooks.getFlag("nivel") or 1
		end
		local race = look.race or "Human"
		-- the character's level: its attributes, its life and its race's actions (shared/Progression)
		local stats = Progression.Stats(look)
		if strong then -- Studio practice: every action within reach
			stats = table.clone(stats)
			for k, v in stats do
				stats[k] = math.max(v, 5)
			end
		end
		local life = Progression.Life(look)
		-- the actions: the weapon's (those the attributes reach), then the knives, Fôlego, the
		-- race's and the balm
		local extra = table.clone(skills)
		for _, id in Progression.Skills(look) do
			table.insert(extra, id)
		end
		local weapon = Equipment.Equipped(look, runic)
		local usable, locked = Equipment.Skills(weapon, stats)
		local own = table.clone(usable)
		for _, id in extra do
			table.insert(own, id)
		end
		local f: Fighter = {
			id = "p" .. i, name = m.name, side = "party", race = race, userId = m.userId, stats = stats,
			life = life, max = life, defense = CombatRules.Defense(stats), move = CombatRules.Move(stats),
			skills = own, uses = partyUses, q = q, r = r, down = false,
			weapon = weapon, locked = locked, extra = extra, status = {},
		}
		fighters[f.id] = f
		local at = arena.world(q, r)
		task.spawn(addFigure, f, m.look, at, at + north)
	end
	local kinds = enemyKinds or ENEMY_ORDER
	local n = if enemyKinds then math.min(#kinds, #CombatArena.ENEMY_START) else math.clamp(#members, 2, #ENEMY_ORDER)
	local counts: { [string]: number } = {}
	for i = 1, n do
		local kind = kinds[i]
		local def = CombatRules.ENEMIES[kind]
		counts[kind] = (counts[kind] or 0) + 1
		local cell = CombatArena.ENEMY_START[i]
		local q, r = HexGrid.fromOffset(cell[1], cell[2])
		local stats = { str = 0, agi = def.agi, vig = 0, int = 0, per = 0, cha = 0 }
		local f: Fighter = {
			id = "e" .. i, name = if counts[kind] > 1 then `{def.name} {counts[kind]}` else def.name, side = "enemy",
			kind = kind, stats = stats, life = def.life, max = def.life, defense = def.defense, move = def.move,
			skills = def.skills, uses = {}, q = q, r = r, down = false, status = {},
		}
		fighters[f.id] = f
		local at = arena.world(q, r)
		task.spawn(addFigure, f, Enemies.Look(rng, kind), at, at - north)
	end
	-- the order: Agilidade plus a hidden d6
	local initiative = {}
	for id, f in fighters do
		initiative[id] = f.stats.agi + rng:NextInteger(1, 6) + rng:NextNumber(0, 0.5)
		table.insert(order, id)
	end
	table.sort(order, function(a, b)
		if ambush and fighters[a].side ~= fighters[b].side then
			return fighters[a].side == "enemy" -- taken by surprise: the enemies act first
		end
		return initiative[a] > initiative[b]
	end)
	-- wait for the figures
	local t0 = os.clock()
	repeat
		task.wait(0.1)
		local all = true
		for _, f in fighters do
			if not f.figure then
				all = false
			end
		end
	until all or os.clock() - t0 > 10
end

local function playerOf(f: Fighter): Player?
	return if f.userId then Players:GetPlayerByUserId(f.userId) else nil
end

export type Spec = { arena: string?, enemies: { string }?, ambush: boolean?, strong: boolean? }

-- Plays a fight and returns "win" or "lose" when it is over. Yields. `spec` picks the arena and
-- the enemies (by default the meadow and the grey hoods, as many as the party).
function CombatService.Run(id: string, spec: Spec?): string
	while running do
		task.wait(0.5)
	end
	running = true
	arena = CombatArena.Get(spec and spec.arena)
	CombatArena.ShowCeiling(arena, false)
	result = nil
	current = nil
	setup(spec and spec.enemies, spec and spec.ambush, spec and spec.strong)
	phase = "turn"
	send()
	task.wait(2.5) -- the clients fly the camera over the field
	while not result do
		for _, fid in order do
			local f = fighters[fid]
			if f.down then
				continue
			end
			if not sideAlive("enemy") then
				result = "win"
				break
			elseif not sideAlive("party") then
				result = "lose"
				break
			end
			current = fid
			moved, turnDone, busy = false, false, false
			phase = "turn"
			send()
			local canAct, canWalk, taunt = startTurn(f)
			if not canAct then
				current = nil
				continue
			end
			moved = not canWalk
			local who = playerOf(f)
			if who then
				deadline = workspace:GetServerTimeNow() + CombatRules.TURN_TIME
				send()
				while not turnDone and (busy or workspace:GetServerTimeNow() < deadline) and who.Parent do
					task.wait(0.1)
				end
				while busy do
					task.wait(0.1)
				end
			else
				deadline = 0
				send()
				task.wait(0.9)
				ai(f, canWalk, taunt)
			end
			current = nil
		end
		if not result then
			if not sideAlive("enemy") then
				result = "win"
			elseif not sideAlive("party") then
				result = "lose"
			end
		end
	end
	phase = "over"
	current = nil
	send()
	task.wait(3.5)
	for _, f in fighters do
		if f.figure then
			f.figure:Destroy()
		end
	end
	table.clear(fighters)
	table.clear(order)
	phase = "idle"
	send()
	running = false
	CombatArena.ShowCeiling(arena, true)
	print(`[Combat] {id}: {result}`)
	return result :: string
end

function CombatService.Start(h: Hooks)
	hooks = h
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	stateRemote = Instance.new("RemoteEvent")
	stateRemote.Name = "CombatState"
	stateRemote.Parent = remotes
	fxRemote = Instance.new("RemoteEvent")
	fxRemote.Name = "CombatFx"
	fxRemote.Parent = remotes
	-- the war hammer a dwarf calls for a blow: the clients put it in the hand (client/CombatStage)
	local kit = Instance.new("Folder")
	kit.Name = "CombatKit"
	local parts = game:GetService("ServerStorage"):FindFirstChild("NpcParts")
	for _, d in if parts and parts:FindFirstChild("Weapons") then (parts :: any).Weapons:GetChildren() else {} do
		if d:GetAttribute("Piece") == "Martelo" then
			d:Clone().Parent = kit
		end
	end
	kit.Parent = ReplicatedStorage
	local actions = Instance.new("RemoteEvent")
	actions.Name = "CombatAction"
	actions.Parent = remotes
	actions.OnServerEvent:Connect(onAction)
	if RunService:IsStudio() then
		local test = Instance.new("RemoteEvent")
		test.Name = "CombatTest"
		test.Parent = remotes
		-- a practice fight; a list of enemy kinds may be sent (to try them: weapons, looks)
		test.OnServerEvent:Connect(function(_player, enemies, strong)
			if not running then
				local spec: Spec? = nil
				if type(enemies) == "table" then
					local kinds = {}
					for _, k in enemies do
						if type(k) == "string" and CombatRules.ENEMIES[k] then
							table.insert(kinds, k)
						end
					end
					spec = { enemies = kinds, strong = strong == true }
				end
				task.spawn(CombatService.Run, "teste", spec)
			end
		end)
	end
	task.spawn(CombatArena.Get) -- build the field ahead of time
	task.spawn(CombatArena.Get, "cripta")
end

return CombatService
