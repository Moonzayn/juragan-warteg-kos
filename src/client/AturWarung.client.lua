--[[
PENEMPATAN: StarterPlayerScripts/AturWarung (LocalScript)
Mode atur warung: pilih barang, geser, putar, pasang. Client hanya memberi
pratinjau; TataLetakServer yang memutuskan.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")

local TL = require(ReplicatedStorage:WaitForChild("TataLetak"))
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local remotes = ReplicatedStorage:WaitForChild("TataLetakRemotes", 30)
if not remotes then return end
local Aksi = remotes:WaitForChild("Aksi")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local hex = Color3.fromHex
local HIJAU, MERAH, KUNING, BIRU = hex("2FBF71"), hex("E5484D"), hex("FFC53D"), hex("3E9BFF")

local perintah = playerGui:FindFirstChild("AturWarungPerintah") or Instance.new("BindableEvent")
perintah.Name, perintah.Parent = "AturWarungPerintah", playerGui

-- ===== Tampilan =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "AturWarungGui", false, Tema.Lapisan.Dialog
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function buat(kelas, induk, sifat)
	local o = Instance.new(kelas)
	for k, v in sifat do o[k] = v end
	o.Parent = induk
	return o
end

local function sudut(o, r) buat("UICorner", o, {CornerRadius = UDim.new(0, r or 12)}) end

local function tombol(induk, nama, isi, warna, ukuran)
	local t = buat("TextButton", induk, {Name = nama, Text = isi, Size = ukuran, BackgroundColor3 = warna,
		TextColor3 = hex("FFFFFF"), TextSize = 16, FontFace = Tema.Font.Tebal, AutoButtonColor = true, BorderSizePixel = 0})
	sudut(t, 12)
	buat("UIStroke", t, {Color = hex("2B1B10"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
	return t
end

local tombolBuka = tombol(gui, "BukaAtur", "🛠 Atur Warung", hex("7A4A24"), UDim2.fromOffset(160, 46))
tombolBuka.AnchorPoint, tombolBuka.Position = Vector2.new(0, .5), UDim2.new(0, 10, .42, 0)
tombolBuka.Visible = false

local atasKotak = buat("Frame", gui, {Name = "Judul", AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 8),
	Size = UDim2.new(1, -24, 0, 62), BackgroundColor3 = hex("FFF7E6"), Visible = false})
sudut(atasKotak, 16)
buat("UISizeConstraint", atasKotak, {MaxSize = Vector2.new(520, 62)})
buat("UIStroke", atasKotak, {Color = hex("7A4A24"), Thickness = 3})
local judul = buat("TextLabel", atasKotak, {Name = "Nama", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -24, 0, 24), FontFace = Tema.Font.EkstraTebal, TextSize = 19, TextColor3 = hex("2B1B10"), Text = "Atur Warung"})
local petunjuk = buat("TextLabel", atasKotak, {Name = "Petunjuk", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -24, 0, 26), FontFace = Tema.Font.Isi, TextScaled = true, TextColor3 = hex("6B4A30"), Text = ""})
buat("UITextSizeConstraint", petunjuk, {MaxTextSize = 14, MinTextSize = 10})

local bawah = buat("Frame", gui, {Name = "Bilah", AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -10),
	Size = UDim2.new(1, -16, 0, 104), BackgroundTransparency = 1, Visible = false})
buat("UISizeConstraint", bawah, {MaxSize = Vector2.new(620, 104)})
local daftarKardus = buat("ScrollingFrame", bawah, {Name = "Kardus", BackgroundTransparency = 1, BorderSizePixel = 0,
	Size = UDim2.new(1, 0, 0, 46), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
	ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 3})
buat("UIListLayout", daftarKardus, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder})
local aksi = buat("Frame", bawah, {Name = "Aksi", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 54),
	Size = UDim2.new(1, 0, 0, 48)})
buat("UIListLayout", aksi, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})
local seperempat = UDim2.new(.25, -6, 1, 0)
local tPutar = tombol(aksi, "Putar", "🔄 Putar", BIRU, seperempat)
local tPasang = tombol(aksi, "Pasang", "✓ Pasang", HIJAU, seperempat)
local tBatal = tombol(aksi, "Batal", "× Batal", MERAH, seperempat)
local tBawaan = tombol(aksi, "Bawaan", "🏠 Awal", hex("8A6A4A"), seperempat)
local tSelesai = tombol(aksi, "Selesai", "Selesai", hex("7A4A24"), seperempat)
tPutar.LayoutOrder, tPasang.LayoutOrder, tBatal.LayoutOrder, tBawaan.LayoutOrder, tSelesai.LayoutOrder = 1, 2, 3, 4, 5

