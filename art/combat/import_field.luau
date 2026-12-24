--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the inserted FC_CombatField asset
-- (export of art/combat/field.py, asset 112672214356006) into ServerStorage/CombatProps/<Prop>: one Model per piece
-- (Ground, TreeA, TreeB, TreeC, Rock, RockSmall, Bush, Stump, Log), its MeshParts named after
-- their material kind with the Roblox material and colour of that kind. Each model's pivot is the
-- piece's origin (its foot) facing its front. server/CombatArena.luau places them.

-- Insert the asset with InsertService (game:GetService("InsertService"):LoadAsset(112672214356006),
-- its model renamed and put in ServerStorage or workspace): the Studio insert tool left every
-- part at (0, -1000000, 0), losing the layout.

local SS = game:GetService("ServerStorage")
local source = (workspace:FindFirstChild("FC_CombatField") or SS:FindFirstChild("FC_CombatField")) :: Model
assert(source, "insert asset 112672214356006 into ServerStorage first")

local LOOKS: { [string]: { any } } = {
	Grass = { Enum.Material.Grass, Color3.fromRGB(104, 118, 58) },
	Dirt = { Enum.Material.Ground, Color3.fromRGB(132, 104, 70) },
	Bark = { Enum.Material.Wood, Color3.fromRGB(86, 58, 38) },
	Red = { Enum.Material.Grass, Color3.fromRGB(168, 64, 40) },
	Orange = { Enum.Material.Grass, Color3.fromRGB(196, 112, 44) },
	Yellow = { Enum.Material.Grass, Color3.fromRGB(204, 162, 72) },
	Green = { Enum.Material.Grass, Color3.fromRGB(98, 116, 52) },
	Pine = { Enum.Material.Grass, Color3.fromRGB(46, 74, 50) },
	Stone = { Enum.Material.Slate, Color3.fromRGB(124, 120, 114) },
	Moss = { Enum.Material.Grass, Color3.fromRGB(88, 104, 50) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(176, 136, 90) },
}

local parts: { [string]: MeshPart } = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		parts[d.Name] = d
	end
end
local o, ax, ay = parts.ANCHOR_O, parts.ANCHOR_X, parts.ANCHOR_Y
assert(o and ax and ay, "anchors missing")
local front = -(ay.Position - o.Position).Unit -- Blender -Y
local pivot = CFrame.lookAt(o.Position, o.Position + front)

local folder = SS:FindFirstChild("CombatProps") or Instance.new("Folder")
folder.Name = "CombatProps"
folder:ClearAllChildren()
local count = 0
for name, part in parts do
	local prop, kind = name:match("^(.-)__(.+)$")
	if prop and kind then
		local model = folder:FindFirstChild(prop) :: Model?
		if not model then
			local m = Instance.new("Model")
			m.Name = prop
			m.WorldPivot = pivot
			m.Parent = folder
			model = m
		end
		local look = LOOKS[kind]
		local copy = part:Clone()
		copy.Name = kind
		copy.Anchored = true
		copy.CanCollide = prop == "Ground"
		copy.CanTouch = false
		copy.CanQuery = prop == "Ground"
		copy.TextureID = ""
		if look then
			copy.Material = look[1]
			copy.Color = look[2]
		end
		copy.Parent = model
		count += 1
	end
end
folder.Parent = SS
source:Destroy()
return `{count} parts in {#folder:GetChildren()} props`
