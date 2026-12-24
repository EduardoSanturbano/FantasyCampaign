--!strict
-- The Tower of the Bell (Chapter 4, the end of the campaign, docs/HISTORIA.md): where the pact
-- was made; from the scene props (server/SceneKit, art/scenes/sacro.py). Scene space: +Z south
-- (the way in), the tower to the north.
--
--   the plain   grey ash, dead trees, dead mountains far off, nothing moving
--   the way     a paved road between the Order's hooded statues, the bells that failed thrown out
--               at its sides
--   the tower   116 studs of stone, its door at the south, the great bell in the open belfry
--               ("Bell", group "Sino"; cracked on the ground, "SinoNoChao", if the party fells it)

local ArenaScenes = require(script.Parent.ArenaScenes)
local SceneKit = require(script.Parent.SceneKit)

local Torre = {}

Torre.AT = CFrame.new(-1400, 40, 0)
Torre.SPAWN = { Vector3.new(-4, 0, 42), Vector3.new(0, 0, 44), Vector3.new(4, 0, 42), Vector3.new(0, 0, 40) }

local M = Enum.Material
local rgb = Color3.fromRGB

export type Scene = { model: Model, npcs: Folder }

function Torre.Build(): Scene
	local origin = Torre.AT
	local model = Instance.new("Model")
	model.Name = "Torre"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local rng = Random.new(29)
	local function put(name: string, x: number, z: number, yaw: number?, options: SceneKit.Options?, y: number?): Model?
		return SceneKit.place(model, name, origin * CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 180), 0), options)
	end
	SceneKit.box(model, Vector3.new(460, 2, 460), origin * CFrame.new(0, -1, 0), rgb(116, 111, 105), M.Sand, "Ground")
	for k = 0, 11 do
		SceneKit.box(model, Vector3.new(rng:NextNumber(12, 14.5), 0.08, 9), origin * CFrame.new(rng:NextNumber(-0.6, 0.6), 0, 70 - k * 9), rgb(104, 101, 98), M.Pavement, "Way")
	end
	SceneKit.box(model, Vector3.new(44, 0.1, 22), origin * CFrame.new(0, 0, -22), rgb(104, 101, 98), M.Pavement, "Court")

	local bare: SceneKit.Options = ArenaScenes.BARE
	for k = 1, 60 do
		local x, z = rng:NextNumber(-120, 120), rng:NextNumber(-130, 95)
		if math.abs(x) < 24 and z > -70 then
			continue
		end
		local o: SceneKit.Options = table.clone(bare) :: any
		o.scale = rng:NextNumber(0.5, 1)
		o.block = Vector3.new(2, 10, 2)
		put(if k % 2 == 0 then "ArvoreElfica1" else "ArvoreElfica2", x, z, rng:NextNumber(0, 360), o)
	end
	for _ = 1, 36 do
		local x, z = rng:NextNumber(-100, 100), rng:NextNumber(-110, 90)
		if math.abs(x) > 26 then
			put("Duna", x, z, rng:NextNumber(0, 360), { scale = rng:NextNumber(1, 2.8) })
		end
	end
	for _, p in { { -150, -90, 1.3 }, { 140, -110, 1.5 }, { 20, -190, 1.4 }, { -170, 40, 1.1 }, { 175, 30, 1.2 } } do
		put("PicoNeve", p[1], p[2], 0, { scale = p[3], tint = { Snow = rgb(150, 148, 146), Rock = rgb(96, 93, 91) } })
	end
	-- the Order's way
	for _, side in { -1, 1 } do
		for k, z in { 34, 12, -12 } do
			put("EstatuaCapuz", side * 15, z, side * 90, { scale = 1.1 + k * 0.1, block = Vector3.new(5, 10, 5) })
		end
		put("EstandarteSino", side * 12.5, -27, 180, { scale = 1.3 })
		put("Braseiro", side * 8.5, -25, 180, { scale = 1.2, solid = true })
		put("SinoQuebrado", side * 24, 22, side * 70, { scale = 1.6, solid = true })
		put("SinoQuebrado", side * 28, -6, side * 140, { scale = 2.3, solid = true })
	end
	-- the tower, its bell on the great yoke
	put("Torre", 0, -46, 180, { solid = true })
	put("Sino", 0, -46, 180, { scale = 2.4, name = "Bell", group = "Sino" }, 77)
	put("SinoJugo", 0, -46, 180, { scale = 2.4 }, 77 + 3.8 * 2.4)
	put("SinoQuebrado", 11, -20, 200, { scale = 2.4, group = "SinoNoChao" }, 0.4)
	SceneKit.show(model, "SinoNoChao", false)
	SceneKit.drift(model, origin * CFrame.new(0, 80, -46), Vector3.new(18, 1, 18), "mist")
	SceneKit.drift(model, origin * CFrame.new(0, 1.5, 0), Vector3.new(100, 1, 100), "mist")
	SceneKit.drift(model, origin * CFrame.new(0, 34, 10), Vector3.new(100, 1, 100), "ash")

	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	model.Parent = workspace
	return { model = model, npcs = npcs }
end

return Torre
