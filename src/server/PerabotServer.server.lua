--[[
PENEMPATAN: ServerScriptService/PerabotServer (Script)
Toko perabot: beli lewat HP, diantar, lalu terpasang di warung. Harga, saldo,
kepemilikan, dan waktu antar ditentukan server; client hanya mengirim id barang.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(ServerScriptService:WaitForChild("DataService"))
local P = require(ReplicatedStorage:WaitForChild("KatalogPerabot"))

local folder = Instance.new("Folder")
folder.Name = "PerabotRemotes"
local Aksi = Instance.new("RemoteFunction") Aksi.Name, Aksi.Parent = "Aksi", folder
local Kabar = Instance.new("RemoteEvent") Kabar.Name, Kabar.Parent = "Kabar", folder
folder.Parent = ReplicatedStorage

-- ===== Model =====
local function bagian(induk, nama, ukuran, cf, warna, bahan)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = nama, ukuran, cf, warna
	p.Material = bahan or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide = true, false
	p.Parent = induk
	return p
end

local KAYU, BESI, PUTIH, GELAP, HIJAU, BIRU, MERAH = Color3.fromRGB(150, 98, 52), Color3.fromRGB(120, 125, 132),
	Color3.fromRGB(236, 236, 232), Color3.fromRGB(36, 38, 44), Color3.fromRGB(56, 128, 70),
	Color3.fromRGB(120, 180, 220), Color3.fromRGB(190, 60, 48)

-- Bentuk sementara, titik (0,0,0) = tengah alas.
local BENTUK = {
	MejaTeras = function(m)
		bagian(m, "Daun", Vector3.new(5.4, 0.3, 2.8), CFrame.new(0, 2.53, 0), KAYU, Enum.Material.Wood)
		for _, x in {-2.4, 2.4} do for _, z in {-1.1, 1.1} do
			bagian(m, "Kaki", Vector3.new(0.25, 2.4, 0.25), CFrame.new(x, 1.2, z), BESI, Enum.Material.Metal)
		end end
		for _, x in {-1.35, 1.35} do for _, z in {-2.2, 2.2} do
			bagian(m, "Bangku", Vector3.new(1.5, 0.25, 1.5), CFrame.new(x, 1.45, z), KAYU, Enum.Material.Wood)
			bagian(m, "KakiBangku", Vector3.new(0.9, 1.3, 0.9), CFrame.new(x, 0.65, z), BESI, Enum.Material.Metal)
		end end
	end,
	Kipas = function(m)
		bagian(m, "Alas", Vector3.new(1.6, 0.25, 1.6), CFrame.new(0, 0.12, 0), GELAP)
		bagian(m, "Tiang", Vector3.new(0.2, 3.4, 0.2), CFrame.new(0, 1.95, 0), BESI, Enum.Material.Metal)
		bagian(m, "Kepala", Vector3.new(1.8, 1.8, 0.5), CFrame.new(0, 4.1, 0), BIRU)
		bagian(m, "Poros", Vector3.new(0.45, 0.45, 0.6), CFrame.new(0, 4.1, 0), GELAP)
	end,
	TV = function(m)
		bagian(m, "Badan", Vector3.new(4.5, 2.8, 0.3), CFrame.new(0, 1.4, 0), GELAP)
		bagian(m, "Layar", Vector3.new(4.1, 2.4, 0.1), CFrame.new(0, 1.4, 0.21), Color3.fromRGB(60, 110, 170), Enum.Material.Neon)
	end,
	Dispenser = function(m)
		bagian(m, "Badan", Vector3.new(1.4, 2.8, 1.4), CFrame.new(0, 1.4, 0), PUTIH)
		bagian(m, "Galon", Vector3.new(1.1, 1.6, 1.1), CFrame.new(0, 3.65, 0), BIRU, Enum.Material.Glass)
		bagian(m, "Keran", Vector3.new(0.5, 0.2, 0.15), CFrame.new(0, 2.1, 0.75), MERAH)
	end,
	RiceCooker = function(m)
		bagian(m, "Badan", Vector3.new(1.3, 1.05, 1.3), CFrame.new(0, 0.52, 0), PUTIH)
		bagian(m, "Tutup", Vector3.new(1.15, 0.3, 1.15), CFrame.new(0, 1.2, 0), BESI, Enum.Material.Metal)
		bagian(m, "Lampu", Vector3.new(0.25, 0.25, 0.1), CFrame.new(0, 0.5, 0.68), MERAH, Enum.Material.Neon)
	end,
	Toples = function(m)
		bagian(m, "Kaca", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 0.65, 0), BIRU, Enum.Material.Glass).Transparency = 0.6
		bagian(m, "Kerupuk", Vector3.new(0.9, 0.8, 0.9), CFrame.new(0, 0.45, 0), Color3.fromRGB(232, 190, 110))
		bagian(m, "Tutup", Vector3.new(1.25, 0.25, 1.25), CFrame.new(0, 1.42, 0), MERAH)
	end,
	Wastafel = function(m)
		bagian(m, "Kaki", Vector3.new(0.6, 2.4, 0.6), CFrame.new(0, 1.2, 0), PUTIH)
		bagian(m, "Bak", Vector3.new(1.8, 0.6, 2), CFrame.new(0, 2.7, 0), PUTIH)
		bagian(m, "Keran", Vector3.new(0.2, 0.9, 0.2), CFrame.new(-0.6, 3.45, 0), BESI, Enum.Material.Metal)
	end,
	Tanaman = function(m)
		bagian(m, "Pot", Vector3.new(1.3, 1.2, 1.3), CFrame.new(0, 0.6, 0), Color3.fromRGB(176, 92, 58))
		bagian(m, "Daun", Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 2, 0), HIJAU, Enum.Material.Grass).Shape = Enum.PartType.Ball
		bagian(m, "Pucuk", Vector3.new(1, 1, 1), CFrame.new(0, 2.7, 0), HIJAU, Enum.Material.Grass).Shape = Enum.PartType.Ball
	end,
}

