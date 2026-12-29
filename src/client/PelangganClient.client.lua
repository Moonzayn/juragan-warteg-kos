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
	gui.Size = UDim2.fromOffset(240, 110) -- ruang kosong; gelembungnya mengikuti panjang kalimat
	gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y / 2 + 0.5, 0)
	-- Di atas bar kesabaran (langganan: juga di atas label namanya).
	gui.SizeOffset = Vector2.new(0, model:GetAttribute("NamaLangganan") and 0.72 or 0.6)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	gui.Active = false -- tidak pernah menangkap klik lauk
	local label = Instance.new("TextLabel")
	label.Active = false
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 1)
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundColor3 = C.Kertas
	label.TextColor3 = C.Tinta
	label.FontFace = Tema.Font.EkstraTebal -- bubble NPC: Fredoka
	label.TextSize = 15
	label.TextWrapped = true
	local ruang = Instance.new("UIPadding")
	ruang.PaddingLeft, ruang.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	ruang.PaddingTop, ruang.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	ruang.Parent = label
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

-- Bar kesabaran tanpa tulisan (antre dan dilayani): hijau, kuning, merah.
local function aturBar(model, data, sekarang)
	local fase = model:GetAttribute("BarFase")
	local mulai, lama = model:GetAttribute("BarMulai"), model:GetAttribute("BarLama")
	if not fase or not mulai or not lama or lama <= 0 then
		if data.Bar then data.Bar.Gui:Destroy(); data.Bar = nil end
		return
	end
	if not data.Bar then
		local gui = Instance.new("BillboardGui")
		gui.Name, gui.Adornee, gui.Active = "BarKesabaran", model, false
		gui.Size = UDim2.fromOffset(86, 9)
		gui.SizeOffset = Vector2.new(0, -0.7)
		gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y / 2 + 0.5, 0)
		gui.MaxDistance, gui.LightInfluence = 60, 0
		local latar = Instance.new("Frame")
		latar.Size = UDim2.fromScale(1, 1)
		latar.BackgroundColor3, latar.BorderSizePixel = C.Tinta, 0
		latar.Parent = gui
		Tema.Sudut(latar, 4)
		local isi = Instance.new("Frame")
		isi.Size, isi.BorderSizePixel = UDim2.fromScale(1, 1), 0
		isi.Parent = latar
		Tema.Sudut(isi, 4)
		gui.Parent = model
		data.Bar = {Gui = gui, Isi = isi}
	end
	local sisa = math.clamp(1 - (sekarang - mulai) / lama, 0, 1)
	data.Bar.Isi.Size = UDim2.fromScale(sisa, 1)
	data.Bar.Isi.BackgroundColor3 = sisa > 0.5 and Color3.fromHex("47BB29")
		or (sisa > 0.25 and Color3.fromHex("FFC93C") or Color3.fromHex("D83A2C"))
end

local function pudarkan(data, nilai)
	if data.Pudar == nilai then return end
	data.Pudar = nilai
	for _, bagian in ipairs(data.Bagian) do bagian.LocalTransparencyModifier = nilai end
end

-- Label nama pelanggan tetap.
local function buatNama(model, data)
	local nama = model:GetAttribute("NamaLangganan")
	if not nama or data.Nama then return end
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Adornee, gui.Active = "NamaLangganan", model, false
	gui.Size = UDim2.fromOffset(120, 18)
	gui.SizeOffset = Vector2.new(0, 0.25)
	gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y / 2 + 0.5, 0)
	gui.MaxDistance, gui.LightInfluence = 45, 0
	local label = Instance.new("TextLabel")
	label.Active, label.BackgroundTransparency = false, 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font, label.TextSize = Enum.Font.GothamBold, 14
	label.TextColor3, label.TextStrokeTransparency = Color3.fromHex("FFD75A"), 0.2
	label.Text = "★ " .. nama
	label.Parent = gui
	gui.Parent = model
	data.Nama = gui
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
	buatNama(model, data)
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
	if data.Bar then data.Bar.Gui:Destroy() end
	if data.Nama then data.Nama:Destroy() end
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
		aturBar(model, data, sekarang)
	end
end)
