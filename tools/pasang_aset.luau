--[[
Pemasang aset Juragan Warteg 3D v1.0 (dijalankan di Studio, mode Edit; bukan skrip game).
Syarat: 37 FBX sudah diimpor, diskalakan 1/0,28, dan disimpan di ServerStorage/AsetWarteg3D
dengan pivot di titik ekspor. Posisi berasal dari Penempatan.csv. Aman dijalankan ulang.
Benda lama dipindah ke ServerStorage/_ArsipAsetLama, tidak dihapus.
]]
local SS = game:GetService("ServerStorage")
local aset = SS:WaitForChild("AsetWarteg3D")
local arsip = SS:FindFirstChild("_ArsipAsetLama")
if not arsip then arsip = Instance.new("Folder") arsip.Name = "_ArsipAsetLama" arsip.Parent = SS end
local kampung = workspace:FindFirstChild("Kampung Juragan")

-- Sisi penjual aset (+Z) menghadap sisi pemain di map (-Z).
local ETALASE = CFrame.new(-24.2, 0, -3.65) * CFrame.Angles(0, math.pi, 0)
local MEJA = {CFrame.new(-8, 0, 3), CFrame.new(-6.25, 0, -9.3)}
local GEROBAK_DI = CFrame.new(-27, 0, 17.5) * CFrame.Angles(0, math.pi, 0)

