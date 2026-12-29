local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local clips = require(script:WaitForChild("KlipFBX"))
local Jalur = require(game:GetService("ReplicatedStorage"):WaitForChild("JalurNPC"))
local Makan = require(script:WaitForChild("Makan"))

local TAG = "PelangganWartegBerRig"
local rigs = {}

local function addRig(model)
	local skin = model:FindFirstChild("Skin") or model:WaitForChild("Skin", 5)
	if not skin or not model:IsDescendantOf(workspace) then return end
	local bones = {}
	local function collect(parent)
		for _, bone in parent:GetChildren() do
			if bone:IsA("Bone") then
				local name = bone.Name:match("^NPC%d+_(.+)$")
				if name then
					table.insert(bones, {
						Instance = bone,
						Name = name,
						ParentName = parent:IsA("Bone") and parent.Name:match("^NPC%d+_(.+)$") or nil,
						Rest = model:GetPivot():ToObjectSpace(bone.WorldCFrame),
					})
					collect(bone)
				end
			end
		end
	end
	collect(skin)
	if #bones == 7 then
		rigs[model] = {Bones = bones, Targets = {}, Previous = {}}
	end
end

-- ===== Sendok dan gelas di tangan (hanya di layar pemain) =====
local TANGAN = Vector3.new(0, -1.25, 0) -- dari sendi bahu ke telapak, ruang rig
local GELAS_POLA = {"^M_EsTeh", "^M_EsJeruk", "^M_TehHangat", "^M_Kopi"}

local function gelasDiMeja(posisi)
	local sajian = workspace:FindFirstChild("SajianMeja")
	local dekat, jarak = {}, 4.5
	for _, p in sajian and sajian:GetChildren() or {} do
		if not p:IsA("BasePart") then continue end
		for _, pola in GELAS_POLA do
			local j = (p.Position - posisi).Magnitude
			if p.Name:match(pola) and j < jarak + 0.6 then
				table.insert(dekat, {p, j})
				jarak = math.min(jarak, j)
				break
			end
		end
	end
	local hasil = {}
	for _, d in dekat do
		if d[2] <= jarak + 0.6 then table.insert(hasil, d[1]) end
	end
	return hasil
end

local function lepasGelas(rig)
	if not rig.Gelas then return end
	for _, g in rig.Gelas do
		g.salinan:Destroy()
		if g.asli.Parent then g.asli.LocalTransparencyModifier = 0 end
	end
	rig.Gelas = nil
end

local function bersihkanAlat(rig)
	lepasGelas(rig)
	if rig.Sendok then rig.Sendok:Destroy() rig.Sendok = nil end
end

-- tangan: CFrame telapak di dunia.
local function pakaiSendok(rig, tangan)
	if not rig.Sendok then
		local s = Instance.new("Part")
		s.Name = "SendokMakan"
		s.Size = Vector3.new(0.14, 0.14, 0.85)
		s.Material, s.Color = Enum.Material.Metal, Color3.fromRGB(205, 208, 212)
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
		s.Parent = workspace
		rig.Sendok = s
	end
	rig.Sendok.CFrame = tangan * CFrame.new(0, 0, -0.3)
end

local function pakaiGelas(rig, tangan, posisiMeja)
	if not rig.Gelas then
		rig.Gelas = {}
		local alas
		for _, p in gelasDiMeja(posisiMeja) do
			alas = alas or CFrame.new(p.Position)
			local salinan = p:Clone()
			salinan.Parent = workspace
			table.insert(rig.Gelas, {asli = p, salinan = salinan, geser = alas:ToObjectSpace(p.CFrame)})
			p.LocalTransparencyModifier = 1
		end
	end
	for _, g in rig.Gelas do g.salinan.CFrame = CFrame.new(tangan.Position) * g.geser end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(addRig)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	if rigs[model] then bersihkanAlat(rigs[model]) end
	rigs[model] = nil
end)
for _, model in CollectionService:GetTagged(TAG) do
	task.spawn(addRig, model)
end