-- ===== Keadaan =====
local aktif = false
local data -- {Boleh, Objek}
local pilih -- kunci yang sedang dipindah
local posisi -- {x, z, r} usulan
local sah, alasan = false, nil
local sibuk = false
local penanda = Instance.new("Folder")
penanda.Name, penanda.Parent = "PenandaAtur", workspace
local bayang -- {Alas, Model}
local disembunyikan = {}
local guiLain = {}
local seret = false
local sesi = 0

local function semuaPosisi()
	local semua = {}
	for kunci, o in data.Objek do
		if o.Status == "Terpasang" then semua[kunci] = o end
	end
	return semua
end

local function tinggiDari(kunci, p)
	local o = TL.OBJEK[kunci]
	if o.Dinding then return o.Tinggi end
	if o.Atas then return (TL.permukaan(p.x, p.z, semuaPosisi()) or 3) + 0.15 end
	return 0.15
end

local function kotakPenanda(nama, ukuran, di, warna, transparansi)
	return buat("Part", penanda, {Name = nama, Size = ukuran, Position = di, Color = warna, Transparency = transparansi,
		Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = true, CanTouch = false, CastShadow = false})
end

local function ukuranKotak(kunci, r)
	local w, d = TL.ukuran(kunci, r)
	if TL.OBJEK[kunci].Dinding then
		-- Penanda dinding: balok tegak, sedikit lebih tebal dari papannya supaya terlihat.
		return Vector3.new(math.max(w, 1.4), 1.6, math.max(d, 1.4))
	end
	return Vector3.new(w - 0.1, 0.2, d - 0.1)
end

local function label(part, teks, tinggi)
	-- Label diangkat di atas barangnya (atap sedang disembunyikan).
	local bb = buat("BillboardGui", part, {Name = "Nama", Size = UDim2.fromOffset(150, 22), LightInfluence = 0,
		StudsOffsetWorldSpace = Vector3.new(0, tinggi, 0), MaxDistance = 300})
	local l = buat("TextLabel", bb, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("2B1B10"),
		BackgroundTransparency = 0.25, TextColor3 = hex("FFF7E6"), FontFace = Tema.Font.Tebal, TextSize = 12, Text = teks})
	sudut(l, 8)
end

-- Barang tinggi: labelnya diangkat lebih tinggi supaya tidak tertutup badannya.
local TINGGI_LABEL = {Gerobak = 10, Kulkas = 8, PotBesar = 6, Kompor = 6.8, PapanMenu = 6}

local function gambarPenanda()
	penanda:ClearAllChildren()
	bayang = nil
	if not aktif or not data then return end
	for kunci, o in data.Objek do
		if o.Status == "Terpasang" and kunci ~= pilih then
			local p = kotakPenanda(kunci, ukuranKotak(kunci, o.r), Vector3.new(o.x, tinggiDari(kunci, o), o.z), KUNING,
				pilih and 0.85 or 0.6)
			if not pilih then
				local info = TL.OBJEK[kunci]
				label(p, info.Nama, info.Dinding and 1.8 or (info.Atas and 2.6 or TINGGI_LABEL[kunci] or 4.6))
			end
		end
	end
	if not pilih then return end
	local alas = kotakPenanda("Usulan", ukuranKotak(pilih, posisi.r), Vector3.zero, HIJAU, 0.45)
	alas.CanQuery = false
	label(alas, TL.OBJEK[pilih].Nama, 5.6)
	local model
	local folder = ReplicatedStorage:FindFirstChild("PratinjauPerabot")
	local sumber = folder and folder:FindFirstChild(pilih)
	if sumber then
		model = sumber:Clone()
		for _, b in model:GetDescendants() do
			if b:IsA("BasePart") then
				b.Transparency = math.max(b.Transparency, 0.35)
				b.CanCollide, b.CanQuery = false, false
			end
		end
		model.Parent = penanda
	end
	bayang = {Alas = alas, Model = model}
end

local function segarkanUsulan()
	if not pilih or not bayang then return end
	sah, alasan = TL.sah(pilih, posisi, semuaPosisi())
	local y = tinggiDari(pilih, posisi)
	bayang.Alas.Size = ukuranKotak(pilih, posisi.r)
	bayang.Alas.Position = Vector3.new(posisi.x, y, posisi.z)
	bayang.Alas.Color = sah and HIJAU or MERAH
	if bayang.Model then
		local o = TL.OBJEK[pilih]
		local ukuran = bayang.Model:GetExtentsSize()
		local dasar = o.Dinding and (o.Tinggi - ukuran.Y / 2) or (o.Atas and y - 0.15 or 0)
		bayang.Model:PivotTo(CFrame.new(posisi.x, dasar, posisi.z) * CFrame.Angles(0, posisi.r * math.pi / 2, 0))
	end
	petunjuk.Text = sah and "Tempatnya pas. Tekan ✓ Pasang." or ("❌ " .. (alasan or "Tidak bisa di sini."))
	tPasang.BackgroundColor3 = sah and HIJAU or hex("9A9A9A")
