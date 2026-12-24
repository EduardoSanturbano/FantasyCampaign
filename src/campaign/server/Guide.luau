--!strict
-- The Guide: the one NPC who leads the party through the campaign (he comes through the tavern's
-- door in the opening cutscene). Built with the players' look code, plus pieces nobody else has:
-- his wide-brimmed hat with a red feather and his walking staff (art/npc/guide.py, imported into
-- ServerStorage/NpcParts/Guide by art/npc/import_guide.luau: each MeshPart carries "Part" (the R6
-- part it belongs to) and "Offset" (its CFrame in that part's space)).
--
-- Who he is (for the writing): a weathered human wanderer past his prime, grey-bearded, who has
-- walked every road of the kingdom and knows its taverns by name. Patient, dry-humoured, never in
-- a hurry; the feather in his hat is the only bright thing he owns.

local ServerStorage = game:GetService("ServerStorage")

local Tavern = require(script.Parent.Tavern)

local Guide = {}

local HAT_SIZE = 1.12
local HAT_DROP = 0.1
-- He holds the staff: the right arm swung forward, the staff upright in his fist, its foot on
-- the floor. GRIP is where the hand closes on it, in the staff's modelled space (the leather wrap).
local ARM_FORWARD = math.rad(58)
local HAND = Vector3.new(0, -0.88, -0.42) -- the fist (the arm's tip), in the arm's space

Guide.LOOK = {
	race = "Human",
	bodyType = "Masculine",
	skinTone = "Tan",
	face = "M_Keen",
	eyeColor = "DeadBlue",
	hair = "Cropped",
	hairColor = "Gray",
	beard = "Wanderer",
	outfit = "M4_Pilgrim",
	-- road-worn and discreet: dusty grey-brown wool and dark leather (the feather is his only colour)
	outfitPrimary = "Ash",
	outfitSecondary = "DarkLeather",
}

-- Where he waits in the tavern (tavern space): just inside the door, looking toward the bar.
Guide.AT = CFrame.lookAt(Vector3.new(-22.5, 0, -3.6), Vector3.new(2, 0, 1))

-- Adds his hat and staff to a figure built from Guide.LOOK.
function Guide.Dress(figure: Model)
	local folder = ServerStorage:FindFirstChild("NpcParts")
	local pieces = folder and folder:FindFirstChild("Guide")
	if not pieces then
		warn("[Guide] ServerStorage/NpcParts/Guide is missing (art/npc/import_guide.luau)")
		return
	end
	local scale = figure:GetScale()
	-- the arm forward first: the staff is then placed in the swung arm's fist
	local torso = figure:FindFirstChild("Torso") :: BasePart?
	local shoulder = torso and torso:FindFirstChild("Right Shoulder") :: Motor6D?
	local arm = figure:FindFirstChild("Right Arm") :: BasePart?
	local root = figure:FindFirstChild("HumanoidRootPart") :: BasePart?
	local staffFrame: CFrame? = nil
	if torso and shoulder and arm and root then
		shoulder.C0 = shoulder.C0 * CFrame.Angles(0, 0, ARM_FORWARD)
		-- where the arm is now (the joint moves it only on the next physics step)
		local armNow = torso.CFrame * shoulder.C0 * shoulder.C1:Inverse()
		arm.CFrame = armNow
		local hand = armNow:PointToWorldSpace(HAND * scale)
		-- the grip point of the modelled staff (the leather wrap's centre)
		local grip = Vector3.new(0, -0.97, -0.6)
		for _, t in pieces:GetDescendants() do
			if t.Name == "StaffLeather" and typeof(t:GetAttribute("Offset")) == "CFrame" then
				grip = (t:GetAttribute("Offset") :: CFrame).Position
			end
		end
		-- an upright frame (the body's turn) with the staff's grip in the fist, its foot on the floor
		local floorY = root.Position.Y - 3 * scale
		local upright = root.CFrame.Rotation
		local flatGrip = upright:VectorToWorldSpace(Vector3.new(grip.X, 0, grip.Z) * scale)
		staffFrame = CFrame.new(hand.X - flatGrip.X, floorY + 3 * scale, hand.Z - flatGrip.Z) * upright
	end
	for _, template in pieces:GetDescendants() do
		local partName = template:GetAttribute("Part")
		local offset = template:GetAttribute("Offset")
		local part = type(partName) == "string" and figure:FindFirstChild(partName)
		if template:IsA("BasePart") and part and part:IsA("BasePart") and typeof(offset) == "CFrame" then
			local piece = template:Clone()
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			-- the hat a bit bigger and lower than modelled, so it sits down on his hair
			local k = if partName == "Head" then HAT_SIZE else 1
			local drop = if partName == "Head" then Vector3.new(0, -HAT_DROP, 0) else Vector3.zero
			piece.Size *= scale * k
			local base = if partName == "Right Arm" and staffFrame then staffFrame else part.CFrame
			piece.CFrame = base * (offset - offset.Position + (offset.Position * k + drop) * scale)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = piece
			weld.Parent = piece
			piece.Parent = figure
		end
	end
end

-- Builds him in a tavern (origin = the tavern's pivot), standing at his place, and returns him.
function Guide.Build(buildFigure: (any, CFrame, Instance) -> Model?, origin: CFrame, parent: Instance): Model?
	local at = origin * Guide.AT
	local figure = buildFigure(Guide.LOOK, at, parent)
	if not figure then
		return nil
	end
	figure.Name = "Guide"
	figure.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	Tavern.Pose(figure, "stand", at)
	Guide.Dress(figure)
	figure:SetAttribute("Life", "guide")
	return figure
end

return Guide
