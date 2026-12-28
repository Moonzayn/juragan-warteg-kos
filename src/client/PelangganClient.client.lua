--[[
PelangganClient: menggerakkan NPC tiap frame dari atribut JalurNPC,
memudarkan mereka saat datang/pulang, dan menggambar ucapan di atas kepala.
Hanya tampilan; antrean, pesanan, dan uang tetap diputuskan server.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jalur = require(ReplicatedStorage:WaitForChild("JalurNPC"))
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local C = Tema.Warna

local TAG = "PelangganWarteg"
local LAMA_PUDAR = 0.7
local LAMA_UCAPAN = 4.5
local daftar = {} -- [model] = {Jalur, Bagian, Pudar, Ucapan, Koneksi}

local function buatUcapan(model, data)
	if data.Ucapan then data.Ucapan:Destroy() data.Ucapan = nil end
	local teks = model:GetAttribute("Ucapan")
	local sejak = model:GetAttribute("UcapanSejak") or 0
	local sisa = LAMA_UCAPAN - (workspace:GetServerTimeNow() - sejak)
	local bagian = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if type(teks) ~= "string" or teks == "" or sisa <= 0 or not bagian then return end
	local gui = Instance.new("BillboardGui")
	gui.Name = "UcapanPelanggan"
	gui.Adornee = model
	gui.Size = UDim2.fromOffset(190, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y / 2 + 0.9, 0)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	gui.Active = false -- tidak pernah menangkap klik lauk
	local label = Instance.new("TextLabel")
	label.Active = false
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 1)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = C.Kertas
	label.TextColor3 = C.Tinta
	label.FontFace = Tema.Font.Tebal
	label.TextSize = 15
	label.TextWrapped = true
	label.Text = teks
	label.Parent = gui
	Tema.Sudut(label, 10)
	Tema.Bingkai(label, C.BonOutline, 1.5)
	gui.Parent = model
	data.Ucapan = gui
	task.delay(sisa, function()
		if data.Ucapan == gui then
			data.Ucapan = nil
			gui:Destroy()
		end
	end)
end

local function pudarkan(data, nilai)
	if data.Pudar == nilai then return end
	data.Pudar = nilai
	for _, bagian in ipairs(data.Bagian) do bagian.LocalTransparencyModifier = nilai end
end

local function tambah(model)
	if daftar[model] or not model:IsDescendantOf(workspace) then return end
	local data = {Bagian = {}, Koneksi = {}}
	daftar[model] = data
	local function catat(bagian)
		if bagian:IsA("BasePart") then
			table.insert(data.Bagian, bagian)
			bagian.LocalTransparencyModifier = data.Pudar or 0
		end
	end
	for _, bagian in ipairs(model:GetDescendants()) do catat(bagian) end
	table.insert(data.Koneksi, model.DescendantAdded:Connect(catat))
	local function bacaJalur() data.Jalur = Jalur.Baca(model:GetAttribute(Jalur.ATRIBUT)) end
	table.insert(data.Koneksi, model:GetAttributeChangedSignal(Jalur.ATRIBUT):Connect(bacaJalur))
	table.insert(data.Koneksi, model:GetAttributeChangedSignal("UcapanSejak"):Connect(function()
		buatUcapan(model, data)
	end))
	bacaJalur()
	-- Baru terlihat saat mulai berjalan dari titik asalnya.
	data.Lahir = data.Jalur and data.Jalur.Mulai or workspace:GetServerTimeNow()
	buatUcapan(model, data)
end

local function hapus(model)
	local data = daftar[model]
	if not data then return end
	daftar[model] = nil
	for _, koneksi in ipairs(data.Koneksi) do koneksi:Disconnect() end
	if data.Ucapan then data.Ucapan:Destroy() end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(tambah)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(hapus)
for _, model in ipairs(CollectionService:GetTagged(TAG)) do tambah(model) end

RunService.PreRender:Connect(function()
	local sekarang = workspace:GetServerTimeNow()
	for model, data in pairs(daftar) do
		local jalur = data.Jalur
		local pudar = math.clamp(1 - (sekarang - data.Lahir) / LAMA_PUDAR, 0, 1)
		if jalur then
			local posisi, yaw, selesai = Jalur.Contoh(jalur, sekarang)
			model:PivotTo(CFrame.new(posisi) * CFrame.Angles(0, yaw, 0))
			if model:GetAttribute("Pulang") then
				local sisa = jalur.Mulai + jalur.Durasi - sekarang
				pudar = math.max(pudar, math.clamp(1 - sisa / LAMA_PUDAR, 0, 1))
			end
			-- Setelah tiba, posisi akhir dipegang server (PivotTo yang sama).
			if selesai then data.Jalur = nil end
		end
		pudarkan(data, pudar)
	end
end)
