--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the FC_Village asset (export of
-- art/brumavale/village.py) into ServerStorage/VillageProps/<Prop> (CasaA, Igreja, Poco, ...): one
-- Model per piece, its MeshParts named after their material kind with the Roblox material and
-- colour of that kind; each model's pivot is the piece's foot facing its front.
-- server/Brumavale.luau places them.
-- Load the asset with InsertService (game:GetService("InsertService"):LoadAsset(129414417482386), its model
-- renamed FC_Village and put in the workspace): the Studio insert tool loses the layout.

local SS = game:GetService("ServerStorage")
local source = workspace:FindFirstChild("FC_Village") or SS:FindFirstChild("FC_Village")
assert(source, "load the FC_Village asset into the workspace first")

local LOOKS: { [string]: { any } } = {
	Plaster = { Enum.Material.Plaster, Color3.fromRGB(178, 170, 152) },
	Timber = { Enum.Material.Wood, Color3.fromRGB(62, 44, 32) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(112, 80, 52) },
	Plank = { Enum.Material.WoodPlanks, Color3.fromRGB(120, 88, 58) },
	Stone = { Enum.Material.Slate, Color3.fromRGB(128, 124, 116) },
	Roof = { Enum.Material.Slate, Color3.fromRGB(86, 62, 54) },
	Thatch = { Enum.Material.Fabric, Color3.fromRGB(134, 118, 88) },
	Iron = { Enum.Material.Metal, Color3.fromRGB(52, 52, 56) },
	Bronze = { Enum.Material.Metal, Color3.fromRGB(150, 120, 64) },
	Cloth = { Enum.Material.Fabric, Color3.fromRGB(190, 180, 156) },
	Banner = { Enum.Material.Fabric, Color3.fromRGB(116, 48, 40) },
	Glass = { Enum.Material.SmoothPlastic, Color3.fromRGB(30, 34, 40) },
	Bread = { Enum.Material.SmoothPlastic, Color3.fromRGB(176, 128, 72) },
	Plate = { Enum.Material.SmoothPlastic, Color3.fromRGB(200, 196, 186) },
	Dirt = { Enum.Material.Ground, Color3.fromRGB(74, 62, 50) },
	Hole = { Enum.Material.SmoothPlastic, Color3.fromRGB(18, 16, 14) },
	Hay = { Enum.Material.Fabric, Color3.fromRGB(176, 152, 92) },
	Paper = { Enum.Material.SmoothPlastic, Color3.fromRGB(226, 214, 186) },
	Leather = { Enum.Material.Leather, Color3.fromRGB(110, 40, 34) },
	Ember = { Enum.Material.Neon, Color3.fromRGB(255, 110, 30) },
}

local parts: { [string]: MeshPart } = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		parts[d.Name] = d
	end
end
local o, ay = parts.ANCHOR_O, parts.ANCHOR_Y
assert(o and ay, "anchors missing")
local front = -(ay.Position - o.Position).Unit
local pivot = CFrame.lookAt(o.Position, o.Position + front)

local folder = SS:FindFirstChild("VillageProps") or Instance.new("Folder")
folder.Name = "VillageProps"
folder:ClearAllChildren()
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
		copy.CanTouch = false
		copy.TextureID = ""
		-- the small things are not walls: nothing to bump into, nothing to click through
		copy.CanCollide = kind ~= "Hole" and kind ~= "Glass" and kind ~= "Paper" and kind ~= "Bread" and kind ~= "Plate"
		if look then
			copy.Material = look[1]
			copy.Color = look[2]
		end
		copy.Parent = model
	end
end
folder.Parent = SS
source:Destroy()
return `{#folder:GetChildren()} props`
