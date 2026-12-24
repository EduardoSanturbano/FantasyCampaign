--!strict
-- The forest of Elarin (Chapter 3, docs/HISTORIA.md): the elves' wood and their dying
-- mother-tree, from the scene props (server/SceneKit, art/scenes/mata.py). Scene space: +Z south
-- (the way in). `grey` (0..1) is how much of the mother-tree's crown the Ash has taken.

local SceneKit = require(script.Parent.SceneKit)

local Elarin = {}

Elarin.AT = CFrame.new(1400, 40, 600)
Elarin.SPAWN = { Vector3.new(-4, 0, 26), Vector3.new(0, 0, 28), Vector3.new(4, 0, 26), Vector3.new(0, 0, 24) }

local M = Enum.Material
local rgb = Color3.fromRGB
local ASHEN = { Leaf = rgb(158, 158, 150), Leaf2 = rgb(182, 180, 172) }

export type Scene = { model: Model, npcs: Folder }

function Elarin.Build(grey: number): Scene
	local origin = Elarin.AT
	local model = Instance.new("Model")
	model.Name = "Elarin"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local rng = Random.new(17)
	local function put(name: string, x: number, z: number, yaw: number?, options: SceneKit.Options?, y: number?): Model?
		return SceneKit.place(model, name, origin * CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 180), 0), options)
	end
	SceneKit.box(model, Vector3.new(460, 2, 460), origin * CFrame.new(0, -1, 0), rgb(92, 122, 78), M.Grass, "Ground")
	for k = 0, 7 do -- the path, moss-worn slabs up to the tree
		SceneKit.box(model, Vector3.new(rng:NextNumber(4, 6), 0.1, rng:NextNumber(3.5, 5)), origin * CFrame.new(math.sin(k * 0.8) * 1.6, 0, 46 - k * 7.4) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0),
			rgb(150, 156, 142), M.Slate, "Slab")
	end

	-- the forest, taller the further it goes; the Ash is in some of it already
	for ring, r in { { 22, 40, 50, 0.95, 1.25 }, { 34, 56, 78, 1.2, 1.7 }, { 40, 86, 130, 1.5, 2.3 } } do
		for k = 1, r[1] do
			local a = (k + rng:NextNumber(-0.35, 0.35)) / r[1] * math.pi * 2
			local d = rng:NextNumber(r[2], r[3])
			local x, z = math.cos(a) * d, math.sin(a) * d - 16
			if math.abs(x) < 9 and z > 0 then
				continue
			end
			put(if rng:NextNumber() < 0.5 then "ArvoreElfica1" else "ArvoreElfica2", x, z, rng:NextNumber(0, 360), {
				scale = rng:NextNumber(r[4], r[5]),
				tint = if rng:NextNumber() < grey * 0.6 then ASHEN else nil,
				block = if ring == 1 then Vector3.new(3, 14, 3) else nil,
			})
		end
	end
	-- the mother-tree: its trunk, and a crown on each bough
	put("ArvoreMae", 0, -34, 180, { glow = 0.35, block = Vector3.new(13, 30, 13) })
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2 + 0.15
		local d = 13 + 4 * (k % 2)
		local y = 47 + 4 * ((k * 3) % 4) / 3
		-- (facing south turns the model half round: its boughs' x and z are the other way)
		put("CopaMae", math.cos(a) * d, -34 - math.sin(a) * d, k * 40, { scale = 1.15, tint = if (k + 0.5) / 10 <= grey then ASHEN else nil }, y)
	end
	put("CopaMae", 0, -34, 10, { scale = 1.5, tint = if grey > 0.7 then ASHEN else nil }, 54)
	-- lanterns along the path, fewer lit where it is dying; rune stones; the undergrowth
	for i, l in { { -7, 22 }, { 7, 12 }, { -8, 1 }, { 9, -9 }, { -13, -24 }, { 14, -27 } } do
		local out = i / 6 <= grey - 0.3
		put("LanternaElfa", l[1], l[2], if l[1] < 0 then 180 else 0, { dark = out, glow = 0.35, tint = if out then { Glow = rgb(96, 104, 98) } else nil })
	end
	for k = -1, 1, 2 do
		put("PedraElfa", k * 13, -14, 180 - k * 25, { scale = 1.9, solid = true, glow = 0.4 })
		put("PedraElfa", k * 19, -4, 180 - k * 50, { scale = 1.5, solid = true })
		put("RaizArco", k * 23, -28, k * 30, { scale = 1.7, solid = true })
		put("RaizArco", k * 26, 14, 70, { scale = 1.3, solid = true })
	end
	for _ = 1, 60 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(12, 40)
		local x, z = math.cos(a) * d, math.sin(a) * d - 8
		if math.abs(x) > 6 and (Vector3.new(x, 0, z + 34)).Magnitude > 12 then
			put(if rng:NextNumber() < 0.65 then "Samambaia" else "FloresElfas", x, z, rng:NextNumber(0, 360), { scale = rng:NextNumber(0.9, 1.7) })
		end
	end
	SceneKit.drift(model, origin * CFrame.new(0, 40, -20), Vector3.new(60, 1, 60), "ash") -- the grey leaves, coming down

	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	model.Parent = workspace
	return { model = model, npcs = npcs }
end

return Elarin