local function aset(nama)
	local f = ServerStorage:FindFirstChild("AsetProperti")
	return f and f:FindFirstChild(nama)
end

-- Tinggi disamakan dengan katalog (hasil impor boleh berskala apa saja), alas di titik 0.
local function dariAset(sumber, tinggi)
	local m = Instance.new("Model")
	local salinan = sumber:Clone()
	salinan.Parent = m
	for _, o in m:GetDescendants() do
		if o:IsA("BasePart") then o.Anchored, o.CanCollide = true, false end
	end
	local cf, ukuran = m:GetBoundingBox()
	if ukuran.Y > 0.01 then
		m:ScaleTo(tinggi / ukuran.Y)
		cf, ukuran = m:GetBoundingBox()
	end
	m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, ukuran.Y / 2, 0))
	m:PivotTo(CFrame.new())
	return m
end

local function buatModel(b)
	local m
	local sumber = aset(b.Aset)
	if sumber then
		m = dariAset(sumber, b.Ukuran.Y)
		local bangku = b.Meja and aset("PR_Bangku")
		if b.Meja and bangku then
			for _, x in {-1.35, 1.35} do for _, z in {-2.2, 2.2} do
				local k = dariAset(bangku, 1.57)
				k:PivotTo(CFrame.new(x, 0, z))
				k.Parent = m
			end end
		end
	else
		m = Instance.new("Model")
		BENTUK[b.Id](m)
		m.WorldPivot = CFrame.new()
	end
	m.Name = b.Id
	return m
end

local function tempatkan(b)
	local m = buatModel(b)
	-- Barang dinding: Posisi adalah tengah barang.
	local alas = b.Dinding and b.Posisi - Vector3.new(0, b.Ukuran.Y / 2, 0) or b.Posisi
	m:PivotTo(CFrame.new(alas))
	return m
end

-- Pratinjau untuk client (ViewportFrame).
local pratinjau = Instance.new("Folder")
pratinjau.Name = "PratinjauPerabot"
for _, b in P.DAFTAR do buatModel(b).Parent = pratinjau end
pratinjau.Parent = ReplicatedStorage

-- ===== Pasang di warung =====
local wadah = Instance.new("Folder")
wadah.Name, wadah.Parent = "PerabotWarteg", workspace
local terpasang = {} -- [id] = model

