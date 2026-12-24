--!strict
-- Studio command-bar script (Edit mode): turns the inserted FC_TavernProps asset (export of
-- art/tavern/props.py, asset 99476485246691) into ServerStorage/TavernProps/<Prop>: one Model per
-- prop, its MeshParts named after their material kind (Wood, Dark, Iron...), with the Roblox
-- material and color of that kind, anchored and non-colliding. Each model's pivot is the prop's
-- origin (its feet) facing the prop's front: GetPivot().LookVector is where a chair is sat on
-- from, where the fireplace opens, the outside of the door. Server/Tavern.luau places them.

local SS = game:GetService("ServerStorage")
local source = SS:FindFirstChild("FC_TavernProps") :: Model
assert(source, "insert asset 99476485246691 into ServerStorage first")

local LOOKS: { [string]: { Enum.Material | Color3 | number } } = {
	Wood = { Enum.Material.Wood, Color3.fromRGB(128, 86, 52) },
	Dark = { Enum.Material.Wood, Color3.fromRGB(80, 52, 34) },
	Iron = { Enum.Material.Metal, Color3.fromRGB(58, 58, 62) },
	Stone = { Enum.Material.Slate, Color3.fromRGB(128, 122, 114) },
	Wax = { Enum.Material.SmoothPlastic, Color3.fromRGB(232, 218, 180) },
	Cloth = { Enum.Material.Fabric, Color3.fromRGB(116, 40, 34) },
	Food = { Enum.Material.SmoothPlastic, Color3.fromRGB(190, 126, 62) },
	Glass = { Enum.Material.Glass, Color3.fromRGB(70, 104, 78), 0.25 },
	Straw = { Enum.Material.Fabric, Color3.fromRGB(196, 164, 96) },
}
-- per prop exceptions
local OVERRIDES: { [string]: { Enum.Material | Color3 | number } } = {
	Sack__Cloth = { Enum.Material.Fabric, Color3.fromRGB(150, 124, 88) },
	Fireplace__Food = { Enum.Material.Neon, Color3.fromRGB(220, 90, 30) }, -- embers
	Tankard__Food = { Enum.Material.SmoothPlastic, Color3.fromRGB(176, 120, 40) }, -- ale
	Rug__Food = { Enum.Material.Fabric, Color3.fromRGB(176, 136, 70) }, -- border
	Meal__Wax = { Enum.Material.SmoothPlastic, Color3.fromRGB(226, 196, 110) }, -- cheese
	Window__Glass = { Enum.Material.Glass, Color3.fromRGB(40, 56, 80), 0.3 }, -- night outside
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

local folder = SS:FindFirstChild("TavernProps") or Instance.new("Folder")
folder.Name = "TavernProps"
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
		local look = OVERRIDES[name] or LOOKS[kind]
		local copy = part:Clone()
		copy.Name = kind
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.TextureID = ""
		if look then
			copy.Material = look[1] :: Enum.Material
			copy.Color = look[2] :: Color3
			copy.Transparency = (look[3] :: number?) or 0
		end
		copy.CastShadow = kind ~= "Glass"
		copy.Parent = model
		count += 1
	end
end
folder.Parent = SS
source:Destroy()
return `{count} parts in {#folder:GetChildren()} props`
