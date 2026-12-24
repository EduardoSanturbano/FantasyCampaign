--!strict
-- Studio command-bar script (Edit mode, campaign place): turns the FC_EventMarkers asset (export of
-- art/board/event_symbols.py) into ServerStorage/BoardProps/EventMarkers/<event>: a Model per
-- event, its pivot on the hex's surface, facing +Z (the board's camera), used by TravelBoard.
-- Load the asset with InsertService:LoadAsset(132753791249403) into ServerStorage named FC_EventMarkers.

local SS = game:GetService("ServerStorage")
local source = SS:FindFirstChild("FC_EventMarkers")
assert(source, "load the FC_EventMarkers asset into ServerStorage first")

local LOOKS = {
	Gold = { Enum.Material.SmoothPlastic, Color3.fromRGB(226, 172, 76) },
	Wood = { Enum.Material.SmoothPlastic, Color3.fromRGB(96, 60, 34) },
	Dark = { Enum.Material.SmoothPlastic, Color3.fromRGB(58, 36, 22) },
	Paper = { Enum.Material.SmoothPlastic, Color3.fromRGB(246, 228, 188) },
	Lite = { Enum.Material.Neon, Color3.fromRGB(240, 206, 132) },
	Dim = { Enum.Material.SmoothPlastic, Color3.fromRGB(206, 134, 48) },
	Glow = { Enum.Material.Neon, Color3.fromRGB(238, 180, 84) },
}
local parts: { [string]: MeshPart } = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		-- (the importer names the anchors' parts after their mesh, and their models as in Blender)
		local holder = d.Parent and d.Parent.Name or ""
		parts[if holder:match("^ANCHOR_") then holder else d.Name] = d
	end
end
local o, ax, ay = parts.ANCHOR_O, parts.ANCHOR_X, parts.ANCHOR_Y
assert(o and ax and ay, "anchors missing")
local bx = (ax.Position - o.Position).Unit
local by = (ay.Position - o.Position).Unit
local bz = bx:Cross(by)
-- Blender's -Y (the front) is this frame's +Z
local frame = CFrame.fromMatrix(o.Position, bx, bz, -by)
local size = (ax.Position - o.Position).Magnitude / 8

local props = SS:FindFirstChild("BoardProps") or Instance.new("Folder")
props.Name = "BoardProps"
props.Parent = SS
local old = props:FindFirstChild("EventMarkers")
if old then
	old:Destroy()
end
local out = Instance.new("Folder")
out.Name = "EventMarkers"
for name, part in parts do
	local event, kind = name:match("^(.-)__(.+)$")
	if event and kind and LOOKS[kind] then
		local model = out:FindFirstChild(event) or Instance.new("Model")
		model.Name = event
		model.Parent = out
		local copy = part:Clone()
		copy.Name = kind
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.TextureID = ""
		copy.Material = LOOKS[kind][1]
		copy.Color = LOOKS[kind][2]
		copy.CastShadow = kind ~= "Glow"
		copy.CFrame = frame:ToObjectSpace(part.CFrame)
		copy.Parent = model
	end
end
local report = {}
for _, m in out:GetChildren() do
	(m :: Model).WorldPivot = CFrame.identity
	local cf, s = (m :: Model):GetBoundingBox()
	table.insert(report, `{m.Name} {cf.Position} {s}`)
end
out.Parent = props
source:Destroy()
return `scale {size} | {table.concat(report, "\n")}`
