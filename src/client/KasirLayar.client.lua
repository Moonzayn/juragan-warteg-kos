--[[
KasirLayar: menggambar bon di layar komputer kasir (SurfaceGui 1024x600).
Datanya HANYA dari ReplicatedStorage.BonKasir.State yang dibuat server, sama
dengan Bon Pesanan di GUI pemain. Tidak ada harga atau total dihitung di sini.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local player = Players.LocalPlayer
local model = workspace:WaitForChild("KomputerKasirJW", 30)
local bonKasir = ReplicatedStorage:WaitForChild("BonKasir", 30)
if not model or not bonKasir then return end
local bidang = model:WaitForChild("LayarGUI", 15)

local function hex(h) return Color3.fromHex(h) end
local HIJAU_GELAP, HIJAU, GADING = hex("0E3D2E"), hex("145643"), hex("FFF6DC")
local KUNING, MERAH, CERAH, ABU = hex("FFC93C"), hex("D83A2C"), hex("5FA873"), hex("D9CDB1")

local gui = Instance.new("SurfaceGui")
gui.Name = "BonKasirGui"
gui.Adornee = bidang
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
gui.CanvasSize = Vector2.new(1024, 600)
gui.LightInfluence = 0
gui.Brightness = 1
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Rel kaca etalase melintang di depan layar dilihat dari kamera melayani.
local function aturDiAtas() gui.AlwaysOnTop = player:GetAttribute("SedangMelayani") == true end
player:GetAttributeChangedSignal("SedangMelayani"):Connect(aturDiAtas)
aturDiAtas()

local function sudut(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o end
local function kotak(induk, x, y, w, h, warna, r)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BorderSizePixel = warna, 0
	f.Parent = induk
	if r then sudut(f, r) end
	return f
end
local function teks(induk, x, y, w, h, isi, ukuran, warna, rata)
	local t = Instance.new("TextLabel")
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	t.BackgroundTransparency = 1
	t.FontFace = Tema.Font.EkstraTebal
	t.TextSize, t.TextColor3, t.Text = ukuran, warna, isi
	t.TextXAlignment = rata or Enum.TextXAlignment.Center
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = induk
	return t
end

local latar = kotak(gui, 0, 0, 1024, 600, HIJAU_GELAP)
for i = 0, 15 do
	if i < 5 or i > 10 then kotak(latar, i * 64, 0, 64, 40, i % 2 == 0 and MERAH or GADING, 14) end
end
teks(latar, 312, 6, 400, 44, "JURAGAN", 40, KUNING)
teks(latar, 312, 46, 400, 40, "WARTEG", 36, GADING)

local pilNama = kotak(latar, 28, 96, 440, 52, GADING, 26)
local nama = teks(pilNama, 22, 0, 400, 52, "", 30, HIJAU, Enum.TextXAlignment.Left)
local pilNomor = kotak(latar, 736, 96, 260, 52, GADING, 26)
local nomor = teks(pilNomor, 0, 0, 260, 52, "", 30, HIJAU)

local kartu = kotak(latar, 28, 160, 632, 306, HIJAU, 18)
local daftar = Instance.new("ScrollingFrame")
daftar.Position, daftar.Size = UDim2.fromOffset(8, 8), UDim2.fromOffset(616, 290)
daftar.BackgroundTransparency, daftar.BorderSizePixel, daftar.ScrollBarThickness = 1, 0, 0
daftar.CanvasSize = UDim2.new()
daftar.Parent = kartu
local kosong = teks(kartu, 0, 110, 632, 80, "MENUNGGU PESANAN", 40, GADING)

local ringkas = kotak(latar, 676, 160, 320, 306, GADING, 18)
teks(ringkas, 18, 10, 284, 34, "Subtotal", 28, HIJAU, Enum.TextXAlignment.Left)
local subtotal = teks(ringkas, 18, 44, 284, 44, "Rp0", 36, HIJAU, Enum.TextXAlignment.Right)
teks(ringkas, 18, 96, 120, 36, "Tip", 28, HIJAU, Enum.TextXAlignment.Left)
local tip = teks(ringkas, 138, 96, 164, 36, "—", 32, HIJAU, Enum.TextXAlignment.Right)
local panelTotal = kotak(ringkas, 14, 148, 292, 144, KUNING, 16)
teks(panelTotal, 0, 12, 292, 36, "TOTAL", 36, HIJAU_GELAP)
local total = teks(panelTotal, 0, 52, 292, 76, "Rp0", 56, HIJAU_GELAP)

local barLatar = kotak(latar, 28, 492, 330, 30, HIJAU, 15)
local barIsi = kotak(barLatar, 0, 0, 0, 30, CERAH, 15)
local pilDetik = kotak(latar, 368, 484, 110, 46, GADING, 23)
local detik = teks(pilDetik, 0, 0, 110, 46, "", 28, HIJAU)
local pilStatus = kotak(latar, 492, 482, 232, 52, ABU, 26)
local status = teks(pilStatus, 0, 0, 232, 52, "IDLE", 34, HIJAU_GELAP)
local tombol = kotak(latar, 740, 478, 256, 62, ABU, 22)
local tombolTeks = teks(tombol, 0, 0, 256, 62, "SAJIKAN", 34, HIJAU_GELAP)
local skalaTombol = Instance.new("UIScale") skalaTombol.Parent = tombol
local tunai = teks(latar, 28, 550, 480, 40, "TUNAI  —", 30, GADING, Enum.TextXAlignment.Left)
local kembali = teks(latar, 516, 550, 480, 40, "KEMBALIAN  —", 30, GADING, Enum.TextXAlignment.Right)

local cap = teks(kartu, 190, 100, 250, 96, "LUNAS", 66, MERAH)
cap.BackgroundTransparency, cap.BackgroundColor3, cap.Rotation, cap.ZIndex, cap.Visible = 0.1, GADING, -12, 5, false
sudut(cap, 16)
local struk = kotak(latar, 740, 292, 200, 0, Color3.new(1, 1, 1), 6)
struk.ZIndex, struk.ClipsDescendants = 6, true
teks(struk, 0, 8, 200, 30, "STRUK", 26, HIJAU_GELAP)
local strukTotal = teks(struk, 0, 42, 200, 30, "", 26, HIJAU_GELAP)
for i = 0, 3 do kotak(struk, 24, 80 + i * 14, 152 - (i % 2) * 40, 5, ABU) end
struk.Visible = false

local bunyi = Instance.new("Sound") bunyi.SoundId = "rbxasset://sounds/electronicpingshort.wav" bunyi.Volume = 0.35 bunyi.Parent = SoundService
local bunyiSalah = Instance.new("Sound") bunyiSalah.SoundId = "rbxasset://sounds/uuhhh.mp3" bunyiSalah.Volume = 0.3 bunyiSalah.Parent = SoundService
local function mainkan(suara, nada)
	if not player:GetAttribute("SedangMelayani") then return end
	suara.PlaybackSpeed = nada or 1
	suara:Play()
end

local function kedip(o, warnaAwal, warnaAkhir, lama)
	o.BackgroundColor3 = warnaAwal
	TweenService:Create(o, TweenInfo.new(lama or 0.25), {BackgroundColor3 = warnaAkhir}):Play()
end

local nilaiTotal = Instance.new("NumberValue")
nilaiTotal.Changed:Connect(function(v) total.Text = Tema.Rupiah(math.floor(v + 0.5)) end)

local baris = {} -- [urutan] = {Frame, ...}
local function buatBaris(i)
	local f = kotak(daftar, 0, (i - 1) * 58, 616, 54, GADING, 12)
	local cek = kotak(f, 10, 11, 32, 32, GADING, 16)
	local garis = Instance.new("UIStroke") garis.Color, garis.Thickness = HIJAU, 3 garis.Parent = cek
	local tanda = teks(cek, 0, 0, 32, 32, "", 26, Color3.new(1, 1, 1))
	local ikon = kotak(f, 54, 9, 36, 36, KUNING, 18)
	local gradasi = Instance.new("UIGradient") gradasi.Rotation = 90 gradasi.Parent = ikon
	local n = teks(f, 102, 0, 310, 54, "", 29, HIJAU_GELAP, Enum.TextXAlignment.Left)
	local coret = kotak(f, 102, 27, 0, 3, HIJAU_GELAP)
	local jumlah = teks(f, 420, 11, 56, 32, "", 24, HIJAU_GELAP)
	jumlah.BackgroundTransparency, jumlah.BackgroundColor3 = 0, KUNING
	sudut(jumlah, 8)
	local harga = teks(f, 482, 0, 122, 54, "", 30, HIJAU_GELAP, Enum.TextXAlignment.Right)
	baris[i] = {F = f, Cek = cek, Tanda = tanda, Gradasi = gradasi, Nama = n, Coret = coret, Jumlah = jumlah, Harga = harga}
	return baris[i]
end

local WARNA_LAUK = {
	Kangkung = {"459832", "1C642F"}, Perkedel = {"FFCC55", "B86924"}, TempeGoreng = {"E88B2A", "B85821"},
	AyamGoreng = {"F79323", "B44A17"}, Rendang = {"84381C", "652917"}, TelurBalado = {"FFFCED", "AD2016"},
	NasiPutih = {"FFFCED", "D9CDB1"}, SopSayur = {"FFBC3D", "459832"}, TahuGoreng = {"FFCD68", "B86924"},
	IkanKembung = {"DE8428", "465064"}, Sambal = {"DF321E", "465064"}, TelurDadar = {"FFC93C", "DE8428"},
	SateUsus = {"C36B2A", "FFDEA0"}, TerongBalado = {"6B3A7A", "DF321E"}, BakwanJagung = {"FFCD68", "DE8428"},
}

local bon, sebelumnya = {Status = "IDLE"}, {Status = "IDLE", Items = {}}

local function gambar()
	local ada = bon.Status ~= "IDLE"
	local baru = bon.Id ~= sebelumnya.Id
	kosong.Visible = not ada
	nama.Text = ada and (bon.Nama .. (bon.Bungkus and " · BUNGKUS" or "")) or "—"
	nomor.Text = ada and string.format("ANTREAN %03d", bon.Nomor or 0) or "ANTREAN —"
	local items = bon.Items or {}
	for i, item in ipairs(items) do
		local b = baris[i] or buatBaris(i)
		local lama = not baru and sebelumnya.Items and sebelumnya.Items[i]
		b.F.Visible = true
		local latarBaris = item.Status == "selesai" and hex("DCEED8") or item.Status == "salah" and hex("FAD9D3")
			or item.Status == "habis" and hex("E5DDD0") or hex("FFF0CB")
		if not lama or lama.Status ~= item.Status or lama.Kunci ~= item.Kunci then
			kedip(b.F, item.Status == "salah" and MERAH or hex("FFE6A1"), latarBaris, item.Status == "salah" and 0.5 or 0.25)
		else
			b.F.BackgroundColor3 = latarBaris
		end
		b.Cek.BackgroundColor3 = item.Status == "selesai" and CERAH or item.Status == "salah" and MERAH or GADING
		b.Tanda.Text = item.Status == "selesai" and "✓" or item.Status == "salah" and "×" or ""
		local w = WARNA_LAUK[item.Kunci]
		if w then
			b.Gradasi.Color = ColorSequence.new(hex(w[1]), hex(w[2]))
			b.Gradasi.Parent.BackgroundColor3 = Color3.new(1, 1, 1)
		end
		b.Nama.Text = item.Status == "habis" and (item.Nama .. "  (HABIS)") or item.Nama
		b.Coret.Size = UDim2.fromOffset(item.Status == "habis" and math.min(310, b.Nama.TextBounds.X) or 0, 3)
		b.Jumlah.Text = "x" .. item.Jumlah
		b.Harga.Text = item.Status == "salah" and "salah" or Tema.Rupiah(item.Harga)
	end
	for i = #items + 1, #baris do baris[i].F.Visible = false end
	daftar.CanvasSize = UDim2.fromOffset(0, #items * 58)
	daftar.CanvasPosition = Vector2.new(0, math.max(0, #items * 58 - 290))

	subtotal.Text = Tema.Rupiah(bon.Subtotal or 0)
	tip.Text = bon.Tip and Tema.Rupiah(bon.Tip) or "—"
	local nilai = bon.Total or 0
	if nilai ~= nilaiTotal.Value then
		if baru then nilaiTotal.Value = nilai
		else TweenService:Create(nilaiTotal, TweenInfo.new(0.3), {Value = nilai}):Play() end
	end
	total.Text = Tema.Rupiah(math.floor(nilaiTotal.Value + 0.5))

	local s = bon.Status
	panelTotal.BackgroundColor3 = s == "KESAL" and MERAH or KUNING
	status.Text = ({IDLE = "IDLE", BARU = "BARU", SIAP = "✓ SIAP", SALAH = "PERIKSA", LUNAS = "LUNAS", KESAL = "KESAL"})[s] or s
	pilStatus.BackgroundColor3 = (s == "SIAP" or s == "LUNAS") and CERAH or (s == "SALAH" or s == "KESAL") and MERAH
		or s == "BARU" and KUNING or ABU
	status.TextColor3 = (s == "SALAH" or s == "KESAL") and Color3.new(1, 1, 1) or HIJAU_GELAP
	local bisa = s == "SIAP" or s == "SALAH"
	tombol.BackgroundColor3 = bisa and KUNING or ABU
	tombolTeks.TextTransparency = bisa and 0 or 0.45
	tunai.Text = s == "LUNAS" and ("TUNAI  " .. Tema.Rupiah(bon.Tunai or 0)) or "TUNAI  —"
	kembali.Text = s == "LUNAS" and ("KEMBALIAN  " .. Tema.Rupiah(bon.Kembalian or 0)) or "KEMBALIAN  —"
	cap.Visible = s == "LUNAS"
	struk.Visible = s == "LUNAS"
	if not ada then detik.Text = "—" barIsi.Size = UDim2.fromOffset(0, 30) end

	if s ~= sebelumnya.Status or baru then
		if s == "BARU" and baru then mainkan(bunyi, 1.2)
		elseif s == "SIAP" then
			mainkan(bunyi, 1.6)
			skalaTombol.Scale = 1.08
			TweenService:Create(skalaTombol, TweenInfo.new(0.45), {Scale = 1}):Play()
		elseif s == "SALAH" or s == "KESAL" then mainkan(bunyiSalah, 1)
		elseif s == "LUNAS" then
			mainkan(bunyi, 0.8)
			strukTotal.Text = Tema.Rupiah(bon.Total or 0)
			struk.Size = UDim2.fromOffset(200, 0)
			TweenService:Create(struk, TweenInfo.new(0.8), {Size = UDim2.fromOffset(200, 140)}):Play()
			cap.TextSize = 96
			TweenService:Create(cap, TweenInfo.new(0.3, Enum.EasingStyle.Back), {TextSize = 66}):Play()
		end
	end
	sebelumnya = bon
end

local function baca()
	local ok, data = pcall(HttpService.JSONDecode, HttpService, bonKasir:GetAttribute("State") or "")
	bon = ok and type(data) == "table" and data or {Status = "IDLE"}
	gambar()
end
bonKasir:GetAttributeChangedSignal("State"):Connect(baca)
baca()

-- Timer kesabaran berhenti saat lunas atau pelanggan pergi.
local terakhir = 0
RunService.Heartbeat:Connect(function()
	if os.clock() - terakhir < 0.1 then return end
	terakhir = os.clock()
	if bon.Status == "IDLE" then
		barLatar.BackgroundTransparency = 0.2 + 0.3 * (1 + math.sin(os.clock() * 3.5)) / 2
		return
	end
	barLatar.BackgroundTransparency = 0
	if bon.Status == "LUNAS" or bon.Status == "KESAL" or not bon.Sejak then return end
	local sisa = math.max(0, bon.Sabar - (workspace:GetServerTimeNow() - bon.Sejak))
	local rasio = bon.Sabar > 0 and math.clamp(sisa / bon.Sabar, 0, 1) or 0
	barIsi.Size = UDim2.fromOffset(math.floor(330 * rasio), 30)
	barIsi.BackgroundColor3 = rasio > 0.5 and CERAH or rasio > 0.2 and KUNING or MERAH
	detik.Text = math.ceil(sisa) .. " dtk"
end)
