--[[
PENEMPATAN: ServerScriptService/TataLetakServer (Script)
Papan nama warung, dan tata letak yang diatur pemain: meja, kompor, gerobak,
kulkas, papan, pot, dan perabot belian. Client hanya mengusulkan posisi;
server memeriksa fase, kepemilikan, tempat, dan jalur pelanggan.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")

local DataService = require(ServerScriptService:WaitForChild("DataService"))
local TL = require(ReplicatedStorage:WaitForChild("TataLetak"))
local P = require(ReplicatedStorage:WaitForChild("KatalogPerabot"))
local buatModel = require(ServerScriptService:WaitForChild("ModelPerabot"))
local F = require(ReplicatedStorage:WaitForChild("FontWarteg"))

local hex = Color3.fromHex

local function bagian(induk, nama, ukuran, cf, warna, bahan)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = nama, ukuran, cf, warna
	p.Material = bahan or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = induk
	return p
end

-- ===== Papan nama warung (menempel di bangunan, bukan tulisan di layar) =====
-- Titik (0,0,0) = tengah papan; muka menghadap +Z.
local function buatPapan()
	local m = Instance.new("Model")
	m.Name = "PapanWarung"
	local papan = bagian(m, "Papan", Vector3.new(9, 2.4, 0.3), CFrame.new(), hex("1F5B3A"), Enum.Material.Wood)
	bagian(m, "Bingkai", Vector3.new(9.3, 2.7, 0.2), CFrame.new(0, 0, -0.06), hex("E3B341"))
	for i = 1, 11 do
		local merah = i % 2 == 1
		bagian(m, "Tenda", Vector3.new(0.88, 0.22, 1.2), CFrame.new(-4.4 + (i - 1) * 0.88, 1.6, 0.35) * CFrame.Angles(math.rad(24), 0, 0),
			merah and hex("D6402F") or hex("FFF1CF"), Enum.Material.Fabric)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face = "Tulisan", Enum.NormalId.Back -- muka +Z
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	gui.LightInfluence, gui.Brightness = 0.35, 1.2
	gui.Parent = papan
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size, l.Position = 1, UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.03, 0.07)
	l.Text, l.FontFace, l.TextColor3, l.TextScaled = "🍜 JURAGAN WARTEG", F.Logo, hex("FFD75A"), true
	l.TextStrokeColor3, l.TextStrokeTransparency = hex("2B1B10"), 0.3
	l.Parent = gui
	return m
end

local papan = buatPapan()
do
	local asal = TL.OBJEK.PapanWarung.Asal
	local t = CFrame.new(asal.x, TL.OBJEK.PapanWarung.Tinggi, asal.z)
	for _, o in papan:GetDescendants() do
		if o:IsA("BasePart") then o.CFrame = t * o.CFrame end
	end
end
papan.Parent = workspace

-- ===== Barang yang bisa dipindah =====
-- objek[kunci] = {Anggota = {{Benda, Asal, Dekati}}, Acuan = {x, z, r}, Kini = {x, z, r}, Dasar}
local objek = {}

local function daftarkan(kunci, benda, acuan)
	local o = {Anggota = {}, Acuan = acuan, Kini = table.clone(TL.OBJEK[kunci].Asal)}
	local function catat(b)
		if b:IsA("BasePart") then
			table.insert(o.Anggota, {Benda = b, Asal = b.CFrame, Dekati = b:GetAttribute("Dekati")})
		end
	end
	for _, b in benda do
		catat(b)
		for _, anak in b:GetDescendants() do catat(anak) end
	end
	if #o.Anggota == 0 then return nil end
	objek[kunci] = o
	return o
end

local function cari(...)
	local di = workspace
	for _, nama in {...} do
		di = di and di:FindFirstChild(nama)
	end
	return di
end

local komporModel = cari("Kampung Juragan", "Aset Warteg dan Kos", "KomporPanci 03")
local komporAsal = komporModel and komporModel:GetPivot()

do -- benda bawaan map
	local titik = workspace:WaitForChild("WartegPoints", 10)
	for _, kunci in {"Meja1", "Meja2"} do
		local m = cari("MejaKursi", kunci)
		if m and titik then
			local benda = {m}
			local x0, x1, z0, z1 = TL.kotak(kunci, TL.OBJEK[kunci].Asal)
			for _, p in titik:GetChildren() do
				local di = p.Name:match("^Eat%d+$") and p.Position
				if di and di.X >= x0 - 0.5 and di.X <= x1 + 0.5 and di.Z >= z0 - 0.5 and di.Z <= z1 + 0.5 then
					table.insert(benda, p)
				end
			end
			daftarkan(kunci, benda, TL.OBJEK[kunci].Asal)
		end
	end
	local meja = cari("Kampung Juragan", "Bangunan Warteg", "Meja Dapur")
	local dapur = {}
	if meja then table.insert(dapur, meja) end
	if komporModel then table.insert(dapur, komporModel) end
	daftarkan("Kompor", dapur, TL.OBJEK.Kompor.Asal)
	for kunci, benda in {
		Gerobak = cari("GerobakJW"),
		Kulkas = cari("Kampung Juragan", "Aset Warteg dan Kos", "KulkasMinuman 02"),
		PapanMenu = cari("Kampung Juragan", "Aset Warteg dan Kos", "PapanNama 10"),
		PotBesar = cari("Kampung Juragan", "Aset Warteg dan Kos", "TanamanPot 11"),
		PapanWarung = papan,
	} do
		daftarkan(kunci, {benda}, TL.OBJEK[kunci].Asal)
	end
end

local function transformasi(o, p, tinggi)
	local a = o.Acuan
	return CFrame.new(p.x, tinggi or 0, p.z) * CFrame.Angles(0, (p.r - a.r) * math.pi / 2, 0) * CFrame.new(-a.x, 0, -a.z)
end

local function posisiSemua()
	local semua = {}
	for kunci, o in objek do semua[kunci] = o.Kini end
	return semua
end

-- Tinggi alas barang belian di posisi p.
local function tinggiUntuk(kunci, p, semua)
	local o, b = TL.OBJEK[kunci], P.PerId[kunci]
	if not o.Beli then return 0 end
	if o.Dinding then return o.Tinggi - b.Ukuran.Y / 2 end
	if o.Atas then return TL.permukaan(p.x, p.z, semua) or 0 end
	return 0
end

local function geser(kunci, p)
	local o = objek[kunci]
	o.Kini = {x = p.x, z = p.z, r = p.r}
	local t = transformasi(o, p, tinggiUntuk(kunci, p, posisiSemua()))
	for _, a in o.Anggota do
		a.Benda.CFrame = t * a.Asal
		if a.Dekati then a.Benda:SetAttribute("Dekati", t * a.Dekati) end
	end
	if kunci == "Kompor" and komporAsal then
		local titikDapur = workspace:FindFirstChild("TitikDapur")
		if titikDapur then titikDapur.CFrame = CFrame.new((t * komporAsal).Position) end
	end
end

local berubah = ServerScriptService:FindFirstChild("TataLetakBerubah") or Instance.new("BindableEvent")
berubah.Name, berubah.Parent = "TataLetakBerubah", ServerScriptService

-- Pasang barang belian di warung pada posisi p.
local wadah = Instance.new("Folder")
wadah.Name, wadah.Parent = "PerabotWarteg", workspace

local function pasang(kunci, p)
	local b = P.PerId[kunci]
	local m = buatModel(b)
	local asal = {x = 0, z = 0, r = 0}
	local titikMakan = {}
	if b.Meja then
		m.Name = "Meja3"
		-- Papan tak terlihat: dipakai MejaWarteg untuk letak piring dan tombol bersihkan.
		local alas = bagian(m, "JW_MejaMakan", b.Ukuran, CFrame.new(0, b.Ukuran.Y / 2, 0), hex("966234"), Enum.Material.Wood)
		alas.Transparency, alas.CanCollide = 1, true
		local nomor = 6
		for _, z in {-2.2, 2.2} do
			for _, x in {-1.35, 1.35} do
				local pos = Vector3.new(x, 0, z)
				local t = bagian(nil, "Eat" .. nomor, Vector3.new(1, 0.2, 1),
					CFrame.lookAt(pos, pos + Vector3.new(0, 0, z < 0 and 1 or -1)), hex("FFFFFF"))
				t.Transparency = 1
				t:SetAttribute("Dekati", pos + Vector3.new(0, 0, z < 0 and -2 or 2))
				table.insert(titikMakan, t)
				nomor += 1
			end
		end
	end
	local benda = {m}
	for _, t in titikMakan do table.insert(benda, t) end
	if not daftarkan(kunci, benda, asal) then m:Destroy() return false end
	geser(kunci, p) -- dipindah dulu, baru dimasukkan: titik makan dibaca saat masuk
	m.Parent = b.Meja and workspace:WaitForChild("MejaKursi") or wadah
	for _, t in titikMakan do t.Parent = workspace:WaitForChild("WartegPoints") end
	return true
end

-- ===== Aturan pindah =====
local function bolehAtur()
	local fase = Lighting:GetAttribute("FaseWarung")
	return fase == nil or fase == "Standby"
end

local function jalurTerbuka(kunci)
	local titik = workspace:FindFirstChild("WartegPoints")
	local mulai = titik and titik:FindFirstChild("Queue1")
	if not mulai then return true end
	for _, a in objek[kunci].Anggota do
		local tuju = a.Benda.Name:match("^Eat%d+$") and a.Benda:GetAttribute("Dekati")
		if tuju then
			local ok, status = pcall(function()
				local path = PathfindingService:CreatePath({AgentRadius = 1.3, AgentHeight = 5.5, AgentCanJump = false})
				path:ComputeAsync(mulai.Position, tuju)
				return path.Status
			end)
			if ok and status ~= Enum.PathStatus.Success then return false end
		end
	end
	return true
end

-- Barang kecil yang sedang ada di atas sebuah meja ikut dipindah bersama mejanya.
local function diAtas(kunci, semua)
	local hasil = {}
	local alas = {[kunci] = semua[kunci]}
	if not semua[kunci] or not TL.OBJEK[kunci].Dudukan then return hasil end
	for lain, q in semua do
		local o = TL.OBJEK[lain]
		if o.Atas and TL.permukaan(q.x, q.z, alas) == TL.OBJEK[kunci].Dudukan then table.insert(hasil, lain) end
	end
	return hasil
end

local sibuk = false
local function pindah(player, kunci, p)
	local d = DataService.Get(player)
	if not d or not DataService.IsLoaded(player) then return false, "Data belum termuat." end
	if not bolehAtur() then return false, "Atur warung hanya sebelum warung dibuka." end
	if type(kunci) ~= "string" or not TL.OBJEK[kunci] or type(p) ~= "table" then return false, "Barang tidak dikenal." end
	local info = TL.OBJEK[kunci]
	if info.Beli then
		local tiba = d.Perabot[kunci]
		if not tiba or tiba > os.time() then return false, "Barang ini belum sampai." end
	elseif not objek[kunci] then
		return false, "Barang ini tidak ada di warungmu."
	end
	local semua = posisiSemua()
	local ok, alasan = TL.sah(kunci, p, semua)
	if not ok then return false, alasan end
	p = {x = p.x, z = p.z, r = p.r}
	local lama = objek[kunci] and objek[kunci].Kini
	local ikut = lama and diAtas(kunci, semua) or {}
	if not objek[kunci] then
		if not pasang(kunci, p) then return false, "Barang belum bisa dipasang." end
	else
		geser(kunci, p)
	end
	if info.Meja then
		task.wait(0.3) -- beri waktu navmesh mengikuti
		if not jalurTerbuka(kunci) then
			-- Meja yang sudah ada kembali ke tempat lama; meja baru ke tempat bawaannya.
			geser(kunci, lama or info.Asal)
			berubah:Fire()
			if lama then return false, "Pelanggan tidak bisa lewat ke meja itu. Coba tempat lain." end
			p = table.clone(info.Asal)
		end
	end
	d.TataLetak[kunci] = p
	for _, lain in ikut do
		local q = objek[lain].Kini
		local v = CFrame.Angles(0, (p.r - lama.r) * math.pi / 2, 0) * Vector3.new(q.x - lama.x, 0, q.z - lama.z)
		local baru = {x = p.x + v.X, z = p.z + v.Z, r = (q.r + p.r - lama.r) % 4}
		geser(lain, baru)
		d.TataLetak[lain] = baru
	end
	berubah:Fire()
	local kardus = workspace:FindFirstChild("KardusPerabot")
	local k = kardus and kardus:FindFirstChild(kunci)
	if k then k:Destroy() end
	task.spawn(DataService.Save, player)
	return true, info.Nama .. " dipasang."
end

-- Kembalikan barang bawaan warung ke tempat semula (perabot belian tidak diubah).
local function bawaan(player)
	local d = DataService.Get(player)
	if not d or not DataService.IsLoaded(player) then return false, "Data belum termuat." end
	if not bolehAtur() then return false, "Atur warung hanya sebelum warung dibuka." end
	local semua = posisiSemua()
	for kunci, o in TL.OBJEK do
		if not o.Beli and objek[kunci] then semua[kunci] = o.Asal end
	end
	for kunci, o in TL.OBJEK do
		if not o.Beli and objek[kunci] and not o.Dinding then
			local ok, alasan = TL.sah(kunci, o.Asal, semua)
			if not ok then return false, "Geser dulu perabot di tempat asal " .. o.Nama .. ". " .. alasan end
		end
	end
	for kunci, o in TL.OBJEK do
		if not o.Beli and objek[kunci] then
			geser(kunci, o.Asal)
			d.TataLetak[kunci] = nil
		end
	end
	berubah:Fire()
	task.spawn(DataService.Save, player)
	return true, "Barang bawaan dikembalikan ke tempat semula."
end

local function keadaan(player)
	local d = DataService.Get(player)
	if not d then return nil end
	local daftar = {}
	for kunci, info in TL.OBJEK do
		if objek[kunci] then
			local k = objek[kunci].Kini
			daftar[kunci] = {x = k.x, z = k.z, r = k.r, Status = "Terpasang"}
		elseif info.Beli and d.Perabot[kunci] and d.Perabot[kunci] <= os.time() then
			daftar[kunci] = {x = info.Asal.x, z = info.Asal.z, r = info.Asal.r, Status = "Kardus"}
		end
	end
	return {Boleh = bolehAtur(), Objek = daftar}
end

local folder = Instance.new("Folder")
folder.Name = "TataLetakRemotes"
local Aksi = Instance.new("RemoteFunction")
Aksi.Name, Aksi.Parent = "Aksi", folder
folder.Parent = ReplicatedStorage

local terakhir = {}
Aksi.OnServerInvoke = function(player, aksi, kunci, p)
	if aksi == "keadaan" then return keadaan(player) end
	if aksi ~= "pindah" and aksi ~= "bawaan" then return false, "Aksi tidak dikenal." end
	if sibuk or os.clock() - (terakhir[player] or 0) < 0.3 then return false, "Terlalu cepat." end
	sibuk, terakhir[player] = true, os.clock()
	local ok, berhasil, alasan = pcall(function()
		if aksi == "bawaan" then return bawaan(player) end
		return pindah(player, kunci, p)
	end)
	sibuk = false
	if not ok then
		warn("[TataLetakServer] " .. tostring(berhasil))
		return false, "Gagal memasang."
	end
	return berhasil, alasan
end

-- Tata letak tersimpan diterapkan begitu data pemain termuat (satu warung satu pemain).
local sudah = false
local function terapkan(player)
	task.spawn(function()
		while player.Parent and not DataService.IsLoaded(player) do task.wait(0.5) end
		local d = player.Parent and DataService.Get(player)
		if not d or sudah then return end
		sudah = true
		for _, kunci in TL.URUT do
			local p = d.TataLetak[kunci]
			local info = TL.OBJEK[kunci]
			if p and objek[kunci] then
				geser(kunci, p)
			elseif p and info.Beli and d.Perabot[kunci] then -- sudah pernah dipasang
				pasang(kunci, p)
			end
		end
		berubah:Fire()
	end)
end
Players.PlayerAdded:Connect(terapkan)
for _, player in Players:GetPlayers() do terapkan(player) end
Players.PlayerRemoving:Connect(function(player) terakhir[player] = nil end)
