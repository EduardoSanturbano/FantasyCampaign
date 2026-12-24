--!strict
-- The faces in the dialogue (client/CutscenePlayer shows the speaker's portrait beside the line):
-- one figure for each person who speaks, built once at start with the same look as in the
-- scenes (Looks, Guide, Enemies) and dressed with their own pieces, posed standing, every part
-- anchored, and kept in ReplicatedStorage/Portraits/<speaker name> for the clients to copy into a
-- little window. Some lines are said under other names (the Herald speaking with someone's voice):
-- Portraits/<that name> is then a StringValue holding the portrait's name. A speaker with no
-- portrait here (Ignarth, the dragon of blocks) is looked up by the clients in the scene.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Enemies = require(script.Parent.Enemies)
local Guide = require(script.Parent.Guide)
local Looks = require(script.Parent.Looks)
local Tavern = require(script.Parent.Tavern)

local Portraits = {}

-- Puts the pieces in ServerStorage/NpcParts/<folder> on a figure (each has the attributes "Part",
-- the body part it goes on, and "Offset", its CFrame in that part's space).
function Portraits.Dress(figure: Model, folderName: string)
	local folder = ServerStorage:FindFirstChild("NpcParts")
	local pieces = folder and folder:FindFirstChild(folderName)
	if not pieces then
		warn(`[Portraits] ServerStorage/NpcParts/{folderName} is missing`)
		return
	end
	local scale = figure:GetScale()
	for _, template in pieces:GetChildren() do
		local partName = template:GetAttribute("Part")
		local offset = template:GetAttribute("Offset")
		local part = type(partName) == "string" and figure:FindFirstChild(partName)
		if template:IsA("BasePart") and part and part:IsA("BasePart") and typeof(offset) == "CFrame" then
			local p = template:Clone()
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.Size *= scale
			p.CFrame = part.CFrame * (offset - offset.Position + offset.Position * scale)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = p
			weld.Parent = p
			p.Parent = figure
		end
	end
end

type Speaker = { look: any, dress: ((Model) -> ())?, scale: number? }
local SPEAKERS: { [string]: Speaker } = {
	Corvin = { look = Guide.LOOK, dress = Guide.Dress },
	["Padre Anselmo"] = { look = Enemies.PRIEST },
	Lia = { look = Looks.Lia },
	Hilda = { look = Looks.Hilda },
	Guarda = { look = Looks.DwarfGuard },
	["Conselheiro Thrain"] = { look = Enemies.THRAIN },
	Sarkha = { look = Looks.Sarkha },
	Aelwen = { look = Looks.Aelwen },
	["Arauto Cinzento"] = { look = Enemies.HERALD, dress = function(m)
		Enemies.Dress(m, "arauto")
	end },
	Mercador = { look = Looks.Merchant, dress = function(m)
		Portraits.Dress(m, "Merchant")
	end },
	Refugiado = { look = Looks.Refugee },
	Bandido = { look = Enemies.Look(Random.new(7)), dress = function(m)
		Enemies.Dress(m, "bandido")
	end },
}
local ALIASES = {
	["Arauto (com a voz de Thrain)"] = "Arauto Cinzento",
	["Arauto (com a voz de Brumavale)"] = "Arauto Cinzento",
}

-- Builds them all (call once at start, with the game's figure builder). Yields a little.
function Portraits.Build(build: (any, CFrame, Instance) -> Model?)
	local folder = Instance.new("Folder")
	folder.Name = "Portraits"
	-- built far from everything, side by side, then frozen and moved out of the world
	local stage = Instance.new("Folder")
	stage.Name = "PortraitStage"
	stage.Parent = workspace
	local i = 0
	for name, s in SPEAKERS do
		i += 1
		local at = CFrame.new(-3000 + i * 12, 600, -3000)
		local ok, err = pcall(function()
			local m = build(s.look, at, stage)
			if not m then
				return
			end
			m.Name = name
			Tavern.Pose(m, "stand", at)
			if s.dress then
				s.dress(m)
			end
		end)
		if not ok then
			warn(`[Portraits] {name}: {err}`)
		end
	end
	-- the joints place the limbs on the next steps; then everything is frozen where it stands
	for _ = 1, 3 do
		RunService.Heartbeat:Wait()
	end
	for _, m in stage:GetChildren() do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			elseif d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		m.Parent = folder
	end
	stage:Destroy()
	for alias, target in ALIASES do
		local v = Instance.new("StringValue")
		v.Name = alias
		v.Value = target
		v.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

return Portraits
