--!strict
-- Studio-only (command bar / MCP execute_luau, Edit mode): builds the glowing decal templates in
-- ServerStorage/GlowDecals. Game scripts can't set Decal.EmissiveMaskContent, so the glowing
-- versions must exist before the game runs; CharacterService clones them and only sets Color3.
--   Iris_<faceId>   : every face's iris layer, glowing (for races with `glow`)
--   Marks_<raceId>  : the race's face marks (Race.faceMarks), glowing
-- Re-run after adding faces or changing a race's marks.
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- require a fresh copy (Studio caches required modules)
local copy = ReplicatedStorage.Shared.CharacterOptions:Clone()
copy.Parent = ReplicatedStorage.Shared
local CharacterOptions = require(copy) :: any
copy:Destroy()

local folder = ServerStorage:FindFirstChild("GlowDecals") or Instance.new("Folder")
folder.Name = "GlowDecals"
folder:ClearAllChildren()

local function glowing(name: string, id: number, strength: number)
	local content = Content.fromUri(`rbxassetid://{id}`)
	local decal = Instance.new("Decal")
	decal.Name = name
	decal.Face = Enum.NormalId.Front
	decal.ColorMapContent = content
	decal.EmissiveMaskContent = content
	decal.EmissiveStrength = strength
	decal.Parent = folder
end

for _, face in CharacterOptions.Faces do
	if face.layers then
		glowing(`Iris_{face.id}`, face.layers.iris, 2.5)
	end
end
for _, race in CharacterOptions.Races do
	if race.faceMarks then
		glowing(`Marks_{race.id}`, race.faceMarks, 2)
	end
end
folder.Parent = ServerStorage
game:GetService("ChangeHistoryService"):SetWaypoint("Build glow decals")
return #folder:GetChildren()
