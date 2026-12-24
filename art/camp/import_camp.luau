--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the FC_Camp asset (export of
-- art/camp/camp.py) into ServerStorage/CampProps/<Prop> (Cabin, FirePit, LogSeat, Woodpile, Tent,
-- Lantern): one Model per piece, its MeshParts named after their material kind with the Roblox
-- material and colour of that kind; each model's pivot is the piece's foot facing its front.
-- server/Camp.luau places them.
-- Load the asset with InsertService (game:GetService("InsertService"):LoadAsset(132304107877293), its model
-- renamed FC_Camp and put in the workspace): the Studio insert tool loses the layout.

local SS = game:GetService("ServerStorage")
local source = workspace:FindFirstChild("FC_Camp") or SS:FindFirstChild("FC_Camp")
assert(source, "load the FC_Camp asset into the workspace first")

local LOOKS: { [string]: { any } } = {
	Log = { Enum.Material.Wood, Color3.fromRGB(120, 82, 50) },
	Dark = { Enum.Material.Wood, Color3.fromRGB(62, 42, 28) },
	Plank = { Enum.Material.WoodPlanks, Color3.fromRGB(136, 96, 60) },
	Stone = { Enum.Material.Slate, Color3.fromRGB(120, 116, 110) },
	Roof = { Enum.Material.WoodPlanks, Color3.fromRGB(84, 58, 40) },
	Cloth = { Enum.Material.Fabric, Color3.fromRGB(190, 172, 136) },
	Ember = { Enum.Material.Neon, Color3.fromRGB(255, 110, 30) },
	Iron = { Enum.Material.Metal, Color3.fromRGB(40, 40, 44) },
	Glass = { Enum.Material.Neon, Color3.fromRGB(255, 200, 110) },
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

local folder = SS:FindFirstChild("CampProps") or Instance.new("Folder")
folder.Name = "CampProps"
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
		copy.CanQuery = false
		copy.TextureID = ""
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