end

local function segarkanBilah()
	tPutar.Visible, tPasang.Visible, tBatal.Visible = pilih ~= nil, pilih ~= nil, pilih ~= nil
	tBawaan.Visible, tSelesai.Visible = pilih == nil, pilih == nil
	for _, t in daftarKardus:GetChildren() do
		if t:IsA("TextButton") then t:Destroy() end
	end
	if not data then return end
	if pilih then
		judul.Text = "Pindahkan: " .. TL.OBJEK[pilih].Nama
		return
	end
	judul.Text = "Atur Warung"
	local ada = 0
	for i, kunci in TL.URUT do
		local o = data.Objek[kunci]
		if o and o.Status == "Kardus" then
			ada += 1
			local t = tombol(daftarKardus, kunci, "📦 Pasang " .. TL.OBJEK[kunci].Nama, hex("B5844E"), UDim2.fromOffset(200, 40))
			t.LayoutOrder, t.TextSize = i, 14
			t.Activated:Connect(function() perintah:Fire(kunci) end)
		end
	end
	petunjuk.Text = ada > 0 and "Ketuk kardus di bawah, atau ketuk barang untuk memindahkannya."
		or "Ketuk barang yang ingin kamu pindahkan."
end

local function ambil()
	local ok, hasil = pcall(function() return Aksi:InvokeServer("keadaan") end)
	if ok and type(hasil) == "table" then data = hasil end
	return data
end

local function mulaiPindah(kunci)
	local o = data and data.Objek[kunci]
	if not o then return end
	pilih = kunci
	posisi = {x = o.x, z = o.z, r = o.r}
	gambarPenanda()
	segarkanBilah()
	segarkanUsulan()
end

local function batalPindah()
	pilih, posisi, seret = nil, nil, false
	gambarPenanda()
	segarkanBilah()
end

-- ===== Kamera dari atas =====
local function aturKamera()
	local kamera = workspace.CurrentCamera
	local layar = kamera.ViewportSize
	if layar.Y <= 0 then return end
	local setengah = math.tan(math.rad(kamera.FieldOfView) / 2)
	local jarak = math.max(24 / (setengah * layar.X / layar.Y), 24 / setengah) * 1.16
	-- Di antara dinding belakang (kartu judul) dan gerobak (tombol bawah).
	local pusat = Vector3.new(-17, 0, 1.5)
	kamera.CameraType = Enum.CameraType.Scriptable
	kamera.CFrame = CFrame.lookAt(pusat + Vector3.new(0, 48, 22).Unit * jarak, pusat)
end

local function sembunyikanAtap()
	local kampung = workspace:FindFirstChild("Kampung Juragan")
	local bangunan = kampung and kampung:FindFirstChild("Bangunan Warteg")
	if not bangunan then return end
	for _, b in bangunan:GetDescendants() do
		if b:IsA("BasePart") and b.Position.Y - b.Size.Y / 2 > 7.4 then
			table.insert(disembunyikan, b)
			b.LocalTransparencyModifier = 1
		end
	end
end

local function selesai()
	if not aktif then return end
	aktif = false
	sesi += 1
	batalPindah()
	penanda:ClearAllChildren()
	for _, b in disembunyikan do b.LocalTransparencyModifier = 0 end
	table.clear(disembunyikan)
	for g in guiLain do
		if g.Parent then g.Enabled = true end
	end
	table.clear(guiLain)
	atasKotak.Visible, bawah.Visible = false, false
	player:SetAttribute("AturWarung", nil)
	ProximityPromptService.Enabled = true
	local kamera = workspace.CurrentCamera
	kamera.CameraType = Enum.CameraType.Custom
	local orang = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if orang then kamera.CameraSubject = orang end
end

local function mulai(kunci)
	if player:GetAttribute("SedangMelayani") then return end
	if not aktif then
		if not ambil() or not data.Boleh then return end
		aktif = true
		sesi += 1
		player:SetAttribute("AturWarung", true)
		ProximityPromptService.Enabled = false
		for _, g in playerGui:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "TouchGui" then
				guiLain[g] = true
				g.Enabled = false
			end
		end
		atasKotak.Visible, bawah.Visible, tombolBuka.Visible = true, true, false
		aturKamera()
		sembunyikanAtap()
		local ini = sesi
		task.spawn(function()
			while aktif and sesi == ini do
				aturKamera() -- layar diputar / kamera direbut skrip lain
				if Lighting:GetAttribute("FaseWarung") ~= nil and Lighting:GetAttribute("FaseWarung") ~= "Standby" then selesai() end
				task.wait(0.5)
			end
		end)
	end
	if kunci and data.Objek[kunci] then
		mulaiPindah(kunci)
	else
		batalPindah()
	end
