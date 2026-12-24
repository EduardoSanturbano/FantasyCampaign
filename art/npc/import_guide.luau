--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the inserted FC_Guide asset (export
-- of art/npc/guide.py, asset 86161527485873) into ServerStorage/NpcParts/Guide: MeshParts named
-- after their material, with the Roblox look of that material, and the attributes the game uses
-- to dress him (server/Guide.luau): "Part" (Head for the hat, Right Arm for the staff) and
-- "Offset" (the piece's CFrame in that part's space).
--
-- guide.py's spaces are Blender's (face toward -Y, +X = the character's left, +Z up); a Roblox
-- character faces -Z with +X to its right, so Blender (x, y, z) is Roblox (-x, z, y).

local SS = game:GetService("ServerStorage")
local source = SS:FindFirstChild("FC_Guide")
assert(source, "insert asset 86161527485873 into ServerStorage first")

local LOOKS = {
	Felt = { Enum.Material.Fabric, Color3.fromRGB(70, 50, 36) },
	Band = { Enum.Material.Leather, Color3.fromRGB(36, 24, 16) },
	Feather = { Enum.Material.SmoothPlastic, Color3.fromRGB(176, 52, 30) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(104, 70, 42) },
	Iron = { Enum.Material.Metal, Color3.fromRGB(60, 60, 64) },
	Leather = { Enum.Material.Leather, Color3.fromRGB(66, 40, 24) },
}
local PART = { Hat = "Head", Staff = "Right Arm" }

local parts: { [string]: MeshPart } = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		parts[d.Name] = d
	end
end
local o, ax, ay = parts.ANCHOR_O, parts.ANCHOR_X, parts.ANCHOR_Y
assert(o and ax and ay, "anchors missing")
local bx = (ax.Position - o.Position).Unit -- Blender +X
local by = (ay.Position - o.Position).Unit -- Blender +Y
local bz = bx:Cross(by) -- Blender +Z (up)
-- the part's frame: Roblox +X = Blender -X, +Y = Blender +Z, +Z = Blender +Y
local frame = CFrame.fromMatrix(o.Position, -bx, bz, by)

local folder = SS:FindFirstChild("NpcParts") or Instance.new("Folder")
folder.Name = "NpcParts"
folder.Parent = SS
local guide = folder:FindFirstChild("Guide") or Instance.new("Folder")
guide.Name = "Guide"
guide:ClearAllChildren()
guide.Parent = folder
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
		copy.Parent = guide
		table.insert(report, copy.Name)
	end
end
source:Destroy()
return `up = {bz} | {table.concat(report, ", ")}`
