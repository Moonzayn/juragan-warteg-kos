--[[
Buku langganan: daftar pelanggan tetap, favorit, jumlah kunjungan, dan hadiah
berikutnya. Hanya tampilan; isinya dari server. Tombol L atau "Langganan".
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Buku = ReplicatedStorage:WaitForChild("MelayaniRemotes"):WaitForChild("BukuLangganan")
local player = Players.LocalPlayer

local hex = Color3.fromHex
local HIJAU, HIJAU_TUA, GADING, TINTA = hex("1F6B45"), hex("173F2C"), hex("FFF7E6"), hex("17231C")
local KUNING, MERAH, PUTIH, COKELAT = hex("FFC928"), hex("B32D25"), hex("FFFFFF"), hex("6B5A45")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "BukuGui", false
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
local function tombol(induk, isi, warna, warnaTeks)
	local t = Instance.new("TextButton")
	t.BackgroundColor3, t.BorderSizePixel = warna, 0
	t.Text, t.TextSize, t.TextColor3 = isi, 18, warnaTeks
	t.FontFace = Tema.Font.EkstraTebal
	t.Parent = induk
	sudut(t, 12)
	return t
end

-- Di sebelah kanan tombol Stok (HP pemasok). Lapisannya di bawah panel HP.
local guiTombol = gui:Clone()
guiTombol.Name, guiTombol.DisplayOrder, guiTombol.Parent = "BukuTombolGui", Tema.Lapisan.HUD, gui.Parent
local buka = tombol(guiTombol, "📖 Langganan", GADING, TINTA)
buka.Name = "TombolBuku"
buka.AnchorPoint = Vector2.new(0, 1)
local function letakkan()
	if UserInputService.TouchEnabled then
		local lega = gui.AbsoluteSize.X >= 700
		buka.Size = UDim2.fromOffset(128, 48)
		buka.Position = UDim2.new(0, 268, 1, lega and -14 or -82)
	else
		buka.Size = UDim2.fromOffset(142, 52)
		buka.Position = UDim2.new(0, 140, 1, -14)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(letakkan)
letakkan()

local panel = kotak(gui, 0, 0, 440, 560, GADING, 20)
panel.Name = "Buku"
panel.AnchorPoint, panel.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
panel.Active, panel.Visible = true, false
local skala = Instance.new("UIScale")
skala.Parent = panel
local function sesuaikan()
	local u = gui.AbsoluteSize
	if u.X <= 0 then return end
	skala.Scale = math.clamp(math.min((u.Y - 16) / 560, (u.X - 16) / 440), 0.45, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikan)
sesuaikan()

local kepala = kotak(panel, 0, 0, 440, 56, HIJAU_TUA, 20)
teks(kepala, 18, 0, 320, 56, "Buku Langganan", 24, GADING)
local tutup = tombol(kepala, "X", MERAH, PUTIH)
tutup.Position, tutup.Size = UDim2.fromOffset(386, 6), UDim2.fromOffset(44, 44)
local daftar = Instance.new("ScrollingFrame")
daftar.Position, daftar.Size = UDim2.fromOffset(10, 64), UDim2.fromOffset(420, 486)
daftar.BackgroundTransparency, daftar.BorderSizePixel, daftar.ScrollBarThickness = 1, 0, 6
daftar.Parent = panel

local function gambar(isi)
	daftar:ClearAllChildren()
	for i, o in isi do
		local k = kotak(daftar, 0, (i - 1) * 100, 408, 94, PUTIH)
		teks(k, 12, 6, 250, 24, o.Nama, 19)
		teks(k, 262, 6, 134, 24, o.Kunjungan .. " kunjungan", 15, HIJAU, Enum.TextXAlignment.Right)
		teks(k, 12, 30, 384, 20, "Favorit: " .. table.concat(o.Favorit, ", "), 14, COKELAT)
		local catatan
		if not o.Terbuka then catatan = "Mulai datang di level " .. o.Level
		elseif o.Kecewa then catatan = "Sedang kecewa, belum mau datang"
		elseif o.Berikut then catatan = string.format("Hadiah %d koin di kunjungan ke-%d • tip +%d%%", o.Hadiah, o.Berikut, o.Tip)
		else catatan = "Semua hadiah sudah didapat • tip +" .. o.Tip .. "%" end
		teks(k, 12, 52, 384, 20, catatan, 14, o.Kecewa and MERAH or TINTA)
		local dasar = kotak(k, 12, 78, 384, 8, hex("E8DCC0"), 4)
		local penuh = math.clamp(o.Kunjungan / (o.Berikut or 10), 0, 1)
		if penuh > 0 then kotak(dasar, 0, 0, math.floor(384 * penuh), 8, KUNING, 4) end
	end
	daftar.CanvasSize = UDim2.fromOffset(0, #isi * 100)
end

local function atur(terbuka)
	if player:GetAttribute("SedangMelayani") then terbuka = false end
	panel.Visible = terbuka
	if not terbuka then return end
	sesuaikan()
	task.spawn(function()
		local ok, isi = pcall(function() return Buku:InvokeServer() end)
		if ok and isi and panel.Visible then gambar(isi) end
	end)
end

buka.Activated:Connect(function() atur(not panel.Visible) end)
tutup.Activated:Connect(function() atur(false) end)
UserInputService.InputBegan:Connect(function(input, diproses)
	if diproses or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.L then atur(not panel.Visible) end
end)
player:GetAttributeChangedSignal("SedangMelayani"):Connect(function()
	local melayani = player:GetAttribute("SedangMelayani") == true
	buka.Visible = not melayani
	if melayani then panel.Visible = false end
end)