end

-- ===== Kirim ke server =====
local function kirim(apa, kunci, p)
	if sibuk then return end
	sibuk = true
	local ok, berhasil, info = pcall(function() return Aksi:InvokeServer(apa, kunci, p) end)
	ambil()
	sibuk = false
	if not aktif then return end
	if ok and berhasil then
		batalPindah()
	else
		gambarPenanda()
		segarkanUsulan()
	end
	petunjuk.Text = ok and (info or (berhasil and "Tersimpan." or "Gagal.")) or "Koneksi terputus. Coba lagi."
	if ok and not berhasil then petunjuk.Text = "❌ " .. petunjuk.Text end
end

local function pasang()
	if not pilih then return end
	if not sah then
		petunjuk.Text = "❌ " .. (alasan or "Tidak bisa di sini.")
		return
	end
	kirim("pindah", pilih, {x = posisi.x, z = posisi.z, r = posisi.r})
end

local function putar()
	if not pilih then return end
	if not TL.OBJEK[pilih].Dinding then posisi.r = (posisi.r + 1) % 4 end
	segarkanUsulan()
end

-- ===== Masukan =====
local function sinar(layar)
	local kamera = workspace.CurrentCamera
	return kamera:ScreenPointToRay(layar.X, layar.Y)
end

local function arahkan(layar)
	if not pilih then return end
	local r = sinar(layar)
	if math.abs(r.Direction.Y) < 1e-3 then return end
	local o = TL.OBJEK[pilih]
	local tinggi = o.Dinding and o.Tinggi or (o.Atas and 3 or 0)
	local t = (tinggi - r.Origin.Y) / r.Direction.Y
	if t <= 0 then return end
	local di = r.Origin + r.Direction * t
	if o.Dinding then
		posisi = TL.tempelDinding(pilih, di.X, di.Z)
	else
		posisi.x, posisi.z = TL.bulat(di.X), TL.bulat(di.Z)
	end
	segarkanUsulan()
end

local function barangDi(layar)
	local r = sinar(layar)
	local saring = RaycastParams.new()
	saring.FilterType = Enum.RaycastFilterType.Include
	saring.FilterDescendantsInstances = {penanda}
	local kena = workspace:Raycast(r.Origin, r.Direction * 500, saring)
	return kena and kena.Instance.Name
end

local function penunjuk(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

UserInputService.InputBegan:Connect(function(input, diproses)
	if not aktif or sibuk then return end
	if input.KeyCode == Enum.KeyCode.R then putar()
	elseif input.KeyCode == Enum.KeyCode.Return then pasang()
	elseif input.KeyCode == Enum.KeyCode.X then batalPindah()
	elseif penunjuk(input) and not diproses then
		local layar = Vector2.new(input.Position.X, input.Position.Y)
		if pilih then
			seret = true
			arahkan(layar)
		else
			local kunci = barangDi(layar)
			if kunci and data.Objek[kunci] then
				mulaiPindah(kunci)
			end
		end
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not aktif or not seret then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		arahkan(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if penunjuk(input) then seret = false end
end)

tPutar.Activated:Connect(putar)
tPasang.Activated:Connect(pasang)
tBatal.Activated:Connect(function()
	batalPindah()
end)
tSelesai.Activated:Connect(selesai)
local yakinBawaan = 0
tBawaan.Activated:Connect(function()
	if os.clock() - yakinBawaan > 3 then
		yakinBawaan = os.clock()
		petunjuk.Text = "Ketuk 🏠 Awal sekali lagi: semua barang bawaan kembali ke tempat semula."
		return
	end
	yakinBawaan = 0
	kirim("bawaan")
	gambarPenanda()
end)
tombolBuka.Activated:Connect(function() mulai() end)
perintah.Event:Connect(mulai)
player.CharacterRemoving:Connect(selesai)

-- Tombol pembuka hanya muncul sebelum warung dibuka.
while true do
	local fase = Lighting:GetAttribute("FaseWarung")
	local hp = player:GetAttribute("PasokHPBuka")
	tombolBuka.Visible = not aktif and (fase == nil or fase == "Standby") and not hp
		and not player:GetAttribute("SedangMelayani") and not playerGui:GetAttribute("PanelJuraganTerbuka")
		and player:GetAttribute("DataLoaded") == true
	task.wait(0.3)
end
