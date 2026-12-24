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
-- `fit` adjusts a catalog item to our heads: `offset` moves it (studs, +Y up, +Z back),
-- `scale` resizes it around its attachment point, `depth` thickens it front to back and
-- `tilt` turns it around its attachment point (degrees; negative swings the bottom forward,
-- so a beard rests on the chest instead of sinking into the clothes).
export type Fit = { offset: Vector3?, scale: number?, depth: number?, tilt: number? }

function AccessoryLibrary.Create(assetId: number, scale: number, fit: Fit?): Accessory?
	local template = loadTemplate(assetId)
	if not template then
		return nil
	end
	local accessory = template:Clone()
	local handle = accessory:FindFirstChild("Handle")
	if fit and handle and handle:IsA("BasePart") then
		local k = fit.scale or 1
		local stretch = Vector3.new(k, k, k * (fit.depth or 1))
		local mesh = handle:FindFirstChildOfClass("SpecialMesh")
		handle.Size *= stretch
		if mesh then
			mesh.Scale *= stretch
		end
		local turn = CFrame.Angles(math.rad(fit.tilt or 0), 0, 0)
		for _, child in handle:GetChildren() do
			if child:IsA("Attachment") then
				-- the handle hangs from its attachment: moving the attachment the other way
				-- moves the item; scaling keeps the attachment point where it was
				local position = child.Position * k - (fit.offset or Vector3.zero)
				child.CFrame = CFrame.new(position) * turn * child.CFrame.Rotation
			end
		end
	end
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
