--!nonstrict
-- Pasok W | Juragan Warteg & Kos | ModuleScript klien
-- Satu instans per pemain. Panggil dengan titik, misalnya HP.Buka("Stok").
-- UI ini tidak memotong saldo atau menambah stok. Sumber data tetap server.
-- Tata letak mengikuti mockup-ui-handphone-480x820 (panel 464x804 di kanvas itu).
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
	hijau = hex("145643"), gelap = hex("0D3D2F"), krem = hex("FFF0CB"),
	merah = hex("D83A2C"), madu = hex("E59A50"), tinta = hex("26211C"),
	abu = hex("6B6F69"), kertas = hex("FAF6E8"), putih = hex("FFFFFF"),
	garis = hex("F1DFAE"), mint = hex("E4F2E8"), pucat = hex("FCE5DF"),
	rubi = hex("A92E22"), emas = hex("A85B0A"), redup = hex("DCE4DF"),
	gading = hex("FFFCF2"), coklat = hex("3E2718"),
}
local FONT, SEDANG, TEBAL, JUDUL = F.Isi, F.Sedang, F.Tebal, F.Judul
local OFFSET, UKURAN = UDim2.fromOffset, UDim2.new
local TAB = {"Stok", "Pesanan", "Review", "Akun"}
local LEBAR_PENUH, TINGGI_PENUH = 464, 804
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
	garis(o, C.garis, 0, 2)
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

-- Gambar opsional dari opsi.Gambar. Selama belum ada/termuat, bentuk dari Frame tetap terlihat.
local function pasangGambar(induk, kunci, saatMuat, irisan, skalaIris)
	local id = tostring(s.opsi.Gambar and s.opsi.Gambar[kunci] or "")
	local angkaId = id:match("^rbxassetid://(%d+)$") or id:match("^(%d+)$")
	if not angkaId or angkaId == "0" then return end
	local g = buat("ImageLabel", induk, "Gambar", {
		Image = "rbxassetid://" .. angkaId, Size = UDim2.fromScale(1,1), ZIndex = 0,
		ScaleType = irisan and Enum.ScaleType.Slice or Enum.ScaleType.Fit,
	})
	if irisan then g.SliceCenter, g.SliceScale = irisan, skalaIris or 1 end
	local sudah = false
	local function cek()
		if not sudah and g.IsLoaded then
			sudah = true
			if saatMuat then saatMuat(g) end
		end
	end
	cek()
	if not sudah then
		-- IsLoaded tidak selalu memicu sinyal perubahan, jadi ditengok berkala.
		task.spawn(function()
			while not sudah and g.Parent do
				task.wait(0.2)
				cek()
			end
		end)
	end
	return g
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

-- Tombol berukuran tetap dengan latar gambar (bila ada); teksnya label di atas gambar.
local function tombolGambar(o, kunci, tinggi)
	local muka = label(o, "TeksTombol", o.Text, o.TextSize, o.TextColor3, o.FontFace,
		UDim2.fromScale(1,1), nil, Enum.TextXAlignment.Center)
	muka.ZIndex, muka.Visible = 2, false
	o:GetPropertyChangedSignal("Text"):Connect(function() muka.Text = o.Text end)
	pasangGambar(o, kunci, function()
		o.BackgroundTransparency, o.TextTransparency, muka.Visible = 1, 1, true
	end, Rect.new(40,30,360,64), tinggi / 94)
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

