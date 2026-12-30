--!nonstrict
-- Pasok W | Juragan Warteg & Kos | ModuleScript klien
-- Satu instans per pemain. Panggil dengan titik, misalnya HP.Buka("Stok").
-- UI ini tidak memotong saldo atau menambah stok. Sumber data tetap server.
-- Tampilan dibuat seperti smartphone asli: bodi dan tombol samping, bar status, aplikasi
-- belanja, navigasi bawah, dan lembar bawah (bottom sheet) untuk daftar langganan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local F = require(ReplicatedStorage:WaitForChild("FontWarteg"))
local HP = {}
local s
local gambar, jadwalkan, pindah, ukur, perbaruiJam, perbaruiKeranjang, gambarLaci

local hex = Color3.fromHex
local C = {
	hijau = hex("12805A"), gelap = hex("111827"), krem = hex("FFFFFF"),
	merah = hex("E5484D"), madu = hex("F59E0B"), tinta = hex("111827"),
	abu = hex("6B7280"), kertas = hex("F4F5F7"), putih = hex("FFFFFF"),
	garis = hex("E6E8EC"), mint = hex("E7F5EE"), pucat = hex("FDECEC"),
	rubi = hex("C62A2F"), emas = hex("B45309"), redup = hex("E5E7EB"),
	coklat = hex("4B5563"), bodi = hex("0B0C0E"), logam = hex("80858E"),
	isian = hex("E9EBEF"),
}
-- Di dalam HP dipakai satu huruf bersih (Gotham) supaya terasa seperti aplikasi sungguhan.
local FONT, SEDANG, TEBAL, JUDUL = F.Isi, F.Sedang, F.Tebal, F.Tebal
local OFFSET, UKURAN = UDim2.fromOffset, UDim2.new
local TAB = {"Stok", "Pesanan", "Review", "Akun"}
local BIRU_JUAL = Color3.fromRGB(46, 116, 196)
local DI_LUAR_PASOK = {Beranda = true, Toko = true, Harga = true} -- halaman tanpa navigasi Pasok W
local JINGGA = hex("E9782F")
local LEBAR_PENUH, TINGGI_PENUH, BEZEL = 400, 820, 10
local EMOJI = {
	Beras = "🍚", Kangkung = "🥬", Kentang = "🥔", Tempe = "🍞", Ayam = "🍗", Daging = "🥩",
	Telur = "🥚", SayurSop = "🥕", Tahu = "🧈", Ikan = "🐟", Cabai = "🌶️", Usus = "🍢",
	Terong = "🍆", Jagung = "🌽", Bumbu = "🧂", Teh = "🍵", Jeruk = "🍊", Gula = "🧊",
}
local RONA = {hex("FFF3E0"), hex("E9F6EC"), hex("FDEDED"), hex("ECF1FD")}
local STATUS = {
	Dikemas = "Dikemas", Berangkat = "Kurir berangkat", Sampai = "Kurir sampai",
	Diterima = "Diterima", Batal = "Dibatalkan", Gagal = "Gagal",
}
local HARI = {"Minggu","Senin","Selasa","Rabu","Kamis","Jumat","Sabtu"}
local BULAN = {"Jan","Feb","Mar","Apr","Mei","Jun","Jul","Agu","Sep","Okt","Nov","Des"}
local function angka(n)
	return math.max(0, math.floor(tonumber(n) or 0))
end

local function rupiah(n)
	local nilai = string.format("%.0f", angka(n))
	local bagian = nilai:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return "Rp" .. bagian
end

local function tanggal(unix)
	if type(unix) == "string" and not tonumber(unix) then return unix end
	if angka(unix) == 0 then return "Belum tercatat" end
	local t = os.date("!*t", angka(unix) + 7 * 3600)
	return string.format("%s, %d %s %d · %02d.%02d WIB", HARI[t.wday],
		t.day, BULAN[t.month], t.year, t.hour, t.min)
end

local function daftarTeks(t)
	return type(t) == "table" and table.concat(t, ", ") or tostring(t or "")
end

local function sama(a, b)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for k, v in pairs(a) do if not sama(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local function salin(a)
	if type(a) ~= "table" then return a end
	local t = {}
	for k, v in pairs(a) do t[k] = salin(v) end
	return t
end


-- Urutan ditentukan saat pembuatan. Teks data selalu mengalir ke bawah.
local urutan = 0
local function buat(kelas, induk, nama, properti)
	local o = Instance.new(kelas)
	o.Name = nama
	if o:IsA("GuiObject") then
		urutan += 1
		o.LayoutOrder = urutan
		o.BorderSizePixel = 0
		o.BackgroundTransparency = 1
		o.AutoLocalize = false
	end
	for k, v in pairs(properti or {}) do o[k] = v end
	o.Parent = induk
	return o
end

local function bulat(o, radius)
	return buat("UICorner", o, "Sudut", {CornerRadius = UDim.new(0, radius)})
end

local function garis(o, warna, transparansi, tebal)
	return buat("UIStroke", o, "Garis", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = tebal or 1, Color = warna, Transparency = transparansi or 0})
end

local function ruang(o, x, y)
	local px, py = UDim.new(0, x), UDim.new(0, y)
	buat("UIPadding", o, "Ruang", {PaddingLeft = px, PaddingRight = px,
		PaddingTop = py, PaddingBottom = py})
end

local function kotak(induk, nama, warna, r, ukuran, posisi)
	local o = buat("Frame", induk, nama, {Size = ukuran or UKURAN(1,0,0,0),
		Position = posisi or OFFSET(0,0)})
	if warna then o.BackgroundColor3, o.BackgroundTransparency = warna, 0 end
	if r then bulat(o, r) end
	return o
end

local function susun(o, sela)
	return buat("UIListLayout", o, "Susunan", {
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, sela),
		FillDirection = Enum.FillDirection.Vertical,
	})
end

local function kolom(induk, nama, sela)
	local o = kotak(induk, nama)
	o.AutomaticSize = Enum.AutomaticSize.Y
	susun(o, sela or 4)
	return o
end

local function kartu(nama, warna)
	local o = kolom(s.isi, nama, 7)
	o.BackgroundColor3, o.BackgroundTransparency = warna or C.putih, 0
	ruang(o, 14, 12)
	bulat(o, 16)
	garis(o, C.garis, 0, 1)
	return o
end

local function fontDari(tebal)
	if typeof(tebal) == "Font" then return tebal end
	return tebal and TEBAL or FONT
end

-- Hanya untuk label dengan isi dan batas lebar yang diketahui.
local function label(induk, nama, isi, px, warna, tebal, ukuran, posisi, rata)
	return buat("TextLabel", induk, nama, {
		Text = isi, TextColor3 = warna, TextScaled = false, TextSize = px,
		FontFace = fontDari(tebal), TextWrapped = false,
		TextXAlignment = rata or Enum.TextXAlignment.Left,
		Size = ukuran, Position = posisi or OFFSET(0,0),
	})
end

local function teks(induk, nama, isi, px, warna, tebal)
	local o = label(induk, nama, tostring(isi), px or 15, warna or C.tinta, tebal,
		UKURAN(1,0,0,0))
	o.TextWrapped = true
	o.TextYAlignment = Enum.TextYAlignment.Top
	o.AutomaticSize = Enum.AutomaticSize.Y
	return o
end

local function tombol(induk, nama, isi, warna, tinta, aksi, px)
	local o = buat("TextButton", induk, nama, {
		BackgroundTransparency = 0, BackgroundColor3 = warna, TextColor3 = tinta,
		Text = isi, FontFace = JUDUL, TextScaled = false, TextWrapped = true, TextSize = px or 16,
		Size = UKURAN(1,0,0,42), AutomaticSize = Enum.AutomaticSize.Y,
		AutoButtonColor = aksi ~= nil, Active = aksi ~= nil, Selectable = aksi ~= nil,
	})
	bulat(o, 12)
	if aksi then
		local sesi = s
		o.Activated:Connect(function()
			if s == sesi and o.Parent and o.Active then aksi() end
		end)
	end
	return o
end

local function tetap(o, ukuran, posisi)
	o.AutomaticSize = Enum.AutomaticSize.None
	o.Size, o.Position = ukuran, posisi or OFFSET(0,0)
	o.TextWrapped = false
	return o
end

local function lencana(induk, isi, warna, tinta)
	local l = label(induk, "Lencana", isi, 12, tinta, true,
		UKURAN(1,0,0,26), nil, Enum.TextXAlignment.Center)
	l.BackgroundColor3, l.BackgroundTransparency = warna, 0
	bulat(l, 13)
	return l
end

-- Ruang teks dan tombol tidak pernah menggunakan koordinat horizontal yang sama.
local function duaKolom(induk, lebarKanan)
	local baris = kotak(induk, "Baris")
	baris.AutomaticSize = Enum.AutomaticSize.Y
	local kiri = kolom(baris, "Keterangan", 5)
	kiri.Size = UKURAN(1,-lebarKanan-9,0,0)
	local kanan = kolom(baris, "Kontrol", 8)
	kanan.Size = OFFSET(lebarKanan,0)
	kanan.Position = UKURAN(1,-lebarKanan,0,0)
	return kiri, kanan
end

-- ===== Ikon garis: gambar putih 128x128 dari opsi.Gambar, diwarnai di sini =====
local function ikon(induk, kunci, ukuran, warna, x, y)
	local g = buat("ImageLabel", induk, "Ikon_" .. kunci, {
		Size = OFFSET(ukuran, ukuran), Position = OFFSET(x or 0, y or 0),
		ScaleType = Enum.ScaleType.Fit, ImageColor3 = warna,
	})
	local id = tostring(s.opsi.Gambar and s.opsi.Gambar[kunci] or ""):match("(%d+)$")
	if id and id ~= "0" then g.Image = "rbxassetid://" .. id end
	return g
end

local function namaNetral(nama)
	local nilai = tostring(nama or ""):match("^%s*(.-)%s*$")
	return nilai ~= "" and nilai or "Pelanggan"
end

local function identitas(induk, nama, id)
	local baris = kotak(induk, "Identitas", nil, nil, UKURAN(1,0,0,36))
	baris.AutomaticSize = Enum.AutomaticSize.Y
	local wadah = kotak(baris, "Foto", C.mint, 18, OFFSET(36,36))
	local akhir = utf8.offset(nama, 2)
	local huruf = string.upper(nama:sub(1, akhir and akhir-1 or -1))
	local pengganti = label(wadah, "Inisial", huruf, 18, C.hijau, JUDUL,
		UDim2.fromScale(1,1), nil, Enum.TextXAlignment.Center)
	local angkaId = tostring(id or ""):match("^rbxassetid://(%d+)$")
	if angkaId then
		local g = buat("ImageLabel", wadah, "Gambar", {Image = id, Size = UDim2.fromScale(1,1),
			ScaleType = Enum.ScaleType.Crop, ZIndex = 2})
		bulat(g, 18)
		g:GetPropertyChangedSignal("IsLoaded"):Connect(function() pengganti.Visible = not g.IsLoaded end)
	end
	local l = teks(baris, "Nama", nama, 17, C.tinta, true)
	l.Position, l.Size = OFFSET(46,8), UKURAN(1,-46,0,0)
end

local function judul(isi, penjelas)
	local o = kolom(s.isi, "Judul", 4)
	teks(o, "Halaman", isi, 22, C.gelap, JUDUL)
	if penjelas then teks(o, "Petunjuk", penjelas, 14, C.abu) end
end

local function kosong(isi)
	teks(kartu("Kosong", C.mint), "Keterangan", isi, 15, C.hijau, true)
end

local function pesan(isi, gagal)
	s.pesan = isi and {isi = tostring(isi), gagal = gagal}
	s.posisi[s.halaman] = 0
	s.keAtas = true
	jadwalkan()
end

local function totalBarang()
	local n, jenis = 0, 0
	for _, v in pairs(s.tas) do n += v jenis += 1 end
	return n, jenis
end

local function hitung()
	if not next(s.tas) then return nil, "Keranjang masih kosong." end
	if s.k then return s.k.hitung(table.clone(s.tas), s.pemasok, s.hariPasar) end
	local h = {Baris = {}, Subtotal = 0, Ongkir = 0, Diskon = 0}
	for _, b in ipairs(s.stok) do
		local n = s.tas[b.Id]
		if n then
			local harga = angka(b.Harga)*n
			h.Subtotal += harga
			table.insert(h.Baris, {Id = b.Id, Nama = b.Nama, Jumlah = n, Harga = harga})
		end
	end
	h.Total = h.Subtotal
	return h
end

local function ambilPemasok(id)
	return s.k and s.k.PemasokId[id]
end

local function aktif()
	local n = 0
	for _, o in ipairs(s.pesanan) do
		if o.Status == "Sampai" or o.Status == "Berangkat" or o.Status == "Dikemas" then n += 1 end
	end
	return n
end

local function bolehBayar(h)
	if s.k and aktif() >= s.k.MAKS_AKTIF then return false, "Batas pesanan aktif tercapai." end
	if s.saldo >= h.Total then return true end
	if s.k and aktif() == 0 and s.totalLauk and s.totalLauk < 10
		and #h.Baris == 1 and h.Baris[1].Jumlah == 1 then
		return true, "Pesanan darurat akan dicatat sebagai utang sebesar " .. rupiah(h.Total) .. "."
	end
	return false, "Saldo kurang " .. rupiah(h.Total-s.saldo) .. "."