local BAKI = {
	{Kunci="Kangkung", Mesh="JW_D01_TumisKangkung", Baki=Vector3.new(-3.9, 3.92857, 0.65), Lauk=Vector3.new(-3.9, 3.97857, 0.65), Hitbox=Vector3.new(-3.9, 4.13857, 0.65)},
	{Kunci="Perkedel", Mesh="JW_D02_Perkedel", Baki=Vector3.new(-2.6, 3.92857, 0.65), Lauk=Vector3.new(-2.6, 3.97857, 0.65), Hitbox=Vector3.new(-2.6, 4.13857, 0.65)},
	{Kunci="TempeGoreng", Mesh="JW_D03_TempeGoreng", Baki=Vector3.new(-1.3, 3.92857, 0.65), Lauk=Vector3.new(-1.3, 3.97857, 0.65), Hitbox=Vector3.new(-1.3, 4.13857, 0.65)},
	{Kunci="AyamGoreng", Mesh="JW_D04_AyamGoreng", Baki=Vector3.new(0.0, 3.92857, 0.65), Lauk=Vector3.new(0.0, 3.97857, 0.65), Hitbox=Vector3.new(0.0, 4.13857, 0.65)},
	{Kunci="Rendang", Mesh="JW_D05_Rendang", Baki=Vector3.new(1.3, 3.92857, 0.65), Lauk=Vector3.new(1.3, 3.97857, 0.65), Hitbox=Vector3.new(1.3, 4.13857, 0.65)},
	{Kunci="TelurBalado", Mesh="JW_D06_TelurBalado", Baki=Vector3.new(2.6, 3.92857, 0.65), Lauk=Vector3.new(2.6, 3.97857, 0.65), Hitbox=Vector3.new(2.6, 4.13857, 0.65)},
	{Kunci="NasiPutih", Mesh="JW_D07_NasiPutih", Baki=Vector3.new(3.9, 3.92857, 0.65), Lauk=Vector3.new(3.9, 3.97857, 0.65), Hitbox=Vector3.new(3.9, 4.13857, 0.65)},
	{Kunci="SopSayur", Mesh="JW_B01_SopSayur", Baki=Vector3.new(-4.55, 4.28857, -0.65), Lauk=Vector3.new(-4.55, 4.33857, -0.65), Hitbox=Vector3.new(-4.55, 4.49857, -0.65)},
	{Kunci="TahuGoreng", Mesh="JW_B02_TahuGoreng", Baki=Vector3.new(-3.25, 4.28857, -0.65), Lauk=Vector3.new(-3.25, 4.33857, -0.65), Hitbox=Vector3.new(-3.25, 4.49857, -0.65)},
	{Kunci="IkanKembung", Mesh="JW_B03_IkanKembung", Baki=Vector3.new(-1.95, 4.28857, -0.65), Lauk=Vector3.new(-1.95, 4.33857, -0.65), Hitbox=Vector3.new(-1.95, 4.49857, -0.65)},
	{Kunci="Sambal", Mesh="JW_B04_SambalTerasi", Baki=Vector3.new(-0.65, 4.28857, -0.65), Lauk=Vector3.new(-0.65, 4.33857, -0.65), Hitbox=Vector3.new(-0.65, 4.49857, -0.65)},
	{Kunci="TelurDadar", Mesh="JW_B05_TelurDadar", Baki=Vector3.new(0.65, 4.28857, -0.65), Lauk=Vector3.new(0.65, 4.33857, -0.65), Hitbox=Vector3.new(0.65, 4.49857, -0.65)},
	{Kunci="SateUsus", Mesh="JW_B06_SateUsus", Baki=Vector3.new(1.95, 4.28857, -0.65), Lauk=Vector3.new(1.95, 4.33857, -0.65), Hitbox=Vector3.new(1.95, 4.49857, -0.65)},
	{Kunci="TerongBalado", Mesh="JW_B07_TerongBalado", Baki=Vector3.new(3.25, 4.28857, -0.65), Lauk=Vector3.new(3.25, 4.33857, -0.65), Hitbox=Vector3.new(3.25, 4.49857, -0.65)},
	{Kunci="BakwanJagung", Mesh="JW_B08_BakwanJagung", Baki=Vector3.new(4.55, 4.28857, -0.65), Lauk=Vector3.new(4.55, 4.33857, -0.65), Hitbox=Vector3.new(4.55, 4.49857, -0.65)},
}
local GEROBAK = {
	{Nama="Gerobak", Mesh="JW_Gerobak", Pos=Vector3.new(0.0, 0.0, 0.0), Putar=0, Tier=1},
	{Nama="Roda", Mesh="JW_Roda", Pos=Vector3.new(-1.96, 0.95, 1.385), Putar=0, Tier=1},
	{Nama="Tiang", Mesh="JW_Tiang", Pos=Vector3.new(0.0, 3.25, 0.0), Putar=0, Tier=1},
	{Nama="Tenda", Mesh="JW_Tenda", Pos=Vector3.new(0.0, 7.04, 0.0), Putar=0, Tier=3},
	{Nama="Papan", Mesh="JW_Papan", Pos=Vector3.new(0.0, 5.31, 1.2), Putar=0, Tier=3},
	{Nama="Lemari", Mesh="JW_Lemari", Pos=Vector3.new(-0.78, 3.25, 0.14), Putar=0, Tier=2},
	{Nama="KacaGerobak", Mesh="JW_KacaGerobak", Pos=Vector3.new(-0.78, 3.442, 0.14), Putar=0, Tier=2},
	{Nama="Kompor", Mesh="JW_Kompor", Pos=Vector3.new(1.854, 3.25, 0.013), Putar=0, Tier=1},
	{Nama="Panci", Mesh="JW_Panci", Pos=Vector3.new(1.854, 3.641, 0.013), Putar=0, Tier=1},
	{Nama="Tutup", Mesh="JW_Tutup", Pos=Vector3.new(1.854, 4.419, 0.013), Putar=0, Tier=1},
	{Nama="Roda_sisi_dalam", Mesh="JW_Roda", Pos=Vector3.new(-1.96, 0.95, -1.385), Putar=180, Tier=1},
	{Nama="Bangku_penjual", Mesh="JW_Bangku", Pos=Vector3.new(3.85, 0, 1.91), Putar=0, Tier=1},
	{Nama="Contoh_baki_1", Mesh="JW_Baki", Pos=Vector3.new(-1.883, 3.4455, 0.14), Putar=0, Tier=2},
	{Nama="Contoh_lauk_1", Mesh="JW_D01_TumisKangkung", Pos=Vector3.new(-1.883, 3.4955, 0.14), Putar=0, Tier=2},
	{Nama="Contoh_baki_2", Mesh="JW_Baki", Pos=Vector3.new(-0.78, 3.4455, 0.14), Putar=0, Tier=2},
	{Nama="Contoh_lauk_2", Mesh="JW_D04_AyamGoreng", Pos=Vector3.new(-0.78, 3.4955, 0.14), Putar=0, Tier=2},
	{Nama="Contoh_baki_3", Mesh="JW_Baki", Pos=Vector3.new(0.323, 3.4455, 0.14), Putar=0, Tier=2},
	{Nama="Contoh_lauk_3", Mesh="JW_D06_TelurBalado", Pos=Vector3.new(0.323, 3.4955, 0.14), Putar=0, Tier=2},
}

