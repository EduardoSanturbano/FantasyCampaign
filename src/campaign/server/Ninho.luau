--!strict
-- The Ninho de Brasa (Chapter 3, docs/HISTORIA.md): the dragonborn's crater, where the last
-- dragon, Ignarth, lies chained; from the scene props (server/SceneKit, art/scenes/ninho.py).
-- Scene space: +Z south (the way in), the dragon to the north.
--
--   the crater   basalt columns all round, rivers of lava, old bones
--   Ignarth      lying on embers, chained to four iron posts, his head toward the way in
--   clues        the chains' bronze seal (Khaz-Dorun's bell), the scar where scales were cut,
--                the offering stone with the Order's names (one scratched out: "C.")

local SceneKit = require(script.Parent.SceneKit)

local Ninho = {}

Ninho.AT = CFrame.new(1400, 40, 0)
Ninho.SPAWN = { Vector3.new(-4, 0, 42), Vector3.new(0, 0, 44), Vector3.new(4, 0, 42), Vector3.new(0, 0, 40) }

local M = Enum.Material
local rgb = Color3.fromRGB
local OLD_BONE = { Bone = rgb(150, 128, 104) } -- dull: the lava next to it already lights it

export type Scene = { model: Model, npcs: Folder, clues: { [string]: Model } }

function Ninho.Build(): Scene
	local origin = Ninho.AT
	local model = Instance.new("Model")
	model.Name = "Ninho"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.WorldPivot = origin
	local rng = Random.new(13)
	local function put(name: string, x: number, z: number, yaw: number?, options: SceneKit.Options?, y: number?): Model?
		return SceneKit.place(model, name, origin * CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 180), 0), options)
	end
	SceneKit.box(model, Vector3.new(460, 2, 460), origin * CFrame.new(0, -1, 0), rgb(112, 94, 88), M.Basalt, "Ground")

	-- the crater's wall, open only to the south, and higher rock behind it
	for k = 0, 25 do
		local a = math.rad(-68 + k / 25 * -224) -- all round but the way in
		local d = rng:NextNumber(60, 68)
		local x, z = math.cos(a) * d, math.sin(a) * d - 14
		put(if k % 3 == 1 then "Basalto2" else "Basalto1", x, z, math.deg(math.atan2(-x, -z - 14)) + 180, { scale = rng:NextNumber(1.2, 1.7), solid = true })
	end
	for k = 1, 22 do
		local a = k / 22 * math.pi * 2
		local d = rng:NextNumber(96, 122)
		if math.sin(a) > 0.86 then
			continue
		end
		put("Basalto2", math.cos(a) * d, math.sin(a) * d - 14, rng:NextNumber(0, 360), { scale = rng:NextNumber(2, 3) })
	end
	for _, side in { -1, 1 } do -- the way in, between lower rocks
		for k = 0, 3 do
			put("Basalto3", side * (19 + k * 3), 58 - k * 9, side * 90, { scale = 1.3 + k * 0.1, solid = true })
		end
		for k = 0, 5 do -- the rivers
			put("RioLava", side * (25 + math.sin(k) * 2), 20 - k * 10.4, 90 + side * 8, { scale = 1.05 })
		end
	end
	put("Costelas", 41, -4, 200, { solid = true, tint = OLD_BONE })
	put("CranioDragao", 35, 12, 20, { solid = true, scale = 1.3 })
	put("Costelas", -44, -30, 150, { solid = true, scale = 1.1, tint = OLD_BONE })
	put("CranioDragao", -37, 14, 150, { solid = true })
	for _, p in { { -13, 22 }, { 14, 12 }, { -33, -8 }, { 34, -34 }, { 11, 31 } } do
		put("PocaLava", p[1], p[2], rng:NextNumber(0, 360), { scale = rng:NextNumber(0.9, 1.4) })
	end
	for _, p in { { -17, 8 }, { 18, 24 }, { 22, -2 }, { -20, 30 } } do
		put("BasaltoBaixo", p[1], p[2], rng:NextNumber(0, 360), { scale = rng:NextNumber(0.9, 1.5), solid = true })
	end

	-- Ignarth on his embers, his head on the ground toward the way in
	local embers = SceneKit.box(model, Vector3.new(38, 0.2, 48), origin * CFrame.new(0, 0.02, -42) * CFrame.Angles(0, 0.15, 0), rgb(150, 74, 52), M.CrackedLava, "Embers")
	SceneKit.light(embers, rgb(255, 150, 96), 52, 1.5, true, Vector3.new(0, 4, 0))
	put("Ignarth", 0, -40, 180, { name = "Ignarth" })
	for _, b in { { 9, 12, 40, 0, -40 }, { 6, 7, 26, 0, -20 } } do -- his bulk, to walk round
		local p = SceneKit.box(model, Vector3.new(b[1], b[2], b[3]), origin * CFrame.new(b[4], b[2] / 2, b[5]), Color3.new(), M.SmoothPlastic, "Block")
		p.Transparency = 1
		p.CanQuery = false
	end

	local clues: { [string]: Model } = {}
	local function clue(id: string, m: Model)
		m.Name = "Clue_" .. id
		m:SetAttribute("Clue", id)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 22
		click.Parent = m
		m.Parent = model
		clues[id] = m
	end
	-- the four posts and their chains; the front right one carries the seal (clue "correntes")
	for i, p in { Vector3.new(16, 0, -28), Vector3.new(-16, 0, -28), Vector3.new(16, 0, -50), Vector3.new(-16, 0, -50) } do
		local side = math.sign(p.X)
		local post = put("EstacaCorrente", p.X, p.Z, side * 90, { solid = true })
		SceneKit.chain(model, origin:PointToWorldSpace(p + Vector3.new(-side * 1.6, 9, 0)), origin:PointToWorldSpace(Vector3.new(side * 4.6, 6, p.Z - 4)), 0.75)
		if i == 1 and post then
			local seal = put("SeloCorrente", p.X, p.Z + 1.9, 180, { scale = 1.3 }, 6)
			if seal then
				for _, x in seal:GetChildren() do
					x.Parent = post
				end
				seal:Destroy()
			end
			clue("correntes", post)
		end
	end
	-- the scar on his left flank, where the scales were cut: his own, taken out to be clicked
	local dragon = model:FindFirstChild("Ignarth")
	local scar = dragon and dragon:FindFirstChild("Scar")
	if scar then
		local m = Instance.new("Model")
		scar.Parent = m
		clue("escamas", m)
	end
	local altar = put("AltarOferta", -16, -8, 170, { solid = true })
	if altar then
		clue("altar", altar)
	end
	put("CaixaEscamas", -21, -12, 200, { solid = true })
	SceneKit.drift(model, origin * CFrame.new(0, 0.5, -16), Vector3.new(90, 1, 90), "embers")
	SceneKit.fill(model, origin * CFrame.new(0, 14, 2), rgb(255, 180, 136), 46, 0.7)

	local npcs = Instance.new("Folder")
	npcs.Name = "NPCs"
	npcs.Parent = model
	model.Parent = workspace
	return { model = model, npcs = npcs, clues = clues }
end

return Ninho