-- Rig tanpa lutut: duduk = badan diangkat ke dudukan bangku dan kedua kaki
-- diayun lurus ke depan dari pinggul (tinggi 1,3 stud di ruang rig).
local ANGKAT_DUDUK = CFrame.new(0, 0.62, 0)
local PINGGUL = CFrame.new(0, 1.3, 0)
local KAKI_DUDUK = PINGGUL * CFrame.Angles(math.rad(85), 0, 0) * PINGGUL:Inverse()

local function sample(frames, time)
	for index = 2, #frames do
		local nextFrame = frames[index]
		if nextFrame.Time >= time then
			local previousFrame = frames[index - 1]
			local alpha = (time - previousFrame.Time) / (nextFrame.Time - previousFrame.Time)
			return previousFrame.SkinDelta, nextFrame.SkinDelta, alpha
		end
	end
	return frames[#frames].SkinDelta, frames[#frames].SkinDelta, 0
end

RunService.PreRender:Connect(function()
	local now = workspace:GetServerTimeNow()
	for model, rig in rigs do
		local clipName = model:GetAttribute("KlipNPC")
		local clip = clips[clipName]
		local startedAt = model:GetAttribute("MulaiKlipNPC")
		if not clip or not startedAt then continue end

		if rig.Clip ~= clipName then
			rig.Clip = clipName
			rig.Transition = now
			for _, bone in rig.Bones do
				rig.Previous[bone.Name] = bone.Instance.Transform
			end
		end

		-- Klip langkah mengikuti laju jalan supaya kaki tidak meluncur.
		local laju = model:GetAttribute("LajuJalan")
		local speed = clipName == "Jalan" and (laju and laju / Jalur.LAJU_ALAMI_KLIP or 1.24) or 1
		local time = (math.max(0, now - startedAt) * speed) % clip[#clip].Time
		local first, second, alpha = sample(clip, time)
		local poseMakan, sendok, minum
		if clipName == "Makan" then
			local function ambil(detik)
				local a, b, t = sample(clip, detik)
				local hasil = {}
				for nama, cf in a do hasil[nama] = cf:Lerp(b[nama], t) end
				return hasil
			end
			local sisa = model:GetAttribute("MakanSisa") or 1
			-- Gelas di meja habis pada sisa <= 0,25 (lihat MejaWarteg.tahapMinum).
			local adaMinum = model:GetAttribute("MakanMinum") ~= nil and sisa > 0.25
			poseMakan, sendok, minum = Makan.pose(ambil, math.max(0, now - startedAt), sisa, adaMinum)
		end
		local blend = math.clamp((now - rig.Transition) / 0.16, 0, 1)
		local mesh = rig.Bones[1].Instance.Parent
		local meshFrame = model:GetPivot():ToObjectSpace(mesh.CFrame)
		for _, bone in rig.Bones do
			-- FBX skin deltas are stored in rig space. Convert each to its imported bone space.
			local delta = poseMakan and poseMakan[bone.Name] or first[bone.Name]:Lerp(second[bone.Name], alpha)
			if model:GetAttribute("Duduk") then
				if bone.Name == "LegL" or bone.Name == "LegR" then delta = KAKI_DUDUK end
				delta = ANGKAT_DUDUK * delta
			end
			local target = delta * bone.Rest
			if poseMakan and (bone.Name == "ArmR" or bone.Name == "ArmL") then
				local telapak = model:GetPivot() * (delta * (bone.Rest.Position + TANGAN))
				local tangan = CFrame.new(telapak) * model:GetPivot().Rotation
				if bone.Name == "ArmR" then
					if sendok then pakaiSendok(rig, tangan) end
				elseif minum then
					pakaiGelas(rig, tangan, model:GetPivot() * Vector3.new(0, 2.5, -1.6))
				end
			end
			rig.Targets[bone.Name] = target
			local parent = rig.Targets[bone.ParentName] or meshFrame
			local transform = (parent * bone.Instance.CFrame):ToObjectSpace(target)
			bone.Instance.Transform = rig.Previous[bone.Name]:Lerp(transform, blend)
		end
		if not minum then lepasGelas(rig) end
		if not sendok and rig.Sendok then rig.Sendok:Destroy() rig.Sendok = nil end
	end
end)
