--[[
Dapur: panel memasak di kompor dan kartu status di atasnya.
Hanya tampilan dan niat; bahan, waktu matang, dan stok diputuskan PasokServer.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local remotes = ReplicatedStorage:WaitForChild("PasokRemotes")
local Aksi, Kabar = remotes:WaitForChild("Aksi"), remotes:WaitForChild("Kabar")
local player = Players.LocalPlayer

local hex = Color3.fromHex
local HIJAU, HIJAU_TUA, GADING, TINTA = hex("2E9E55"), hex("173F2C"), hex("FFF7E6"), hex("2B1B10")
local KUNING, MERAH, PUTIH, ABU = hex("FFC928"), hex("D23B2E"), hex("FFFFFF"), hex("D5D0C4")
local JINGGA, COKLAT = hex("F08A24"), hex("7A6A55")
local IKON = {NasiPutih = "🍚", Kangkung = "🥬", Perkedel = "🥔", TempeGoreng = "🟫", AyamGoreng = "🍗",
	TelurBalado = "🥚", TelurDadar = "🍳", SayurSop = "🍲", SopSayur = "🍲", TahuGoreng = "⬜", IkanKembung = "🐟",
	Rendang = "🥩", SateUsus = "🍢", TerongBalado = "🍆", BakwanJagung = "🌽", Sambal = "🌶️"}

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "DapurGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.Dialog
gui.Parent = player:WaitForChild("PlayerGui")

local function sudut(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 12) c.Parent = o end
local function garis(o, warna, tebal) local s = Instance.new("UIStroke") s.Color, s.Thickness = warna, tebal or 2 s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = o return s end
local function kotak(induk, x, y, w, h, warna, r)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BorderSizePixel = warna, 0
	f.Parent = induk
	sudut(f, r)
	return f
end
local function teks(induk, x, y, w, h, isi, ukuran, warna, rata, judul)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Text, l.TextSize, l.TextColor3 = isi, ukuran, warna or TINTA
	l.FontFace, l.TextWrapped = judul and Tema.Font.EkstraTebal or Tema.Font.Tebal, true
	l.TextXAlignment = rata or Enum.TextXAlignment.Left
	l.Parent = induk
	return l
end
local function tombol(induk, x, y, w, h, isi, warna, warnaTeks, aksi)
	local t = Instance.new("TextButton")
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	t.BackgroundColor3, t.BorderSizePixel = warna, 0
	t.Text, t.TextSize, t.TextColor3 = isi, 17, warnaTeks or TINTA
	t.FontFace, t.TextWrapped = Tema.Font.EkstraTebal, true
	t.Parent = induk
	sudut(t, 10)
	if aksi then t.Activated:Connect(aksi) end
	return t
end

local LEBAR, TINGGI = 470, 600
local panel = kotak(gui, 0, 0, LEBAR, TINGGI, GADING, 22)
panel.Name = "Dapur"
panel.AnchorPoint, panel.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
panel.Active, panel.Visible = true, false
garis(panel, HIJAU_TUA, 3)
local skala = Instance.new("UIScale")
skala.Parent = panel
local function sesuaikan()
	local u = gui.AbsoluteSize
	if u.X <= 0 then return end
	skala.Scale = math.clamp(math.min((u.Y - 16) / TINGGI, (u.X - 16) / LEBAR), 0.45, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikan)
sesuaikan()

local kepala = kotak(panel, 0, 0, LEBAR, 58, HIJAU_TUA, 22)
teks(kepala, 18, 6, 300, 28, "🍳 Dapur Juragan", 24, GADING, nil, true)
teks(kepala, 20, 34, 340, 18, "Pilih menu, tunggu matang, lalu angkat", 13, hex("BFD8C6"))
tombol(kepala, LEBAR - 52, 8, 42, 42, "✕", MERAH, PUTIH, function() panel.Visible = false end)
local tungku = kotak(panel, 10, 66, LEBAR - 20, 164, GADING)
tungku.BackgroundTransparency = 1
local pesanDapur = teks(panel, 12, 232, LEBAR - 24, 24, "", 14, MERAH, Enum.TextXAlignment.Center)
local daftar = Instance.new("ScrollingFrame")
daftar.Position, daftar.Size = UDim2.fromOffset(10, 260), UDim2.fromOffset(LEBAR - 20, TINGGI - 270)
daftar.BackgroundTransparency, daftar.BorderSizePixel, daftar.ScrollBarThickness = 1, 0, 6
daftar.Parent = panel

local data -- keadaan terakhir dari server
local function status()
	local ok, hasil = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("Dapur") or "[]")
	local perNomor = {}
	for _, t in ok and hasil or {} do perNomor[t.Nomor] = t end
	return perNomor
end

local function nama(menu)
	local s = data and data.Stok[menu]
	return s and s.Nama or menu
end

local function kirim(...)
	local argumen = {...}
	task.spawn(function()
		local ok, berhasil, alasan = pcall(function() return Aksi:InvokeServer(table.unpack(argumen)) end)
		pesanDapur.Text = (ok and berhasil) and "" or tostring(ok and alasan or "Gagal menghubungi server.")
	end)
end

-- ===== Kartu tungku =====
local kartu = {} -- [nomor] = {Tanda, Waktu, Isi, Ket}
local LEBAR_TUNGKU = (LEBAR - 28) / 2
local function bangunTungku(i, t)
	local lama = kartu[i]
	if lama then lama.Kotak:Destroy() end
	local tahap = t and t.Tahap or "Kosong"
	local warna = ({Kosong = hex("EFE7D3"), Masak = PUTIH, Matang = hex("E3F6DC"), Gosong = hex("4A2620")})[tahap]
	local k = kotak(tungku, (i - 1) * (LEBAR_TUNGKU + 8), 0, LEBAR_TUNGKU, 162, warna, 16)
	local r = {Kotak = k}
	kartu[i] = r
	garis(k, ({Kosong = ABU, Masak = JINGGA, Matang = HIJAU, Gosong = MERAH})[tahap], tahap == "Matang" and 4 or 2)
	local terang = tahap == "Gosong" and PUTIH or TINTA
	teks(k, 0, 6, LEBAR_TUNGKU, 18, "Tungku " .. i, 13, tahap == "Gosong" and hex("F0B7AC") or COKLAT, Enum.TextXAlignment.Center)
	if tahap == "Kosong" then
		teks(k, 0, 36, LEBAR_TUNGKU, 46, "🔥", 36, TINTA, Enum.TextXAlignment.Center)
		teks(k, 10, 92, LEBAR_TUNGKU - 20, 44, "Kosong\nPilih menu di bawah", 14, COKLAT, Enum.TextXAlignment.Center)
		return
	end
	teks(k, 6, 26, LEBAR_TUNGKU - 12, 22, (IKON[t.Menu] or "🍽️") .. " " .. nama(t.Menu), 17, terang, Enum.TextXAlignment.Center, true)
	r.Waktu = teks(k, 0, 48, LEBAR_TUNGKU, 40, "", tahap == "Masak" and 34 or 28, tahap == "Matang" and HIJAU or (tahap == "Gosong" and hex("FF9C8E") or JINGGA), Enum.TextXAlignment.Center, true)
	r.Ket = teks(k, 0, 88, LEBAR_TUNGKU, 16, "", 12, tahap == "Gosong" and hex("F0B7AC") or COKLAT, Enum.TextXAlignment.Center)
	if tahap ~= "Gosong" then
		local jalur = kotak(k, 14, 107, LEBAR_TUNGKU - 28, 9, ABU, 5)
		r.Isi = kotak(jalur, 0, 0, 0, 9, tahap == "Masak" and JINGGA or MERAH, 5)
		r.Panjang = LEBAR_TUNGKU - 28
	end
	if tahap ~= "Masak" then
		local b = tombol(k, 10, 120, LEBAR_TUNGKU - 20, 34, tahap == "Matang" and "⬆ ANGKAT!" or "🗑 Buang", tahap == "Matang" and KUNING or MERAH,
			tahap == "Matang" and TINTA or PUTIH, function() kirim("angkat", i) end)
		if tahap == "Matang" then
			local s = Instance.new("UIScale") s.Parent = b
			b.AnchorPoint, b.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(LEBAR_TUNGKU / 2, 137)
			TweenService:Create(s, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.07}):Play()
		end
	else
		teks(k, 0, 126, LEBAR_TUNGKU, 20, "Sedang dimasak…", 13, COKLAT, Enum.TextXAlignment.Center)
	end
