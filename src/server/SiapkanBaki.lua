local function siapkanLauk(folder, name)
	local item = folder:FindFirstChild(name)
	if item and item:IsA("BasePart") then
		local model = Instance.new("Model")
		model.Name = name
		item.Name = "Visual"
		item.Parent = model
		model.PrimaryPart = item
		model.Parent = folder
		item = model
	end
	if not item or not item:IsA("Model") then return nil end

	local hitbox = item:FindFirstChild("Hitbox")
	local frame = item:GetPivot()
	local low = Vector3.new(math.huge, math.huge, math.huge)
	local high = -low
	local visual
	for _, part in item:GetDescendants() do
		if not part:IsA("BasePart") or part == hitbox then continue end
		visual = visual or part
		part:SetAttribute("ServingItem", nil)
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false

		local relative = frame:ToObjectSpace(part.CFrame)
		local half = part.Size * 0.5
		for _, x in {-half.X, half.X} do
			for _, y in {-half.Y, half.Y} do
				for _, z in {-half.Z, half.Z} do
					local corner = relative * Vector3.new(x, y, z)
					low = low:Min(corner)
					high = high:Max(corner)
				end
			end
		end
	end
	if not visual then return nil end
	if not hitbox then
		hitbox = Instance.new("Part")
		hitbox.Name = "Hitbox"
	end
	assert(hitbox:IsA("BasePart"), name .. ": Hitbox harus berupa BasePart")
	local trayHeight = hitbox:GetAttribute("TraySelectionHeight")
	if typeof(trayHeight) == "number" and trayHeight > 0 then
		-- Use the tray surface so tall dishes do not cover the gap to the next tray.
		high = Vector3.new(high.X, math.min(high.Y, low.Y + trayHeight), high.Z)
	end
	-- Aset 3D: ukuran dan posisi hitbox sudah dari Hitbox.csv, jangan dihitung ulang.
	if not hitbox:GetAttribute("UkuranTetap") then
		hitbox.Size = high - low
		hitbox.CFrame = frame * CFrame.new((low + high) * 0.5)
	end
	hitbox.Transparency = 1
	hitbox.Anchored = true
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.CanQuery = true
	hitbox:SetAttribute("ServingItem", name)
	hitbox.Parent = item
	return item
end

return siapkanLauk