-- ===== Ikon (digambar dalam kotak 44x44; diganti gambar asset bila termuat) =====
local function ikon(induk, jenis, ukuran, warna, aksen, kunci)
	local wadah = kotak(induk, "Ikon_" .. jenis, nil, nil, OFFSET(ukuran, ukuran))
	local g = kotak(wadah, "Bentuk", nil, nil, OFFSET(44,44), UDim2.fromScale(0.5,0.5))
	g.AnchorPoint = Vector2.new(0.5,0.5) -- UIScale mengecil ke tengah
	buat("UIScale", g, "Skala", {Scale = ukuran/44})
	local function blok(x, y, w, h, c, r)
		return kotak(g, "Blok", c, r, OFFSET(w,h), OFFSET(x,y))
	end
	local function cincin(x, y, d, c, tebal)
		local o = blok(x, y, d, d, nil, d/2)
		garis(o, c, 0, tebal)
		return o
	end
	if jenis == "stok" then
		blok(6,14,32,24,warna,4) blok(4,9,36,9,warna,3) blok(19,9,6,17,aksen,1)
	elseif jenis == "pesanan" then
		blok(9,7,26,33,warna,5) blok(15,3,14,9,aksen,3)
		for i=0,2 do blok(14,18+i*7,16,3,C.putih,1) end
	elseif jenis == "review" then
		local t = label(g, "Bintang", "★", 44, warna, true, OFFSET(44,44), nil, Enum.TextXAlignment.Center)
		t.TextStrokeColor3, t.TextStrokeTransparency = aksen, 0.4
	elseif jenis == "akun" then
		blok(14,4,16,16,warna,8) blok(7,23,30,17,warna,10) blok(19,26,6,6,aksen,3)
	elseif jenis == "uang" then
		blok(1,10,42,24,warna,4) blok(14,14,16,16,aksen,8)
		blok(6,20,4,4,aksen,2) blok(34,20,4,4,aksen,2)
	elseif jenis == "langganan" then
		blok(9,7,15,15,warna,8) blok(3,25,28,15,warna,9)
		local t = label(g, "Bintang", "★", 22, aksen, true, OFFSET(22,22), OFFSET(23,3), Enum.TextXAlignment.Center)
		t.TextStrokeTransparency = 1
		blok(29,30,13,3,aksen,1) blok(29,36,13,3,aksen,1)
	elseif jenis == "cari" then
		cincin(8,8,20,warna,4)
		local gagang = blok(25,28,15,5,aksen,2)
		gagang.Rotation = 45
	elseif jenis == "lonceng" then
		blok(12,9,20,24,warna,10) blok(8,27,28,7,warna,3) blok(18,35,8,6,aksen,3) blok(20,5,4,6,warna,2)
	end
	local gambarIkon = pasangGambar(wadah, kunci or jenis, function() g.Visible = false end)
	if gambarIkon then -- berkas ikon punya tepi kosong, jadi dibesarkan sedikit
		gambarIkon.Size, gambarIkon.Position = UDim2.fromScale(1.3,1.3), UDim2.fromScale(-0.15,-0.15)
	end
	return wadah
end

local function namaNetral(nama)
	local nilai = tostring(nama or ""):match("^%s*(.-)%s*$")
	return nilai ~= "" and nilai or "Pelanggan"
end

local function identitas(induk, nama, id)
	local baris = kotak(induk, "Identitas", nil, nil, UKURAN(1,0,0,36))
	baris.AutomaticSize = Enum.AutomaticSize.Y
	local wadah = kotak(baris, "Foto", C.krem, 18, OFFSET(36,36))
	garis(wadah, C.hijau, 0, 2)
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
	if s.k then return s.k.hitung(table.clone(s.tas), s.pemasok) end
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
	local o = kotak(induk, "Jumlah", nil, nil, UKURAN(1,0,0,40))
	local kurang = tetap(tombol(o, "Kurang", "−", C.mint, C.hijau, function() ubah(id,-1) end, 22),
		OFFSET(36,40))
	local tambah = tetap(tombol(o, "Tambah", "+", C.hijau, C.putih, function() ubah(id,1) end, 22),
		OFFSET(36,40), UKURAN(1,-36,0,0))
	local nilai = label(o, "Nilai", "0", 17, C.tinta, true, UKURAN(1,-72,0,40),
		OFFSET(36,0), Enum.TextXAlignment.Center)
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
	s.peluncur.Text = sampai > 0 and ("Paket · " .. sampai) or (rendah > 0 and ("Stok · " .. rendah) or "Stok")
	s.peluncur.BackgroundColor3 = sampai > 0 and C.krem or C.hijau
	s.peluncur.TextColor3 = sampai > 0 and C.gelap or C.krem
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
	local k = kotak(s.isi, "KartuSaldo", C.putih, 18, UKURAN(1,0,0,68))
	garis(k, C.garis, 0, 2)
	ikon(k, "uang", 54, C.hijau, C.krem).Position = OFFSET(14,7)
	label(k, "Judul", "Saldo Juragan", 15, C.abu, false, UKURAN(1,-94,0,20), OFFSET(84,9))
	s.saldoTeks = label(k, "Saldo", rupiah(s.saldo), 27, C.gelap, TEBAL, UKURAN(1,-94,0,32), OFFSET(84,28))