end

local function gambarTungku()
	local s = status()
	for i = 1, K.TUNGKU do
		local t = s[i]
		local tanda = t and (t.Menu .. ":" .. t.Tahap) or "-"
		if not kartu[i] or kartu[i].Tanda ~= tanda then
			bangunTungku(i, t)
			kartu[i].Tanda = tanda
		end
		local r = kartu[i]
		if t and r.Waktu then
			if t.Tahap == "Masak" then
				r.Waktu.Text, r.Ket.Text = string.format("%d dtk", t.Sisa), "lagi matang"
				r.Isi.Size = UDim2.fromOffset(r.Panjang * math.clamp(1 - t.Sisa / math.max(1, t.Total or t.Sisa), 0, 1), 9)
			elseif t.Tahap == "Matang" then
				r.Waktu.Text, r.Ket.Text = "✅ MATANG", "gosong dalam " .. t.Sisa .. " dtk"
				r.Isi.Size = UDim2.fromOffset(r.Panjang * math.clamp(t.Sisa / math.max(1, t.Total or t.Sisa), 0, 1), 9)
			else
				r.Waktu.Text, r.Ket.Text = "💨 GOSONG", "bahannya terbuang"
			end
		end
	end
end

-- ===== Daftar resep =====
local function gambarResep()
	if not data then return end
	local posisi = daftar.CanvasPosition
	daftar:ClearAllChildren()
	local urut = {}
	for _, menu in K.URUT_RESEP do
		if data.Stok[menu] then table.insert(urut, menu) end
	end
	-- Yang bisa dimasak sekarang di atas, lalu yang terbuka, lalu yang terkunci.
	local function bobot(menu)
		if data.Level < data.Stok[menu].Level then return 3 end
		return (data.Mentah[K.RESEP[menu].Bahan] or 0) > 0 and 1 or 2
	end
	local nomor = {}
	for i, menu in urut do nomor[menu] = i end
	table.sort(urut, function(a, b)
		if bobot(a) ~= bobot(b) then return bobot(a) < bobot(b) end
		return nomor[a] < nomor[b]
	end)
	for i, menu in urut do
		local r, stok = K.RESEP[menu], data.Stok[menu]
		local mentah = data.Mentah[r.Bahan] or 0
		local terkunci = data.Level < stok.Level
		local bisa = not terkunci and mentah > 0
		local k = kotak(daftar, 2, (i - 1) * 70 + 2, LEBAR - 34, 64, bisa and PUTIH or hex("F3EEDF"), 14)
		if bisa then garis(k, KUNING, 2) end
		teks(kotak(k, 8, 9, 46, 46, hex("FBE9C0"), 12), 0, 0, 46, 46, terkunci and "🔒" or (IKON[menu] or "🍽️"), 24, TINTA, Enum.TextXAlignment.Center)
		teks(k, 62, 5, 250, 20, stok.Nama, 16, TINTA, nil, true)
		if terkunci then
			teks(k, 62, 28, 250, 18, "Terbuka di level " .. stok.Level, 13, COKLAT)
		else
			teks(k, 62, 26, 250, 16, string.format("+%d porsi  ·  %d dtk  ·  lauk tersisa %d", r.Porsi, r.Detik, stok.Sisa), 12, COKLAT)
			teks(k, 62, 43, 250, 16, "Bahan " .. K.PerId[r.Bahan].Nama .. ": " .. mentah, 12, mentah > 0 and HIJAU or MERAH, nil, true)
		end
		tombol(k, LEBAR - 34 - 108, 11, 100, 42, terkunci and ("Lv " .. stok.Level) or (bisa and "Masak" or "Beli dulu"),
			bisa and KUNING or ABU, TINTA, function()
				if bisa then kirim("masak", menu)
				else pesanDapur.Text = terkunci and "Level belum cukup." or "Bahan habis. Pesan di HP (tombol B), buka Pasok W." end
			end)
	end
	daftar.CanvasSize = UDim2.fromOffset(0, #urut * 70 + 4)
	daftar.CanvasPosition = posisi
end

-- ===== Kartu di atas kompor: terlihat dari warung tanpa membuka panel =====
local papan, barisPapan = nil, {}
local function gambarLabel()
	if not papan or not papan.Parent then
		local titik = workspace:FindFirstChild("TitikDapur")
		if not titik then return end
		papan = Instance.new("BillboardGui")
		papan.Name, papan.Adornee = "LabelDapur", titik
		papan.Size, papan.StudsOffsetWorldSpace = UDim2.fromOffset(190, 76), Vector3.new(0, 2.6, 0)
		papan.MaxDistance, papan.LightInfluence, papan.Active = 40, 0, false
		for i = 1, K.TUNGKU do
			local f = kotak(papan, 0, 0, 190, 34, PUTIH, 17)
			garis(f, TINTA, 2)
			barisPapan[i] = {Kotak = f, Teks = teks(f, 4, 0, 182, 34, "", 15, TINTA, Enum.TextXAlignment.Center, true)}
		end
		papan.Parent = gui
	end
	local s, ke = status(), 0
	for i = 1, K.TUNGKU do
		local t, b = s[i], barisPapan[i]
		b.Kotak.Visible = t ~= nil
		if t then
			b.Kotak.Position = UDim2.fromOffset(0, 40 - ke * 40)
			ke += 1
			if t.Tahap == "Masak" then
				b.Kotak.BackgroundColor3, b.Teks.TextColor3 = PUTIH, TINTA
				b.Teks.Text = (IKON[t.Menu] or "🔥") .. " " .. nama(t.Menu) .. " · " .. t.Sisa .. " dtk"
			elseif t.Tahap == "Matang" then
				b.Kotak.BackgroundColor3, b.Teks.TextColor3 = KUNING, TINTA
				b.Teks.Text = "✅ ANGKAT " .. nama(t.Menu) .. "!"
			else
				b.Kotak.BackgroundColor3, b.Teks.TextColor3 = MERAH, PUTIH
				b.Teks.Text = "💨 " .. nama(t.Menu) .. " gosong"
			end
		end
	end
end

local tandaResep
local function terima(baru)
	if not baru then return end
	data = baru
	local tanda = tostring(baru.Level)
	for _, menu in K.URUT_RESEP do
		if baru.Stok[menu] then tanda ..= "," .. baru.Stok[menu].Sisa .. ":" .. (baru.Mentah[K.RESEP[menu].Bahan] or 0) end
	end
	if panel.Visible and tanda ~= tandaResep then
		tandaResep = tanda
		gambarResep()
	end
end

local function minta()
	local ok, hasil = pcall(function() return Aksi:InvokeServer("keadaan") end)
	if ok then terima(hasil) end
end

Kabar.OnClientEvent:Connect(function(baru, pesan, jenis)
	if jenis == "Dapur" then
		panel.Visible, pesanDapur.Text = true, ""
		tandaResep = nil
		kartu = {}
		tungku:ClearAllChildren()
		sesuaikan()
	elseif panel.Visible and pesan then
		-- Selama panel dapur terbuka, kabar tampil di dalam panel (bukan menimpa judul).
		pesanDapur.Text = tostring(pesan)
		pesanDapur.TextColor3 = jenis == "Gagal" and MERAH or HIJAU
	end
	terima(baru)
	gambarTungku()
end)

player:GetAttributeChangedSignal("Dapur"):Connect(function()
	if panel.Visible then gambarTungku() end
	gambarLabel()
end)

player:GetAttributeChangedSignal("SedangMelayani"):Connect(function()
	if player:GetAttribute("SedangMelayani") then panel.Visible = false end
end)

task.spawn(function()
	minta()
	while true do
		if panel.Visible then minta() gambarTungku() end
		gambarLabel()
		task.wait(1)
	end
end)
