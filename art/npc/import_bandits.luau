--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the inserted FC_Bandits asset
-- (export of art/npc/bandits.py) into ServerStorage/NpcParts/Bandits: MeshParts named
-- "<Piece><Mat>" with the Roblox look of that material and the attributes the game uses to dress
-- an enemy (server/Enemies.luau): "Piece" (Hood, Mantle, Quiver, Sword, Bow), "Part" (the R6
-- part it belongs to) and "Offset" (its CFrame in that part's space).
--
-- Blender (x, y, z) is Roblox (-x, z, y), as in import_guide.luau.

-- Insert the asset with InsertService (game:GetService("InsertService"):LoadAsset(129590544441357),
-- its model renamed and put in ServerStorage or workspace): the Studio insert tool left every
-- part at (0, -1000000, 0), losing the layout.

local SS = game:GetService("ServerStorage")
local source = workspace:FindFirstChild("FC_Bandits") or SS:FindFirstChild("FC_Bandits")
assert(source, "insert asset 129590544441357 into ServerStorage first")

local LOOKS = {
	Cloth = { Enum.Material.Fabric, Color3.fromRGB(92, 92, 96) },
	Trim = { Enum.Material.Fabric, Color3.fromRGB(40, 40, 44) },
	Iron = { Enum.Material.Metal, Color3.fromRGB(150, 150, 156) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(110, 72, 40) },
	Leather = { Enum.Material.Leather, Color3.fromRGB(70, 44, 26) },
	String = { Enum.Material.Fabric, Color3.fromRGB(214, 204, 180) },
}
local PART = { Hood = "Head", Mantle = "Torso", Quiver = "Torso", Sword = "Right Arm", Bow = "Left Arm" }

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
local out = folder:FindFirstChild("Bandits") or Instance.new("Folder")
out.Name = "Bandits"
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
		pcall(function()
			(copy :: any).DoubleSided = true -- open sheets of cloth
		end)
		local look = LOOKS[kind]
		if look then
			copy.Material = look[1]
			copy.Color = look[2]
		end
		copy:SetAttribute("Piece", piece)
		copy:SetAttribute("Part", PART[piece])
		copy:SetAttribute("Offset", frame:ToObjectSpace(part.CFrame))
		copy.Parent = out
		table.insert(report, copy.Name)
	end
end
source:Destroy()
return `up = {bz} | {table.concat(report, ", ")}`
