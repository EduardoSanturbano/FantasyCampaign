--!strict
-- Studio command-bar script: after an outfit's GLB was re-uploaded (PATCH) and inserted into
-- ServerStorage as FC_Outfit_<id>, rebuilds ServerStorage/Outfits/<id> from it, keeping each
-- piece's existing look attributes (Slot, Fabric, DefaultColor, Shade) and fabric texture.
-- Only geometry changes this way; new pieces need the full import with meta.lua.
local SS = game:GetService("ServerStorage")

-- Blender's "Left" is the R6 "Right" (the rig faces -Z).
local PART_MAP = { Torso = "Torso", LeftArm = "Right Arm", RightArm = "Left Arm", LeftLeg = "Right Leg", RightLeg = "Left Leg" }

local report = {}
for _, model in SS:GetChildren() do
	local id = model.Name:match("^FC_Outfit_(.+)$")
	local old = id and SS.Outfits:FindFirstChild(id)
	if not (id and old) then
		continue
	end

	-- Anchors are 0.04-stud cubes marking each body part's center; buckles are bigger on some axis.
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

	-- A piece that moved to another body part (e.g. a coat skirt now on the legs) borrows the
	-- look of the same material elsewhere in the outfit.
	local previous = {}
	for _, p in old:GetChildren() do
		local suffix = tostring(p:GetAttribute("Piece"))
		previous[p.Name .. "|" .. suffix] = p
		previous["*|" .. suffix] = previous["*|" .. suffix] or p
	end

	local folder = Instance.new("Folder")
	folder.Name = id
	local missing = {}
	for _, piece in pieces do
		local bp, suffix = piece.Name:match("__(%w+)__(%w+)$")
		local partName = PART_MAP[bp]
		local ref = previous[partName .. "|" .. suffix] or previous["*|" .. suffix]
		if not ref then
			table.insert(missing, piece.Name)
			continue
		end
		local c = piece:Clone()
		c.Name = partName
		c.Anchored = false
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.Massless = true
		c.Material = Enum.Material.SmoothPlastic
		c.TextureID = ""
		c.Color = ref.Color
		ref:FindFirstChildOfClass("SurfaceAppearance"):Clone().Parent = c
		for _, attr in { "Slot", "Fabric", "DefaultColor", "Shade", "Piece" } do
			c:SetAttribute(attr, ref:GetAttribute(attr))
		end
		c:SetAttribute("Offset", byBlender[bp].CFrame:ToObjectSpace(piece.CFrame))
		c.Parent = folder
	end
	assert(#missing == 0, `{id}: pieces without a previous look: {table.concat(missing, ", ")}`)
	old:Destroy()
	folder.Parent = SS.Outfits
	model:Destroy()
	table.insert(report, `{id}: {#folder:GetChildren()} pieces`)
end
game:GetService("ChangeHistoryService"):SetWaypoint("Reimport outfits")
return table.concat(report, "\n")
