local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local clips = require(script:WaitForChild("KlipFBX"))
local Jalur = require(game:GetService("ReplicatedStorage"):WaitForChild("JalurNPC"))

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

CollectionService:GetInstanceAddedSignal(TAG):Connect(addRig)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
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
		local blend = math.clamp((now - rig.Transition) / 0.16, 0, 1)
		local mesh = rig.Bones[1].Instance.Parent
		local meshFrame = model:GetPivot():ToObjectSpace(mesh.CFrame)
		for _, bone in rig.Bones do
			-- FBX skin deltas are stored in rig space. Convert each to its imported bone space.
			local delta = first[bone.Name]:Lerp(second[bone.Name], alpha)
			if model:GetAttribute("Duduk") then
				if bone.Name == "LegL" or bone.Name == "LegR" then delta = KAKI_DUDUK end
				delta = ANGKAT_DUDUK * delta
			end
			local target = delta * bone.Rest
			rig.Targets[bone.Name] = target
			local parent = rig.Targets[bone.ParentName] or meshFrame
			local transform = (parent * bone.Instance.CFrame):ToObjectSpace(target)
			bone.Instance.Transform = rig.Previous[bone.Name]:Lerp(transform, blend)
		end
	end
end)
