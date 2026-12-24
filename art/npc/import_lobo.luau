--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the FC_Lobo asset (export of
-- art/npc/lobo.py) into ServerStorage/NpcParts/Lobo: MeshParts named "<Part>_<Mat>" with the
-- attributes server/Enemies.BuildBeast uses: "Limb" (Corpo, Cabeca, Boca, Cauda, FE, FE2...) and
-- "Offset" (the CFrame in the standing wolf's space: feet at the origin, facing -Z).

local SS = game:GetService("ServerStorage")
local source = game:GetService("InsertService"):LoadAsset(75041775548797)
local M = Enum.Material
local LOOKS = {
	Fur = { M.Fabric, Color3.fromRGB(104, 98, 94) },
	FurDark = { M.Fabric, Color3.fromRGB(66, 62, 62) },
	FurAsh = { M.Fabric, Color3.fromRGB(172, 169, 164) },
	FurPale = { M.Fabric, Color3.fromRGB(146, 138, 128) },
	Nose = { M.SmoothPlastic, Color3.fromRGB(24, 22, 24) },
	Tooth = { M.SmoothPlastic, Color3.fromRGB(236, 228, 206) },
	Gum = { M.SmoothPlastic, Color3.fromRGB(120, 48, 50) },
	Eye = { M.Neon, Color3.fromRGB(255, 206, 70) },
}
local parts: { [string]: MeshPart } = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		local holder = d.Parent and d.Parent.Name or ""
		parts[holder:match("^ANCHOR_%a") or d.Name] = d
	end
end
local o, ax, ay = parts.ANCHOR_O, parts.ANCHOR_X, parts.ANCHOR_Y
assert(o and ax and ay, "anchors missing")
local pivot = CFrame.lookAt(o.Position, o.Position - (ay.Position - o.Position).Unit)
local fix = 2 / (ax.Position - o.Position).Magnitude
local folder = SS:FindFirstChild("NpcParts") :: Folder
local old = folder:FindFirstChild("Lobo")
if old then
	old:Destroy()
end
local out = Instance.new("Folder")
out.Name = "Lobo"
local n = 0
for name, part in parts do
	local limb, kind = name:match("^(.-)__(%w+)$")
	local look = kind and (LOOKS :: any)[kind]
	if limb and look then
		local copy = part:Clone()
		copy:ClearAllChildren()
		copy.Name = `{limb}_{kind}`
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.Massless = true
		copy.TextureID = ""
		copy.Material = look[1]
		copy.Color = look[2]
		copy.Size = part.Size * fix
		local at = pivot:ToObjectSpace(part.CFrame)
		copy:SetAttribute("Limb", limb)
		copy:SetAttribute("Offset", at.Rotation + at.Position * fix)
		copy.Parent = out
		n += 1
	end
end
out.Parent = folder
source:Destroy()
return n