local function arsipkan(benda, asal)
	if not benda or benda:GetAttribute("AsetJW") then return end
	benda:SetAttribute("AsalArsip", asal or benda.Parent:GetFullName())
	benda.Parent = arsip
end

local function salin(mesh, nama, cf, induk)
	local m = aset[mesh]:Clone()
	m.Name = nama
	m:PivotTo(cf)
	m:SetAttribute("AsetJW", true)
	m.Parent = induk
	return m
end

local function wadah(kelas, nama, induk)
	local lama = induk:FindFirstChild(nama)
	if lama and lama:GetAttribute("AsetJW") then lama:Destroy() elseif lama then arsipkan(lama) end
	local w = Instance.new(kelas)
	w.Name = nama
	w:SetAttribute("AsetJW", true)
	w.Parent = induk
	return w
end

local function penghalang(nama, ukuran, cf, induk)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = nama, ukuran, cf
	p.Anchored, p.Transparency, p.CanTouch = true, 1, false
	p.Parent = induk
	return p
end

-- Arsipkan benda lama.
if kampung then
	for _, nama in {"Permukaan Baki", "Tatakan Baki 2", "Meja Baki Lauk"} do
		arsipkan(kampung:FindFirstChild(nama))
	end
	local hiasan = kampung:FindFirstChild("Aset Warteg dan Kos")
	arsipkan(hiasan and hiasan:FindFirstChild("MejaKursi 05"))
end

-- Etalase dan 15 baki.
local etalase = wadah("Model", "EtalaseJW", workspace)
for _, nama in {"Etalase", "Undak", "RangkaKaca", "Kaca"} do
	local y, z = 0, 0
	if nama == "Undak" then y, z = 3.92857, -1.045 elseif nama == "RangkaKaca" then y, z = 3.92857, -2.1 elseif nama == "Kaca" then y, z = 4.28857, -2.1 end
	salin("JW_" .. nama, nama, ETALASE * CFrame.new(0, y, z), etalase)
end
penghalang("Penghalang", Vector3.new(10.7, 3.9, 4.4), ETALASE * CFrame.new(0, 1.95, 0), etalase)

local baki = wadah("Folder", "BakiLauk", workspace)
for _, d in BAKI do
	local model = Instance.new("Model")
	model.Name = d.Kunci
	for _, isi in { {aset.JW_Baki, "Baki", d.Baki}, {aset[d.Mesh], "Visual", d.Lauk} } do
		local salinan = isi[1]:Clone()
		salinan:PivotTo(ETALASE * CFrame.new(isi[3]))
		for _, bagian in salinan:GetDescendants() do
			if bagian:IsA("BasePart") then bagian.Name = isi[2] bagian.Parent = model end
		end
		salinan:Destroy()
	end
	local hitbox = penghalang("Hitbox", Vector3.new(1.15, 0.42, 1.15), ETALASE * CFrame.new(d.Hitbox), model)
	hitbox.CanCollide = false
	hitbox:SetAttribute("UkuranTetap", true)
	hitbox:SetAttribute("ServingItem", d.Kunci)
	model.PrimaryPart = hitbox
	model.Parent = baki
end

-- Piring saji dan nasi bungkus di meja samping.
local piring = workspace:FindFirstChild("PiringSaji")
if piring and not piring:GetAttribute("AsetJW") then arsipkan(piring) elseif piring then piring:Destroy() end
salin("JW_PiringSaji", "PiringSaji", CFrame.new(-18.15, 3, -4.75), workspace)
local hiasan = wadah("Folder", "HiasanSajiJW", workspace)
salin("JW_NasiBungkus", "NasiBungkus", CFrame.new(-18.15, 3, -3.95), hiasan)

-- Dua meja makan, masing-masing empat bangku.
local meja = wadah("Model", "MejaKursi", workspace)
for i, pusat in MEJA do
	local satu = Instance.new("Model") satu.Name = "Meja" .. i satu.Parent = meja
	salin("JW_MejaMakan", "Meja", pusat, satu)
	for _, x in {-1.35, 1.35} do
		for _, z in {-2.2, 2.2} do salin("JW_Bangku", "Bangku", pusat * CFrame.new(x, 0, z), satu) end
	end
	penghalang("Penghalang", Vector3.new(5.4, 2.68, 2.8), pusat * CFrame.new(0, 1.34, 0), satu)