end

-- Satu transaksi per waktu. Callback boleh yield. Hanya true berarti berhasil.
local function proses(kunci, fungsi, argumen, sukses)
	if s.sibuk then return end
	if type(fungsi) ~= "function" then
		pesan("Layanan ini belum tersambung.", true)
		return
	end
	local sesi = s
	s.sibuk = kunci
	s.pesan, s.konfirmasi = nil, nil
	jadwalkan()
	local ok, hasil, info = pcall(fungsi, table.unpack(argumen))
	if s ~= sesi then return end
	s.sibuk = nil
	if ok and hasil == true then
		sukses(info)
	else
		if not ok then warn("[Pasok W] " .. tostring(hasil)) end
		pesan((ok and info) or "Transaksi belum dikonfirmasi. Periksa pesanan sebelum mencoba lagi.", true)
	end
	jadwalkan()
end

local function ubah(id, delta)
	if s.sibuk or not s.indeks[id] then return end
	local _, jenis = totalBarang()
	if delta > 0 and not s.tas[id] and s.k and jenis >= s.k.MAKS_JENIS then
		pesan("Maksimal " .. s.k.MAKS_JENIS .. " jenis bahan per pesanan.", true)
		return
	end
	local n = (s.tas[id] or 0) + delta
	if n > s.maks or n < 0 then return end
	s.tas[id] = n > 0 and n or nil
	s.konfirmasi = nil
	if s.halaman == "Stok" then
		perbaruiKeranjang()
	else
		jadwalkan()
	end
end


local function jumlah(induk, id)
	local o = kotak(induk, "Jumlah", nil, nil, UKURAN(1,0,0,34))
	local kurang = tetap(tombol(o, "Kurang", "−", C.mint, C.hijau, function() ubah(id,-1) end, 20),
		OFFSET(34,34))
	local tambah = tetap(tombol(o, "Tambah", "+", C.hijau, C.putih, function() ubah(id,1) end, 20),
		OFFSET(34,34), UKURAN(1,-34,0,0))
	kurang.Sudut.CornerRadius, tambah.Sudut.CornerRadius = UDim.new(1,0), UDim.new(1,0)
	local nilai = label(o, "Nilai", "0", 16, C.tinta, true, UKURAN(1,-68,0,34),
		OFFSET(34,0), Enum.TextXAlignment.Center)
	s.pengatur[id] = {kurang = kurang, tambah = tambah, nilai = nilai}
end

perbaruiKeranjang = function()
	local n = totalBarang()
	s.dok.Text = "Lihat keranjang (" .. n .. ")  ›"
	local tampak = s.halaman == "Stok" and n > 0
	if s.dok.Visible ~= tampak then
		s.dok.Visible = tampak
		ukur()
	end
	for id, ref in pairs(s.pengatur) do
		local v = s.tas[id] or 0
		ref.nilai.Text = tostring(v)
		local minus, plus = v > 0 and not s.sibuk, v < s.maks and not s.sibuk
		ref.kurang.Active, ref.tambah.Active = minus, plus
		ref.kurang.BackgroundColor3 = minus and C.mint or C.kertas
		ref.kurang.TextColor3 = minus and C.hijau or C.abu
		ref.tambah.BackgroundColor3 = plus and C.hijau or C.redup
		ref.tambah.TextColor3 = plus and C.putih or C.abu
		if ref.pesan then
			ref.pesan.Visible, ref.langkah.Visible = v == 0, v > 0
		end
	end
end

local function perbaruiIkon()
	local sampai, rendah = 0, 0
	for _, o in ipairs(s.pesanan) do
		if o.Status == "Sampai" then sampai += 1 end
	end
	for _, b in ipairs(s.stok) do
		if b.Jumlah ~= nil and b.Jumlah <= (b.BatasRendah or 5) then rendah += 1 end
	end
	s.adaPaket = sampai > 0
	s.titik.Visible = sampai > 0
	-- Ponsel mini: layarnya menunjukkan apa yang perlu dilihat.
	local m = s.mini
	local jumlah = sampai > 0 and sampai or rendah
	m.judul.Text = sampai > 0 and "PAKET!" or (rendah > 0 and "STOK" or "HP")
	m.aplikasi.Visible, m.paket.Visible = sampai == 0, sampai > 0
	m.lencana.Visible = jumlah > 0
	m.angka.Text = tostring(jumlah)
	m.layar.BackgroundColor3 = sampai > 0 and C.hijau or BIRU_JUAL
end

