--[[
Panduan hari pertama: layar pembuka, lima langkah berurutan dengan daftar dan
progres, penunjuk ke tujuan, lalu ringkasan. Bisa dilewati dan diulang (tombol ?).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Remotes = ReplicatedStorage:WaitForChild("MelayaniRemotes")
local Status = Remotes:WaitForChild("Tutorial")
local Event = Remotes:WaitForChild("Event")
local Pasok = ReplicatedStorage:WaitForChild("PasokRemotes"):WaitForChild("Aksi")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local hex = Color3.fromHex
local HIJAU, HIJAU_TUA, GADING, TINTA = hex("1F6B45"), hex("173F2C"), hex("FFF7E6"), hex("17231C")
local KUNING, PUTIH, COKELAT, GARIS = hex("FFC928"), hex("FFFFFF"), hex("6B5A45"), hex("E8DCC0")
local SENTUH = UserInputService.TouchEnabled
local function tekan(tombol) return SENTUH and "ketuk" or ("tekan " .. tombol) end

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "TutorialGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.Toast
gui.Parent = playerGui

local function sudut(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 12) c.Parent = o end
local function kotak(induk, x, y, w, h, warna, r)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BorderSizePixel = warna, 0
	f.Parent = induk
	sudut(f, r)
	return f
end
local function teks(induk, x, y, w, h, isi, ukuran, warna, rata, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Text, l.TextSize, l.TextColor3 = isi, ukuran, warna or TINTA
	l.FontFace, l.TextWrapped = font or Tema.Font.Tebal, true
	l.TextXAlignment = rata or Enum.TextXAlignment.Left
	l.Parent = induk
	return l
end
local function tombol(induk, x, y, w, h, isi, warna, warnaTeks, aksi)
	local t = Instance.new("TextButton")
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	t.BackgroundColor3, t.BorderSizePixel = warna, 0
	t.Text, t.TextSize, t.TextColor3 = isi, 16, warnaTeks
	t.FontFace = Tema.Font.EkstraTebal
	t.Parent = induk
	sudut(t, 10)
	if aksi then t.Activated:Connect(aksi) end
	return t
end

-- ===== Langkah =====
local dilayani, meja = false, false
Event.OnClientEvent:Connect(function(aksi) if aksi == "Served" then dilayani = true end end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.ActionText == "Bersihkan Meja" then meja = true end
end)
local pesananLama, pesananBaru = nil, false
local masak = false

local function prompt(aksi)
	for _, o in workspace:GetDescendants() do
		if o:IsA("ProximityPrompt") and o.ActionText == aksi and o.Enabled then return o.Parent end
	end
	return nil
end
local function tombolGui(namaGui, potongan)
	local layar = playerGui:FindFirstChild(namaGui)
	for _, o in layar and layar:GetDescendants() or {} do
		if o:IsA("TextButton") and string.find(o.Text, potongan, 1, true) then
			local a = o
			while a and a ~= layar do
				if a:IsA("GuiObject") and not a.Visible then return nil end
				a = a.Parent
			end
			return o
		end
	end
	return nil
end
local function hpTerbuka()
	local layar = playerGui:FindFirstChild("PasokGui")
	local panel = layar and layar:FindFirstChild("PanelHP", true)
	return panel ~= nil and panel.Visible
end
-- Tombol pembuka HP (teksnya berubah: Stok, Stok · n, Paket · n).
local function tombolHP()
	local layar = playerGui:FindFirstChild("PasokGui")
	local t = layar and layar:FindFirstChild("BukaHP", true)
	return t and t.Visible and t or nil
end
local function jam()
	local t = Lighting.ClockTime
	return string.format("%02d.%02d", math.floor(t), math.floor(t % 1 * 60))
end

local LANGKAH = {
	{Judul = "Pesan stok pagi",
		Isi = function()
			if hpTerbuka() then return "Di tab Stok tekan + Pesan pada satu bahan, buka keranjang, lalu bayar." end
			return "Buka HP (" .. tekan("B") .. " atau tombol Stok), pilih satu bahan, lalu bayar. Kurir akan mengantarnya."
		end,
		Selesai = function() return pesananBaru end,
		Tombol = function() return not hpTerbuka() and tombolHP() or nil end},
	{Judul = "Buka warung",
		Isi = function()
			if Lighting.ClockTime < 9 then return "Warung buka jam 09.00, sekarang " .. jam() .. ". Sambil menunggu, lihat-lihat dulu warungmu." end
			return "Sudah waktunya. Tekan tombol BUKA WARUNG di kartu Target Hari Ini."
		end,
		Selesai = function() return Lighting:GetAttribute("FaseWarung") == "Buka" end,
		Tombol = function() return Lighting.ClockTime >= 9 and tombolGui("HariGui", "BUKA WARUNG") or nil end},
	{Judul = "Layani pelanggan pertama",
		Isi = function()
			if Lighting:GetAttribute("FaseWarung") ~= "Buka" then return "Warung belum buka. Tekan BUKA WARUNG dulu (bisa mulai jam 09.00)." end
			if player:GetAttribute("SedangMelayani") then return "Baca bon pelanggan, ambil lauk yang diminta, lalu SAJIKAN." end
			return "Ikuti garis ke belakang etalase, lalu " .. tekan("E") .. " untuk Mulai Melayani."
		end,
		Selesai = function() return dilayani end,
		Tombol = function() return Lighting:GetAttribute("FaseWarung") ~= "Buka" and tombolGui("HariGui", "BUKA WARUNG") or nil end,
		Tempat = function()
			local kasir = not player:GetAttribute("SedangMelayani") and prompt("Mulai Melayani")
			if not kasir then return nil end
			-- server hanya menerima dari zona di belakang etalase
			local poin = workspace:FindFirstChild("WartegPoints")
			return poin and poin:FindFirstChild("ZoneMelayani") or kasir
		end},
	{Judul = "Bersihkan meja",
		Isi = function()
			if prompt("Bersihkan Meja") then return "Ada meja kotor. Datangi, lalu tahan " .. (SENTUH and "tombol Bersihkan" or "E") .. " sampai bersih." end
			return "Tunggu pelanggan selesai makan di meja. Sambil menunggu, layani yang lain."
		end,
		Selesai = function() return meja end,
		Tempat = function() return prompt("Bersihkan Meja") end},
	{Judul = "Masak di dapur",
		Isi = function()
			if prompt("Terima Barang") then return "Kurir sudah sampai. Terima barangnya (" .. tekan("R") .. ")." end
			return "Ke kompor di dapur belakang, " .. tekan("G") .. ", pilih lauk. Angkat saat matang supaya tidak gosong."
		end,
		Selesai = function() return masak end,
		Tempat = function() return prompt("Terima Barang") or prompt("Masak") end},
}

-- ===== Penunjuk =====
local panah = Instance.new("TextLabel")
panah.BackgroundTransparency, panah.Size = 1, UDim2.fromOffset(56, 48)
panah.AnchorPoint = Vector2.new(0.5, 1)
panah.Text, panah.TextSize, panah.TextColor3 = "▼", 40, KUNING
panah.TextStrokeTransparency, panah.Visible = 0, false
panah.Parent = gui
local cincin = Instance.new("Frame")
cincin.BackgroundTransparency, cincin.Visible, cincin.Active = 1, false, false
cincin.Parent = gui
sudut(cincin, 14)
local garisCincin = Instance.new("UIStroke")
garisCincin.Color, garisCincin.Thickness = KUNING, 4
garisCincin.Parent = cincin

local titik = Instance.new("Part")
titik.Name, titik.Size, titik.Transparency = "TujuanPanduan", Vector3.new(0.2, 0.2, 0.2), 1
titik.Anchored, titik.CanCollide, titik.CanQuery, titik.CanTouch = true, false, false, false
local ujung = Instance.new("Attachment") ujung.Parent = titik
local papan = Instance.new("BillboardGui")
papan.Name, papan.Size, papan.Adornee = "PanahPanduan", UDim2.fromOffset(56, 56), titik
papan.AlwaysOnTop, papan.LightInfluence, papan.Enabled = true, 0, false
papan.Parent = gui
local panahDunia = panah:Clone()
panahDunia.AnchorPoint, panahDunia.Position, panahDunia.Size = Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1)
panahDunia.Visible = true
panahDunia.Parent = papan
local jalur = Instance.new("Beam")
jalur.Color = ColorSequence.new(KUNING)
jalur.Transparency = NumberSequence.new(0.25)
jalur.Width0, jalur.Width1, jalur.FaceCamera, jalur.LightInfluence = 0.25, 0.25, true, 0
jalur.Attachment1, jalur.Enabled = ujung, false
jalur.Parent = titik
local pangkal

-- ===== Kartu =====
local LEBAR = 440
local layar -- frame yang sedang tampil: pembuka, kartu langkah, atau penutup
local skala
local function sesuaikan()
	local u = gui.AbsoluteSize
	if skala and u.X > 0 then
		skala.Scale = math.clamp(math.min((u.X - 16) / LEBAR, (u.Y - 16) / 380), 0.55, 1)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikan)
local function buatLayar(tinggi, tengah, lebar)
	if layar then layar:Destroy() end
	layar = kotak(gui, 0, 0, lebar or LEBAR, tinggi, GADING, 18)
	layar.Name, layar.Active = "Panduan", true
	layar.AnchorPoint = Vector2.new(0.5, tengah and 0.5 or 0)
	layar.Position = tengah and UDim2.fromScale(0.5, 0.5) or UDim2.new(0.5, 0, 0, 62)
	local g = Instance.new("UIStroke") g.Color, g.Thickness = HIJAU_TUA, 2 g.Parent = layar
	skala = Instance.new("UIScale") skala.Parent = layar
	sesuaikan()
	return layar
end

local kartuLangkah
-- Layar lebar: kartu di tepi kanan supaya pelanggan dan etalase tidak tertutup.
local function tataKartu()
	if not layar or layar ~= kartuLangkah then return end
	local melayani = player:GetAttribute("SedangMelayani") == true
	sesuaikan()
	if not SENTUH and gui.AbsoluteSize.X >= 1100 then
		local kartuHari = not melayani and tombolGui("HariGui", "BUKA WARUNG")
		layar.AnchorPoint = Vector2.new(1, 0)
		layar.Position = UDim2.new(1, kartuHari and -350 or -10, 0, 160)
	else
		layar.AnchorPoint = Vector2.new(0.5, 0)
		layar.Position = UDim2.new(0.5, 0, 0, 62)
		if melayani then skala.Scale *= 0.75 end
	end
end

local nomor, putaran = 1, 0
local berlangsung = false -- true selama kartu langkah tampil
local function bersih()
	berlangsung = false
	panah.Visible, cincin.Visible, papan.Enabled, jalur.Enabled = false, false, false, false
	titik.Parent = nil
end
local function tutup()
	putaran += 1
	bersih()
	if layar then layar:Destroy() layar = nil end
	task.spawn(function() pcall(function() Status:InvokeServer("selesai") end) end)
end

local function penutup()
	bersih()
	local f = buatLayar(262, true)
	local k = kotak(f, 0, 0, LEBAR, 64, HIJAU_TUA, 18)
	teks(k, 0, 0, LEBAR, 64, "Siap jadi juragan!", 24, GADING, Enum.TextXAlignment.Center, Tema.Font.EkstraTebal)
	teks(f, 24, 78, 392, 120, "• Angkat masakan sebelum gosong.\n• Meja kotor membuat pelanggan kesal.\n• Langganan memberi hadiah di kunjungan ke-5 dan ke-10"
		.. (SENTUH and "." or " (tombol L).") .. "\n• Ingin mengulang panduan? Tekan tombol ?.", 16)
	tombol(f, 24, 204, 392, 44, "Selesai", KUNING, TINTA, tutup)
end

local function jalankan()
	putaran += 1
	local ini = putaran
	nomor, dilayani, meja, masak, pesananBaru, pesananLama = 1, false, false, false, false, nil
	local f = buatLayar(184, false, 320)
	kartuLangkah = f
	tataKartu()
	local kepala = teks(f, 14, 8, 196, 18, "", 12, HIJAU, nil, Tema.Font.EkstraTebal)
	tombol(f, 212, 4, 100, 26, "Tutup panduan", GADING, COKELAT, tutup).TextSize = 12
	local ruas = {}
	for i = 1, #LANGKAH do ruas[i] = kotak(f, 14 + (i - 1) * 59, 34, 55, 5, GARIS, 3) end
	local judul = teks(f, 14, 46, 292, 24, "", 18, TINTA, nil, Tema.Font.EkstraTebal)
	local isi = teks(f, 14, 72, 292, 64, "", 15, TINTA)
	isi.TextYAlignment = Enum.TextYAlignment.Top
	local berikut = teks(f, 14, 142, 154, 32, "", 12, COKELAT)
	local lompati = tombol(f, 176, 142, 130, 32, "Lewati langkah", GARIS, TINTA)
	lompati.TextSize = 13
	local lompat = false
	lompati.Activated:Connect(function() lompat = true end)

	local detik = 0
	while ini == putaran do
		berlangsung = true
		local langkah = LANGKAH[nomor]
		if detik % 3 == 0 then
			local ok, keadaan = pcall(function() return Pasok:InvokeServer("keadaan") end)
			if ok and keadaan then
				local ada = {}
				for _, o in keadaan.Pesanan do
					ada[o.Id] = true
					if pesananLama and not pesananLama[o.Id] then pesananBaru = true end
				end
				pesananLama = pesananLama or ada
			end
		end
		local oke, tungku = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("Dapur") or "[]")
		if oke and #tungku > 0 and nomor == 5 then masak = true end
		if ini ~= putaran then break end

		kepala.Text = string.format("PANDUAN  •  LANGKAH %d DARI %d", nomor, #LANGKAH)
		for i, r in ruas do r.BackgroundColor3 = i < nomor and HIJAU or (i == nomor and KUNING or GARIS) end
		judul.Text = langkah.Judul
		berikut.Text = LANGKAH[nomor + 1] and ("Berikutnya: " .. LANGKAH[nomor + 1].Judul) or "Langkah terakhir"

		local selesai = langkah.Selesai()
		if selesai or lompat then
			bersih()
			ruas[nomor].BackgroundColor3 = HIJAU
			if selesai then
				judul.Text, isi.Text = "✓ " .. langkah.Judul, "Bagus!"
				task.wait(1.4)
				if ini ~= putaran then break end
			end
			lompat = false
			nomor += 1
			if not LANGKAH[nomor] then penutup() break end
		else
			isi.Text = langkah.Isi()
			local tujuan = langkah.Tempat and langkah.Tempat() or nil
			local akar = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if tujuan and (tujuan:IsA("BasePart") or tujuan:IsA("Attachment")) and akar then
				titik.Position = tujuan:IsA("Attachment") and tujuan.WorldPosition or tujuan.Position
				titik.Parent = workspace
				if not pangkal or pangkal.Parent ~= akar then
					if pangkal then pangkal:Destroy() end
					pangkal = Instance.new("Attachment")
					pangkal.Position = Vector3.new(0, -2, 0)
					pangkal.Parent = akar
					jalur.Attachment0 = pangkal
				end
				papan.Enabled, jalur.Enabled = true, true
			else
				papan.Enabled, jalur.Enabled = false, false
			end
			task.wait(1)
			detik += 1
		end
	end
end

local function pembuka()
	putaran += 1
	bersih()
	local f = buatLayar(372, true)
	local k = kotak(f, 0, 0, LEBAR, 78, HIJAU_TUA, 18)
	teks(k, 0, 12, LEBAR, 30, "Selamat datang, Juragan!", 24, GADING, Enum.TextXAlignment.Center, Tema.Font.EkstraTebal)
	teks(k, 0, 46, LEBAR, 22, "Lima langkah untuk menjalankan wartegmu", 15, GADING, Enum.TextXAlignment.Center)
	for i, langkah in LANGKAH do
		local y = 90 + (i - 1) * 40
		local bulat = kotak(f, 24, y, 30, 30, KUNING, 15)
		teks(bulat, 0, 0, 30, 30, tostring(i), 16, TINTA, Enum.TextXAlignment.Center, Tema.Font.EkstraTebal)
		teks(f, 66, y, 350, 30, langkah.Judul, 17)
	end
	tombol(f, 24, 312, 130, 44, "Lewati", GARIS, TINTA, tutup)
	tombol(f, 166, 312, 250, 44, "Mulai panduan", KUNING, TINTA, function() task.spawn(jalankan) end)
end

-- Tombol ? untuk mengulang, di sebelah tombol suara.
local guiTombol = Instance.new("ScreenGui")
guiTombol.Name, guiTombol.ResetOnSpawn = "PanduanTombolGui", false
guiTombol.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
guiTombol.DisplayOrder = Tema.Lapisan.HUD -- di bawah panel HP
guiTombol.Parent = playerGui
local tanya = tombol(guiTombol, 0, 0, 52, 52, "?", GADING, TINTA, function()
	task.spawn(function() pcall(function() Status:InvokeServer("ulang") end) end)
	pembuka()
end)
tanya.Name, tanya.TextSize, tanya.AnchorPoint = "TombolPanduan", 24, Vector2.new(0, 1)
local function letakkan()
	if SENTUH then
		local lega = gui.AbsoluteSize.X >= 700
		tanya.Size = UDim2.fromOffset(48, 48)
		tanya.Position = UDim2.new(0, 460, 1, lega and -14 or -138)
	else
		tanya.Position = UDim2.new(0, 350, 1, -14)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(letakkan)
letakkan()

-- Saat melayani, kartu dikecilkan supaya bon dan etalase tidak tertutup.
player:GetAttributeChangedSignal("SedangMelayani"):Connect(function()
	local melayani = player:GetAttribute("SedangMelayani") == true
	tanya.Visible = not melayani
	if skala then
		sesuaikan()
		if melayani then skala.Scale *= 0.75 end
	end
end)

RunService.RenderStepped:Connect(function()
	if not layar then return end
	tataKartu()
	local naik = math.abs(math.sin(os.clock() * 4)) * 10
	papan.StudsOffsetWorldSpace = Vector3.new(0, 2.4 + naik / 20, 0)
	local langkah = LANGKAH[nomor]
	local b = berlangsung and langkah and langkah.Tombol and langkah.Tombol() or nil
	panah.Visible, cincin.Visible = b ~= nil, b ~= nil
	if b then
		local pos = b.AbsolutePosition - gui.AbsolutePosition
		panah.Position = UDim2.fromOffset(pos.X + b.AbsoluteSize.X / 2, pos.Y - 4 - naik)
		cincin.Position = UDim2.fromOffset(pos.X - 4, pos.Y - 4)
		cincin.Size = UDim2.fromOffset(b.AbsoluteSize.X + 8, b.AbsoluteSize.Y + 8)
		garisCincin.Transparency = math.abs(math.sin(os.clock() * 3)) * 0.6
	end
end)

local sudah
for _ = 1, 30 do
	local ok, jawab = pcall(function() return Status:InvokeServer() end)
	if ok then sudah = jawab end
	if sudah ~= nil then break end
	task.wait(1)
end
if sudah == false then pembuka() end
