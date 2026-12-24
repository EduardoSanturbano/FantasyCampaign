--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the FC_Weapons asset (export of
-- art/combat/weapons.py) into
--   ServerStorage/NpcParts/Weapons   MeshParts with "Piece" (Espada, Runica, Faca, Adaga, Machado,
--                                    Maca, Martelo, Cajado, Arco), "Part" (the R6
--                                    part) and "Offset" (CFrame in that part's space), worn by the
--                                    party in a fight (server/CombatService)
--   ReplicatedStorage/Weapons/FacaVoo   the thrown knife (a Model, pivot at its centre, pointing
--                                    along its LookVector), cloned by client/CombatView
-- Insert the asset with InsertService (game:GetService("InsertService"):LoadAsset(122751557470211), its model
-- renamed FC_Weapons and put in the workspace): the Studio insert tool loses the layout.
-- Blender (x, y, z) is Roblox (-x, z, y), as in art/npc/import_bandits.luau.

local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local source = workspace:FindFirstChild("FC_Weapons") or SS:FindFirstChild("FC_Weapons")
assert(source, "load the FC_Weapons asset into the workspace first")

local LOOKS = {
	Steel = { Enum.Material.Metal, Color3.fromRGB(176, 180, 188) },
	Dark = { Enum.Material.Metal, Color3.fromRGB(46, 46, 50) },
	Leather = { Enum.Material.Leather, Color3.fromRGB(80, 48, 28) },
	Brass = { Enum.Material.Metal, Color3.fromRGB(184, 140, 64) },
	Rune = { Enum.Material.Neon, Color3.fromRGB(255, 120, 40) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(120, 80, 46) },
	Crystal = { Enum.Material.Neon, Color3.fromRGB(110, 180, 255) },
	Gold = { Enum.Material.Metal, Color3.fromRGB(212, 170, 80) },
}
local PART = {
	Espada = "Right Arm", Runica = "Right Arm", Adaga = "Right Arm", Machado = "Right Arm", Maca = "Right Arm",
	Martelo = "Right Arm", Cajado = "Right Arm", Arco = "Left Arm", Faca = "Torso",
}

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

local npc = SS:FindFirstChild("NpcParts") or Instance.new("Folder")
npc.Name = "NpcParts"
npc.Parent = SS
local out = npc:FindFirstChild("Weapons") or Instance.new("Folder")
out.Name = "Weapons"
out:ClearAllChildren()
out.Parent = npc
local shared = RS:FindFirstChild("Weapons") or Instance.new("Folder")
shared.Name = "Weapons"
shared:ClearAllChildren()
shared.Parent = RS
local thrown = Instance.new("Model")
thrown.Name = "FacaVoo"
-- the thrown knife points along Blender -Y = Roblox -Z: its pivot looks that way
thrown.WorldPivot = frame
thrown.Parent = shared

local report = {}
for name, part in parts do
	local piece, kind = name:match("^(.-)__(.+)$")
	if piece and kind then
		local copy = part:Clone()
		copy.Name = piece .. kind
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.TextureID = ""
		local look = LOOKS[kind]
		if look then
			copy.Material = look[1]
			copy.Color = look[2]
		end
		if piece == "FacaVoo" then
			copy.Parent = thrown
		elseif PART[piece] then
			copy:SetAttribute("Piece", piece)
			copy:SetAttribute("Part", PART[piece])
			copy:SetAttribute("Offset", frame:ToObjectSpace(part.CFrame))
			copy.Parent = out
		end
		table.insert(report, copy.Name)
	end
end
source:Destroy()
return `up = {bz} | {table.concat(report, ", ")}`
