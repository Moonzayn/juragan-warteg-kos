-- ===== Data server tiruan (bentuk keadaan() PasokServer) =====
local K = MODUL.KatalogPasok
local stok = {}
for _, b in K.BAHAN do
	for lauk in b.Hasil or {} do stok[lauk] = {Sisa = 20, Nama = lauk} end
end
stok.TelurDadar.Sisa = 3
local keadaan = {Uang = 154088, Stok = stok, Bahan = {Bumbu = 60, Teh = 40, Jeruk = 24, Gula = 50}, Mentah = {Ayam = 2},
	Pesanan = {
		{Id = "a", Pemasok = "Kilat", Item = {Ayam = 1}, Total = 117, Status = "Dikemas", Bayar = 1.8e9, Tiba = 1.8e9 + 75, BisaBatal = true},
		{Id = "b", Pemasok = "Pasar", Item = {Tempe = 2}, Total = 40, Status = "Sampai", Bayar = 1.8e9 - 200, Tiba = 1.8e9 - 80},
		{Id = "c", Pemasok = "Grosir", Item = {Beras = 1}, Total = 63, Status = "Diterima", Bayar = 1.8e9 - 900, Tiba = 1.8e9 - 700},
	},
	Ulasan = {{Nama = "Bu Sari", Bintang = 5, Komentar = "Enak.", Menu = "Tempe Goreng", Waktu = 1.8e9, Sebab = "Bagus"}},
	Rating = 4.2, Jumlah = {}, Aktif = 2, Sekarang = 1.8e9, Level = 4, TerimaLewatHP = true,
	Langganan = {
		{Id = "sari", Nama = "Bu Sari", Favorit = {"Tempe Goreng"}, Kunjungan = 4, Berikut = 5, Hadiah = 100, Terbuka = true, Level = 1, TerakhirDatang = 1.8e9},
		{Id = "lilis", Nama = "Mbak Lilis", Favorit = {"Sop Sayur"}, Kunjungan = 0, Berikut = 5, Hadiah = 100, Terbuka = false, Level = 6, TerakhirDatang = 0},
	},
	Harga = {
		{Id = "AyamGoreng", Nama = "Ayam Goreng", Harga = 14, Min = 9, Max = 23, Wajar = 19, Modal = 9, Tingkat = "Murah",
			Ambang = {Murah = 17, Wajar = 21, Mahal = 25}, Tren = 1},
		{Id = "EsTeh", Nama = "Es Teh", Harga = 3, Min = 2, Max = 5, Wajar = 3, Tingkat = "Wajar",
			Ambang = {Murah = 2, Wajar = 3, Mahal = 4}, Tren = 0, Minuman = true},
	},
	KabarPasar = {{Id = "Ayam", Nama = "Ayam", Persen = 45}, {Id = "Daging", Nama = "Daging sapi", Persen = -15}}}
local panggilan = {}
local remotes = Instance.new("Folder") remotes.Name = "PasokRemotes" remotes.Parent = RS
local Aksi = Instance.new("RemoteFunction") Aksi.Name = "Aksi" Aksi.Parent = remotes
Aksi.OnInvoke = function(aksi, ...)
	table.insert(panggilan, {aksi, ...})
	if aksi == "keadaan" then return keadaan end
	return true
end
local Kabar = Instance.new("RemoteEvent") Kabar.Name = "Kabar" Kabar.Parent = remotes

-- ===== PerabotServer tiruan =====
local belian, toko = {}, {Uang = 154088, Utang = 0, Barang = {Kipas = {Status = "Terpasang", Sisa = 0}, Dispenser = {Status = "Kardus", Sisa = 0}}}
local rp = Instance.new("Folder") rp.Name = "PerabotRemotes" rp.Parent = RS
local aksiP = Instance.new("RemoteFunction") aksiP.Name = "Aksi" aksiP.Parent = rp
aksiP.OnInvoke = function(aksi, id)
	if aksi == "keadaan" then return toko end
	table.insert(belian, id)
	toko.Barang[id] = {Status = "Diantar", Sisa = 45}
	return true, "Dibeli."
end
local kabarP = Instance.new("RemoteEvent") kabarP.Name = "Kabar" kabarP.Parent = rp

