--[[
PasokHP: aplikasi Pasok W (panel HP di kiri layar). Hanya menampilkan keadaan
dari server dan mengirim niat (pesan, batal). Tidak bisa menambah stok, uang,
atau ulasan.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("PasokRemotes", 30)
if not remotes then return end
local Aksi, Kabar = remotes:WaitForChild("Aksi"), remotes:WaitForChild("Kabar")

local buka = ReplicatedStorage:FindFirstChild("BukaHPPasok") or Instance.new("BindableEvent")
buka.Name, buka.Parent = "BukaHPPasok", ReplicatedStorage

local function hex(h) return Color3.fromHex(h) end
local HIJAU, HIJAU_TUA, GADING, PUTIH = hex("145643"), hex("0E3D2E"), hex("FFF0CB"), hex("FFFFFF")
local KUNING, MERAH, KAYU, TINTA, ABU = hex("FFC93C"), hex("D83A2C"), hex("E59A50"), hex("2B1B10"), hex("CFC3A6")

local LABEL_SEBAB = {Salah="Salah ambil makanan", Lama="Lama antre/pelayanan", Kurang="Item kurang",
	Habis="Stok habis", Meja="Meja kotor", Kasir="Kasir lambat", Bagus="Pelayanan bagus"}

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "PasokGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD + 2
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function sudut(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 12) c.Parent = o end
local function kotak(induk, x, y, w, h, warna, r)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BorderSizePixel = warna, 0
	f.Parent = induk
	sudut(f, r)
	return f
end
local function teks(induk, x, y, w, h, isi, ukuran, warna, rata, tebal)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Text, l.TextSize, l.TextColor3 = isi, ukuran, warna or TINTA
	l.FontFace = tebal and Tema.Font.EkstraTebal or Tema.Font.Tebal
	l.TextXAlignment = rata or Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = induk
	return l
end
local function tombol(induk, x, y, w, h, isi, warna, warnaTeks, ukuran, aksi)
	local t = Instance.new("TextButton")
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	t.BackgroundColor3, t.BorderSizePixel, t.AutoButtonColor = warna, 0, true
	t.Text, t.TextSize, t.TextColor3 = isi, ukuran or 18, warnaTeks or TINTA
	t.FontFace, t.TextWrapped = Tema.Font.EkstraTebal, true
	t.Parent = induk
	sudut(t, 10)
	if aksi then t.Activated:Connect(aksi) end
	return t
end

local bunyi = Instance.new("Sound")
bunyi.SoundId, bunyi.Volume, bunyi.Parent = "rbxasset://sounds/electronicpingshort.wav", 0.3, SoundService

-- ===== Rangka =====
local tombolHUD = tombol(gui, 0, 0, 120, 52, "📱 Stok", KUNING, TINTA, 20)
tombolHUD.AnchorPoint = Vector2.new(0, 1)
tombolHUD.Position = UDim2.new(0, 12, 1, -14)
-- Di layar sentuh pojok kiri bawah milik joystick: geser ke kanannya.
if game:GetService("UserInputService").TouchEnabled then
	local function letakkan()
		local lega = gui.AbsoluteSize.X >= 700
		tombolHUD.Size = UDim2.fromOffset(100, 48)
		tombolHUD.Position = UDim2.new(0, 160, 1, lega and -14 or -82)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(letakkan)
	letakkan()
end
local lencana = teks(tombolHUD, 96, -10, 30, 30, "", 16, PUTIH, Enum.TextXAlignment.Center, true)
lencana.BackgroundColor3, lencana.BackgroundTransparency, lencana.Visible = MERAH, 0, false
sudut(lencana, 15)

local panel = kotak(gui, 0, 0, 480, 820, HIJAU_TUA, 34)
panel.Name = "PanelHP"
panel.AnchorPoint = Vector2.new(0, 0.5)
panel.Position = UDim2.new(0, 10, 0.5, 0)
panel.Active, panel.Visible = true, false
local skala = Instance.new("UIScale")
skala.Parent = panel
local function sesuaikan()
	local u = gui.AbsoluteSize
	if u.X <= 0 then return end
	-- Paling lebar 38% layar supaya baki tengah, Bon, dan monitor kasir tetap terlihat.
	skala.Scale = math.clamp(math.min((u.Y - 20) / 820, u.X * 0.38 / 480), 0.45, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikan)
sesuaikan()

local layar = kotak(panel, 10, 10, 460, 800, GADING, 26)
teks(layar, 18, 12, 200, 32, "Pasok W", 26, HIJAU, nil, true)
local saldo = teks(layar, 190, 14, 200, 28, "", 20, TINTA, Enum.TextXAlignment.Right, true)
local tombolTutup = tombol(layar, 408, 8, 44, 44, "X", MERAH, PUTIH, 20)

local isi = Instance.new("ScrollingFrame")
isi.Position, isi.Size = UDim2.fromOffset(8, 58), UDim2.fromOffset(444, 668)
isi.BackgroundTransparency, isi.BorderSizePixel = 1, 0
isi.ScrollBarThickness, isi.ScrollingDirection = 6, Enum.ScrollingDirection.Y
isi.Parent = layar

local toast = teks(gui, 0, 0, 420, 56, "", 17, PUTIH, Enum.TextXAlignment.Center, true)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0.2, 0)
toast.BackgroundTransparency, toast.BackgroundColor3, toast.Visible = 0, HIJAU, false
sudut(toast, 14)
local nomorToast = 0
local function tampilToast(pesan, jenis)
	nomorToast += 1
	local n = nomorToast
	toast.Text, toast.Visible = pesan, true
	toast.BackgroundColor3 = jenis == "Gagal" and MERAH or HIJAU
	bunyi.PlaybackSpeed = jenis == "Gagal" and 0.7 or 1
	bunyi:Play()
	task.delay(4, function() if n == nomorToast then toast.Visible = false end end)
end

-- ===== Keadaan =====
local data
local tab, subtab, pemasok = "Stok", "Katalog", "Pasar"
local keranjang, konfirmasi, menunggu = {}, false, false
local saringBintang = 0
local menipisLama = {}
local gambar -- diisi di bawah

-- Panel hanya digambar ulang kalau isinya berubah: menggambar ulang tiap polling
-- menghancurkan tombol di tengah klik sehingga tap pemain hilang.
local tandaGambar = ""
local labelHitung = {} -- [idPesanan] = TextLabel hitung mundur
local function susun(v)
	if type(v) ~= "table" then return tostring(v) end
	local kunci = {}
	for k in v do
		if k ~= "Sekarang" and (k ~= "Sisa" or v.Status == nil) then table.insert(kunci, k) end -- hitung mundur diperbarui di tempat
	end
	table.sort(kunci, function(a, b) return tostring(a) < tostring(b) end)
	local bagian = {}
	for _, k in kunci do table.insert(bagian, tostring(k) .. "=" .. susun(v[k])) end
	return "{" .. table.concat(bagian, ",") .. "}"
end
local function tanda()
	return tab .. (tab == "Review" and math.floor(os.time() / 60) or "") .. susun(data)
end
local function waktuTiba(sisa)
	return string.format("Tiba %02d:%02d", math.floor(sisa / 60), sisa % 60)
end

local function menipis()
	local hasil = {}
	if data then
		for nama, s in pairs(data.Stok) do
			if s.Sisa <= K.MENIPIS then table.insert(hasil, {Kunci = nama, Nama = s.Nama, Sisa = s.Sisa}) end
		end
		table.sort(hasil, function(a, b) return a.Sisa < b.Sisa end)
	end
	return hasil
end

local function dikirim()
	local n = {}
	for _, o in data.Pesanan do
		if o.Status == "Dikemas" or o.Status == "Berangkat" or o.Status == "Sampai" then
			local lauk = K.isi(o.Item)
			for nama, v in pairs(lauk) do n[nama] = (n[nama] or 0) + v end
		end
	end
	return n
end

local function terima(baru)
	if not baru then return end
	data = baru
	local sampai = 0
	for _, o in data.Pesanan do if o.Status == "Sampai" then sampai += 1 end end
	local kurang = menipis()
	local sekarang, adaBaru = {}, nil
	for _, s in kurang do
		sekarang[s.Kunci] = true
		if not menipisLama[s.Kunci] then adaBaru = s end
	end
	menipisLama = sekarang
	if adaBaru then tampilToast("Stok menipis: " .. adaBaru.Nama .. " tinggal " .. adaBaru.Sisa, "Gagal") end
	lencana.Visible = sampai + #kurang > 0
	lencana.Text = tostring(sampai + #kurang)
	lencana.BackgroundColor3 = sampai > 0 and KAYU or MERAH
	if not panel.Visible then return end
	if tanda() ~= tandaGambar then
		gambar()
	else
		for _, o in data.Pesanan do
			local l = labelHitung[o.Id]
			if l and o.Status ~= "Sampai" then l.Text = waktuTiba(o.Sisa) end
		end
	end
end

local function minta()
	local ok, hasil = pcall(function() return Aksi:InvokeServer("keadaan") end)
	if ok then terima(hasil) end
end

local function atur(terbuka)
	if panel.Visible == terbuka then return end
	panel.Visible = terbuka
	konfirmasi = false
	if terbuka then
		sesuaikan()
		panel.Position = UDim2.new(0, -500, 0.5, 0)
		TweenService:Create(panel, TweenInfo.new(0.25), {Position = UDim2.new(0, 10, 0.5, 0)}):Play()
		if data then gambar() end
		task.spawn(minta)
	end
	task.spawn(function() pcall(function() Aksi:InvokeServer("hp", terbuka) end) end)
end

local function ubah(id, delta)
	local n = math.clamp((keranjang[id] or 0) + delta, 0, K.MAKS_JUMLAH)
	keranjang[id] = n > 0 and n or nil
	konfirmasi = false
	gambar()
end

local function pesanUlang(namaLauk)
	local id = K.bahanUntuk(namaLauk)
	if id then keranjang[id] = math.max(keranjang[id] or 0, 1) end
	tab, subtab, konfirmasi = "Stok", "Keranjang", false
	gambar() -- hanya mengisi keranjang, tidak membayar
end

-- ===== Halaman =====
local function halamanKatalog()
	local y = 0
	local kurang = menipis()
	if #kurang > 0 then
		local k = kotak(isi, 0, y, 436, 64, hex("FFE0A8"))
		local s = kurang[1]
		local jalan = dikirim()[s.Kunci] or 0
		teks(k, 12, 4, 280, 56, string.format("Menipis: %s sisa %d%s%s", s.Nama, s.Sisa,
			jalan > 0 and (" • dikirim " .. jalan) or "", #kurang > 1 and (" (+" .. (#kurang - 1) .. " lagi)") or ""), 16, MERAH)
		local resep = K.RESEP[s.Kunci]
		local punya = resep and data.Mentah[resep.Bahan] or 0
		if punya > 0 then
			tombol(k, 300, 10, 126, 44, "Masak di kompor", HIJAU, PUTIH, 14, function() tampilToast("Bahannya ada. Tekan tombol di kompor.", "Info") end)
		else
			tombol(k, 300, 10, 126, 44, "Pesan Ulang", MERAH, PUTIH, 16, function() pesanUlang(s.Kunci) end)
		end
		y += 72
	end
	for i, p in K.PEMASOK do
		local pilih = p.Id == pemasok
		tombol(isi, (i - 1) * 146, y, 142, 58, p.Nama .. "\n" .. p.Detik .. " dtk • ongkir " .. p.Ongkir,
			pilih and HIJAU or PUTIH, pilih and PUTIH or TINTA, 14, function() pemasok, konfirmasi = p.Id, false gambar() end)
	end
	y += 66
	local faktor = K.PemasokId[pemasok].Faktor
	local jalan = dikirim()
	for i, b in K.BAHAN do
		local x, baris = ((i - 1) % 2) * 220, math.floor((i - 1) / 2)
		local k = kotak(isi, x, y + baris * 160, 214, 154, PUTIH)
		teks(k, 8, 4, 40, 34, b.Ikon, 26)
		teks(k, 48, 2, 160, 38, b.Nama, 17, TINTA, nil, true)
		teks(k, 8, 40, 198, 18, b.Satuan, 14, hex("6B5A45"))
		local hasil, sisa = {}, {}
		for nama, n in pairs(b.Hasil or {}) do
			local s = data.Stok[nama]
			table.insert(hasil, "+" .. n)
			if s then table.insert(sisa, s.Sisa .. ((jalan[nama] or 0) > 0 and ("+" .. jalan[nama]) or "")) end
		end
		for nama, n in pairs(b.Bahan or {}) do
			table.insert(hasil, "+" .. n)
			table.insert(sisa, tostring(data.Bahan[nama] or 0))
		end
		local mentah = b.Hasil and (" • mentah " .. (data.Mentah[b.Id] or 0)) or ""
		teks(k, 8, 58, 198, 18, "Porsi " .. table.concat(hasil, "/") .. " • sisa " .. table.concat(sisa, "/") .. mentah, 13, HIJAU)
		teks(k, 8, 78, 198, 22, "Rp" .. math.floor(b.Harga * faktor + 0.5), 19, TINTA, nil, true)
		tombol(k, 8, 104, 52, 44, "−", ABU, TINTA, 24, function() ubah(b.Id, -1) end)
		teks(k, 62, 104, 90, 44, tostring(keranjang[b.Id] or 0), 20, TINTA, Enum.TextXAlignment.Center, true)
		tombol(k, 154, 104, 52, 44, "+", KUNING, TINTA, 24, function() ubah(b.Id, 1) end)
	end
	y += math.ceil(#K.BAHAN / 2) * 160
	return y
end

local function halamanKeranjang()
	local y = 0
	for i, p in K.PEMASOK do
		local pilih = p.Id == pemasok
		tombol(isi, (i - 1) * 146, y, 142, 44, p.Nama, pilih and HIJAU or PUTIH, pilih and PUTIH or TINTA, 14,
			function() pemasok, konfirmasi = p.Id, false gambar() end)
	end
	y += 52
	local h, alasan = K.hitung(keranjang, pemasok)
	if not h then
		teks(isi, 0, y, 436, 60, alasan, 18, MERAH, Enum.TextXAlignment.Center)
		tombol(isi, 0, y + 62, 436, 44, "Kembali ke katalog", PUTIH, TINTA, 16, function() subtab, konfirmasi = "Katalog", false gambar() end)
		return y + 112
	end
	for _, b in h.Baris do
		local k = kotak(isi, 0, y, 436, 50, PUTIH)
		teks(k, 10, 6, 200, 38, b.Nama, 16)
		tombol(k, 214, 3, 44, 44, "−", ABU, TINTA, 22, function() ubah(b.Id, -1) end)
		teks(k, 260, 3, 34, 44, tostring(b.Jumlah), 18, TINTA, Enum.TextXAlignment.Center, true)
		tombol(k, 296, 3, 44, 44, "+", KUNING, TINTA, 22, function() ubah(b.Id, 1) end)
		teks(k, 344, 6, 82, 38, "Rp" .. b.Harga, 17, TINTA, Enum.TextXAlignment.Right, true)
		y += 56
	end
	local function baris(nama, nilai, tebal)
		teks(isi, 6, y, 250, 28, nama, tebal and 22 or 17, TINTA, nil, tebal)
		teks(isi, 220, y, 210, 28, nilai, tebal and 22 or 17, TINTA, Enum.TextXAlignment.Right, tebal)
		y += 30
	end
	y += 6
	baris("Subtotal", "Rp" .. h.Subtotal)
	if h.Diskon > 0 then baris("Diskon jumlah (sudah dipotong)", "−Rp" .. h.Diskon) end
	baris("Ongkir", h.Ongkir == 0 and "Gratis" or ("Rp" .. h.Ongkir))
	baris("Total", "Rp" .. h.Total, true)
	baris("Tiba dalam", h.Detik .. " detik")
	teks(isi, 0, y + 2, 436, 24, "Stok bertambah setelah barang diterima.", 15, HIJAU, Enum.TextXAlignment.Center)
	y += 32
	local bisa = data.Uang >= h.Total and data.Aktif < K.MAKS_AKTIF
	-- Darurat: uang kurang tetapi lauk hampir habis total; server yang memutuskan.
	local total = 0
	for _, s in pairs(data.Stok) do total += s.Sisa end
	local darurat = data.Uang < h.Total and data.Aktif == 0 and total < 10 and #h.Baris == 1 and h.Baris[1].Jumlah == 1
	local label = menunggu and "Memproses…"
		or (data.Aktif >= K.MAKS_AKTIF and "Sudah 3 pesanan aktif")
		or (darurat and "Pesan darurat (hutang Rp" .. h.Total .. ")")
		or (data.Uang < h.Total and ("Kurang Rp" .. (h.Total - data.Uang)))
		or (konfirmasi and ("Konfirmasi bayar Rp" .. h.Total) or "Bayar & Pesan")
	local aktifTombol = (bisa or darurat) and not menunggu
	tombol(isi, 0, y, 436, 56, label, aktifTombol and (konfirmasi and MERAH or HIJAU) or ABU,
		aktifTombol and PUTIH or TINTA, 20, function()
			if not aktifTombol then return end
			if not konfirmasi then konfirmasi = true gambar() return end
			konfirmasi, menunggu = false, true
			gambar()
			local salinan = table.clone(keranjang)
			local ok, sukses, alasan2 = pcall(function()
				return Aksi:InvokeServer("pesan", salinan, pemasok, HttpService:GenerateGUID(false))
			end)
			menunggu = false
			if ok and sukses then
				table.clear(keranjang)
				tab = "Pesanan"
			else
				tampilToast(ok and tostring(alasan2) or "Gagal mengirim pesanan.", "Gagal")
			end
			minta()
		end)
	y += 62
	tombol(isi, 0, y, 436, 44, "Kembali ke katalog", PUTIH, TINTA, 16, function() subtab, konfirmasi = "Katalog", false gambar() end)
	return y + 50
end

local NAMA_STATUS = {Dikemas="Dikemas", Berangkat="Kurir berangkat", Sampai="Kurir sampai", Diterima="Diterima", Batal="Dibatalkan", Gagal="Gagal"}
local function halamanPesanan()
	local y = 0
	if #data.Pesanan == 0 then
		teks(isi, 0, 20, 436, 60, "Belum ada pesanan.", 18, TINTA, Enum.TextXAlignment.Center)
		return 80
	end
	for _, o in data.Pesanan do
		local jalan = o.Status == "Dikemas" or o.Status == "Berangkat" or o.Status == "Sampai"
		local tinggi = jalan and 168 or 84
		local k = kotak(isi, 0, y, 436, tinggi, PUTIH)
		local ringkas = {}
		for id, n in pairs(o.Item) do table.insert(ringkas, (K.PerId[id] and K.PerId[id].Nama or id) .. " ×" .. n) end
		table.sort(ringkas)
		teks(k, 10, 6, 290, 24, K.PemasokId[o.Pemasok].Nama .. " • Rp" .. o.Total, 17, TINTA, nil, true)
		teks(k, 270, 6, 156, 24, NAMA_STATUS[o.Status] or o.Status, 16,
			(o.Status == "Gagal" or o.Status == "Batal") and MERAH or HIJAU, Enum.TextXAlignment.Right, true)
		teks(k, 10, 32, 416, 44, table.concat(ringkas, ", "), 15)
		if jalan then
			local tahap = o.Status == "Dikemas" and 1 or (o.Status == "Berangkat" and 2 or 3)
			for i, nama in {"Pasar", "Jalan", "Warteg"} do
				local titik = kotak(k, 40 + (i - 1) * 165, 84, 18, 18, i <= tahap and HIJAU or ABU, 9)
				teks(titik, -30, 18, 78, 20, nama, 14, TINTA, Enum.TextXAlignment.Center)
				if i < 3 then kotak(k, 62 + (i - 1) * 165, 90, 139, 6, i < tahap and HIJAU or ABU, 3) end
			end
			labelHitung[o.Id] = teks(k, 10, 128, 250, 30, o.Status == "Sampai" and "Ambil di pintu servis belakang (tahan R)"
				or waktuTiba(o.Sisa), o.Status == "Sampai" and 14 or 18, TINTA, nil, true)
			if o.BisaBatal then
				tombol(k, 280, 122, 146, 40, "Batalkan", MERAH, PUTIH, 16, function()
					local ok, sukses, alasan = pcall(function() return Aksi:InvokeServer("batal", o.Id) end)
					if ok and not sukses then tampilToast(tostring(alasan), "Gagal") end
					minta()
				end)
			end
		end
		y += tinggi + 8
	end
	return y
end

local function halamanReview()
	local total = 0
	for i = 1, 5 do total += data.Jumlah[i] or 0 end
	teks(isi, 0, 0, 160, 60, string.format("%.1f", data.Rating), 48, HIJAU, Enum.TextXAlignment.Center, true)
	teks(isi, 0, 60, 160, 24, string.rep("★", math.floor(data.Rating + 0.5)) .. string.rep("☆", 5 - math.floor(data.Rating + 0.5)), 20, hex("E0A100"), Enum.TextXAlignment.Center)
	teks(isi, 0, 84, 160, 22, total .. " review", 15, TINTA, Enum.TextXAlignment.Center)
	for i = 5, 1, -1 do
		local y = (5 - i) * 22
		local n = data.Jumlah[i] or 0
		local persen = total > 0 and n / total or 0
		teks(isi, 168, y, 30, 20, i .. "★", 14)
		local latar = kotak(isi, 202, y + 5, 180, 10, ABU, 5)
		if persen > 0 then kotak(latar, 0, 0, math.max(4, 180 * persen), 10, i <= 2 and MERAH or KUNING, 5) end
		teks(isi, 388, y, 48, 20, math.floor(persen * 100 + 0.5) .. "%", 13, TINTA, Enum.TextXAlignment.Right)
	end
	local y = 118
	for i, nilai in {0, 5, 4, 3, 2, 1} do
		local pilih = saringBintang == nilai
		tombol(isi, (i - 1) * 73, y, 69, 44, nilai == 0 and "Semua" or (nilai .. "★"), pilih and HIJAU or PUTIH,
			pilih and PUTIH or TINTA, 15, function() saringBintang = nilai gambar() end)
	end
	y += 52
	local ada = false
	for _, u in data.Ulasan do
		if saringBintang == 0 or u.Bintang == saringBintang then
			ada = true
			local k = kotak(isi, 0, y, 436, 132, PUTIH)
			local av = kotak(k, 8, 8, 36, 36, KAYU, 18)
			teks(av, 0, 0, 36, 36, string.sub(u.Nama, 1, 1), 18, PUTIH, Enum.TextXAlignment.Center, true)
			teks(k, 52, 6, 220, 20, u.Nama, 16, TINTA, nil, true)
			teks(k, 52, 26, 220, 18, string.rep("★", u.Bintang) .. string.rep("☆", 5 - u.Bintang), 15, u.Bintang <= 2 and MERAH or hex("E0A100"))
			local menit = math.max(0, math.floor((os.time() - u.Waktu) / 60))
			teks(k, 270, 6, 156, 20, menit < 1 and "baru saja" or (menit .. " menit lalu"), 13, hex("6B5A45"), Enum.TextXAlignment.Right)
			teks(k, 270, 26, 156, 18, LABEL_SEBAB[u.Sebab] or "", 13, u.Bintang <= 3 and MERAH or HIJAU, Enum.TextXAlignment.Right, true)
			teks(k, 10, 48, 416, 58, u.Komentar, 16)
			teks(k, 10, 108, 416, 18, u.Menu, 13, hex("6B5A45")).TextTruncate = Enum.TextTruncate.AtEnd
			y += 140
		end
	end
	if not ada then
		teks(isi, 0, y, 436, 50, "Belum ada review untuk saringan ini.", 16, TINTA, Enum.TextXAlignment.Center)
		y += 50
	end
	return y
end

local function halamanAkun()
	local efek = data.Rating >= 4.5 and "Pelanggan lebih ramai, tip lebih besar."
		or (data.Rating <= 3.0 and "Pelanggan berkurang, tip kecil." or "Pelanggan dan tip normal.")
	teks(isi, 8, 0, 420, 30, "Saldo: Rp" .. data.Uang, 22, TINTA, nil, true)
	teks(isi, 8, 40, 420, 50, string.format("Rating %.1f — %s", data.Rating, efek), 17)
	teks(isi, 8, 100, 420, 26, "Gudang bahan", 18, HIJAU, nil, true)
	teks(isi, 8, 130, 420, 100, string.format("Bumbu & minyak: %d porsi\nTeh: %d\nJeruk: %d\nGula & es: %d",
		data.Bahan.Bumbu or 0, data.Bahan.Teh or 0, data.Bahan.Jeruk or 0, data.Bahan.Gula or 0), 17)
	local mentah = {}
	for _, b in K.BAHAN do
		local n = data.Mentah[b.Id] or 0
		if n > 0 then table.insert(mentah, b.Nama .. " " .. n) end
	end
	teks(isi, 8, 340, 420, 100, "Bahan mentah (masak di kompor): " .. (#mentah > 0 and table.concat(mentah, ", ") or "kosong"), 16)
	teks(isi, 8, 250, 420, 80, "Terima bahan dari kurir, lalu masak di kompor supaya jadi stok lauk.", 15, hex("6B5A45"))
	return 450
end

local tombolNav = {}
function gambar()
	if not data then return end
	local posisi = isi.CanvasPosition
	for _, anak in isi:GetChildren() do anak:Destroy() end
	table.clear(labelHitung)
	tandaGambar = tanda()
	saldo.Text = "Rp" .. data.Uang
	local tinggi
	if tab == "Stok" then
		local n = 0
		for _, v in pairs(keranjang) do n += v end
		if subtab == "Katalog" then
			tinggi = halamanKatalog()
			tombol(isi, 0, tinggi + 4, 436, 52, "Lihat Keranjang (" .. n .. ")", HIJAU, PUTIH, 19,
				function() subtab = "Keranjang" isi.CanvasPosition = Vector2.zero gambar() end)
			tinggi += 60
		else
			tinggi = halamanKeranjang()
		end
	elseif tab == "Pesanan" then tinggi = halamanPesanan()
	elseif tab == "Review" then tinggi = halamanReview()
	else tinggi = halamanAkun() end
	isi.CanvasSize = UDim2.fromOffset(0, tinggi + 10)
	isi.CanvasPosition = posisi
	for nama, t in pairs(tombolNav) do
		t.BackgroundColor3 = nama == tab and HIJAU or PUTIH
		t.TextColor3 = nama == tab and PUTIH or TINTA
	end
end
for i, nama in {"Stok", "Pesanan", "Review", "Akun"} do
	tombolNav[nama] = tombol(layar, 8 + (i - 1) * 112, 734, 108, 56, nama, PUTIH, TINTA, 17, function()
		if tab == "Stok" and nama == "Stok" then subtab = "Katalog" end
		tab, konfirmasi = nama, false
		isi.CanvasPosition = Vector2.zero
		gambar()
	end)
end

-- ===== Buka / tutup =====
local function alih() atur(not panel.Visible) end
tombolHUD.Activated:Connect(alih)
tombolTutup.Activated:Connect(function() atur(false) end)
buka.Event:Connect(alih)
UserInputService.InputBegan:Connect(function(input, diproses)
	if diproses then return end
	if input.KeyCode == Tema.Pintasan.Stok then
		alih()
	elseif panel.Visible and player:GetAttribute("SedangMelayani")
		and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		atur(false) -- memilih lauk: HP mengecil jadi ikon
	end
end)
-- Saat melayani tombol Stok ada di bar bawah, jadi ikon HUD disembunyikan.
local function aturIkon() tombolHUD.Visible = not player:GetAttribute("SedangMelayani") end
player:GetAttributeChangedSignal("SedangMelayani"):Connect(aturIkon)
aturIkon()

Kabar.OnClientEvent:Connect(function(baru, pesan, jenis)
	if pesan then tampilToast(pesan, jenis) end
	terima(baru)
end)
task.spawn(function()
	while true do
		if not menunggu then minta() end
		task.wait(panel.Visible and 1 or 4)
	end
end)