end
salin("JW_EsTeh", "EsTeh", MEJA[1] * CFrame.new(-1.3, 2.68, 0.3), hiasan)
salin("JW_EsJeruk", "EsJeruk", MEJA[1] * CFrame.new(1.2, 2.68, -0.35), hiasan)
salin("JW_TehHangat", "TehHangat", MEJA[2] * CFrame.new(0.9, 2.68, 0.2), hiasan)

-- Titik makan: empat di sisi lorong tengah, satu di sisi jauh meja depan.
-- "Dekati" = titik di luar bangku yang dituju dulu sebelum duduk.
local titik = workspace:WaitForChild("WartegPoints")
local DUDUK = {
	{MEJA[1], -1.35, -2.2}, {MEJA[1], 1.35, -2.2},
	{MEJA[2], -1.35, 2.2}, {MEJA[2], 1.35, 2.2},
	{MEJA[1], 1.35, 2.2},
}
for i, d in DUDUK do
	local kursi = d[1] * Vector3.new(d[2], 0, d[3])
	local dekat = d[1] * Vector3.new(d[2], 0, d[3] + (d[3] > 0 and 2 or -2))
	local p = titik:FindFirstChild("Eat" .. i)
	if p:GetAttribute("CFrameLama") == nil then p:SetAttribute("CFrameLama", p.CFrame) end
	p.CFrame = CFrame.lookAt(kursi, Vector3.new(kursi.X, kursi.Y, d[1].Position.Z))
	p:SetAttribute("Dekati", dekat)
end

-- Gerobak: tiap bagian model terpisah, beratribut Tier untuk upgrade.
local gerobak = wadah("Model", "GerobakJW", workspace)
for _, d in GEROBAK do
	local m = salin(d.Mesh, d.Nama, GEROBAK_DI * CFrame.new(d.Pos) * CFrame.Angles(0, math.rad(d.Putar), 0), gerobak)
	m:SetAttribute("Tier", d.Tier)
end
penghalang("Penghalang", Vector3.new(6, 3.25, 2.94), GEROBAK_DI * CFrame.new(0, 1.625, 0), gerobak)
-- Teks antarmuka di papan gerobak (mesh sengaja polos).
local function tulisan(induk, teks, ukuran, cf, muka, warna)
	local p = penghalang("Tulisan", ukuran, cf, induk)
	p.CanCollide, p.CanQuery = false, false
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence = muka, 0.3
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 120
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	l.Text, l.TextColor3, l.TextScaled = teks, warna, true
	l.Font = Enum.Font.LuckiestGuy -- pengganti Baloo 2 (SPESIFIKASI-FONT.md)
	l.Parent = gui
	return p
end
-- Pelat nama di etalase dibiarkan polos: client sudah menaruh label nama+harga di situ.
local KREM = Color3.fromHex("FFF0CB")
tulisan(gerobak, "JURAGAN WARTEG", Vector3.new(4.06, 0.8, 0.02), GEROBAK_DI * CFrame.new(0, 6.14, 1.31) * CFrame.Angles(0, math.pi, 0), Enum.NormalId.Front, KREM)
local papanLauk = tulisan(gerobak, "NASI  •  LAUK", Vector3.new(2.4, 0.6, 0.02), GEROBAK_DI * CFrame.new(0.77, 2.04, 1.56) * CFrame.Angles(0, math.pi, 0), Enum.NormalId.Front, KREM)
-- Gambar aset/hud-hp/gerobak/papan-nasi-lauk-hijau (krem di hijau tua); teks di atas jadi cadangan.
local decal = Instance.new("Decal")
decal.Name, decal.Face, decal.Texture = "PapanNasiLauk", Enum.NormalId.Front, "rbxassetid://80969603321993"
decal.Parent = papanLauk
papanLauk:FindFirstChildOfClass("SurfaceGui").Enabled = false
return ("terpasang: baki %d, gerobak %d, arsip %d"):format(#baki:GetChildren(), #gerobak:GetChildren(), #arsip:GetChildren())
