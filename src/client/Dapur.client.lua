--[[
Dapur: panel memasak di kompor dan label hitung mundur di atasnya.
Hanya tampilan dan niat; bahan, waktu matang, dan stok diputuskan PasokServer.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local remotes = ReplicatedStorage:WaitForChild("PasokRemotes")
local Aksi, Kabar = remotes:WaitForChild("Aksi"), remotes:WaitForChild("Kabar")
local player = Players.LocalPlayer

local hex = Color3.fromHex
local HIJAU, HIJAU_TUA, GADING, TINTA = hex("1F6B45"), hex("173F2C"), hex("FFF7E6"), hex("17231C")
local KUNING, MERAH, PUTIH, ABU = hex("FFC928"), hex("B32D25"), hex("FFFFFF"), hex("C9C9C2")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "DapurGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.Dialog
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
local function teks(induk, x, y, w, h, isi, ukuran, warna, rata)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Text, l.TextSize, l.TextColor3 = isi, ukuran, warna or TINTA
	l.FontFace, l.TextWrapped = Tema.Font.Tebal, true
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

local panel = kotak(gui, 0, 0, 460, 600, GADING, 20)
panel.Name = "Dapur"
panel.AnchorPoint, panel.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
panel.Active, panel.Visible = true, false
local skala = Instance.new("UIScale")
skala.Parent = panel
local function sesuaikan()
	local u = gui.AbsoluteSize
	if u.X <= 0 then return end
	skala.Scale = math.clamp(math.min((u.Y - 16) / 600, (u.X - 16) / 460), 0.45, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikan)
sesuaikan()

local kepala = kotak(panel, 0, 0, 460, 56, HIJAU_TUA, 20)
teks(kepala, 18, 0, 300, 56, "Dapur", 26, GADING)
tombol(kepala, 406, 6, 44, 44, "X", MERAH, PUTIH, function() panel.Visible = false end)
local tungku = kotak(panel, 10, 64, 440, 108, GADING)
local pesanDapur = teks(panel, 14, 174, 432, 22, "", 14, MERAH, Enum.TextXAlignment.Center)
local daftar = Instance.new("ScrollingFrame")
daftar.Position, daftar.Size = UDim2.fromOffset(10, 198), UDim2.fromOffset(440, 392)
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

local tandaTungku
local function gambarTungku()
	local s = status()
	local tanda = ""
	for i = 1, K.TUNGKU do tanda ..= s[i] and (s[i].Menu .. s[i].Tahap .. s[i].Sisa) or "-" end
	if tanda == tandaTungku then return end
	tandaTungku = tanda
	tungku:ClearAllChildren()
	for i = 1, K.TUNGKU do
		local t = s[i]
		local k = kotak(tungku, 0, (i - 1) * 54, 440, 50, PUTIH)
		if not t then
			teks(k, 12, 0, 420, 50, "Tungku " .. i .. ": kosong", 17, hex("6B5A45"))
		else
			local isi = t.Tahap == "Masak" and ("matang " .. t.Sisa .. " dtk lagi")
				or (t.Tahap == "Matang" and ("MATANG! angkat dalam " .. t.Sisa .. " dtk") or "GOSONG")
			teks(k, 12, 0, 300, 50, nama(t.Menu) .. "\n" .. isi, 16, t.Tahap == "Gosong" and MERAH or (t.Tahap == "Matang" and HIJAU or TINTA))
			if t.Tahap ~= "Masak" then
				tombol(k, 320, 4, 112, 42, t.Tahap == "Matang" and "Angkat" or "Buang", t.Tahap == "Matang" and KUNING or MERAH,
					t.Tahap == "Matang" and TINTA or PUTIH, function() kirim("angkat", i) end)
			end
		end
	end
end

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
		local k = kotak(daftar, 0, (i - 1) * 64, 428, 60, PUTIH)
		teks(k, 10, 4, 300, 24, stok.Nama .. "  (stok " .. stok.Sisa .. ")", 17)
		teks(k, 10, 30, 300, 24, terkunci and ("Terbuka di level " .. stok.Level)
			or string.format("+%d porsi • %d dtk • %s %d", r.Porsi, r.Detik, K.PerId[r.Bahan].Nama, mentah), 14, hex("6B5A45"))
		local bisa = not terkunci and mentah > 0
		tombol(k, 318, 8, 102, 44, "Masak", bisa and KUNING or ABU, TINTA, function()
			if bisa then kirim("masak", menu)
			else pesanDapur.Text = terkunci and "Level belum cukup." or "Bahan habis. Pesan di HP (tombol B)." end
		end)
	end
	daftar.CanvasSize = UDim2.fromOffset(0, #urut * 64)
	daftar.CanvasPosition = posisi
end

-- Label di atas kompor: terlihat dari warung tanpa membuka panel.
local label
local function gambarLabel()
	if not label or not label.Parent then
		local titik = workspace:FindFirstChild("TitikDapur")
		if not titik then return end
		local bb = Instance.new("BillboardGui")
		bb.Name, bb.Adornee = "LabelDapur", titik
		bb.Size, bb.StudsOffsetWorldSpace = UDim2.fromOffset(190, 44), Vector3.new(0, 2.2, 0)
		bb.MaxDistance, bb.LightInfluence, bb.Active = 40, 0, false
		label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		label.Font, label.TextSize, label.TextStrokeTransparency = Enum.Font.GothamBold, 15, 0.2
		label.Parent = bb
		bb.Parent = gui
	end
	local baris, warna = {}, PUTIH
	for i, t in status() do
		if t.Tahap == "Matang" then warna = hex("8FD14F") elseif t.Tahap == "Gosong" and warna == PUTIH then warna = hex("FF8A75") end
		table.insert(baris, nama(t.Menu) .. ": " .. (t.Tahap == "Masak" and (t.Sisa .. " dtk") or (t.Tahap == "Matang" and "MATANG!" or "GOSONG")))
	end
	label.Text, label.TextColor3 = table.concat(baris, "\n"), warna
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

Kabar.OnClientEvent:Connect(function(baru, _, jenis)
	if jenis == "Dapur" then
		panel.Visible, pesanDapur.Text = true, ""
		tandaResep, tandaTungku = nil, nil
		sesuaikan()
	end
	terima(baru)
	gambarTungku()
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