JALANKAN.PasokHP()
alirkan()
local gui = playerGui:FindFirstChild("PasokGui")
local panel = gui:FindFirstChild("PanelHP", true)
local aman = gui:FindFirstChild("AreaAman")
local gagal = 0
local function cek(ok, nama) print((ok and "  LULUS  " or "  GAGAL  ") .. nama) if not ok then gagal += 1 end end
local function cari(nama) return panel:FindFirstChild(nama, true) end
local function tekan(o) o.Activated:Fire() alirkan() end
local function adaTeks(induk, potongan)
	for _, o in induk:GetDescendants() do
		if type(o.Text) == "string" and string.find(o.Text, potongan, 1, true) and o.Visible ~= false then return true end
	end
	return false
end
for _, u in {{1280, 720}, {370, 780}, {750, 360}, {1920, 1080}, {300, 500}} do
	aman.AbsoluteSize = Vector2.new(u[1], u[2])
	alirkan()
	print("== layar " .. u[1] .. "x" .. u[2])
	tekan(aman:FindFirstChild("BukaHP"))
	cek(panel.Visible, "HP terbuka")
	cek(pemain:GetAttribute("PasokHPBuka") == true, "mode melayani diberi tahu")
	tekan(cari("TabStok"))
	local skala = panel:FindFirstChild("Skala").Scale
	local s = panel.Size
	cek(s.X.Offset * skala <= u[1] and s.Y.Offset * skala <= u[2], string.format("panel muat (%dx%d x%.2f)", s.X.Offset, s.Y.Offset, skala))
	local g = cari("Gulir")
	cek(g.Size.Y.Offset >= 120, "area gulir cukup tinggi (" .. g.Size.Y.Offset .. ")")
	cek(adaTeks(panel, "Rp154.088"), "saldo tampil")
	cek(adaTeks(panel, "Daftar Langganan") and adaTeks(panel, "STOK RENDAH"), "tombol langganan dan badge stok rendah")
	tekan(cari("BukaLangganan"))
	cek(cari("Laci").Visible and adaTeks(cari("Laci"), "Bu Sari") and adaTeks(cari("Laci"), "Mulai datang di level 6"), "drawer langganan terbuka")
	local laci = cari("Laci")
	cek(laci.Position.Y.Offset + laci.Size.Y.Offset <= s.Y.Offset and cari("Daftar").Size.Y.Offset >= 100, "drawer muat (" .. cari("Daftar").Size.Y.Offset .. ")")
	tekan(cari("TutupDaftar"))
	cek(not cari("Laci").Visible and not cari("Tirai").Visible, "Tutup Daftar menutup drawer")
	tekan(cari("BukaLangganan")) tekan(cari("Tirai"))
	cek(not cari("Laci").Visible, "ketuk overlay menutup drawer")
	tekan(cari("Bahan_Ayam"):FindFirstChild("Pesan", true))
	cek(cari("Bahan_Ayam"):FindFirstChild("Langkah", true).Visible and cari("LihatKeranjang").Visible, "bahan masuk keranjang")
	tekan(cari("LihatKeranjang"))
	cek(adaTeks(panel, "Total") and adaTeks(panel, "Bayar dan pesan"), "halaman keranjang")
	tekan(cari("Bayar"))
	table.clear(panggilan)
	tekan(cari("Bayar"))
	local pesan = false
	for _, p in panggilan do if p[1] == "pesan" and p[2].Ayam == 1 and p[3] == "Pasar" then pesan = true end end
	cek(pesan, "checkout memanggil server dengan keranjang dan pemasok")
	tekan(cari("TabPesanan"))
	cek(adaTeks(panel, "Kurir sampai"), "halaman pesanan")
	if u[1] == 1280 then
		cek(cari("TerimaBarang") ~= nil and cari("BatalPesanan") ~= nil, "tombol batal dan terima tampil")
		table.clear(panggilan)
		tekan(cari("BatalPesanan"))
		tekan(cari("TerimaBarang"))
		local batal, terima = false, false
		for _, p in panggilan do
			if p[1] == "batal" and p[2] == "a" then batal = true end
			if p[1] == "terima" and p[2] == "b" then terima = true end
		end
		cek(batal and terima, "batal dan terima memanggil server dengan id")
	end
	tekan(cari("TabReview")) cek(adaTeks(panel, "Enak."), "halaman review")
	tekan(cari("TabAkun")) cek(adaTeks(panel, "Gudang bahan") and adaTeks(panel, "Ayam 2"), "halaman akun")
	tekan(cari("MenuUtama"))
	-- Detak jam berjalan di layar utama tanpa galat.
	cek(pcall(function() game:GetService("RunService").Heartbeat:Fire(0.2) end), "jam layar utama diperbarui tiap detak")
	cek(cari("AppPasok") ~= nil and cari("AppToko") ~= nil and not cari("Navigasi").Visible, "layar utama: dua aplikasi tanpa navigasi Pasok W")
	tekan(cari("AppToko"))
	local tv = cari("Barang_TV")
	cek(tv ~= nil and adaTeks(cari("Barang_Kipas"), "Pindahkan") and adaTeks(cari("Barang_Dispenser"), "Buka kardus") and adaTeks(tv, "Rp900"), "halaman Lapak Perabot")
	if u[1] == 1280 then
		tekan(tv:FindFirstChild("Beli", true))
		cek(#belian == 0 and adaTeks(cari("Barang_TV"), "Ketuk lagi"), "beli butuh ketukan kedua")
		tekan(cari("Barang_TV"):FindFirstChild("Beli", true))
		cek(#belian == 1 and belian[1] == "TV" and adaTeks(cari("Barang_TV"), "Diantar"), "beli memanggil server lalu status diantar")
		local perintah = Instance.new("BindableEvent") perintah.Name = "AturWarungPerintah" perintah.Parent = playerGui
		local diminta
		perintah.Event:Connect(function(id) diminta = id end)
		tekan(cari("Barang_Dispenser"):FindFirstChild("Beli", true))
		cek(diminta == "Dispenser" and not panel.Visible and #belian == 1, "tombol kardus menutup HP dan membuka mode atur")
		tekan(aman:FindFirstChild("BukaHP"))
	end
	tekan(cari("MenuUtama"))
	cek(adaTeks(panel, "Kabar Pasar") and adaTeks(panel, "▲ 45%") and adaTeks(panel, "▼ 15%"), "kartu kabar pasar")
	tekan(cari("AturDariKabar"))
	cek(cari("Menu_AyamGoreng") ~= nil and cari("Menu_EsTeh") ~= nil and not cari("LembarHarga").Visible, "halaman Harga Jual berisi kartu menu")
	table.clear(panggilan)
	tekan(cari("Menu_AyamGoreng"))
	cek(cari("LembarHarga").Visible and adaTeks(cari("LembarHarga"), "Murah banget!") and adaTeks(cari("LembarHarga"), "Untung Rp5"), "lembar harga terbuka dengan reaksi")
	tekan(cari("Naik"))
	local naik = false
	for _, p in panggilan do if p[1] == "harga" and p[2] == "AyamGoreng" and p[3] == 15 then naik = true end end
	cek(naik and adaTeks(cari("LembarHarga"), "Rp15"), "tombol + menaikkan harga dan memanggil server")
	tekan(cari("CepatMahal"))
	cek(adaTeks(cari("LembarHarga"), "Rp23") and adaTeks(cari("LembarHarga"), "Agak mahal"), "tombol cepat Mahal (dijepit ke batas atas)")
	cek(not cari("Naik").Active and cari("Turun").Active, "tombol + mati di harga tertinggi")
	tekan(cari("MenuSesudah"))
	cek(adaTeks(cari("LembarHarga"), "Es Teh") and adaTeks(cari("LembarHarga"), "Minuman"), "panah pindah ke menu berikutnya")
	tekan(cari("SelesaiHarga"))
	cek(not cari("LembarHarga").Visible and not cari("TiraiHarga").Visible, "Selesai menutup lembar")
	tekan(cari("Menu_EsTeh")) tekan(cari("TiraiHarga"))
	cek(not cari("LembarHarga").Visible, "ketuk luar menutup lembar")
	tekan(cari("Menu_EsTeh")) tekan(cari("MenuUtama"))
	cek(not cari("LembarHarga").Visible and not cari("TiraiHarga").Visible, "pindah halaman menutup lembar")
	tekan(cari("AppPasok"))
	cek(cari("Navigasi").Visible and cari("Bahan_Ayam") ~= nil, "aplikasi Pasok W dibuka dari layar utama")
	Kabar.OnClientEvent:Fire(keadaan, "Stok menipis", "Gagal")
	alirkan()
	local toast = playerGui:FindFirstChild("PasokToast"):FindFirstChild("Toast")
	cek(not toast.Visible and adaTeks(panel, "Stok menipis"), "kabar saat HP terbuka tampil di judul HP, bukan toast")
	tekan(cari("Tutup"))
	cek(not panel.Visible and pemain:GetAttribute("PasokHPBuka") == false, "HP tertutup")
end
Kabar.OnClientEvent:Fire(keadaan, "Kurir sampai", "Sampai")
alirkan()
cek(playerGui:FindFirstChild("PasokToast"):FindFirstChild("Toast").Visible, "kabar server muncul sebagai toast")
if gagal > 0 then error(gagal .. " GAGAL") end
print("Semua uji HUD HP lulus")