end

local function tombolLangganan()
	local t = tetap(tombol(s.isi, "BukaLangganan", "", C.merah, C.krem, function()
		s.laciTerbuka = true
		gambarLaci()
	end), UKURAN(1,0,0,58))
	bulat(t, 18)
	pasangGambar(t, "tombolMerah", function() t.BackgroundTransparency = 1 end, Rect.new(40,30,360,64), 58/94)
	local i = ikon(t, "langganan", 42, C.hijau, C.krem)
	i.BackgroundColor3, i.BackgroundTransparency = C.krem, 0
	bulat(i, 12)
	i.Position = OFFSET(14,8)
	label(t, "Judul", "Daftar Langganan", 21, C.krem, JUDUL, UKURAN(1,-100,0,26), OFFSET(68,6)).ZIndex = 2
	label(t, "Jumlah", #s.langganan .. " orang favorit", 13, C.krem, false,
		UKURAN(1,-100,0,18), OFFSET(68,33)).ZIndex = 2
	label(t, "Panah", "›", 30, C.krem, TEBAL, OFFSET(24,58), UKURAN(1,-34,0,-2),
		Enum.TextXAlignment.Center).ZIndex = 2
end

local function kotakCari()
	local k = kotak(s.isi, "KotakCari", C.putih, 16, UKURAN(1,0,0,46))
	garis(k, C.garis, 0, 2)
	ikon(k, "cari", 30, C.hijau, C.merah).Position = OFFSET(14,8)
	local t = buat("TextBox", k, "Cari", {
		Text = s.cari, PlaceholderText = "Cari bahan...", PlaceholderColor3 = C.abu,
		TextColor3 = C.tinta, FontFace = FONT, TextSize = 16, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, Size = UKURAN(1,-70,1,0), Position = OFFSET(58,0),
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

local function kartuBahan(b, faktor)
	local rendah = stokRendah(b)
	local k = kotak(s.isi, "Bahan_" .. b.Id, C.putih, 14)
	k.AutomaticSize = Enum.AutomaticSize.Y
	local bingkai = garis(k, C.garis, 0, 2)
	buat("UISizeConstraint", k, "Batas", {MinSize = Vector2.new(0,76)})
	buat("UIPadding", k, "Ruang", {PaddingBottom = UDim.new(0,9)})
	local aksen = kotak(k, "Aksen", rendah and C.merah or C.hijau, 6, UKURAN(0,11,1,9))
	-- Kartu asset (hijau/merah di tepi kiri) menggantikan bentuk dari Frame bila termuat.
	local latar = pasangGambar(k, rendah and "kartuRendah" or "kartuStok", function()
		k.BackgroundTransparency, bingkai.Transparency, aksen.Visible = 1, 1, false
	end, Rect.new(40,30,376,74), 0.5)
	if latar then latar.Size = UKURAN(1,0,1,9) end
	local kiri = kolom(k, "Keterangan", 4)
	kiri.Position, kiri.Size = OFFSET(26,9), UKURAN(1,-164,0,0)
	teks(kiri, "Nama", b.Nama, 19, C.tinta, true)
	teks(kiri, "Stok", b.StokTeks or (b.Jumlah ~= nil and ("Stok " .. b.Jumlah) or "Stok belum tersedia"),
		15, rendah and C.merah or C.abu, rendah)
	if rendah then
		local l = lencana(kiri, b.Jumlah == 0 and "HABIS" or "STOK RENDAH", C.merah, C.putih)
		l.Size = OFFSET(116,24)
	end
	local info = b.Info or b.Keterangan or b.Satuan
	if info then teks(kiri, "Info", info, 13, C.abu) end
	if b.Mentah then teks(kiri, "Mentah", b.Mentah, 13, C.hijau, true) end

	local harga = math.floor(b.Harga * faktor + 0.5)
	label(k, "Harga", rupiah(harga), 19, C.gelap, TEBAL, OFFSET(120,24), UKURAN(1,-132,0,9),
		Enum.TextXAlignment.Right)
	local pesanT = tombolGambar(tetap(tombol(k, "Pesan", "+ Pesan", C.hijau, C.krem,
		function() ubah(b.Id, 1) end, 15), OFFSET(88,30), UKURAN(1,-100,0,37)), "tombolHijau", 30)
	bulat(pesanT, 15)
	local langkah = kotak(k, "Langkah", nil, nil, OFFSET(120,32), UKURAN(1,-132,0,36))
	local kurang = tetap(tombol(langkah, "Kurang", "−", C.mint, C.hijau, function() ubah(b.Id,-1) end, 20), OFFSET(36,32))
	local tambah = tetap(tombol(langkah, "Tambah", "+", C.hijau, C.krem, function() ubah(b.Id,1) end, 20),
		OFFSET(36,32), UKURAN(1,-36,0,0))
	local nilai = label(langkah, "Nilai", "0", 16, C.tinta, true, UKURAN(1,-72,1,0), OFFSET(36,0),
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
	label(baris, "Judul", "Stok Bahan", 21, C.gelap, JUDUL, UKURAN(1,-140,1,0))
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

perbaruiJam = function()
	if not s.terbuka or s.halaman ~= "Pesanan" then return end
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
	local bingkai = garis(k, C.garis, 0, 2)
	buat("UIPadding", k, "Ruang", {PaddingBottom = UDim.new(0,10)})
	local latar = pasangGambar(k, "kartuLangganan", function()
		k.BackgroundTransparency, bingkai.Transparency = 1, 1
	end, Rect.new(40,30,376,74), 0.5)
	if latar then latar.Size = UKURAN(1,0,1,10) end
	local foto = kotak(k, "Foto", C.krem, 28, OFFSET(56,56), OFFSET(14,14))
	garis(foto, C.hijau, 0, 3)
	local nama = namaNetral(o.Nama)
	-- Inisial dari nama, bukan dari sapaan (Bu Sari -> S).
	local inti = nama:match("%s(%S+)$") or nama
	local awal = label(foto, "Inisial", string.upper(inti:sub(1,1)), 28, C.hijau, JUDUL,
		UDim2.fromScale(1,1), nil, Enum.TextXAlignment.Center)
	local angkaId = tostring(o.Gambar or ""):match("^rbxassetid://(%d+)$")
	if angkaId then
		local g = buat("ImageLabel", foto, "Gambar", {Image = o.Gambar, Size = UDim2.fromScale(1,1),
			ScaleType = Enum.ScaleType.Crop, ZIndex = 2})
		bulat(g, 28)
		g:GetPropertyChangedSignal("IsLoaded"):Connect(function() awal.Visible = not g.IsLoaded end)
	end
	local isi = kolom(k, "Keterangan", 3)
	isi.Position, isi.Size = OFFSET(82,10), UKURAN(1,-94,0,0)
	local baris = kotak(isi, "BarisNama", nil, nil, UKURAN(1,0,0,0))
	baris.AutomaticSize = Enum.AutomaticSize.Y
	local n = angka(o.Kunjungan)
	local kunjungan = label(baris, "Kunjungan", n > 0 and ("Kunjungan ke-" .. n) or "Belum pernah",
		13, C.hijau, SEDANG, OFFSET(104,22), UKURAN(1,-104,0,0), Enum.TextXAlignment.Right)
	local namaL = teks(baris, "Nama", nama, 19, C.tinta, true)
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

local HALAMAN = {
	Stok = halamanStok, Keranjang = halamanKeranjang, Pesanan = halamanPesanan,
	Review = halamanReview, Akun = halamanAkun,
}
local INDUK = {Keranjang = "Stok"}

-- Kanvas 464x804. Di layar kecil lebar/tinggi panel dipendekkan (area gulir),
-- bukan mengecilkan seluruh tulisan.
ukur = function()
	local u = s.aman.AbsoluteSize
	if u.X < 1 or u.Y < 1 then return end
	local tepi = u.Y < 500 and 6 or 24
	local x, y = math.max(1, u.X - 20), math.max(1, u.Y - 2*tepi)
	local skala
	if x >= LEBAR_PENUH and y >= TINGGI_PENUH then
		skala = math.min(1.2, x/LEBAR_PENUH, y/TINGGI_PENUH)
	else
		skala = math.min(1, x/320, y/330)
	end
	local w = math.min(LEBAR_PENUH, math.floor(x/skala + 0.001))
	local h = math.min(TINGGI_PENUH, math.floor(y/skala + 0.001))
	s.lebar, s.tinggi, s.skala.Scale = w, h, skala
	local pendek = h < 560
	local atas, tinggiNav = pendek and 56 or 132, pendek and 58 or 96
	local kiri = s.opsi.RataKiri == true and u.X >= 760
	s.panel.AnchorPoint = Vector2.new(kiri and 0 or 0.5, 0.5)
	s.panel.Position = kiri and UKURAN(0,10,0.5,0) or UDim2.fromScale(0.5,0.5)
	s.panel.Size = OFFSET(w,h)

	s.merek.TextSize = pendek and 24 or 34
	s.merek.Position, s.merek.Size = OFFSET(24, pendek and 10 or 26), OFFSET(w-130, pendek and 32 or 42)
	-- Kabar server menggantikan moto (atau judul di layar pendek), jadi isi halaman tidak bergeser.
	local adaKabar = s.kabar.Visible
	s.moto.Visible = not pendek and not adaKabar
	s.merek.Visible = not (pendek and adaKabar)
	s.kabar.Position = OFFSET(24, pendek and 4 or 70)
	s.kabar.Size = OFFSET(pendek and w-140 or w-48, pendek and 48 or 52)
	local tombolAtas = pendek and 8 or 20
	s.lonceng.Position = OFFSET(w-108, tombolAtas)
	s.tutup.Position = OFFSET(w-54, tombolAtas)
	s.garisKayu.Position, s.garisKayu.Size = OFFSET(0, atas-6), OFFSET(w, 6)
	s.kepala.Position, s.kepala.Size = OFFSET(0, 0), OFFSET(w, atas)

	local bawah = h - tinggiNav - 4
	s.kertas.Position, s.kertas.Size = OFFSET(4, atas), OFFSET(w-8, h-atas-4)
	s.nav.Position, s.nav.Size = OFFSET(4, bawah), OFFSET(w-8, tinggiNav)
	for i, nama in ipairs(TAB) do
		local t = s.navTombol[nama]
		t.tombol.Position, t.tombol.Size = UKURAN((i-1)/4,0,0,0), UKURAN(0.25,0,1,0)
		local pw, ph = math.min(pendek and 84 or 100, (w-8)/4 - 6), pendek and 50 or 68
		t.pil.Position, t.pil.Size = UKURAN(0.5,-pw/2,0.5,-ph/2), OFFSET(pw,ph)
		local d = pendek and 24 or 36
		for _, i2 in ipairs({t.ikon, t.ikonAktif}) do
			i2.Position = OFFSET(math.floor(pw/2 - (pendek and 12 or 18)), pendek and 4 or 7)
			i2.Skala.Scale = d / 36
		end
		t.label.TextSize = pendek and 13 or 15
		t.label.Position, t.label.Size = OFFSET(0, ph-(pendek and 20 or 24)), OFFSET(pw, 18)
	end

	local awal = atas
	local sub = INDUK[s.halaman] ~= nil
	s.sub.Visible = sub
	if sub then
		s.sub.Position, s.sub.Size = OFFSET(20, awal+8), OFFSET(w-40, 40)
		s.subJudul.Text = s.halaman
		awal += 50
	end
	if s.dok.Visible then
		local d = pendek and 40 or 48
		bawah -= d + 8
		s.dok.Position, s.dok.Size = OFFSET(20, bawah+4), OFFSET(w-40, d)
	end
	s.gulir.Position, s.gulir.Size = OFFSET(4, awal), OFFSET(w-8, math.max(1, bawah-awal))

	s.tirai.Size = OFFSET(w, h)
	local laciAtas = pendek and 8 or math.max(atas+8, math.min(202, h-420))
	local laciBawah = pendek and h-8 or h-22
	s.laci.Position, s.laci.Size = OFFSET(12, laciAtas), OFFSET(w-24, laciBawah-laciAtas)
	s.laciPegangan.Visible, s.laciSub.Visible = not pendek, not pendek
	s.laciJudul.TextSize = pendek and 21 or 26
	s.laciJudul.Position = OFFSET(22, pendek and 10 or 26)
	local isiAtas, tombolTinggi = pendek and 46 or 92, pendek and 40 or 48
	s.laciGulir.Position = OFFSET(14, isiAtas)
	s.laciGulir.Size = OFFSET(w-52, math.max(1, laciBawah-laciAtas-isiAtas-tombolTinggi-22))
	s.laciTutup.Position, s.laciTutup.Size = UKURAN(0,20,1,-tombolTinggi-12), UKURAN(1,-40,0,tombolTinggi)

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
		if o.latar then o.latar.Visible = dipilih end
		o.pil.BackgroundTransparency = (dipilih and not (o.latar and o.latar.IsLoaded)) and 0 or 1
		o.label.TextColor3 = dipilih and C.krem or C.abu
		o.ikon.Visible, o.ikonAktif.Visible = not dipilih, dipilih
	end
	table.clear(s.jam)
	table.clear(s.pengatur)
	table.clear(s.kartuStok)
	s.tautan, s.tidakAda, s.kotakCari, s.saldoTeks = nil, nil, nil, nil
	-- Susun di luar pohon UI lalu tukar sekaligus. Hindari menghapus saat tombol ditekan.
	local lama = s.isi
	s.isi = kolom(nil, s.halaman, 12)
	s.isi.Size, s.isi.Position = UKURAN(1,-32,0,0), OFFSET(16,14)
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
	s.halaman, s.pesan, s.konfirmasi = halaman, nil, nil
	s.laciTerbuka = false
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
	s.peluncur = tetap(tombol(s.aman, "BukaHP", "Stok", C.hijau, C.krem, function()
		HP.Buka(s.adaPaket and "Pesanan" or "Stok")
	end, 18), OFFSET(104,48))
	s.peluncur.AnchorPoint = Vector2.new(0,1)
	s.peluncur.Visible = s.ikonAktif
	garis(s.peluncur, C.krem, 0.2, 2)

	s.panel = kotak(s.aman, "PanelHP", nil, nil, OFFSET(LEBAR_PENUH, TINGGI_PENUH))
	s.panel.Visible, s.panel.Active = false, true
	s.skala = buat("UIScale", s.panel, "Skala")
	for i=1,3 do
		local bayang = kotak(s.panel, "Bayangan"..i, hex("000000"), 42,
			UKURAN(1,4*i,1,4*i), OFFSET(-2*i,-2*i+3))
		bayang.BackgroundTransparency, bayang.ZIndex = 0.86 + i*0.03, 0
	end
	local bingkai = kotak(s.panel, "Bingkai", C.hijau, 40, UDim2.fromScale(1,1))
	bingkai.ZIndex = 1
	s.kertas = kotak(bingkai, "Kertas", C.kertas, 36)
	kotak(s.kertas, "SudutAtas", C.kertas, nil, UKURAN(1,0,0,40))
	s.garisKayu = kotak(bingkai, "GarisKayu", C.madu)
	s.garisKayu.ZIndex = 2
	s.kepala = kotak(bingkai, "Kepala")
	s.kepala.ZIndex = 0
	pasangGambar(s.kepala, "header", function() s.garisKayu.BackgroundTransparency = 1 end,
		Rect.new(30,30,450,100), 1.6)
	s.merek = label(bingkai, "Merek", "Pasok W", 34, C.krem, JUDUL, OFFSET(240,42))
	s.moto = label(bingkai, "Moto", "Belanja bahan warteg", 15, C.krem, false, OFFSET(300,22), OFFSET(24,72))
	s.kabar = label(bingkai, "Kabar", "", 14, C.krem, SEDANG, OFFSET(300,52), OFFSET(24,70))
	s.kabar.TextWrapped, s.kabar.Visible = true, false
	s.lonceng = tetap(tombol(bingkai, "Lonceng", "", C.hijau, C.krem, function() pindah("Pesanan", true) end),
		OFFSET(40,40))
	s.lonceng.BackgroundTransparency = 1
	ikon(s.lonceng, "lonceng", 40, C.madu, C.merah)
	s.titik = kotak(s.lonceng, "Titik", C.merah, 6, OFFSET(12,12), UKURAN(1,-12,0,2))
	s.titik.ZIndex, s.titik.Visible = 3, false
	garis(s.titik, C.krem, 0, 2)
	s.tutup = tetap(tombol(bingkai, "Tutup", "×", C.merah, C.krem, HP.Tutup, 26), OFFSET(36,36))
	bulat(s.tutup, 18)
	s.tutup.Modal = true
	pasangGambar(s.tutup, "tutup", function()
		s.tutup.BackgroundTransparency, s.tutup.TextTransparency = 1, 1
	end)

	s.sub = kotak(bingkai, "PanelTerpisah")
	tetap(tombol(s.sub, "Kembali", "‹ Kembali", C.mint, C.hijau, function()
		pindah(INDUK[s.halaman] or "Stok", false)
	end, 15), OFFSET(104,40))
	s.subJudul = label(s.sub, "Judul", "", 20, C.gelap, JUDUL, UKURAN(1,-116,0,40), OFFSET(116,0))
	s.gulir = buat("ScrollingFrame", bingkai, "Gulir", {
		Active = true, ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.madu, CanvasSize = OFFSET(0,0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
	})
	s.dok = tombolGambar(tetap(tombol(bingkai, "LihatKeranjang", "Lihat keranjang", C.hijau, C.krem,
		function() pindah("Keranjang", true) end, 18), OFFSET(200,48)), "tombolHijau", 48)
	s.dok.Visible = false

	s.nav = kotak(bingkai, "Navigasi", C.gading, 36)
	kotak(s.nav, "SudutAtas", C.gading, nil, UKURAN(1,0,0,40))
	kotak(s.nav, "GarisAtas", C.garis, nil, UKURAN(1,0,0,2))
	local gambarTab = {Stok="stok", Pesanan="pesanan", Review="review", Akun="akun"}
	for _, nama in ipairs(TAB) do
		local t = buat("TextButton", s.nav, "Tab" .. nama, {Text = "", AutoButtonColor = false, ZIndex = 2})
		t.Activated:Connect(function() pindah(nama, true) end)
		local pil = kotak(t, "Pil", C.hijau, 18)
		local latar
		latar = pasangGambar(pil, "tabAktif", function(g)
			if g.Visible then pil.BackgroundTransparency = 1 end
		end, Rect.new(30,30,82,54), 0.7)
		local jenis = gambarTab[nama]
		local biasa = ikon(pil, jenis, 36, C.hijau, C.madu, jenis)
		local aktifI = ikon(pil, jenis, 36, C.krem, C.madu, jenis .. "Krem")
		for _, i2 in ipairs({biasa, aktifI}) do
			buat("UIScale", i2, "Skala")
		end
		local l = label(pil, "Label", nama, 15, C.abu, TEBAL, OFFSET(100,18), nil, Enum.TextXAlignment.Center)
		s.navTombol[nama] = {tombol = t, pil = pil, latar = latar, ikon = biasa, ikonAktif = aktifI, label = l}
	end

	s.tirai = buat("TextButton", s.panel, "Tirai", {Text = "", AutoButtonColor = false, ZIndex = 10,
		BackgroundColor3 = hex("000000"), BackgroundTransparency = 0.55, Visible = false})
	bulat(s.tirai, 40)
	s.tirai.Activated:Connect(tutupLaci)
	s.laci = kotak(s.panel, "Laci", C.kertas, 32)
	s.laci.ZIndex, s.laci.Active, s.laci.Visible = 11, true, false
	local garisLaci = garis(s.laci, C.hijau, 0, 4)
	s.laciPegangan = kotak(s.laci, "Pegangan", C.garis, 5, OFFSET(80,10), UKURAN(0.5,-40,0,10))
	-- Gambar drawer sudah membawa bingkai dan pegangan; skala 0.6 supaya tidak menabrak judul.
	pasangGambar(s.laci, "laci", function()
		s.laci.BackgroundTransparency, garisLaci.Transparency, s.laciPegangan.BackgroundTransparency = 1, 1, 1
	end, Rect.new(40,40,400,520), 0.6)
	s.laciJudul = label(s.laci, "Judul", "Daftar Langganan", 26, C.gelap, JUDUL, UKURAN(1,-44,0,32), OFFSET(22,26))
	s.laciSub = label(s.laci, "Penjelas", "", 14, C.abu, false, UKURAN(1,-44,0,20), OFFSET(22,62))
	s.laciGulir = buat("ScrollingFrame", s.laci, "Daftar", {
		Active = true, ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.madu, CanvasSize = OFFSET(0,0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
	})
	susun(s.laciGulir, 10)
	ruang(s.laciGulir, 8, 4)
	s.laciTutup = tombolGambar(tetap(tombol(s.laci, "TutupDaftar", "Tutup Daftar", C.hijau, C.krem,
		tutupLaci, 19), OFFSET(200,48)), "tombolHijau", 48)
	bulat(s.laciTutup, 24)

	pasangGambar(s.kertas, "panel", nil)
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
		terbuka = false, halaman = "Stok", posisi = {}, versi = 0, nomorKabar = 0, lebar = LEBAR_PENUH,
		ikonAktif = opsi.TampilkanIkon ~= false, saldo = 0, tas = {}, stok = {}, indeks = {},
		pesanan = {}, petaPesanan = {}, tuntas = {}, akun = {}, langganan = {},
		review = {}, bintang = 0, navTombol = {}, pengatur = {}, jam = {}, kartuStok = {}, cari = "",
	}
	HP.OnCheckout, HP.OnTerimaBarang = opsi.OnCheckout, opsi.OnTerimaBarang
	HP.OnBatalPesanan, HP.OnTampil = opsi.OnBatalPesanan, opsi.OnTampil
	rangka()
	local waktu = 0
	s.koneksi = RunService.Heartbeat:Connect(function(dt)
		if not s.terbuka or s.halaman ~= "Pesanan" then return end
		waktu += dt
		if waktu >= 0.1 then waktu = 0 perbaruiJam() end
	end)
	return HP
end

function HP.Buka(tab)
	assert(s, "Panggil HudHandphone.Init terlebih dahulu.")
	local berubah = not s.terbuka
	local laci = tab == "Langganan"
	if laci then tab = "Stok" end
	s.terbuka, s.panel.Visible, s.peluncur.Visible = true, true, false
	pindah(tab or s.halaman, tab ~= nil)
	s.laciTerbuka = laci
	if berubah and HP.OnTampil then HP.OnTampil(true) end
end

function HP.Tutup()
	if not s or not s.terbuka then return end
	if s.kotakCari and s.kotakCari:IsFocused() then s.kotakCari:ReleaseFocus() end
	s.terbuka, s.panel.Visible, s.peluncur.Visible = false, false, s.ikonAktif
	s.konfirmasi, s.pesan, s.laciTerbuka = nil, nil, false
	s.kabar.Visible = false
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
	s.kabar.TextColor3 = gagal and C.madu or C.krem
	s.kabar.Visible = true
	ukur()
	task.delay(5, function()
		if s ~= sesi or s.nomorKabar ~= n then return end
		s.kabar.Visible = false
		ukur()
	end)
end

function HP.SetSaldo(nilai)
	local v = angka(nilai)
	if s.saldo == v then return end
	s.saldo = v
	if s.saldoTeks then s.saldoTeks.Text = rupiah(v) end
	if s.halaman == "Akun" or s.halaman == "Keranjang" then jadwalkan() end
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

function HP.Hancurkan()
	if not s then return end
	HP.Tutup()
	s.koneksi:Disconnect()
	s.gui:Destroy()
	s = nil
	HP.OnTampil, HP.OnCheckout, HP.OnTerimaBarang, HP.OnBatalPesanan = nil, nil, nil, nil
end

return HP
