--!strict
-- What every open scene (a chapter's place the party walks: Brumavale, Khaz-Dorun...) shares on
-- the server: getting the party off the tavern's stools and onto their feet somewhere, playing
-- the chapter's cutscenes (locking everyone still while they run), the clues to click, and the
-- way back to the tavern.
--
-- Remote: ExploreState (server -> clients) { active, origin, spawn? } while the party walks
-- (client/ExploreView gives them the camera and the controls).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Progression = require(ReplicatedStorage.Shared.Progression)
local Cutscene = require(script.Parent.Cutscene)
local Tavern = require(script.Parent.Tavern)

local OpenScene = {}

export type Deps = {
	build: (any, CFrame, Instance) -> Model?,
	players: () -> { Player }, -- the party, in seat order
	appearance: (Player) -> any,
	nameOf: (Player) -> string,
	getFlag: (string) -> any,
	setFlag: (string, any) -> (),
	getStep: () -> string,
	setStep: (string) -> (),
	setScene: (string) -> (),
	save: () -> (),
	names: () -> { [number]: string },
	backToTavern: (onward: boolean?) -> (),
}

OpenScene.deps = (nil :: any) :: Deps
OpenScene.exploring = false
local exploreRemote: RemoteEvent
local current: { origin: CFrame, spawns: { Vector3 }, look: string }? = nil

function OpenScene.lockAll(locked: boolean)
	for _, p in OpenScene.deps.players() do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.WalkSpeed = if locked then 0 else StarterPlayer.CharacterWalkSpeed
			h.JumpPower = if locked then 0 else StarterPlayer.CharacterJumpPower
			h.JumpHeight = if locked then 0 else StarterPlayer.CharacterJumpHeight
		end
	end
end

-- the party member with the most of an attribute (their level counted; ties: seat order)
function OpenScene.best(attr: string): (string, number)
	local best, bestValue = "", -1
	for _, p in OpenScene.deps.players() do
		local stats = Progression.Stats(OpenScene.deps.appearance(p))
		local v = (stats :: any)[attr] or 0
		if v > bestValue then
			best, bestValue = OpenScene.deps.nameOf(p), v
		end
	end
	return best, math.max(0, bestValue)
end

function OpenScene.context(origin: CFrame, model: Model, shots: any): Cutscene.Context
	local d = OpenScene.deps
	local players = d.players()
	return {
		origin = origin,
		scene = model,
		shots = shots,
		setFlag = d.setFlag,
		setStep = function(step)
			d.setStep(step)
			d.save()
		end,
		names = d.names,
		vars = {
			carisma = (OpenScene.best("cha")),
			lider = if players[1] then d.nameOf(players[1]) else "",
		},
		best = OpenScene.best,
		party = function()
			local out = {}
			for _, p in d.players() do
				if p.Character then
					table.insert(out, p.Character)
				end
			end
			return out
		end,
	}
end

-- plays a cutscene for everyone, the party held still meanwhile
function OpenScene.play(origin: CFrame, model: Model, shots: any, steps: { any })
	OpenScene.lockAll(true)
	local ctx = OpenScene.context(origin, model, shots)
	Cutscene.context = ctx
	Cutscene.Play(ctx, steps)
	OpenScene.lockAll(false)
end

-- an NPC standing at `at` (feet), streamed whole
function OpenScene.figure(look: any, at: CFrame, parent: Instance, name: string, scale: number?): Model?
	local m = OpenScene.deps.build(look, at, parent)
	if not m then
		return nil
	end
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	if scale then
		m:ScaleTo(scale)
	end
	Tavern.Pose(m, "stand", at)
	return m
end

function OpenScene.setVisible(m: Model?, visible: boolean)
	if not m then
		return
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.Transparency = if not visible or d.Name == "HumanoidRootPart" then 1 else 0
		end
	end
end

-- a player's character onto its feet at one of the spawns (scene space), free to walk
local function place(p: Player, index: number)
	local scene = current
	local character = p.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	if not (scene and character and h) then
		return
	end
	-- off the stool: the seat's weld first (once standing, SeatPart no longer says which it was)
	local seat = h.SeatPart
	local seatWeld = seat and seat:FindFirstChild("SeatWeld")
	if seatWeld then
		seatWeld:Destroy()
	end
	h.Sit = false
	local spot = scene.spawns[(index - 1) % #scene.spawns + 1]
	local feet = scene.origin:PointToWorldSpace(spot)
	local spawn = CFrame.lookAt(feet + Vector3.new(0, 3.2, 0), scene.origin.Position + Vector3.new(0, 3.2, 0))
	character:PivotTo(spawn)
	h.WalkSpeed = StarterPlayer.CharacterWalkSpeed
	h.JumpPower = StarterPlayer.CharacterJumpPower
	h.JumpHeight = StarterPlayer.CharacterJumpHeight
	-- the client owns its character's physics: it stands up and moves itself there too
	exploreRemote:FireClient(p, { active = true, origin = scene.origin, spawn = spawn, look = scene.look })
end

-- The whole party into a place (its origin, and spawns in its space), walking. `look` names
-- the place's light on the clients (client/ExploreView).
function OpenScene.enter(origin: CFrame, spawns: { Vector3 }, look: string)
	current = { origin = origin, spawns = spawns, look = look }
	for i, p in OpenScene.deps.players() do
		place(p, i)
	end
	OpenScene.exploring = true
	exploreRemote:FireAllClients({ active = true, origin = origin, look = look })
	task.wait(1)
end

-- Back to the tavern's stools.
-- `onward`: the story goes straight on to the next road, so the party is put back on its stools
-- without showing the tavern in between (the screen stays on the place until the board takes it)
function OpenScene.leave(onward: boolean?)
	OpenScene.exploring = false
	current = nil
	exploreRemote:FireAllClients({ active = false })
	OpenScene.deps.backToTavern(onward)
end

-- The clues of a place: models with a ClickDetector (`clues`, by id). Clicking one not found yet
-- plays its scene (`steps[id]`); found ones are saved in the flag `flag`. When all of `steps` are
-- found, `allFound` plays once and the clue `final` can be clicked: then this returns (with no
-- `final`, it returns as soon as all are found).
function OpenScene.clues(origin: CFrame, model: Model, shots: any, clues: { [string]: Model }, steps: { [string]: any },
	flag: string, allFound: { any }?, final: string?)
	local d = OpenScene.deps
	local found: { [string]: boolean } = {}
	for _, id in (d.getFlag(flag) or {}) :: { string } do
		found[id] = true
	end
	local function all(): boolean
		for id in steps do
			if not found[id] then
				return false
			end
		end
		return true
	end
	local busy = false
	local done = Instance.new("BindableEvent")
	local connections = {}
	for id, m in clues do
		local click = m:FindFirstChildOfClass("ClickDetector")
		if click then
			table.insert(connections, click.MouseClick:Connect(function()
				if busy then
					return
				end
				if id == final then
					if all() then
						busy = true
						done:Fire()
					end
					return
				end
				if found[id] or not steps[id] then
					return
				end
				busy = true
				OpenScene.play(origin, model, shots, steps[id])
				found[id] = true
				local list = {}
				for k in found do
					table.insert(list, k)
				end
				d.setFlag(flag, list)
				d.save()
				if all() and allFound then
					OpenScene.play(origin, model, shots, allFound)
				end
				if all() and not final then
					done:Fire()
					return
				end
				busy = false
			end))
		end
	end
	if not (all() and not final) then
		done.Event:Wait()
	end
	for _, c in connections do
		c:Disconnect()
	end
end

function OpenScene.Start(d: Deps)
	OpenScene.deps = d
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	exploreRemote = Instance.new("RemoteEvent")
	exploreRemote.Name = "ExploreState"
	exploreRemote.Parent = remotes
	Players.PlayerAdded:Connect(function(p)
		if OpenScene.exploring then
			p.CharacterAdded:Wait()
			task.wait(1.5)
			place(p, #Players:GetPlayers())
		end
	end)
end

return OpenScene