-- Tombol pembuka berbentuk smartphone kecil (bukan kotak bertuliskan "HP").
local function ponselMini(aksi)
	local t = tetap(tombol(s.aman, "BukaHP", "", C.bodi, C.putih, aksi), OFFSET(76,128))
	t.AnchorPoint = Vector2.new(0,1)
	t.Sudut.CornerRadius = UDim.new(0,18)
	garis(t, C.logam, 0, 2)
	local m = {skala = buat("UIScale", t, "Skala")}
	kotak(t, "TombolSamping", C.logam, 2, OFFSET(4,26), OFFSET(75,32))
	m.layar = kotak(t, "Layar", BIRU_JUAL, 13, UKURAN(1,-10,1,-10), OFFSET(5,5))
	kotak(m.layar, "Pulau", C.bodi, 4, OFFSET(26,7), UKURAN(0.5,-13,0,4))
	m.aplikasi = kotak(m.layar, "Aplikasi", nil, nil, OFFSET(48,48), OFFSET(9,20))
	for i, warna in ipairs({C.hijau, JINGGA, C.merah, C.madu}) do
		local x, y = (i-1) % 2, math.floor((i-1) / 2)
		local ubin = kotak(m.aplikasi, "Ubin" .. i, warna, 7, OFFSET(21,21), OFFSET(x*27, y*27))
		garis(ubin, C.putih, 0.25, 1)
	end
	m.paket = label(m.layar, "Paket", "📦", 36, C.putih, TEBAL, UKURAN(1,0,0,48), OFFSET(0,20), Enum.TextXAlignment.Center)
	m.paket.Visible = false
	m.judul = label(m.layar, "Judul", "HP", 16, C.putih, TEBAL, UKURAN(1,0,0,22), OFFSET(0,78), Enum.TextXAlignment.Center)
	kotak(m.layar, "Garis", C.putih, 2, OFFSET(30,4), UKURAN(0.5,-15,1,-9))
	m.lencana = kotak(t, "Lencana", C.merah, 15, OFFSET(30,30), OFFSET(58,-11))
	garis(m.lencana, C.putih, 0, 2)
	m.angka = label(m.lencana, "Angka", "", 17, C.putih, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
	m.lencana.Visible = false
	s.mini = m
	return t
end

local function stokRendah(b)
	return b.Jumlah ~= nil and b.Jumlah <= (b.BatasRendah or 5)
end

-- Pencarian dan saringan hanya menyembunyikan kartu supaya kotak cari tidak kehilangan fokus.
local function saringKartu()
	local cari = string.lower(s.cari)
	local ada = 0
	for _, ref in ipairs(s.kartuStok) do
		local cocok = (cari == "" or string.find(ref.kunci, cari, 1, true) ~= nil)
			and (not s.filterStok or ref.rendah)
		ref.kartu.Visible = cocok
		if cocok then ada += 1 end
	end
	if s.tidakAda then s.tidakAda.Visible = ada == 0 and #s.kartuStok > 0 end
	if s.tautan then
		local sedikit = 0
		for _, ref in ipairs(s.kartuStok) do if ref.rendah then sedikit += 1 end end
		s.tautan.Text = (not s.filterStok and cari == "" and sedikit > 0) and ("Stok rendah (" .. sedikit .. ")")
			or "Lihat semua"
	end
end

local function kartuSaldo()
	local k = kotak(s.isi, "KartuSaldo", C.putih, 20, UKURAN(1,0,0,88))
	buat("UIGradient", k, "Gradasi", {Rotation = 15,
		Color = ColorSequence.new(hex("0E5F44"), hex("1BA36F"))})
	label(k, "Judul", "Saldo Juragan", 13, C.putih, SEDANG, UKURAN(1,-84,0,18), OFFSET(18,16))
	s.saldoTeks = label(k, "Saldo", rupiah(s.saldo), 30, C.putih, TEBAL, UKURAN(1,-84,0,36), OFFSET(18,38))
	local bulatan = kotak(k, "Dompet", C.putih, 23, OFFSET(46,46), UKURAN(1,-62,0,21))
	bulatan.BackgroundTransparency = 0.82
	ikon(bulatan, "uang", 24, C.putih, 11, 11)
end

local function tombolLangganan()
	local t = tetap(tombol(s.isi, "BukaLangganan", "", C.putih, C.tinta, function()
		s.laciTerbuka = true
		gambarLaci()
	end), UKURAN(1,0,0,62))
	t.Sudut.CornerRadius = UDim.new(0,16)
	garis(t, C.garis, 0, 1)
	local ubin = kotak(t, "Ubin", C.merah, 12, OFFSET(40,40), OFFSET(12,11))
	ikon(ubin, "langganan", 24, C.putih, 8, 8)
	label(t, "Judul", "Daftar Langganan", 16, C.tinta, TEBAL, UKURAN(1,-96,0,20), OFFSET(64,12))
	label(t, "Jumlah", #s.langganan .. " orang favorit", 13, C.abu, false,
		UKURAN(1,-96,0,18), OFFSET(64,33))
	ikon(t, "panah", 18, C.abu).Position = UKURAN(1,-30,0,22)
end

local function kotakCari()
	local k = kotak(s.isi, "KotakCari", C.isian, 22, UKURAN(1,0,0,44))
	ikon(k, "cari", 18, C.abu, 16, 13)
	local t = buat("TextBox", k, "Cari", {
		Text = s.cari, PlaceholderText = "Cari bahan...", PlaceholderColor3 = C.abu,
		TextColor3 = C.tinta, FontFace = FONT, TextSize = 15, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, Size = UKURAN(1,-60,1,0), Position = OFFSET(44,0),
	})
	s.kotakCari = t
	t:GetPropertyChangedSignal("Text"):Connect(function()
		s.cari = t.Text
		saringKartu()
	end)
	t.FocusLost:Connect(function()
		-- Ditunda sedikit supaya ketukan yang menutup keyboard tidak hilang.
		task.delay(0.35, function()
			if s and s.tertunda then s.tertunda = false jadwalkan() end
		end)
	end)
end

-- Kartu produk: gambar di kiri, keterangan mengalir, harga dan tombol di baris sendiri.
local function kartuBahan(b, faktor)
	local rendah = stokRendah(b)
	local k = kotak(s.isi, "Bahan_" .. b.Id, C.putih, 16)
	k.AutomaticSize = Enum.AutomaticSize.Y
	garis(k, C.garis, 0, 1)
	buat("UIPadding", k, "Ruang", {PaddingBottom = UDim.new(0,10)})
	local foto = kotak(k, "Foto", RONA[#s.kartuStok % #RONA + 1], 14, OFFSET(64,64), OFFSET(10,10))
	label(foto, "Gambaran", EMOJI[b.Id] or b.Nama:sub(1,1), 32, C.tinta, false,
		UDim2.fromScale(1,1), nil, Enum.TextXAlignment.Center)
	local kiri = kolom(k, "Keterangan", 4)
	kiri.Position, kiri.Size = OFFSET(86,10), UKURAN(1,-96,0,0)
	teks(kiri, "Nama", b.Nama, 16, C.tinta, true)
	teks(kiri, "Stok", b.StokTeks or (b.Jumlah ~= nil and ("Stok " .. b.Jumlah) or "Stok belum tersedia"),
		13, rendah and C.rubi or C.abu, rendah)
	if rendah then
		local l = lencana(kiri, b.Jumlah == 0 and "HABIS" or "STOK RENDAH", C.pucat, C.rubi)
		l.Size, l.TextSize = OFFSET(98,20), 11
	end
	local info = b.Info or b.Keterangan or b.Satuan
	if info then teks(kiri, "Info", info, 12, C.abu) end
	if b.Mentah then teks(kiri, "Mentah", b.Mentah, 12, C.hijau, true) end

	local ubah_ = b.Ubah or 0
	if ubah_ ~= 0 then
		teks(kiri, "Pasar", ubah_ > 0 and ("▲ Harga naik " .. ubah_ .. "% hari ini") or ("▼ Lagi murah " .. -ubah_ .. "%"), 12,
			ubah_ > 0 and C.rubi or C.hijau, true)
	end
	local aksi = kotak(kiri, "Aksi", nil, nil, UKURAN(1,0,0,34))
	local harga = math.floor(b.Harga * faktor + 0.5)
	label(aksi, "Harga", rupiah(harga), 17, C.gelap, TEBAL, UKURAN(1,-112,1,0))
	local pesanT = tetap(tombol(aksi, "Pesan", "+ Pesan", C.hijau, C.putih,
		function() ubah(b.Id, 1) end, 14), OFFSET(92,32), UKURAN(1,-92,0,1))
	pesanT.Sudut.CornerRadius = UDim.new(1,0)
	local langkah = kotak(aksi, "Langkah", nil, nil, OFFSET(108,32), UKURAN(1,-108,0,1))
	local kurang = tetap(tombol(langkah, "Kurang", "−", C.mint, C.hijau, function() ubah(b.Id,-1) end, 19), OFFSET(32,32))
	local tambah = tetap(tombol(langkah, "Tambah", "+", C.hijau, C.putih, function() ubah(b.Id,1) end, 19),
		OFFSET(32,32), UKURAN(1,-32,0,0))
	kurang.Sudut.CornerRadius, tambah.Sudut.CornerRadius = UDim.new(1,0), UDim.new(1,0)
	local nilai = label(langkah, "Nilai", "0", 15, C.tinta, true, UKURAN(1,-64,1,0), OFFSET(32,0),
		Enum.TextXAlignment.Center)
	s.pengatur[b.Id] = {pesan = pesanT, langkah = langkah, kurang = kurang, tambah = tambah, nilai = nilai}
	table.insert(s.kartuStok, {kartu = k, rendah = rendah,
		kunci = string.lower(b.Nama .. " " .. (b.StokTeks or "") .. " " .. (b.Cari or ""))})
end

local function halamanStok()
	local pemasok = ambilPemasok(s.pemasok)
	kartuSaldo()
	tombolLangganan()
	kotakCari()
	local baris = kotak(s.isi, "JudulStok", nil, nil, UKURAN(1,0,0,28))
	label(baris, "Judul", "Stok Bahan", 18, C.gelap, JUDUL, UKURAN(1,-140,1,0))
	s.tautan = tetap(tombol(baris, "Saring", "Lihat semua", C.kertas, C.hijau, function()
		local ada = false
		for _, ref in ipairs(s.kartuStok) do ada = ada or ref.rendah end
		if s.filterStok or s.cari ~= "" or not ada then
			s.filterStok, s.cari = false, ""
			s.kotakCari.Text = ""
		else
			s.filterStok = true
		end
		saringKartu()
	end, 14), OFFSET(140,28), UKURAN(1,-140,0,0))
	s.tautan.BackgroundTransparency = 1
	s.tautan.FontFace = SEDANG
	s.tautan.TextXAlignment = Enum.TextXAlignment.Right
	if pemasok then
		teks(s.isi, "Pemasok", "Harga " .. pemasok.Nama .. " · ganti pemasok di keranjang", 13, C.abu)
	end
	if #s.stok == 0 then kosong("Belum ada bahan untuk ditampilkan.") return end
	for _, b in ipairs(s.stok) do
		kartuBahan(b, pemasok and pemasok.Faktor or 1)
	end
	s.tidakAda = teks(s.isi, "TidakAda", "Bahan tidak ditemukan.", 15, C.abu)
	saringKartu()
end

local function checkout()
	if s.sibuk or s.halaman ~= "Keranjang" then return end
	local h = hitung()
	if not h then return end
	local boleh, peringatan = bolehBayar(h)
	if not boleh then pesan(peringatan, true) return end
	local rincian = {Tas = table.clone(s.tas), Total = h.Total, Darurat = peringatan, Pemasok = s.pemasok}
	if not sama(s.konfirmasi, rincian) then
		s.konfirmasi = rincian
		jadwalkan()
		return
	end
	proses("Bayar", HP.OnCheckout, {rincian.Tas, s.pemasok}, function(info)
		table.clear(s.tas)
		if s.halaman == "Keranjang" then pindah("Pesanan", true) end
		pesan(info or "Pesanan dibuat. Stok bertambah saat barang diterima.")
	end)
end

local function halamanKeranjang()
	if not next(s.tas) then
		kosong("Keranjang masih kosong. Tekan + pada bahan yang ingin dibeli.")
		return
	end
	if s.k then
		local kot = kartu("Pemasok")
		teks(kot, "Judul", "Pilih pemasok", 17, C.tinta, true)
		for _, p in ipairs(s.k.PEMASOK) do
			local pilih = p.Id == s.pemasok
			local info = p.Nama .. "  ·  " .. p.Detik .. " dtk  ·  " .. rupiah(p.Ongkir)
			tombol(kot, "Pilih_" .. p.Id, info, pilih and C.hijau or C.mint, pilih and C.putih or C.hijau,
				function()
					if s.sibuk then return end
					s.pemasok, s.konfirmasi = p.Id, nil
					jadwalkan()
				end, 14)
		end
		local p = ambilPemasok(s.pemasok)
		local catatan = "Biaya kirim tercantum di samping waktu tempuh."
		if p and p.Gratis then catatan ..= " Gratis mulai " .. rupiah(p.Gratis) .. "." end
		teks(kot, "Ongkir", catatan, 14, C.abu)
	end
	local h, alasan = hitung()
	if not h then
		kosong(alasan or "Periksa kembali bahan yang dipilih.")
		tombol(s.isi, "Kosongkan", "Kosongkan keranjang", C.pucat, C.rubi, function()
			if s.sibuk then return end
			table.clear(s.tas)
			s.konfirmasi = nil
			jadwalkan()
		end)
		return
	end
	for _, b in ipairs(h.Baris) do
		local kiri, kanan = duaKolom(kartu("Isi_" .. b.Id), 116)
		teks(kiri, "Nama", b.Nama, 16, C.tinta, true)
		teks(kiri, "Harga", rupiah(b.Harga), 15, C.hijau, true)
		jumlah(kanan, b.Id)
	end
	local rekap = kartu("Ringkasan", C.krem)
	teks(rekap, "Subtotal", "Subtotal   " .. rupiah(h.Subtotal), 15)
	if h.Diskon > 0 then teks(rekap, "Diskon", "Sudah hemat " .. rupiah(h.Diskon), 14, C.hijau) end
	teks(rekap, "Ongkir", "Ongkos kirim   " .. (h.Ongkir == 0 and "Gratis" or rupiah(h.Ongkir)), 15)
	kotak(rekap, "Pemisah", C.madu, nil, UKURAN(1,0,0,1))
	teks(rekap, "Total", "Total   " .. rupiah(h.Total), 20, C.gelap, true)
	teks(rekap, "Petunjuk", "Stok bertambah setelah barang diterima.", 14, C.abu)
	local bisa, catatan = bolehBayar(h)
	if catatan then teks(rekap, "Peringatan", catatan, 15, C.rubi, true) end
	local aktifBayar = bisa and not s.sibuk
	local konfirmasi = s.konfirmasi and s.konfirmasi.Total == h.Total and s.konfirmasi.Darurat == catatan
	local isi = s.sibuk and "Sedang diproses…" or (konfirmasi and "Konfirmasi pesanan"
		or (bisa and catatan and "Pesan darurat" or "Bayar dan pesan"))
	tombol(rekap, "Bayar", isi, aktifBayar and (konfirmasi and C.merah or C.hijau) or C.redup,
		aktifBayar and C.putih or C.abu, aktifBayar and checkout or nil)
end

local function sekarang()
	return workspace:GetServerTimeNow()
end

local function sisaBatal(o, detik)
	if o.Status ~= "Dikemas" or o.BisaBatal == false or type(o.Bayar) ~= "number" or detik < o.Bayar then
		return 0
	end
	return math.max(0, math.ceil(o.Bayar + 15 - detik))
end

local function jalankanPesanan(id, batal)
	if s.sibuk or s.tuntas[id] or s.halaman ~= "Pesanan" then return end
	local o = s.petaPesanan[id]
	if not o then return end
	if batal then
		if sisaBatal(o, sekarang()) <= 0 then
			pesan("Waktu pembatalan sudah berakhir.", true)
			return
		end
	elseif o.Status ~= "Sampai" then
		return
	end
	local fungsi = if batal then HP.OnBatalPesanan else HP.OnTerimaBarang
	proses(id, fungsi, {id}, function(info)
		local baru = s.petaPesanan[id]
		if baru and baru.Status == o.Status then s.tuntas[id] = true end
		pesan(info or (batal and "Pesanan dibatalkan." or "Barang sudah diterima."))
	end)
end

-- Jam HP mengikuti jam permainan.
local function jamGame()
	local ok, t = pcall(function() return game:GetService("Lighting").ClockTime end)
	if not ok or type(t) ~= "number" then return "08.00" end
	local m = math.floor(t*60) % 1440
	return string.format("%02d.%02d", math.floor(m/60), m % 60)
end

perbaruiJam = function()
	if not s.terbuka then return end
	if s.halaman == "Beranda" and s.jamBesar then s.jamBesar.Text = jamGame() end
	if s.halaman == "Toko" then
		for _, ref in ipairs(s.antar) do
			local d = math.max(0, math.ceil(ref.akhir - os.clock()))
			ref.tombol.Text = d > 0 and ("Diantar · " .. d .. " dtk") or "Menunggu dipasang…"
		end
	end
	if s.halaman ~= "Pesanan" then return end
	local kini = sekarang()
	for id, ref in pairs(s.jam) do
		local o = s.petaPesanan[id]
		if not o then continue end
		if ref.tiba and o.Tiba then
			local d = math.max(0, math.ceil(o.Tiba - kini))
			ref.tiba.Text = d > 0 and string.format("Perkiraan tiba %02d:%02d", math.floor(d/60), d%60)
				or "Menunggu kabar kurir…"
		end
		if ref.batal then
			local n = sisaBatal(o, kini)
			ref.batal.Visible = n > 0
			ref.batal.Active = n > 0 and not s.sibuk
			ref.batal.Text = "Batalkan (" .. n .. " dtk)"
		end
	end
end

local function halamanPesanan()
	judul("Pesanan", "Pembatalan tersedia selama 15 detik pertama saat pesanan masih dikemas.")
	if #s.pesanan == 0 then kosong("Belum ada pesanan.") return end
	for _, o in ipairs(s.pesanan) do
		local k = kartu("Pesanan_" .. o.Id)
		local p = ambilPemasok(o.Pemasok)
		local pemasok = p and p.Nama or o.Pemasok or "Pasok W"
		local status = STATUS[o.Status] or "Menunggu informasi"
		local gagal = o.Status == "Batal" or o.Status == "Gagal"
		local ref = {}
		s.jam[o.Id] = ref
		teks(k, "Status", status, 18, gagal and C.rubi or C.hijau, true)
		teks(k, "Pemasok", pemasok .. "  ·  " .. rupiah(o.Total), 16, C.tinta, true)
		local isi = {}
		for id, n in pairs(o.Item or {}) do
			local b = s.indeks[id]
			table.insert(isi, (b and b.Nama or id) .. " × " .. n)
		end
		table.sort(isi)
		if #isi > 0 then teks(k, "DaftarBahan", table.concat(isi, ", "), 15, C.abu) end
		if o.Bayar then teks(k, "Tanggal", tanggal(o.Bayar), 14, C.abu) end
		local tahap = ({Dikemas=1, Berangkat=2, Sampai=3})[o.Status]
		if tahap then
			local alur = kotak(k, "Perjalanan", nil, nil, UKURAN(1,0,0,6))
			for i=1,3 do
				kotak(alur, "Tahap"..i, i <= tahap and C.hijau or C.garis, 3,
					UKURAN(1/3,-4,0,6), UKURAN((i-1)/3,2,0,0))
			end
		end
		if s.tuntas[o.Id] or s.sibuk == o.Id then
			teks(k, "Menunggu", "Menunggu pembaruan pesanan…", 14, C.abu)
		elseif o.Status == "Sampai" then
			teks(k, "Petunjuk", s.opsi.PetunjukKurir or "Barang siap diterima.", 14, C.abu)
			tombol(k, "TerimaBarang", "Terima Barang", C.hijau, C.krem, function()
				jalankanPesanan(o.Id, false)
			end)
		elseif tahap then
			if o.Tiba then ref.tiba = teks(k, "Perkiraan", "", 15, C.hijau, true) end
			if o.Status == "Dikemas" then
				ref.batal = tombol(k, "BatalPesanan", "Batalkan", C.pucat, C.rubi, function()
					jalankanPesanan(o.Id, true)
				end)
			end
		end
	end
	perbaruiJam()
end

local function bintang(n)
	local k = math.clamp(math.floor(n+0.5),0,5)
	return string.rep("★", k) .. string.rep("☆", 5-k)
end

local function halamanReview()
	judul("Review pelayanan")
	local ulasan = s.review
	if #ulasan == 0 then kosong("Belum ada review dari pelanggan.") return end
	local jumlahNilai = 0
	for _, u in ipairs(ulasan) do jumlahNilai += angka(u.Bintang) end
	local rata = s.rating or jumlahNilai/#ulasan
	local nilai = string.format("%.1f", rata):gsub("%.", ",")
	local ringkas = kartu("Penilaian", C.krem)
	teks(ringkas, "RataRata", nilai .. " / 5   " .. bintang(rata), 21, C.gelap, true)
	teks(ringkas, "Jumlah", #ulasan .. " review terbaru", 14, C.abu)
	local bar = kotak(ringkas, "Saringan", nil, nil, UKURAN(1,0,0,40))
	for i=0,5 do
		local v = i == 0 and 0 or 6-i
		local dipilih = v == s.bintang
		local t = tombol(bar, "Nilai"..v, v == 0 and "Semua" or (v .. "★"), dipilih and C.hijau or C.putih,
			dipilih and C.putih or C.tinta, function()
				s.bintang = v
				pindah("Review", true)
			end, 13)
		if i == 0 then
			tetap(t, OFFSET(58,40))
		else
			tetap(t, UKURAN(0.2,-16,0,40), UKURAN((i-1)*0.2,62-12*(i-1),0,0))
		end
	end
	local ada = false
	for i, u in ipairs(ulasan) do
		local n = math.clamp(angka(u.Bintang), 1, 5)
		if s.bintang ~= 0 and n ~= s.bintang then continue end
		ada = true
		local k = kartu("Review_" .. i)
		identitas(k, namaNetral(u.Nama), u.Gambar)
		teks(k, "Bintang", bintang(n) .. "   " .. n .. "/5", 16, n <= 2 and C.rubi or C.emas, true)
		teks(k, "Komentar", u.Komentar or "Tanpa komentar.", 16)
		if u.Menu and daftarTeks(u.Menu) ~= "" then teks(k, "Menu", daftarTeks(u.Menu), 14, C.hijau) end
		teks(k, "Tanggal", tanggal(u.Waktu), 14, C.abu)
	end
	if not ada then kosong("Tidak ada review dengan jumlah bintang ini.") end
end

local function halamanAkun()
	judul("Akun warteg")
	local a = s.akun
	local info = kartu("Profil", C.krem)
	teks(info, "Level", "Level " .. tostring(a.Level or "—"), 22, C.gelap, JUDUL)
	teks(info, "Reputasi", "Reputasi   " .. tostring(a.Reputasi or "—"), 16, C.hijau, true)
	teks(info, "Uang", "Saldo   " .. rupiah(s.saldo), 17, C.tinta, true)
	if a.Catatan then teks(info, "Catatan", a.Catatan, 15, C.coklat) end
	if a.Gudang then
		local g = kartu("Gudang")
		teks(g, "Judul", "Gudang bahan", 18, C.gelap, JUDUL)
		for i, v in ipairs(a.Gudang) do
			teks(g, "Isi" .. i, v.Nama .. ": " .. tostring(v.Jumlah), 15)
		end
		if a.Mentah then teks(g, "Mentah", a.Mentah, 15, C.hijau, true) end
	end
	teks(s.isi, "JudulTarget", "Target harian", 19, C.gelap, JUDUL)
	local daftar = a.TargetHarian or {}
	if #daftar == 0 then kosong("Target hari ini belum tersedia.") end
	for i, t in ipairs(daftar) do
		local kini, tujuan = angka(t.Sekarang), angka(t.Target)
		local baik = (t.Maksimum and kini <= tujuan) or (not t.Maksimum and kini >= tujuan)
		local k = kartu("Target_" .. i)
		teks(k, "Nama", t.Nama, 16, C.tinta, true)
		local format = t.Rupiah and rupiah or tostring
		local status = t.Maksimum and (baik and "Dalam batas" or "Melebihi batas") or (baik and "Tercapai" or "Berjalan")
		teks(k, "Progres", format(kini) .. " / " .. format(tujuan) .. "  ·  " .. status,
			15, t.Maksimum and not baik and C.rubi or C.hijau, true)
		local rel = kotak(k, "Jalur", C.garis, 4, UKURAN(1,0,0,8))
		local rasio = math.clamp(kini / math.max(1,tujuan),0,1)
		if rasio > 0 then
			kotak(rel, "Progres", baik and C.hijau or (t.Maksimum and C.merah or C.madu), 4,
				UDim2.fromScale(rasio,1))
		end
	end
end

-- ===== Drawer daftar langganan: panel terpisah di atas overlay, tidak menimpa teks =====
local function kartuOrang(induk, i, o)
	local k = kotak(induk, "Langganan_" .. i, C.putih, 16)
	k.AutomaticSize = Enum.AutomaticSize.Y
	garis(k, C.garis, 0, 1)
	buat("UIPadding", k, "Ruang", {PaddingBottom = UDim.new(0,10)})
	local foto = kotak(k, "Foto", C.mint, 24, OFFSET(48,48), OFFSET(12,12))
	local nama = namaNetral(o.Nama)
	-- Inisial dari nama, bukan dari sapaan (Bu Sari -> S).
	local inti = nama:match("%s(%S+)$") or nama
	local awal = label(foto, "Inisial", string.upper(inti:sub(1,1)), 22, C.hijau, JUDUL,
		UDim2.fromScale(1,1), nil, Enum.TextXAlignment.Center)
	local angkaId = tostring(o.Gambar or ""):match("^rbxassetid://(%d+)$")
	if angkaId then
		local g = buat("ImageLabel", foto, "Gambar", {Image = o.Gambar, Size = UDim2.fromScale(1,1),
			ScaleType = Enum.ScaleType.Crop, ZIndex = 2})
		bulat(g, 24)
		g:GetPropertyChangedSignal("IsLoaded"):Connect(function() awal.Visible = not g.IsLoaded end)
	end
	local isi = kolom(k, "Keterangan", 3)
	isi.Position, isi.Size = OFFSET(72,10), UKURAN(1,-84,0,0)
	local baris = kotak(isi, "BarisNama", nil, nil, UKURAN(1,0,0,0))
	baris.AutomaticSize = Enum.AutomaticSize.Y
	local n = angka(o.Kunjungan)
	local kunjungan = label(baris, "Kunjungan", n > 0 and ("Kunjungan ke-" .. n) or "Belum pernah",
		13, C.hijau, SEDANG, OFFSET(104,22), UKURAN(1,-104,0,0), Enum.TextXAlignment.Right)
	local namaL = teks(baris, "Nama", nama, 16, C.tinta, true)
	namaL.Size = UKURAN(1,-108,0,0)
	kunjungan.ZIndex = 1
	local favorit = daftarTeks(o.Favorit)
	teks(isi, "Favorit", "Favorit: " .. (favorit ~= "" and favorit or "Belum tercatat"), 15, C.abu)
	teks(isi, "Terakhir", "Terakhir datang: " .. tanggal(o.TerakhirDatang), 13, C.abu)
	if o.Catatan then teks(isi, "Catatan", o.Catatan, 13, C.hijau, true) end
end

gambarLaci = function()
	local buka = s.laciTerbuka == true
	s.tirai.Visible, s.laci.Visible = buka, buka
	if not buka then return end
	s.laciSub.Text = #s.langganan .. " orang favorit warungmu"
	local posisi = s.laciGulir.CanvasPosition
	for _, anak in ipairs(s.laciGulir:GetChildren()) do
		if anak:IsA("GuiObject") then anak:Destroy() end
	end
	if #s.langganan == 0 then
		teks(s.laciGulir, "Kosong", "Belum ada data langganan.", 15, C.abu)
	end
	for i, o in ipairs(s.langganan) do kartuOrang(s.laciGulir, i, o) end
	s.laciGulir.CanvasPosition = posisi
end

local function tutupLaci()
	s.laciTerbuka = false
	gambarLaci()
end

-- Ikon aplikasi di layar utama.
local function ikonAplikasi(induk, nama, judulApp, warna, x, aksi)
	local t = tetap(tombol(induk, nama, "", C.kertas, C.tinta, aksi), OFFSET(104,104), UKURAN(x,-52,0,0))
	t.BackgroundTransparency = 1
	local ubin = kotak(t, "Ubin", warna, 18, OFFSET(72,72), OFFSET(16,0))
	label(t, "Nama", judulApp, 13, C.tinta, TEBAL, UKURAN(1,0,0,20), OFFSET(0,80), Enum.TextXAlignment.Center)
	return ubin
end

local function lencana(ubin, isi)
	local b = kotak(ubin, "Lencana", C.merah, 11, OFFSET(22,22), UKURAN(1,-16,0,-6))
	label(b, "Isi", isi, 13, C.putih, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
end

-- Kartu "Kabar Pasar": satu kotak per bahan, panah merah naik, hijau turun.
local function chipBahan(induk, b)
	local naik = b.Persen > 0
	local c = kotak(induk, "Bahan_" .. b.Id, C.putih, 14)
	garis(c, naik and C.merah or C.hijau, 0.45, 2)
	label(c, "Gambar", EMOJI[b.Id] or "📦", 26, C.tinta, TEBAL, OFFSET(34,56), OFFSET(6,0), Enum.TextXAlignment.Center)
	local nama = label(c, "Nama", b.Nama, 13, C.tinta, TEBAL, UKURAN(1,-48,0,18), OFFSET(44,7))
	nama.TextTruncate = Enum.TextTruncate.AtEnd
	label(c, "Persen", (naik and "▲ " or "▼ ") .. math.abs(b.Persen) .. "%", 21, naik and C.rubi or C.hijau, TEBAL,
		UKURAN(1,-48,0,24), OFFSET(44,27))
end

local function kartuPasar()
	local daftar = s.daftarKabar
	if not daftar or #daftar == 0 then return end
	local k = kolom(s.isi, "KabarPasar", 10)
	k.BackgroundColor3, k.BackgroundTransparency = C.putih, 0
	ruang(k, 12, 12)
	bulat(k, 18)
	buat("UIGradient", k, "Gradasi", {Rotation = 90, Color = ColorSequence.new(hex("FFE9B8"), hex("FFF8E8"))})
	garis(k, C.madu, 0.35, 2)
	teks(k, "Judul", "📰 Kabar Pasar Hari Ini", 19, C.tinta, true)
	local rak = kotak(k, "Daftar")
	rak.AutomaticSize = Enum.AutomaticSize.Y
	buat("UIGridLayout", rak, "Kisi", {SortOrder = Enum.SortOrder.LayoutOrder,
		CellSize = UKURAN(0.5,-4,0,56), CellPadding = OFFSET(8,8)})
	local adaNaik = false
	for _, b in ipairs(daftar) do
		chipBahan(rak, b)
		if b.Persen > 0 then adaNaik = true end
	end
	teks(k, "Saran", adaNaik and "Bahan naik? Harga jualmu boleh ikut naik!" or "Bahan lagi murah, waktunya belanja!",
		15, C.emas, true)
	local t = tombol(k, "AturDariKabar", "🏷️ Atur harga jual  ›", BIRU_JUAL, C.putih, function() pindah("Harga", true) end, 17)
	t.Size = UKURAN(1,0,0,46)
end

local function halamanBeranda()
	s.jamBesar = label(s.isi, "JamBesar", jamGame(), 46, C.gelap, TEBAL, UKURAN(1,0,0,58), nil,
		Enum.TextXAlignment.Center)
	kartuSaldo()
	local rak = kotak(s.isi, "Aplikasi", nil, nil, UKURAN(1,0,0,108))
	local pasok = ikonAplikasi(rak, "AppPasok", "Pasok W", C.hijau, 0.18, function() pindah("Stok", true) end)
	ikon(pasok, "keranjang", 38, C.putih, 17, 17)
	local toko = ikonAplikasi(rak, "AppToko", "Lapak Perabot", JINGGA, 0.5, function() pindah("Toko", true) end)
	label(toko, "Gambar", "🪑", 38, C.putih, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
	local jual = ikonAplikasi(rak, "AppHarga", "Harga Jual", BIRU_JUAL, 0.82, function() pindah("Harga", true) end)
	label(jual, "Gambar", "🏷️", 38, C.putih, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
	kartuPasar()
	local paket, diantar = 0, 0
	for _, o in ipairs(s.pesanan) do if o.Status == "Sampai" then paket += 1 end end
	for _, b in ipairs(s.toko) do if b.Status == "Diantar" or b.Status == "Kardus" then diantar += 1 end end
	if paket > 0 then lencana(pasok, tostring(paket)) end
	if diantar > 0 then lencana(toko, tostring(diantar)) end
	if paket > 0 then
		local k = kartu("KabarPaket", C.mint)
		teks(k, "Isi", "Kurir Pasok W sudah sampai. Buka Pasok W lalu Terima Barang.", 14, C.hijau, true)
	end
end

-- Model 3D barang di dalam kartu; emoji bila modelnya belum ada.
local function pratinjau(induk, b)
	local wadah = kotak(induk, "Gambar", RONA[1], 12, OFFSET(84,84), OFFSET(12,12))
	local ok, model = pcall(function() return s.opsi.Pratinjau and s.opsi.Pratinjau(b.Id) end)
	if ok and model then
		ok = pcall(function()
			local v = buat("ViewportFrame", wadah, "Pratinjau", {
				Size = UDim2.fromScale(1,1), BackgroundTransparency = 1,
				Ambient = hex("C8C8C8"), LightColor = hex("FFFFFF"), LightDirection = Vector3.new(-1,-2,-1),
			})
			model.Parent = v
			local cf, ukuran = model:GetBoundingBox()
			local jarak = ukuran.Magnitude/2 / math.tan(math.rad(17))
			local kamera = Instance.new("Camera")
			kamera.FieldOfView = 34
			kamera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.6,0.45,1).Unit*jarak, cf.Position)
			kamera.Parent = v
			v.CurrentCamera = kamera
		end)
		if ok then return end
	end
	label(wadah, "Emoji", b.Ikon or "📦", 40, C.tinta, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
end

local function beliPerabot(id)
	if s.sibuk or not HP.OnBeliPerabot then return end
	if s.yakinBeli ~= id then
		s.yakinBeli = id
		jadwalkan()
		return
	end
	s.yakinBeli, s.sibuk = nil, true
	jadwalkan()
	local sesi = s
	task.spawn(function()
		local ok, berhasil, info = pcall(HP.OnBeliPerabot, id)
		if s ~= sesi then return end
		s.sibuk = false
		if ok and berhasil then
			pesan(info or "Barang dibeli.", false)
		else
			pesan((ok and info) or "Pembelian belum terkonfirmasi. Coba cek lagi.", true)
		end
		jadwalkan()
	end)
end

local function halamanToko()
	kartuSaldo()
	table.clear(s.antar)
	if s.utang > 0 then
		local k = kartu("Utang", C.pucat)
		teks(k, "Isi", "Kamu punya utang " .. rupiah(s.utang) .. ". Lunasi dulu sebelum beli perabot.", 14, C.rubi, true)
	end
	if #s.toko == 0 then teks(s.isi, "Kosong", "Memuat barang…", 14, C.abu) end
	for _, b in ipairs(s.toko) do
		local k = kotak(s.isi, "Barang_" .. b.Id, C.putih, 16, UKURAN(1,0,0,150))
		garis(k, C.garis, 0, 1)
		pratinjau(k, b)
		label(k, "Nama", b.Nama, 16, C.tinta, TEBAL, UKURAN(1,-116,0,20), OFFSET(108,12))
		local efek = label(k, "Efek", b.Efek, 13, C.abu, false, UKURAN(1,-116,0,40), OFFSET(108,36))
		efek.TextWrapped, efek.TextYAlignment = true, Enum.TextYAlignment.Top
		label(k, "Harga", rupiah(b.Harga), 17, C.hijau, TEBAL, UKURAN(1,-116,0,20), OFFSET(108,78))
		local kurang = b.Harga - s.saldo
		local isi, warna, tinta, aktifkan = "Beli", C.hijau, C.putih, true
		if b.Status == "Terpasang" then
			isi, warna, tinta, aktifkan = "🛠 Pindahkan", C.mint, C.hijau, true
		elseif b.Status == "Kardus" then
			isi, warna, tinta, aktifkan = "📦 Buka kardus & pasang", JINGGA, C.putih, true
		elseif b.Status == "Diantar" then
			isi, warna, tinta, aktifkan = "Diantar · " .. b.Sisa .. " dtk", C.mint, C.hijau, false
		elseif s.utang > 0 or kurang > 0 then
			isi, warna, tinta, aktifkan = kurang > 0 and ("Kurang " .. rupiah(kurang)) or "Lunasi utang dulu",
				C.kertas, C.abu, false
		elseif s.yakinBeli == b.Id then
			isi, warna = "Ketuk lagi: bayar " .. rupiah(b.Harga), JINGGA
		end
		local t = tetap(tombol(k, "Beli", isi, warna, tinta, function()
			if b.Status == "Kardus" or b.Status == "Terpasang" then
				if HP.OnAturPerabot then HP.OnAturPerabot(b.Id) end
			elseif aktifkan then beliPerabot(b.Id) end
		end, 14), UKURAN(1,-24,0,36), OFFSET(12,104))
		t.Sudut.CornerRadius = UDim.new(0,12)
		t.Active = aktifkan and not s.sibuk
		if b.Status == "Diantar" then table.insert(s.antar, {tombol = t, akhir = os.clock() + b.Sisa}) end
	end
end

-- Reaksi pelanggan: wajah, judul, penjelasan, warna, warna muda.
local TINGKAT = {
	Murah = {"😍", "Murah banget!", "Pelanggan senang, tip lebih besar", hex("12805A"), hex("E3F6EC")},
	Wajar = {"🙂", "Harga pas", "Pelanggan mau beli", hex("2E74C4"), hex("E6F0FC")},
	Mahal = {"😕", "Agak mahal", "Ada pelanggan yang batal beli", hex("D9730D"), hex("FFF0DC")},
	Kemahalan = {"😡", "Kemahalan!", "Banyak pelanggan kabur!", hex("C62A2F"), hex("FDE7E7")},
}
local EMOJI_MENU = {
	NasiPutih = "🍚", Kangkung = "🥬", Perkedel = "🥔", TempeGoreng = "🍞", AyamGoreng = "🍗",
	Rendang = "🥩", TelurBalado = "🥚", SopSayur = "🥣", TahuGoreng = "🧈", IkanKembung = "🐟",
	Sambal = "🌶️", TelurDadar = "🍳", SateUsus = "🍢", TerongBalado = "🍆", BakwanJagung = "🌽",
	EsTeh = "🧋", EsJeruk = "🍊", TehHangat = "🍵", Kopi = "☕",
}

local function tingkat(m)
	local a = m.Ambang
	if not a then return TINGKAT[m.Tingkat] and m.Tingkat or "Wajar" end
	if m.Harga <= a.Murah then return "Murah" end
	if m.Harga <= a.Wajar then return "Wajar" end
	if m.Harga <= a.Mahal then return "Mahal" end
	return "Kemahalan"
end

local function menuDipilih()
	for i, m in ipairs(s.harga) do
		if m.Id == s.menuDipilih then return m, i end
	end
end

-- Angka yang dipasang tiga tombol cepat.
local function hargaCepat(m)
	local function jepit(n) return math.clamp(n, m.Min, m.Max) end
	local a = m.Ambang or {Murah = math.floor(m.Wajar*0.9), Wajar = math.floor(m.Wajar*1.15)}
	return jepit(a.Murah), jepit(m.Wajar), jepit(math.max(a.Wajar + 1, math.floor(m.Wajar*1.25)))
end

local function pantul(o)
	pcall(function()
		local skala = o:FindFirstChild("Pantul")
		if not skala then return end
		skala.Scale = 1.28
		game:GetService("TweenService"):Create(skala, TweenInfo.new(0.22, Enum.EasingStyle.Back), {Scale = 1}):Play()
	end)
end

local perbaruiLembar

local function aturHarga(m, baru)
	baru = math.clamp(baru, m.Min, m.Max)
	if baru == m.Harga or not HP.OnAturHarga then return end
	local lama, id, sesi = m.Harga, m.Id, s
	m.Harga = baru -- tampil langsung; server mengirim ulang angka yang sah
	s.menunggu[id] = (s.menunggu[id] or 0) + 1
	perbaruiLembar()
	pantul(s.lembar.harga)
	pantul(s.lembar.wajah)
	jadwalkan()
	task.spawn(function()
		local ok, berhasil, alasan = pcall(HP.OnAturHarga, id, baru)
		if s ~= sesi then return end
		s.menunggu[id] -= 1
		if ok and berhasil == false and s.menunggu[id] == 0 then
			for _, x in ipairs(s.harga) do
				if x.Id == id and x.Harga == baru then x.Harga = lama end
			end
			pesan(alasan or "Harga belum tersimpan.", true)
			perbaruiLembar()
		end
	end)
end

local function bukaLembar(id)
	s.menuDipilih = id
	perbaruiLembar()
	pantul(s.lembar.wajah)
end

local function tutupLembar()
	s.menuDipilih = nil
	perbaruiLembar()
end

perbaruiLembar = function()
	local l = s.lembar
	local m
	if s.halaman == "Harga" and s.menuDipilih then m = menuDipilih() end
	l.bingkai.Visible, l.tirai.Visible = m ~= nil, m ~= nil
	if not m then return end
	local t = TINGKAT[tingkat(m)]
	l.nama.Text = m.Nama
	l.gambar.Text = EMOJI_MENU[m.Id] or "🍽️"
	l.lingkar.BackgroundColor3 = t[5]
	l.cincin.Color = t[4]
	l.wajah.Text = t[1]
	l.judul.Text, l.judul.TextColor3 = t[2], t[4]
	l.penjelas.Text = t[3]
	l.harga.Text, l.harga.TextColor3 = "Rp" .. m.Harga, t[4]
	local turun, naik = m.Harga > m.Min, m.Harga < m.Max
	l.turun.Active, l.naik.Active = turun, naik
	l.turun.BackgroundColor3 = turun and C.merah or C.redup
	l.naik.BackgroundColor3 = naik and C.hijau or C.redup
	-- Meteran: empat warna dari harga terendah sampai tertinggi.
	local rentang = math.max(1, m.Max - m.Min)
	local function letak(n) return math.clamp((n - m.Min) / rentang, 0, 1) end
	local a = m.Ambang or {Murah = m.Wajar, Wajar = m.Wajar, Mahal = m.Wajar}
	local batas = {0, letak(a.Murah + 0.5), letak(a.Wajar + 0.5), letak(a.Mahal + 0.5), 1}
	for i, pita in ipairs(l.pita) do
		pita.Position = UKURAN(batas[i],0,0,0)
		pita.Size = UKURAN(math.max(0, batas[i+1] - batas[i]),0,1,0)
	end
	l.jarum.Position = UKURAN(letak(m.Harga),-15,0.5,-15)
	l.jarum.BackgroundColor3 = t[4]
	local murah, pas, mahal = hargaCepat(m)
	for i, v in ipairs({murah, pas, mahal}) do
		local c = l.cepat[i]
		c.tombol.Text = c.judul .. "\nRp" .. v
		c.tepi.Thickness = m.Harga == v and 4 or 1
	end
	if m.Modal then
		local untung = m.Harga - m.Modal
		l.untung.Text = untung > 0 and ("🤑 Untung Rp" .. untung .. " tiap porsi")
			or (untung == 0 and "😐 Belum untung" or ("💸 Rugi Rp" .. -untung .. " tiap porsi!"))
		l.untung.TextColor3 = untung > 0 and C.hijau or C.rubi
	else
		l.untung.Text = "🤑 Minuman, untungnya manis!"
		l.untung.TextColor3 = C.hijau
	end
	l.pasaran.Text = (m.Modal and ("Modal Rp" .. m.Modal .. "  ·  ") or "") .. "Harga pasar Rp" .. m.Wajar
end

-- Lembar pengatur harga dibuat sekali; isinya diperbarui di tempat supaya ketukan tidak hilang.
local function buatLembar(layar)
	local l = {}
	l.tirai = buat("TextButton", layar, "TiraiHarga", {Text = "", AutoButtonColor = false, ZIndex = 12,
		BackgroundColor3 = hex("000000"), BackgroundTransparency = 0.45, Visible = false})
	bulat(l.tirai, 44)
	l.tirai.Activated:Connect(tutupLembar)
	l.bingkai = kotak(layar, "LembarHarga", C.putih, 30)
	l.bingkai.ZIndex, l.bingkai.Active, l.bingkai.Visible = 13, true, false
	l.gulir = buat("ScrollingFrame", l.bingkai, "IsiHarga", {
		Active = true, ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.logam, CanvasSize = OFFSET(0,520),
		ElasticBehavior = Enum.ElasticBehavior.Never, Size = UDim2.fromScale(1,1),
	})
	local g = l.gulir
	local function tengah(nama, isi, px, warna, y, tinggi)
		return label(g, nama, isi, px, warna, TEBAL, UKURAN(1,-24,0,tinggi), OFFSET(12,y), Enum.TextXAlignment.Center)
	end
	local function geserMenu(arah)
		local _, i = menuDipilih()
		if not i then return end
		bukaLembar(s.harga[(i - 1 + arah) % #s.harga + 1].Id)
	end
	l.nama = label(g, "Nama", "", 23, C.gelap, TEBAL, UKURAN(1,-132,0,46), OFFSET(66,14), Enum.TextXAlignment.Center)
	l.nama.TextWrapped = true
	local kiri = tetap(tombol(g, "MenuSebelum", "‹", C.kertas, C.tinta, function() geserMenu(-1) end, 30),
		OFFSET(46,46), OFFSET(12,14))
	local kanan = tetap(tombol(g, "MenuSesudah", "›", C.kertas, C.tinta, function() geserMenu(1) end, 30),
		OFFSET(46,46), UKURAN(1,-58,0,14))
	kiri.Sudut.CornerRadius, kanan.Sudut.CornerRadius = UDim.new(1,0), UDim.new(1,0)

	l.lingkar = kotak(g, "Lingkar", C.mint, 52, OFFSET(104,104), UKURAN(0.5,-52,0,66))
	l.cincin = garis(l.lingkar, C.hijau, 0, 4)
	l.gambar = label(l.lingkar, "Gambar", "", 56, C.tinta, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
	l.wajah = label(g, "Wajah", "", 44, C.tinta, TEBAL, OFFSET(56,56), UKURAN(0.5,26,0,126), Enum.TextXAlignment.Center)
	buat("UIScale", l.wajah, "Pantul")
	l.judul = tengah("Reaksi", "", 24, C.hijau, 182, 30)
	l.penjelas = tengah("Penjelas", "", 15, C.abu, 212, 20)

	l.turun = tetap(tombol(g, "Turun", "−", C.merah, C.putih, function()
		local m = menuDipilih()
		if m then aturHarga(m, m.Harga - 1) end
	end, 46), OFFSET(80,80), OFFSET(20,240))
	l.naik = tetap(tombol(g, "Naik", "+", C.hijau, C.putih, function()
		local m = menuDipilih()
		if m then aturHarga(m, m.Harga + 1) end
	end, 46), OFFSET(80,80), UKURAN(1,-100,0,240))
	l.turun.Sudut.CornerRadius, l.naik.Sudut.CornerRadius = UDim.new(1,0), UDim.new(1,0)
	l.harga = tengah("Harga", "", 48, C.tinta, 250, 60)
	l.harga.Size, l.harga.Position = UKURAN(1,-224,0,60), OFFSET(112,250)
	buat("UIScale", l.harga, "Pantul")

	local meter = kotak(g, "Meteran", nil, nil, UKURAN(1,-56,0,18), OFFSET(28,344))
	l.pita = {}
	for i, nama in ipairs({"Murah", "Wajar", "Mahal", "Kemahalan"}) do
		l.pita[i] = kotak(meter, "Pita" .. nama, TINGKAT[nama][4])
	end
	l.jarum = kotak(meter, "Jarum", C.hijau, 15, OFFSET(30,30))
	l.jarum.ZIndex = 3
	garis(l.jarum, C.putih, 0, 4)
	label(g, "Kiri", "murah", 13, C.abu, TEBAL, OFFSET(80,18), OFFSET(28,368))
	label(g, "Kanan", "mahal", 13, C.abu, TEBAL, OFFSET(80,18), UKURAN(1,-108,0,368), Enum.TextXAlignment.Right)

	l.cepat = {}
	for i, d in ipairs({{"Murah", "😍 Murah", TINGKAT.Murah}, {"Pas", "🙂 Pas", TINGKAT.Wajar}, {"Mahal", "💰 Mahal", TINGKAT.Mahal}}) do
		local tb = tetap(tombol(g, "Cepat" .. d[1], d[2], d[3][5], d[3][4], function()
			local m = menuDipilih()
			if not m then return end
			local nilai = {hargaCepat(m)}
			aturHarga(m, nilai[i])
		end, 16), UKURAN(1/3,-14,0,56), UKURAN((i-1)/3, 18 - i*3, 0, 394))
		tb.TextWrapped = true
		l.cepat[i] = {tombol = tb, judul = d[2], tepi = garis(tb, d[3][4], 0, 1)}
	end
	l.untung = tengah("Untung", "", 20, C.hijau, 460, 26)
	l.pasaran = tengah("Pasaran", "", 14, C.abu, 488, 20)
	l.selesai = tetap(tombol(l.bingkai, "SelesaiHarga", "✓ Selesai", C.tinta, C.putih, tutupLembar, 19), OFFSET(200,50))
	l.selesai.Sudut.CornerRadius = UDim.new(0,16)
	s.lembar = l
end

local function ubinMenu(induk, m)
	local t = TINGKAT[tingkat(m)]
	local u = tetap(tombol(induk, "Menu_" .. m.Id, "", C.putih, C.tinta, function() bukaLembar(m.Id) end), OFFSET(160,168))
	u.Sudut.CornerRadius = UDim.new(0,20)
	garis(u, t[4], 0, 3)
	label(u, "Gambar", EMOJI_MENU[m.Id] or "🍽️", 48, C.tinta, TEBAL, UKURAN(1,0,0,56), OFFSET(0,8), Enum.TextXAlignment.Center)
	local nama = label(u, "Nama", m.Nama, 16, C.tinta, TEBAL, UKURAN(1,-10,0,22), OFFSET(5,66), Enum.TextXAlignment.Center)
	nama.TextTruncate = Enum.TextTruncate.AtEnd
	label(u, "Harga", "Rp" .. m.Harga, 30, C.gelap, TEBAL, UKURAN(1,0,0,36), OFFSET(0,90), Enum.TextXAlignment.Center)
	local pita = label(u, "Reaksi", t[1] .. " " .. t[2], 14, t[4], TEBAL, UKURAN(1,-16,0,30), OFFSET(8,130),
		Enum.TextXAlignment.Center)
	pita.BackgroundColor3, pita.BackgroundTransparency = t[5], 0
	bulat(pita, 12)
	if m.Tren and m.Tren ~= 0 then
		local naik = m.Tren > 0
		local tanda = label(u, "Tren", naik and "▲ bahan" or "▼ bahan", 11, C.putih, TEBAL, OFFSET(58,20), UKURAN(1,-62,0,6),
			Enum.TextXAlignment.Center)
		tanda.BackgroundColor3, tanda.BackgroundTransparency = naik and C.merah or C.hijau, 0
		bulat(tanda, 10)
	end
end

local function halamanHarga()
	local k = kolom(s.isi, "Panduan", 6)
	k.BackgroundColor3, k.BackgroundTransparency = BIRU_JUAL, 0
	ruang(k, 14, 12)
	bulat(k, 18)
	teks(k, "Isi", "👆 Ketuk makanan untuk ganti harganya", 18, C.putih, true)
	teks(k, "Legenda", "😍 murah   🙂 pas   😕 mahal   😡 kabur", 15, C.putih, true)
	if s.daftarKabar then
		local naik = {}
		for _, b in ipairs(s.daftarKabar) do
			if b.Persen > 0 then table.insert(naik, (EMOJI[b.Id] or "") .. " " .. b.Nama) end
		end
		if #naik > 0 then
			local p = kartu("BahanNaik", C.pucat)
			teks(p, "Isi", "▲ Lagi mahal di pasar: " .. table.concat(naik, ", "), 15, C.rubi, true)
		end
	end
	if #s.harga == 0 then teks(s.isi, "Kosong", "Memuat harga…", 16, C.abu) end
	for _, jenis in ipairs({{false, "🍽️ Makanan"}, {true, "🥤 Minuman"}}) do
		local rak
		for _, m in ipairs(s.harga) do
			if (m.Minuman == true) == jenis[1] then
				if not rak then
					teks(s.isi, "Kepala" .. (jenis[1] and "Minuman" or "Makanan"), jenis[2], 20, C.gelap, true)
					rak = kotak(s.isi, jenis[1] and "Minuman" or "Makanan")
					rak.AutomaticSize = Enum.AutomaticSize.Y
					buat("UIGridLayout", rak, "Kisi", {SortOrder = Enum.SortOrder.LayoutOrder,
						CellSize = UKURAN(0.5,-6,0,168), CellPadding = OFFSET(12,12)})
					-- Garis tepi kartu tidak boleh terpotong tepi area gulir.
					ruang(rak, 2, 2)
				end
				ubinMenu(rak, m)
			end
		end
	end
end

local HALAMAN = {
	Harga = halamanHarga,
	Beranda = halamanBeranda, Toko = halamanToko,
	Stok = halamanStok, Keranjang = halamanKeranjang, Pesanan = halamanPesanan,
	Review = halamanReview, Akun = halamanAkun,
}
local INDUK = {Keranjang = "Stok"}

-- Kanvas HP 400x820. Bila layar cukup tinggi proporsinya dipertahankan; di layar pendek
-- HP dipendekkan (area gulir), bukan mengecilkan seluruh tulisan.
ukur = function()
	local u = s.aman.AbsoluteSize
	if u.X < 1 or u.Y < 1 then return end
	local tepi = u.Y < 500 and 6 or 20
	local x, y = math.max(1, u.X - 20), math.max(1, u.Y - 2*tepi)
	local skala
	if x >= LEBAR_PENUH*0.8 and y >= TINGGI_PENUH*0.8 then
		skala = math.min(1.15, x/LEBAR_PENUH, y/TINGGI_PENUH)
	else
		skala = math.min(1, x/320, y/330)
	end
	local w = math.min(LEBAR_PENUH, math.floor(x/skala + 0.001))
	local h = math.min(TINGGI_PENUH, math.floor(y/skala + 0.001))
	s.lebar, s.tinggi, s.skala.Scale = w, h, skala
	local pendek = h < 560
	local lw, lh = w - 2*BEZEL, h - 2*BEZEL
	local status, kepala = pendek and 30 or 40, pendek and 46 or 60
	local tinggiNav, ruangBawah = pendek and 60 or 84, pendek and 14 or 22
	local kiri = s.opsi.RataKiri == true and u.X >= 760
	s.panel.AnchorPoint = Vector2.new(kiri and 0 or 0.5, 0.5)
	s.panel.Position = kiri and UKURAN(0,12,0.5,0) or UDim2.fromScale(0.5,0.5)
	s.panel.Size = OFFSET(w,h)
	-- Sudut layar mengikuti tinggi navigasi supaya tidak menyembul ke bingkai.
	local r = tinggiNav/2
	local sudut = UDim.new(0, r)
	s.layar.Sudut.CornerRadius, s.nav.Sudut.CornerRadius = sudut, sudut
	s.tirai.Sudut.CornerRadius, s.laci.Sudut.CornerRadius = sudut, sudut
	s.bodi.Sudut.CornerRadius = UDim.new(0, r+BEZEL)
	s.navAtas.Size = UKURAN(1,0,0,r)

	-- Tombol fisik: volume di kiri, daya di kanan.
	local tt = math.floor(h*0.075)
	s.fisik[1].Position, s.fisik[1].Size = OFFSET(-4, math.floor(h*0.17)), OFFSET(6, tt)
	s.fisik[2].Position, s.fisik[2].Size = OFFSET(-4, math.floor(h*0.27)), OFFSET(6, tt)
	s.fisik[3].Position, s.fisik[3].Size = OFFSET(w-2, math.floor(h*0.22)), OFFSET(6, math.floor(tt*1.6))

	s.status.Size = OFFSET(lw, status)
	local ty = math.floor((status-20)/2) + (pendek and 0 or 1)
	s.jamHP.Position = OFFSET(26, ty)
	s.pulau.Position, s.pulau.Size = UKURAN(0.5,0,0,pendek and 5 or 8), OFFSET(pendek and 76 or 96, pendek and 20 or 26)
	s.indikator.Position = UKURAN(1,-92,0,ty+4)

	s.kepala.Position, s.kepala.Size = OFFSET(0,status), OFFSET(lw,kepala)
	local d = pendek and 34 or 40
	local yk = math.floor((kepala-d)/2)
	s.logo.Position, s.logo.Size = OFFSET(16,yk), OFFSET(d,d)
	s.logoIkon.Position = OFFSET(math.floor((d-22)/2), math.floor((d-22)/2))
	s.merek.TextSize, s.moto.TextSize = pendek and 16 or 19, pendek and 11 or 12
	local diPasok = not DI_LUAR_PASOK[s.halaman]
	local adaMenu = s.halaman ~= "Beranda"
	local sisaJudul = diPasok and d+168 or d+124
	s.merek.Position, s.merek.Size = OFFSET(24+d, yk), OFFSET(lw-sisaJudul, pendek and 19 or 22)
	s.moto.Position, s.moto.Size = OFFSET(24+d, yk+(pendek and 19 or 23)), OFFSET(lw-sisaJudul, pendek and 15 or 17)
	s.lonceng.Visible, s.menuUtama.Visible = diPasok, adaMenu
	s.menuUtama.Position = OFFSET(diPasok and lw-140 or lw-96, math.floor((kepala-38)/2))
	s.lonceng.Position = OFFSET(lw-96, math.floor((kepala-38)/2))
	s.tutup.Position = OFFSET(lw-52, math.floor((kepala-38)/2))
	-- Kabar muncul sebagai notifikasi di atas judul; lonceng dan tombol tutup tetap bebas.
	s.kabarKartu.Position, s.kabarKartu.Size = OFFSET(10,status+2), OFFSET(lw-114, kepala-4)

	local bawah = diPasok and lh - tinggiNav or lh - ruangBawah
	s.nav.Visible = diPasok
	s.nav.Position, s.nav.Size = OFFSET(0,lh-tinggiNav), OFFSET(lw,tinggiNav)
	for i, nama in ipairs(TAB) do
		local t = s.navTombol[nama]
		t.tombol.Position, t.tombol.Size = UKURAN((i-1)/4,0,0,0), UKURAN(0.25,0,0,tinggiNav-ruangBawah)
		t.pil.Size = UDim2.fromScale(1,1)
		local sw, sh, di = pendek and 48 or 58, pendek and 24 or 30, pendek and 18 or 22
		t.sorot.Position, t.sorot.Size = UKURAN(0.5,-sw/2,0,pendek and 3 or 8), OFFSET(sw,sh)
		for _, i2 in ipairs({t.ikon, t.ikonAktif}) do
			i2.Size, i2.Position = OFFSET(di,di), UKURAN(0.5,-di/2,0,pendek and 6 or 12)
		end
		t.label.TextSize = pendek and 11 or 12
		t.label.Position, t.label.Size = OFFSET(0, pendek and 29 or 42), UKURAN(1,0,0,15)
	end
	s.rumah.Position = UKURAN(0.5,0,1,pendek and -4 or -7)
	s.rumah.Size = OFFSET(pendek and 108 or 132, pendek and 4 or 5)

	local awal = status + kepala
	local sub = INDUK[s.halaman] ~= nil
	s.sub.Visible = sub
	if sub then
		s.sub.Position, s.sub.Size = OFFSET(14, awal+4), OFFSET(lw-28, 40)
		s.subJudul.Text = s.halaman
		awal += 46
	end
	if s.dok.Visible then
		local dd = pendek and 40 or 48
		bawah -= dd + 12
		s.dok.Position, s.dok.Size = OFFSET(14, bawah+6), OFFSET(lw-28, dd)
		s.dokIkon.Position = OFFSET(18, math.floor((dd-22)/2))
	end
	s.gulir.Position, s.gulir.Size = OFFSET(0, awal), OFFSET(lw, math.max(1, bawah-awal))

	-- Lembar bawah daftar langganan
	s.tirai.Size = OFFSET(lw, lh)
	local laciAtas = pendek and 24 or math.max(status+30, math.floor(lh*0.24))
	local tinggiLaci = lh - laciAtas
	s.laci.Position, s.laci.Size = OFFSET(0, laciAtas), OFFSET(lw, tinggiLaci)
	s.laciSub.Visible = not pendek
	s.laciJudul.TextSize = pendek and 17 or 20
	s.laciJudul.Position = OFFSET(20, pendek and 16 or 28)
	s.laciSub.Position = OFFSET(20, 56)
	local isiAtas, tombolTinggi = pendek and 46 or 84, pendek and 36 or 48
	s.laciGulir.Position = OFFSET(6, isiAtas)
	s.laciGulir.Size = OFFSET(lw-12, math.max(1, tinggiLaci-isiAtas-tombolTinggi-ruangBawah-12))
	s.laciTutup.Position = UKURAN(0,16,1,-tombolTinggi-ruangBawah-4)
	s.laciTutup.Size = UKURAN(1,-32,0,tombolTinggi)

	-- Lembar pengatur harga
	local l = s.lembar
	l.tirai.Size = OFFSET(lw, lh)
	l.tirai.Sudut.CornerRadius, l.bingkai.Sudut.CornerRadius = sudut, sudut
	local tinggiSelesai = pendek and 36 or 50
	local tinggiLembar = math.min(lh - (pendek and 20 or status+10), 520 + tinggiSelesai + ruangBawah + 14)
	l.bingkai.Position, l.bingkai.Size = OFFSET(0, lh - tinggiLembar), OFFSET(lw, tinggiLembar)
	l.gulir.Size = OFFSET(lw, math.max(1, tinggiLembar - tinggiSelesai - ruangBawah - 12))
	l.selesai.Position = UKURAN(0,16,1,-tinggiSelesai-ruangBawah)
	l.selesai.Size = UKURAN(1,-32,0,tinggiSelesai)

	s.mini.skala.Scale = u.Y < 520 and 0.7 or 1
	if s.opsi.PosisiIkon then
		s.peluncur.Position = s.opsi.PosisiIkon
	elseif UserInputService.TouchEnabled then
		-- Pojok kiri bawah milik joystick: geser ke kanannya.
		s.peluncur.Position = UKURAN(0,160,1, u.X >= 700 and -14 or -82)
	else
		s.peluncur.Position = UKURAN(0,12,1,-14)
	end
end

local function pulihkanGulir()
	local sesi, nomor = s, s.versi
	local tujuan = s.posisi[s.halaman] or 0
	task.defer(function()
		RunService.Heartbeat:Wait()
		if s ~= sesi or nomor ~= s.versi or not s.terbuka then return end
		local maks = math.max(0, s.gulir.AbsoluteCanvasSize.Y - s.gulir.AbsoluteWindowSize.Y)
		s.gulir.CanvasPosition = Vector2.new(0, math.clamp(tujuan,0,maks))
	end)
end

gambar = function()
	if not s.terbuka then return end
	if s.sebelumnya == s.halaman and not s.keAtas then
		s.posisi[s.halaman] = s.gulir.CanvasPosition.Y
	end
	s.keAtas = false
	s.sebelumnya = s.halaman
	s.versi += 1
	local tab = INDUK[s.halaman] or s.halaman
	for nama, o in pairs(s.navTombol) do
		local dipilih = nama == tab
		o.sorot.Visible = dipilih
		o.label.TextColor3 = dipilih and C.hijau or C.abu
		o.label.FontFace = dipilih and TEBAL or SEDANG
		o.ikon.Visible, o.ikonAktif.Visible = not dipilih, dipilih
	end
	table.clear(s.jam)
	table.clear(s.pengatur)
	table.clear(s.kartuStok)
	s.tautan, s.tidakAda, s.kotakCari, s.saldoTeks, s.jamBesar = nil, nil, nil, nil, nil
	table.clear(s.antar)
	local app = s.halaman == "Toko" and {"Lapak Perabot", "Perabot untuk warteg", JINGGA, "🪑"}
		or (s.halaman == "Harga" and {"Harga Jual", "Atur harga menumu", BIRU_JUAL, "🏷️"})
		or (s.halaman == "Beranda" and {"HP Juragan", "Layar utama", C.gelap, "🏠"})
		or {"Pasok W", "Belanja bahan warteg", C.hijau, ""}
	s.merek.Text, s.moto.Text, s.logo.BackgroundColor3, s.logoEmoji.Text = app[1], app[2], app[3], app[4]
	s.logoIkon.Visible = app[4] == ""
	-- Susun di luar pohon UI lalu tukar sekaligus. Hindari menghapus saat tombol ditekan.
	local lama = s.isi
	s.isi = kolom(nil, s.halaman, 12)
	s.isi.Size, s.isi.Position = UKURAN(1,-28,0,0), OFFSET(14,8)
	if s.pesan then
		local k = kartu("Informasi", s.pesan.gagal and C.pucat or C.mint)
		local kiri, kanan = duaKolom(k,40)
		teks(kiri, "Pesan", s.pesan.isi, 15, s.pesan.gagal and C.rubi or C.hijau, true)
		tombol(kanan, "TutupPesan", "×", C.putih, C.hijau, function()
			s.pesan = nil
			jadwalkan()
		end, 20)
	end
	HALAMAN[s.halaman]()
	kotak(s.isi, "JarakAkhir", nil, nil, UKURAN(1,0,0,6))
	s.dok.Visible = false
	perbaruiKeranjang()
	ukur()
	s.isi.Parent = s.gulir
	if lama then lama:Destroy() end
	gambarLaci()
	perbaruiLembar()
	pulihkanGulir()
end

jadwalkan = function()
	if not s.terbuka or s.dijadwalkan then return end
	-- Jangan menggambar ulang selagi pemain mengetik di kotak cari.
	if s.halaman == "Stok" and s.kotakCari and s.kotakCari:IsFocused() then
		s.tertunda = true
		return
	end
	local sesi = s
	sesi.dijadwalkan = true
	task.defer(function()
		if s ~= sesi then return end
		s.dijadwalkan = false
		gambar()
	end)
end

pindah = function(halaman, atas)
	assert(HALAMAN[halaman], "Halaman Pasok W tidak dikenal")
	s.posisi[s.halaman] = s.gulir.CanvasPosition.Y
	s.halaman, s.pesan, s.konfirmasi, s.yakinBeli = halaman, nil, nil, nil
	s.laciTerbuka = false
	s.menuDipilih = nil
	if atas then s.posisi[halaman] = 0 end
	s.keAtas = true
	if s.kotakCari and s.kotakCari:IsFocused() then s.kotakCari:ReleaseFocus() end
	s.kotakCari = nil
	jadwalkan()
end

local function rangka()
	local pg = s.opsi.PlayerGui or Players.LocalPlayer:WaitForChild("PlayerGui")
	s.gui = buat("ScreenGui", pg, s.opsi.NamaGui or "PasokGui", {
		ResetOnSpawn = false, DisplayOrder = s.opsi.DisplayOrder or 40,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, AutoLocalize = false,
	})
	s.aman = kotak(s.gui, "AreaAman", nil, nil, UDim2.fromScale(1,1))
	s.peluncur = ponselMini(function()
		HP.Buka(s.adaPaket and "Pesanan" or "Beranda")
	end)
	s.peluncur.Visible = s.ikonAktif

	s.panel = kotak(s.aman, "PanelHP", nil, nil, OFFSET(LEBAR_PENUH, TINGGI_PENUH))
	s.panel.Visible, s.panel.Active = false, true
	s.skala = buat("UIScale", s.panel, "Skala")
	for i=1,3 do
		local bayang = kotak(s.panel, "Bayangan"..i, hex("000000"), 54+2*i,
			UKURAN(1,4*i,1,4*i), OFFSET(-2*i,-2*i+4))
		bayang.BackgroundTransparency, bayang.ZIndex = 0.84 + i*0.035, 0
	end
	s.fisik = {}
	for i=1,3 do
		s.fisik[i] = kotak(s.panel, "TombolFisik"..i, C.logam, 3)
		s.fisik[i].ZIndex = 0
	end
	local bodi = kotak(s.panel, "Bingkai", C.bodi, 54, UDim2.fromScale(1,1))
	bodi.ZIndex = 1
	garis(bodi, C.logam, 0, 2)
	local layar = kotak(bodi, "Layar", C.kertas, 44, UKURAN(1,-2*BEZEL,1,-2*BEZEL), OFFSET(BEZEL,BEZEL))
	s.bodi, s.layar = bodi, layar

	-- Bar status: jam, lubang kamera, sinyal, wifi, baterai
	s.status = kotak(layar, "BarStatus")
	s.status.ZIndex = 5
	s.jamHP = label(s.status, "Jam", jamGame(), 14, C.tinta, TEBAL, OFFSET(56,20))
	s.pulau = kotak(s.status, "PulauKamera", C.bodi, 13, OFFSET(96,26))
	s.pulau.AnchorPoint = Vector2.new(0.5,0)
	local lensa = kotak(s.pulau, "Lensa", hex("1D2A44"), 6, OFFSET(10,10), UKURAN(1,-22,0.5,-5))
	garis(lensa, hex("23252B"), 0, 2)
	s.indikator = kotak(s.status, "Indikator", nil, nil, OFFSET(70,12))
	for i=1,4 do
		local t = 2 + i*2.5
		kotak(s.indikator, "Sinyal"..i, C.tinta, 1, OFFSET(3,t), OFFSET((i-1)*4.5, 12-t))
	end
	ikon(s.indikator, "wifi", 15, C.tinta, 22, -2)
	local baterai = kotak(s.indikator, "Baterai", nil, nil, OFFSET(23,12), OFFSET(42,0))
	bulat(baterai, 3)
	garis(baterai, C.tinta, 0.55, 1)
	kotak(baterai, "Isi", C.tinta, 2, OFFSET(15,8), OFFSET(2,2))
	kotak(baterai, "Kutub", C.abu, 1, OFFSET(2,4), OFFSET(24,4))

	-- Judul aplikasi
	s.kepala = kotak(layar, "Kepala")
	s.logo = kotak(s.kepala, "Logo", C.hijau, 12, OFFSET(40,40))
	s.logoIkon = ikon(s.logo, "keranjang", 22, C.putih)
	s.logoEmoji = label(s.logo, "Emoji", "", 20, C.putih, TEBAL, UKURAN(1,0,1,0), nil, Enum.TextXAlignment.Center)
	s.merek = label(s.kepala, "Merek", "Pasok W", 19, C.tinta, TEBAL, OFFSET(200,22))
	s.moto = label(s.kepala, "Moto", "Belanja bahan warteg", 12, C.abu, false, OFFSET(200,17))
	s.lonceng = tetap(tombol(s.kepala, "Lonceng", "", C.putih, C.tinta, function() pindah("Pesanan", true) end),
		OFFSET(38,38))
	s.menuUtama = tetap(tombol(s.kepala, "MenuUtama", "🏠", C.putih, C.tinta, function() pindah("Beranda", true) end, 17),
		OFFSET(38,38))
	s.menuUtama.Sudut.CornerRadius = UDim.new(1,0)
	garis(s.menuUtama, C.garis, 0, 1)
	s.lonceng.Sudut.CornerRadius = UDim.new(1,0)
	garis(s.lonceng, C.garis, 0, 1)
	ikon(s.lonceng, "lonceng", 20, C.tinta, 9, 9)
	s.titik = kotak(s.lonceng, "Titik", C.merah, 5, OFFSET(10,10), OFFSET(24,6))
	s.titik.ZIndex, s.titik.Visible = 3, false
	garis(s.titik, C.putih, 0, 2)
	s.tutup = tetap(tombol(s.kepala, "Tutup", "", C.putih, C.tinta, HP.Tutup), OFFSET(38,38))
	s.tutup.Sudut.CornerRadius = UDim.new(1,0)
	garis(s.tutup, C.garis, 0, 1)
	ikon(s.tutup, "tutup", 20, C.tinta, 9, 9)
	s.tutup.Modal = true

	s.kabarKartu = kotak(layar, "Notifikasi", C.putih, 16)
	s.kabarKartu.ZIndex, s.kabarKartu.Visible = 6, false
	garis(s.kabarKartu, C.garis, 0, 1)
	s.kabar = label(s.kabarKartu, "Kabar", "", 12, C.tinta, SEDANG, UKURAN(1,-20,1,-4), OFFSET(10,2))
	s.kabar.TextWrapped, s.kabar.Visible = true, false

	s.sub = kotak(layar, "PanelTerpisah")
	local kembali = tetap(tombol(s.sub, "Kembali", "‹ Kembali", C.putih, C.hijau, function()
		pindah(INDUK[s.halaman] or "Stok", false)
	end, 14), OFFSET(100,36), OFFSET(0,2))
	kembali.Sudut.CornerRadius = UDim.new(1,0)
	garis(kembali, C.garis, 0, 1)
	s.subJudul = label(s.sub, "Judul", "", 18, C.gelap, JUDUL, UKURAN(1,-116,0,40), OFFSET(114,0))
	s.gulir = buat("ScrollingFrame", layar, "Gulir", {
		Active = true, ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.logam, CanvasSize = OFFSET(0,0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
	})
	s.dok = tetap(tombol(layar, "LihatKeranjang", "Lihat keranjang", C.hijau, C.putih,
		function() pindah("Keranjang", true) end, 16), OFFSET(200,48))
	s.dok.Sudut.CornerRadius = UDim.new(0,16)
	s.dokIkon = ikon(s.dok, "keranjang", 22, C.putih)
	s.dok.Visible = false

	-- Navigasi bawah
	s.nav = kotak(layar, "Navigasi", C.putih, 44)
	s.navAtas = kotak(s.nav, "SudutAtas", C.putih, nil, UKURAN(1,0,0,42))
	kotak(s.nav, "GarisAtas", C.garis, nil, UKURAN(1,0,0,1))
	local gambarTab = {Stok="stok", Pesanan="pesanan", Review="review", Akun="akun"}
	for _, nama in ipairs(TAB) do
		local t = buat("TextButton", s.nav, "Tab" .. nama, {Text = "", AutoButtonColor = false, ZIndex = 2})
		t.Activated:Connect(function() pindah(nama, true) end)
		local pil = kotak(t, "Pil")
		local sorot = kotak(pil, "Sorot", C.mint, 15, OFFSET(58,30))
		local biasa = ikon(pil, gambarTab[nama], 22, C.abu)
		local aktifI = ikon(pil, gambarTab[nama], 22, C.hijau)
		aktifI.Name = "IkonAktif"
		local l = label(pil, "Label", nama, 12, C.abu, SEDANG, OFFSET(100,15), nil, Enum.TextXAlignment.Center)
		s.navTombol[nama] = {tombol = t, pil = pil, sorot = sorot, ikon = biasa, ikonAktif = aktifI, label = l}
	end

	-- Lembar bawah daftar langganan
	s.tirai = buat("TextButton", layar, "Tirai", {Text = "", AutoButtonColor = false, ZIndex = 10,
		BackgroundColor3 = hex("000000"), BackgroundTransparency = 0.5, Visible = false})
	bulat(s.tirai, 44)
	s.tirai.Activated:Connect(tutupLaci)
	s.laci = kotak(layar, "Laci", C.kertas, 44)
	s.laci.ZIndex, s.laci.Active, s.laci.Visible = 11, true, false
	s.laciPegangan = kotak(s.laci, "Pegangan", hex("C9CDD3"), 3, OFFSET(44,5), UKURAN(0.5,-22,0,9))
	s.laciJudul = label(s.laci, "Judul", "Daftar Langganan", 20, C.gelap, JUDUL, UKURAN(1,-40,0,26), OFFSET(20,28))
	s.laciSub = label(s.laci, "Penjelas", "", 13, C.abu, false, UKURAN(1,-40,0,18), OFFSET(20,56))
	s.laciGulir = buat("ScrollingFrame", s.laci, "Daftar", {
		Active = true, ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.logam, CanvasSize = OFFSET(0,0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
	})
	susun(s.laciGulir, 8)
	ruang(s.laciGulir, 8, 4)
	s.laciTutup = tetap(tombol(s.laci, "TutupDaftar", "Tutup Daftar", C.tinta, C.putih,
		tutupLaci, 16), OFFSET(200,48))
	s.laciTutup.Sudut.CornerRadius = UDim.new(0,16)

	-- Garis beranda, paling atas seperti HP sungguhan
	s.rumah = kotak(layar, "GarisBeranda", C.bodi, 3, OFFSET(132,5))
	s.rumah.AnchorPoint, s.rumah.ZIndex = Vector2.new(0.5,1), 20
	buatLembar(layar)

	s.aman:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		ukur()
		jadwalkan()
	end)
	ukur()
end

function HP.Init(opsi)
	if s then HP.Hancurkan() end
	opsi = opsi or {}
	local k = opsi.Katalog
	s = {
		opsi = opsi, k = k, pemasok = opsi.Pemasok or "Pasar",
		maks = math.clamp(angka(k and k.MAKS_JUMLAH or opsi.MaksJumlah or 99),1,99),
		terbuka = false, halaman = "Beranda", toko = {}, harga = {}, antar = {}, utang = 0, posisi = {}, versi = 0, nomorKabar = 0, lebar = LEBAR_PENUH,
		ikonAktif = opsi.TampilkanIkon ~= false, saldo = 0, tas = {}, stok = {}, indeks = {},
		pesanan = {}, petaPesanan = {}, tuntas = {}, akun = {}, langganan = {},
		review = {}, bintang = 0, navTombol = {}, pengatur = {}, jam = {}, kartuStok = {}, cari = "", menunggu = {},
	}
	HP.OnCheckout, HP.OnTerimaBarang = opsi.OnCheckout, opsi.OnTerimaBarang
	HP.OnBatalPesanan, HP.OnTampil = opsi.OnBatalPesanan, opsi.OnTampil
	HP.OnBeliPerabot, HP.OnAturPerabot = opsi.OnBeliPerabot, opsi.OnAturPerabot
	HP.OnAturHarga = opsi.OnAturHarga
	rangka()
	local waktu = 0
	s.koneksi = RunService.Heartbeat:Connect(function(dt)
		if not s.terbuka then return end
		waktu += dt
		if waktu < 0.1 then return end
		waktu = 0
		s.jamHP.Text = jamGame()
		perbaruiJam()
	end)
	return HP
end

function HP.Buka(tab)
	assert(s, "Panggil HudHandphone.Init terlebih dahulu.")
	local berubah = not s.terbuka
	local laci = tab == "Langganan"
	if laci then tab = "Stok" end
	s.terbuka, s.panel.Visible, s.peluncur.Visible = true, true, false
	s.jamHP.Text = jamGame()
	pindah(tab or s.halaman, tab ~= nil)
	s.laciTerbuka = laci
	if berubah and HP.OnTampil then HP.OnTampil(true) end
end

function HP.Tutup()
	if not s or not s.terbuka then return end
	if s.kotakCari and s.kotakCari:IsFocused() then s.kotakCari:ReleaseFocus() end
	s.terbuka, s.panel.Visible, s.peluncur.Visible = false, false, s.ikonAktif
	s.konfirmasi, s.pesan, s.laciTerbuka = nil, nil, false
	s.menuDipilih = nil
	s.kabar.Visible, s.kabarKartu.Visible = false, false
	s.tertunda = false
	if HP.OnTampil then HP.OnTampil(false) end
end

function HP.SedangBuka()
	return s ~= nil and s.terbuka
end

function HP.TampilkanIkon(aktif)
	s.ikonAktif = aktif == true
	s.peluncur.Visible = s.ikonAktif and not s.terbuka
end

function HP.Pesan(isi, gagal)
	pesan(isi, gagal)
end

-- Kabar singkat di judul HP, hilang sendiri. Tidak menggulung atau menggeser halaman.
function HP.Kabar(isi, gagal)
	if not s or not s.terbuka then return end
	s.nomorKabar += 1
	local sesi, n = s, s.nomorKabar
	s.kabar.Text = tostring(isi)
	s.kabar.TextColor3 = gagal and C.rubi or C.tinta
	s.kabar.Visible, s.kabarKartu.Visible = true, true
	ukur()
	task.delay(5, function()
		if s ~= sesi or s.nomorKabar ~= n then return end
		s.kabar.Visible, s.kabarKartu.Visible = false, false
	end)
end

function HP.SetSaldo(nilai)
	local v = angka(nilai)
	if s.saldo == v then return end
	s.saldo = v
	if s.saldoTeks then s.saldoTeks.Text = rupiah(v) end
	if s.halaman == "Akun" or s.halaman == "Keranjang" or s.halaman == "Toko" then jadwalkan() end
end

-- SetStok menerima array lengkap. ID tetap memungkinkan keranjang bertahan saat sinkronisasi.
function HP.SetStok(daftar, totalLauk)
	daftar = daftar or {}
	if sama(s.stok,daftar) and s.totalLauk == totalLauk then return end
	local baru, indeks = salin(daftar), {}
	for _, b in ipairs(baru) do
		assert(type(b.Id) == "string" and b.Id ~= "" and not indeks[b.Id], "Id bahan wajib unik.")
		assert(type(b.Nama) == "string" and type(b.Harga) == "number" and b.Harga >= 0, "Bahan tidak lengkap.")
		indeks[b.Id] = b
	end
	for id in pairs(s.tas) do
		if not indeks[id] then s.tas[id], s.konfirmasi = nil, nil end
	end
	s.stok, s.indeks, s.totalLauk = baru, indeks, totalLauk
	perbaruiIkon()
	if s.halaman == "Stok" or s.halaman == "Keranjang" or s.halaman == "Pesanan" then jadwalkan() end
end

function HP.SetPesanan(daftar)
	daftar = daftar or {}
	local baru, indeks = salin(daftar), {}
	for _, o in ipairs(baru) do
		assert(type(o.Id) == "string" and o.Id ~= "" and not indeks[o.Id], "Id pesanan wajib unik.")
		if o.Status == "Kurir berangkat" then o.Status = "Berangkat" end
		if o.Status == "Kurir sampai" then o.Status = "Sampai" end
		indeks[o.Id] = o
	end
	if sama(s.pesanan, baru) then return end
	for id in pairs(s.tuntas) do
		local a, b = indeks[id], s.petaPesanan[id]
		if not a or not b or a.Status ~= b.Status then s.tuntas[id] = nil end
	end
	s.pesanan, s.petaPesanan = baru, indeks
	perbaruiIkon()
	if s.halaman == "Pesanan" or s.halaman == "Keranjang" then jadwalkan() end
end

function HP.SetReview(daftar, rating)
	daftar = daftar or {}
	if sama(s.review,daftar) and rating == s.rating then return end
	s.review, s.rating = salin(daftar), rating
	if s.halaman == "Review" then jadwalkan() end
end

function HP.SetAkun(data)
	local a = table.clone(data or {})
	if a.Uang ~= nil then HP.SetSaldo(a.Uang) a.Uang = nil end
	if sama(s.akun,a) then return end
	s.akun = salin(a)
	if s.halaman == "Akun" then jadwalkan() end
end

function HP.SetLangganan(daftar)
	daftar = daftar or {}
	if sama(s.langganan,daftar) then return end
	s.langganan = salin(daftar)
	if s.halaman == "Stok" then jadwalkan() end
	if s.laciTerbuka then gambarLaci() end
end

-- Harga jual per menu: {Id, Nama, Harga, Wajar, Min, Max, Modal, Tingkat, Ambang, Tren, Minuman}.
-- kabar = perubahan harga bahan hari ini: {Id, Nama, Persen (+ naik, - turun)}.
function HP.SetHarga(daftar, kabar, hari)
	s.hariPasar = hari
	local baru = salin(daftar or {})
	-- Selagi ketukan harga belum dijawab server, angka di layar tidak boleh mundur.
	local layar = {}
	for _, m in ipairs(s.harga) do layar[m.Id] = m.Harga end
	for _, m in ipairs(baru) do
		if (s.menunggu[m.Id] or 0) > 0 and layar[m.Id] then m.Harga = layar[m.Id] end
	end
	if sama(s.harga, baru) and sama(s.daftarKabar, kabar) then return end
	s.harga, s.daftarKabar = baru, salin(kabar)
	perbaruiLembar()
	if s.halaman == "Harga" or s.halaman == "Beranda" then jadwalkan() end
end

-- Daftar barang Lapak Perabot: {Id, Nama, Harga, Efek, Ikon, Status = "Jual"|"Diantar"|"Kardus"|"Terpasang", Sisa}.
function HP.SetToko(daftar, utang)
	utang = angka(utang)
	local beda = utang ~= s.utang or #(daftar or {}) ~= #s.toko
	for i, b in ipairs(daftar or {}) do
		local lama = s.toko[i]
		-- Sisa detik dihitung sendiri oleh HP; bukan alasan menggambar ulang.
		if not beda and (lama.Id ~= b.Id or lama.Status ~= b.Status or lama.Harga ~= b.Harga) then beda = true end
	end
	s.toko, s.utang = salin(daftar or {}), utang
	if beda and (s.halaman == "Toko" or s.halaman == "Beranda") then jadwalkan() end
end

function HP.Hancurkan()
	if not s then return end
	HP.Tutup()
	s.koneksi:Disconnect()
	s.gui:Destroy()
	s = nil
	HP.OnTampil, HP.OnCheckout, HP.OnTerimaBarang, HP.OnBatalPesanan, HP.OnAturPerabot = nil, nil, nil, nil, nil
	HP.OnAturHarga = nil
end

return HP
