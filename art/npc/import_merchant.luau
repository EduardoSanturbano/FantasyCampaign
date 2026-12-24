--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the inserted FC_Merchant asset
-- (export of art/npc/merchant.py) into ServerStorage/NpcParts/Merchant: MeshParts named
-- <Piece><Mat>, with the Roblox look of that material, and the attributes that dress him
-- (server/Portraits.luau, Npcs.Dress): "Part" (Head for the cap, Torso for the pack and the purse)
-- and "Offset" (the piece's CFrame in that part's space).
-- Blender (x, y, z) is Roblox (-x, z, y) (see import_guide.luau).
-- Asset 131806085572849. Load it with InsertService:LoadAsset(131806085572849) and put its model in ServerStorage named FC_Merchant.

local SS = game:GetService("ServerStorage")
local source = SS:FindFirstChild("FC_Merchant")
assert(source, "load the FC_Merchant asset into ServerStorage first")

local LOOKS = {
	Felt = { Enum.Material.Fabric, Color3.fromRGB(112, 34, 38) },
	Cloth = { Enum.Material.Fabric, Color3.fromRGB(170, 152, 118) },
	Rope = { Enum.Material.Fabric, Color3.fromRGB(150, 120, 74) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(96, 62, 36) },
	Leather = { Enum.Material.Leather, Color3.fromRGB(78, 44, 24) },
	Iron = { Enum.Material.Metal, Color3.fromRGB(46, 46, 50) },
	Brass = { Enum.Material.Metal, Color3.fromRGB(176, 136, 60) },
}
local PART = { Cap = "Head", Pack = "Torso", Pouch = "Torso" }

local parts: { [string]: MeshPart } = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		parts[d.Name] = d
	end
end
local o, ax, ay = parts.ANCHOR_O, parts.ANCHOR_X, parts.ANCHOR_Y
assert(o and ax and ay, "anchors missing")
local bx = (ax.Position - o.Position).Unit
local by = (ay.Position - o.Position).Unit
local bz = bx:Cross(by)
local frame = CFrame.fromMatrix(o.Position, -bx, bz, by)

local folder = SS:FindFirstChild("NpcParts") or Instance.new("Folder")
folder.Name = "NpcParts"
folder.Parent = SS
local out = folder:FindFirstChild("Merchant") or Instance.new("Folder")
out.Name = "Merchant"
out:ClearAllChildren()
out.Parent = folder
local report = {}
for name, part in parts do
	local piece, kind = name:match("^(.-)__(.+)$")
	if piece and kind and PART[piece] then
		local copy = part:Clone()
		copy.Name = piece .. kind
		copy.Anchored = true
		copy.CanCollide = false
		copy.TextureID = ""
		local look = LOOKS[kind]
		if look then
			copy.Material = look[1]
			copy.Color = look[2]
		end
		copy:SetAttribute("Part", PART[piece])
		copy:SetAttribute("Offset", frame:ToObjectSpace(part.CFrame))
		copy.Parent = out
		table.insert(report, copy.Name)
	end
end
source:Destroy()
return `up = {bz} | {table.concat(report, ", ")}`
