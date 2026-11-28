--!strict
-- Provides hair and beard accessories ready to attach to a (possibly scaled) character.
-- Placeholders are loaded from the catalog by asset id and cached; when the Blender
-- assets exist they can be served from ServerStorage through the same function.

local InsertService = game:GetService("InsertService")

local AccessoryLibrary = {}

local templates: { [number]: Accessory | false } = {}
local loading: { [number]: boolean } = {}

local function loadTemplate(assetId: number): Accessory?
	while loading[assetId] do
		task.wait()
	end
	local cached = templates[assetId]
	if cached ~= nil then
		return cached or nil
	end
	loading[assetId] = true
	local ok, model = pcall(InsertService.LoadAsset, InsertService, assetId)
	loading[assetId] = nil
	if not ok then
		warn(`[AccessoryLibrary] Could not load accessory {assetId}: {model}`)
		templates[assetId] = false
		return nil
	end
	local accessory = model:FindFirstChildOfClass("Accessory")
	if accessory then
		accessory.Parent = nil
	end
	model:Destroy()
	templates[assetId] = accessory or false
	return accessory
end

-- A fresh copy of the accessory, scaled to match a character scaled by `scale`
-- (Humanoid:AddAccessory welds by attachment positions, so those are scaled too).
function AccessoryLibrary.Create(assetId: number, scale: number): Accessory?
	local template = loadTemplate(assetId)
	if not template then
		return nil
	end
	local accessory = template:Clone()
	local handle = accessory:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") and scale ~= 1 then
		handle.Size *= scale
		local mesh = handle:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale *= scale
		end
		for _, child in handle:GetChildren() do
			if child:IsA("Attachment") then
				child.Position *= scale
			end
		end
	end
	return accessory
end

return AccessoryLibrary
