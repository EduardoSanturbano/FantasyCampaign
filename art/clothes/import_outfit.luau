--!strict
-- Studio command-bar script (Edit mode): full import of a NEW outfit. After the outfit's GLB was
-- uploaded as a Model and inserted into ServerStorage as FC_Outfit_<id>, builds
-- ServerStorage/Outfits/<id> from it using the export's metadata (art/clothes/export/<id>.json):
-- each MeshPart is named after its R6 part, with Offset, Slot, Fabric, DefaultColor, Shade and
-- Piece attributes, and the shared fabric texture (SurfaceAppearance) of its fabric kind, cloned
-- from any existing outfit. For geometry-only changes to an existing outfit use
-- reimport_outfits.luau instead.
--
-- Fill IMPORTS before running: id -> { main = { primary = "#hex", secondary = "#hex" }, meta = {
--   ["<id>__<Part>__<Piece>"] = { slot = "...", fabric = "...", color = "#hex" }, ... } }
-- `main` are the slot colors listed for the outfit in CharacterOptions.Outfits; a piece's Shade
-- is its color divided by its slot's main color (1 for the main material).
local IMPORTS: { [string]: any } = {}

local SS = game:GetService("ServerStorage")
-- Blender's "Left" is the R6 "Right" (the rig faces -Z).
local PART_MAP = { Torso = "Torso", LeftArm = "Right Arm", RightArm = "Left Arm", LeftLeg = "Right Leg", RightLeg = "Left Leg" }

local fabrics: { [string]: SurfaceAppearance } = {}
for _, piece in SS.Outfits:GetDescendants() do
	if piece:IsA("MeshPart") then
		local kind = piece:GetAttribute("Fabric")
		local sa = piece:FindFirstChildOfClass("SurfaceAppearance")
		if typeof(kind) == "string" and sa and not fabrics[kind] then
			fabrics[kind] = sa
		end
	end
end

local report = {}
for id, spec in IMPORTS do
	local model = SS:FindFirstChild("FC_Outfit_" .. id)
	assert(model, `FC_Outfit_{id} is not in ServerStorage`)

	-- Anchors are 0.04-stud cubes at each body part's center (same logic as reimport_outfits).
	local anchors, pieces = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			if d.Size.X < 0.06 and d.Size.Y < 0.06 and d.Size.Z < 0.06 then
				table.insert(anchors, d)
			else
				table.insert(pieces, d)
			end
		end
	end
	assert(#anchors == 5, `{id}: expected 5 anchors, got {#anchors}`)
	table.sort(anchors, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	local legs = { anchors[1], anchors[2] }
	local top = { anchors[3], anchors[4], anchors[5] }
	local centroid = (top[1].Position + top[2].Position + top[3].Position) / 3
	table.sort(top, function(a, b)
		return (a.Position - centroid).Magnitude < (b.Position - centroid).Magnitude
	end)
	local frame = top[1].CFrame
	local byBlender: { [string]: BasePart } = { Torso = top[1] }
	for _, pair in { { top[2], top[3], "Arm" }, { legs[1], legs[2], "Leg" } } do
		local a, b = pair[1], pair[2]
		local leftIsA = frame:PointToObjectSpace(a.Position).X > 0
		byBlender["Left" .. pair[3]] = if leftIsA then a else b
		byBlender["Right" .. pair[3]] = if leftIsA then b else a
	end

	local folder = Instance.new("Folder")
	folder.Name = id
	for _, piece in pieces do
		local key = piece.Name:match("^(.-__%w+__%w+)")
		local info = key and spec.meta[key]
		local bp, short = piece.Name:match("__(%w+)__(%w+)")
		assert(info and bp, `{id}: no metadata for {piece.Name}`)
		local color = Color3.fromHex(info.color)
		local main = spec.main[info.slot]
		local shade = Vector3.one
		if main then
			local m = Color3.fromHex(main)
			shade = Vector3.new(color.R / m.R, color.G / m.G, color.B / m.B)
		end
		local c = piece:Clone()
		c.Name = PART_MAP[bp]
		c.Anchored = false
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.Massless = true
		c.Material = Enum.Material.SmoothPlastic
		c.TextureID = ""
		c.Color = color
		local sa = fabrics[info.fabric]
		assert(sa, `{id}: no existing outfit uses fabric "{info.fabric}"`)
		sa:Clone().Parent = c
		c:SetAttribute("Slot", info.slot)
		c:SetAttribute("Fabric", info.fabric)
		c:SetAttribute("DefaultColor", color)
		c:SetAttribute("Shade", Color3.new(shade.X, shade.Y, shade.Z))
		c:SetAttribute("Piece", short)
		c:SetAttribute("Offset", byBlender[bp].CFrame:ToObjectSpace(piece.CFrame))
		c.Parent = folder
	end
	local old = SS.Outfits:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	folder.Parent = SS.Outfits
	model:Destroy()
	table.insert(report, `{id}: {#folder:GetChildren()} pieces`)
end
game:GetService("ChangeHistoryService"):SetWaypoint("Import outfits")
return table.concat(report, "\n")
