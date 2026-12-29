--[[
LapMeja: selama tombol tahan "Bersihkan Meja" ditekan, lengan pemain mengelap
dan selembar lap berputar di atas meja. Hanya tampilan di layar pemain;
pembersihan tetap diputuskan server saat tahanannya selesai.
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local aktif -- {Prompt, Lap, Mulai}

local function sendi(karakter, nama)
	local d = karakter:FindFirstChild(nama, true)
	if d and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then return d end
	return nil
end

local function berhenti()
	if not aktif then return end
	aktif.Lap:Destroy()
	aktif = nil
end

local function mulai(prompt)
	berhenti()
	local lap = Instance.new("Part")
	lap.Name = "LapMeja"
	lap.Size = Vector3.new(0.9, 0.12, 0.65)
	lap.Material, lap.Color = Enum.Material.Fabric, Color3.fromRGB(240, 196, 72)
	lap.Anchored, lap.CanCollide, lap.CanQuery, lap.CanTouch = true, false, false, false
	lap.Parent = workspace
	aktif = {Prompt = prompt, Lap = lap, Mulai = os.clock()}
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if prompt.ActionText == "Bersihkan Meja" then mulai(prompt) end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if aktif and aktif.Prompt == prompt then berhenti() end
end)

-- Sesudah Animator bekerja, supaya gerak lengan tidak tertimpa animasi bawaan.
RunService.PreSimulation:Connect(function()
	if not aktif then return end
	local prompt = aktif.Prompt
	local karakter = player.Character
	local akar = karakter and karakter:FindFirstChild("HumanoidRootPart")
	if not prompt.Parent or not prompt.Enabled or not akar then berhenti() return end
	local t = os.clock() - aktif.Mulai
	local ayun = math.sin(t * 9)
	-- Titik prompt berada 0,6 stud di atas permukaan meja.
	local meja = prompt.Parent.Position - Vector3.new(0, 0.54, 0)
	local arah = Vector3.new(akar.Position.X - meja.X, 0, akar.Position.Z - meja.Z)
	arah = arah.Magnitude > 0.1 and arah.Unit or Vector3.zAxis
	-- Badan menghadap meja selama mengelap.
	akar.CFrame = CFrame.lookAt(akar.Position, Vector3.new(meja.X, akar.Position.Y, meja.Z))
	-- Lap mengikuti telapak tangan, tetap di atas meja.
	local tangan = karakter:FindFirstChild("RightHand") or karakter:FindFirstChild("Right Arm")
	local geser = tangan and Vector3.new(tangan.Position.X - meja.X, 0, tangan.Position.Z - meja.Z) or arah
	if geser.Magnitude > 1.8 then geser = geser.Unit * 1.8 end
	aktif.Lap.CFrame = CFrame.lookAt(meja + geser, meja + geser - arah)

	local bahu = sendi(karakter, "RightShoulder")
	if bahu then
		bahu.Transform = CFrame.Angles(math.rad(40), 0, math.rad(22 * ayun))
		local siku = sendi(karakter, "RightElbow")
		if siku then siku.Transform = CFrame.Angles(math.rad(8 + 10 * math.cos(t * 9)), 0, 0) end
		local pinggang = sendi(karakter, "Waist")
		if pinggang then pinggang.Transform = CFrame.Angles(math.rad(-35), math.rad(8 * ayun), 0) end
	else
		local r6 = sendi(karakter, "Right Shoulder")
		if r6 then r6.Transform = CFrame.Angles(math.rad(20 * ayun), 0, math.rad(65)) end
	end
end)
