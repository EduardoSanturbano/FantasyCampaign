--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the scene props' assets (exports of
-- art/scenes/*.py) into ServerStorage/SceneProps/<Prop>: one Model per piece, its MeshParts named
-- after their material kind with that kind's Roblox material and colour, its pivot on the piece's
-- origin facing its front. server/SceneKit places them. The assets are loaded from Roblox by id.

local SS = game:GetService("ServerStorage")
local InsertService = game:GetService("InsertService")
local M = Enum.Material

local SETS = { FC_Sacro = 121288945201898, FC_Anoes = 121906458508654, FC_Ninho = 125543010696056, FC_Mata = 101226400916042 }

local LOOKS: { [string]: { any } } = {
	Stone = { M.Slate, Color3.fromRGB(134, 130, 124) },
	Dark = { M.Slate, Color3.fromRGB(84, 80, 78) },
	Pale = { M.Slate, Color3.fromRGB(182, 176, 164) },
	Brick = { M.Slate, Color3.fromRGB(112, 104, 98) },
	Hole = { M.SmoothPlastic, Color3.fromRGB(14, 12, 12) },
	Iron = { M.Metal, Color3.fromRGB(66, 66, 72) },
	Steel = { M.Metal, Color3.fromRGB(158, 162, 170) },
	Bronze = { M.Metal, Color3.fromRGB(176, 128, 66) },
	Brass = { M.Metal, Color3.fromRGB(222, 178, 96) },
	Patina = { M.Metal, Color3.fromRGB(110, 124, 110) },
	Wood = { M.Wood, Color3.fromRGB(112, 78, 50) },
	Timber = { M.Wood, Color3.fromRGB(82, 58, 42) },
	Plank = { M.Wood, Color3.fromRGB(140, 104, 68) },
	Wax = { M.SmoothPlastic, Color3.fromRGB(232, 222, 194) },
	Flame = { M.Neon, Color3.fromRGB(255, 142, 58) },
	Ember = { M.Neon, Color3.fromRGB(240, 84, 26) },
	Lava = { M.Neon, Color3.fromRGB(246, 88, 24) },
	Cloth = { M.Fabric, Color3.fromRGB(96, 96, 102) },
	Red = { M.Fabric, Color3.fromRGB(132, 44, 38) },
	Ash = { M.Sand, Color3.fromRGB(128, 122, 116) },
	Bone = { M.SmoothPlastic, Color3.fromRGB(218, 206, 178) },
	Copper = { M.Metal, Color3.fromRGB(166, 92, 58) },
	Rock = { M.Slate, Color3.fromRGB(118, 108, 98) },
	Basalt = { M.Basalt, Color3.fromRGB(104, 90, 86) },
	Snow = { M.Snow, Color3.fromRGB(232, 238, 246) },
	Scale = { M.Slate, Color3.fromRGB(150, 56, 44) },
	Belly = { M.Slate, Color3.fromRGB(204, 128, 78) },
	Spike = { M.Slate, Color3.fromRGB(78, 30, 30) },
	Scar = { M.SmoothPlastic, Color3.fromRGB(226, 150, 128) },
	Eye = { M.Neon, Color3.fromRGB(222, 128, 18) },
	Window = { M.Neon, Color3.fromRGB(206, 124, 58) },
	Rune = { M.Neon, Color3.fromRGB(120, 200, 255) },
	RuneOff = { M.SmoothPlastic, Color3.fromRGB(100, 112, 120) },
	Paper = { M.SmoothPlastic, Color3.fromRGB(232, 218, 186) },
	Leather = { M.Leather, Color3.fromRGB(104, 64, 42) },
	Bark = { M.Wood, Color3.fromRGB(214, 206, 190) },
	BarkDark = { M.Wood, Color3.fromRGB(92, 66, 46) },
	Leaf = { M.Grass, Color3.fromRGB(120, 170, 104) },
	Leaf2 = { M.Grass, Color3.fromRGB(164, 200, 130) },
	Moss = { M.Grass, Color3.fromRGB(96, 120, 62) },
	Pine = { M.Grass, Color3.fromRGB(52, 82, 62) },
	Glow = { M.Neon, Color3.fromRGB(120, 226, 176) },
	Flower = { M.SmoothPlastic, Color3.fromRGB(200, 176, 255) },
	Coal = { M.Slate, Color3.fromRGB(36, 34, 36) },
	Gold = { M.Metal, Color3.fromRGB(232, 184, 78) },
	Mortar = { M.Slate, Color3.fromRGB(110, 90, 72) },
}
-- small or shining things: nothing to bump into
local LOOSE = { Flame = true, Ember = true, Eye = true, Paper = true, Glow = true, Flower = true, Hole = true, Window = true }

local folder = SS:FindFirstChild("SceneProps") or Instance.new("Folder")
folder.Name = "SceneProps"
folder.Parent = SS
local report = {}
for set, id in SETS do
	local source = InsertService:LoadAsset(id)
	local parts: { [string]: MeshPart } = {}
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			-- (the importer may name the anchors' parts after their mesh, and their models as in Blender)
			local holder = d.Parent and d.Parent.Name or ""
			parts[holder:match("^ANCHOR_%a") or d.Name] = d
		end
	end
	local o, ax, ay = parts.ANCHOR_O, parts.ANCHOR_X, parts.ANCHOR_Y
	assert(o and ax and ay, set .. ": anchors missing")
	local pivot = CFrame.lookAt(o.Position, o.Position - (ay.Position - o.Position).Unit)
	local fix = 2 / (ax.Position - o.Position).Magnitude -- back to 1 unit = 1 stud
	local made: { [string]: Model } = {}
	for name, part in parts do
		local prop, kind = name:match("^(.-)__(%w+)$")
		local look = kind and LOOKS[kind]
		if prop and look then
			local model = made[prop]
			if not model then
				local old = folder:FindFirstChild(prop)
				if old then
					old:Destroy()
				end
				model = Instance.new("Model")
				model.Name = prop
				made[prop] = model
			end
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Name = kind
			copy.Anchored = true
			copy.CanTouch = false
			copy.CanCollide = not LOOSE[kind]
			copy.CanQuery = not LOOSE[kind]
			copy.CastShadow = not LOOSE[kind]
			copy.TextureID = ""
			copy.Material = look[1]
			copy.Color = look[2]
			local at = pivot:ToObjectSpace(part.CFrame)
			copy.Size = part.Size * fix
			copy.CFrame = at.Rotation + at.Position * fix
			pcall(function()
				(copy :: any).DoubleSided = true
			end)
			copy.Parent = model
		end
	end
	local n = 0
	for _, m in made do
		m.WorldPivot = CFrame.identity
		m.Parent = folder
		n += 1
	end
	table.insert(report, `{set}: {n} props, scale {1 / fix}`)
	source:Destroy()
end
return table.concat(report, "\n")