local function pasangMeja(b)
	local m = tempatkan(b)
	m.Name = "Meja3"
	-- Papan tak terlihat: dipakai MejaWarteg untuk letak piring dan tombol bersihkan.
	local papan = bagian(m, "JW_MejaMakan", b.Ukuran, CFrame.new(b.Posisi + Vector3.new(0, b.Ukuran.Y / 2, 0)),
		KAYU, Enum.Material.Wood)
	papan.Transparency, papan.CanCollide = 1, true
	m.Parent = workspace:WaitForChild("MejaKursi")
	local titik = workspace:WaitForChild("WartegPoints")
	local nomor = 6
	for _, z in {-2.2, 2.2} do
		for _, x in {-1.35, 1.35} do
			local pos = b.Posisi + Vector3.new(x, 0, z)
			local p = bagian(nil, "Eat" .. nomor, Vector3.new(1, 0.2, 1),
				CFrame.lookAt(pos, pos + Vector3.new(0, 0, z < 0 and 1 or -1)), PUTIH)
			p.Transparency, p.CanQuery, p.CanTouch = 1, false, false
			p:SetAttribute("Dekati", pos + Vector3.new(0, 0, z < 0 and -2 or 2))
			p.Parent = titik
			nomor += 1
		end
	end
	return m
end

local function pasang(b)
	if terpasang[b.Id] then return false end
	if b.Meja then
		terpasang[b.Id] = pasangMeja(b)
	else
		local m = tempatkan(b)
		m.Parent = wadah
		terpasang[b.Id] = m
	end
	return true
end

-- ===== Beli =====
local function keadaan(player)
	local d = DataService.Get(player)
	if not d then return nil end
	local sekarang, barang = os.time(), {}
	for _, b in P.DAFTAR do
		local tiba = d.Perabot[b.Id]
		barang[b.Id] = {
			Status = tiba == nil and "Jual" or (tiba > sekarang and "Diantar" or "Terpasang"),
			Sisa = tiba and math.max(0, tiba - sekarang) or 0,
		}
	end
	return {Barang = barang, Uang = d.Uang, Utang = d.HutangStok}
end

local terakhir = {}
Aksi.OnServerInvoke = function(player, aksi, id)
	if aksi == "keadaan" then return keadaan(player) end
	if aksi ~= "beli" then return false, "Aksi tidak dikenal." end
	if os.clock() - (terakhir[player] or 0) < 0.5 then return false, "Terlalu cepat." end
	terakhir[player] = os.clock()
	local b = type(id) == "string" and P.PerId[id]
	local d = DataService.Get(player)
	if not b or not d or not DataService.IsLoaded(player) then return false, "Barang belum bisa dibeli." end
	if d.Perabot[b.Id] then return false, "Barang ini sudah kamu beli." end
	if d.HutangStok > 0 then return false, "Lunasi utang Rp" .. d.HutangStok .. " dulu." end
	if d.Uang < b.Harga then return false, "Kurang Rp" .. (b.Harga - d.Uang) .. "." end
	if not DataService.SpendMoney(player, b.Harga) then return false, "Pembayaran gagal." end
	d.Perabot[b.Id] = os.time() + P.DETIK_ANTAR
	task.spawn(DataService.Save, player)
	return true, b.Nama .. " dibeli. Diantar " .. P.DETIK_ANTAR .. " detik lagi."
end

task.spawn(function()
	local diantar = {} -- [id] = true selama menunggu, untuk kabar "sudah sampai"
	while true do
		for _, player in Players:GetPlayers() do
			local d = DataService.IsLoaded(player) and DataService.Get(player)
			if d then
				for id, tiba in d.Perabot do
					local b = P.PerId[id]
					if b and tiba > os.time() then
						diantar[id] = true
					elseif b and pasang(b) and diantar[id] then
						diantar[id] = nil
						Kabar:FireClient(player, b.Nama .. " sudah terpasang di warung.")
					end
				end
			end
		end
		task.wait(1)
	end
end)

Players.PlayerRemoving:Connect(function(player) terakhir[player] = nil end)
