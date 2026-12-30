--[[
PENEMPATAN:
Simpan file ini sebagai StarterPlayer/StarterPlayerScripts/MelayaniClient.client.lua.
GUI, highlight, kamera FPS, input mouse, input sentuh, dan panel stok dibuat otomatis.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Skala = require(ReplicatedStorage:WaitForChild("SkalaWarteg"))
local C = Tema.Warna
local HUD = require(script.Parent:WaitForChild("TataLetakHUD"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("MelayaniRemotes", 15)
if not remotes then warn("[MelayaniClient] MelayaniRemotes tidak ditemukan"); return end
local RequestStart = remotes:WaitForChild("RequestStart", 15)
local RequestExit = remotes:WaitForChild("RequestExit", 15)
local PickItem = remotes:WaitForChild("PickItem", 15)
local ServeOrder = remotes:WaitForChild("ServeOrder", 15)
local BuyStock = remotes:WaitForChild("BuyStock", 15)
local Event = remotes:WaitForChild("Event", 15)
local GetInitialState = remotes:WaitForChild("GetInitialState", 15)

local initial
for _ = 1, 10 do
	initial = GetInitialState:InvokeServer()
	if initial then break end
	task.wait(1.2)
end
if not initial then warn("[MelayaniClient] Gagal ambil state awal"); return end
local menu = initial.Menu
local stocks = initial.Stock
local restockAmount = initial.RestockAmount
local bakiFolder = workspace:WaitForChild("BakiLauk", 15)
if not bakiFolder then warn("[MelayaniClient] BakiLauk tidak ditemukan"); return end
local hitboxRaycast = RaycastParams.new()
hitboxRaycast.FilterType = Enum.RaycastFilterType.Include

local sinkronLabel
local function refreshHitboxes()
	local hitboxes = {}
	for _, item in bakiFolder:GetChildren() do
		local hitbox = item:FindFirstChild("Hitbox")
		if hitbox and hitbox:IsA("BasePart") then table.insert(hitboxes, hitbox) end
	end
	hitboxRaycast.FilterDescendantsInstances = hitboxes
	if sinkronLabel then sinkronLabel() end
end

bakiFolder.DescendantAdded:Connect(function(part)
	if part.Name == "Hitbox" then refreshHitboxes() end
end)
bakiFolder.DescendantRemoving:Connect(function(part)
	if part.Name == "Hitbox" then task.defer(refreshHitboxes) end
end)
refreshHitboxes()

local active = false
local cameraOrigin = initial.Camera
local cursorView = cameraOrigin
local servingView = cameraOrigin
local cursorPoint
local skipLookFrame = false
local yaw, pitch = 0, 0
local parallax = 0
local preferLock = true
local locked = false
local currentOrder = nil
local batasBaki, ukuranBon
local draggingTouch = false
local touchMoved = false
local lastTouchPosition = nil
local lastZoneRequest = 0
local suppressAutoStart = false
local outsideZoneSince
local shopOpen = false
local savedCameraType
local savedCameraSubject
local savedFieldOfView
local savedPlayerList
local avatarTransparency = {}
local avatarListener

local gui = Instance.new("ScreenGui")
gui.Name = "MelayaniGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD
local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui

local layoutRoot = Instance.new("Frame")
layoutRoot.Name = "AmanLayar"
layoutRoot.Size = UDim2.fromScale(1, 1)
layoutRoot.BackgroundTransparency = 1
layoutRoot.Parent = gui

local function button(parent, name, text, style)
	return Tema.BuatTombol(parent, name, text, UDim2.fromOffset(120, 48), UDim2.new(), style)
end

local startButton = button(layoutRoot, "Mulai", "Mulai melayani", "Utama")
startButton.AnchorPoint = Vector2.new(.5, 1)
startButton.Visible = false

-- Logo tenda tengah atas (hanya desktop, saat melayani).
-- Logo kecil di atas yang memudar saat melayani, supaya etalase dan pelanggan terlihat.
local logo = Instance.new("CanvasGroup")
logo.Name, logo.BackgroundTransparency, logo.Active = "WadahLogo", 1, false
logo.Size = UDim2.fromOffset(357, 69)
logo.Parent = layoutRoot
Tema.Logo(logo)
logo.AnchorPoint = Vector2.new(.5, 0)
logo.Position = UDim2.new(.5, 0, 0, 2)
logo.Visible = false
local logoScale = Instance.new("UIScale")
logoScale.Parent = logo

-- Pill uang mockup: koin + saldo + tombol + (membuka panel stok).
local moneyFrame = Tema.Pill(layoutRoot, "SaldoMelayani", UDim2.fromOffset(246, 54), UDim2.new())
local coinLabel = Tema.Label(moneyFrame, "Koin", "💰", UDim2.fromOffset(44, 44), UDim2.fromOffset(8, 5), 30, true)
local moneyLabel = Tema.Label(moneyFrame, "Saldo", "Rp0", UDim2.new(1, -104, 1, 0), UDim2.fromOffset(54, 0), 28, true)
moneyLabel.FontFace = Tema.Font.EkstraTebal
moneyLabel.TextColor3 = C.TeksTerang
moneyLabel.TextXAlignment = Enum.TextXAlignment.Left
Tema.Muat(moneyLabel)
local plusButton = Instance.new("TextButton")
plusButton.Name = "TambahStok"
plusButton.AnchorPoint = Vector2.new(1, .5)
plusButton.Size = UDim2.fromOffset(38, 38)
plusButton.Position = UDim2.new(1, -8, .5, 0)
plusButton.Text = ""
plusButton.TextSize = 28
plusButton.FontFace = Tema.Font.EkstraTebal
plusButton.TextColor3 = C.TeksTerang
plusButton.BackgroundColor3 = C.PlusHijau
plusButton.AutoButtonColor = false
plusButton.BorderSizePixel = 0
plusButton.Parent = moneyFrame
Tema.Sudut(plusButton, 12)
Tema.Bingkai(plusButton, C.PlusHijauGelap, 2)
Tema.GradienAsli(plusButton, C.PlusHijau, C.PlusHijauGelap)
local tandaTambah = Tema.Label(plusButton,"Plus","+",UDim2.fromScale(1,1),UDim2.new(),28,true)
tandaTambah.TextColor3 = C.TeksTerang
tandaTambah.Active = false

local modeLabel = button(layoutRoot, "ModeMelayani", "🔒 LOCK · Tab", "Krem")
modeLabel.TextSize = 16

-- Bar bawah kayu: Keluar kiri, hint tengah, Beli Stok + SAJIKAN kanan.
local barBawah = Instance.new("Frame")
barBawah.Name = "BarBawahKayu"
barBawah.AnchorPoint = Vector2.new(0, 1)
barBawah.Size = UDim2.new(1, 0, 0, 98)
barBawah.Position = UDim2.new(0, 0, 1, 0)
barBawah.BackgroundColor3 = C.KayuAtas
barBawah.BorderSizePixel = 0
barBawah.Active = false
barBawah.Visible = false
barBawah.Parent = layoutRoot
Tema.GradienAsli(barBawah, C.KayuAtas, C.KayuBawah)
local barGaris = Instance.new("Frame")
barGaris.Name = "GarisEmasBar"
barGaris.Size = UDim2.new(1, 0, 0, 3)
barGaris.BackgroundColor3 = C.Emas
barGaris.BackgroundTransparency = .35
barGaris.BorderSizePixel = 0
barGaris.Active = false
barGaris.Parent = barBawah

local hintLabel = Tema.Label(barBawah, "HintKontrol",
	"🖱 Klik: Pilih Menu    F  Sajikan Pesanan    B  HP Stok    Tab  Lock / Unlock",
	UDim2.fromOffset(520, 34), UDim2.new(), 12, true)
hintLabel.AnchorPoint = Vector2.new(.5, .5)
hintLabel.Position = UDim2.new(.5, 0, .5, 0)
hintLabel.BackgroundColor3 = C.HintLatar
hintLabel.BackgroundTransparency = .25
hintLabel.TextColor3 = C.TeksTerang
Tema.Sudut(hintLabel, Tema.Radius.Pil)

local exitButton = button(barBawah, "Keluar", "🚪 Keluar (Q)", "Hantu")
exitButton.AnchorPoint = Vector2.new(0, .5)
exitButton.FontFace = Tema.Font.EkstraTebal
local serveButton = button(barBawah, "Sajikan", "🍽️ SAJIKAN (F)", "Utama")
serveButton.AnchorPoint = Vector2.new(1, .5)
serveButton.FontFace = Tema.Font.EkstraTebal
Tema.RadiusTombol(serveButton, Tema.Radius.Sajikan)
local shopToggle = button(barBawah, "BeliStok", "📱 Stok (B)", "Sekunder")
shopToggle.AnchorPoint = Vector2.new(1, .5)
shopToggle.FontFace = Tema.Font.EkstraTebal
local serveReason = Tema.Label(barBawah, "AlasanSajikan", "", UDim2.fromOffset(340, 24), UDim2.new(), 15, true)
serveReason.AnchorPoint = Vector2.new(.5, .5)
serveReason.TextXAlignment = Enum.TextXAlignment.Center
serveReason.TextColor3 = C.TeksTerang
serveReason.BackgroundColor3 = C.HintLatar
serveReason.BackgroundTransparency = .3
Tema.Sudut(serveReason, Tema.Radius.Pil)

local shopShade = Instance.new("Frame")
shopShade.Name = "TiraiStok"
shopShade.Size = UDim2.fromScale(1,1)
shopShade.BackgroundColor3 = C.Bayang
shopShade.BackgroundTransparency = .45
shopShade.BorderSizePixel = 0
shopShade.Visible = false
shopShade.Active = true
shopShade.ZIndex = Tema.Lapisan.Tirai - 1
shopShade.Parent = layoutRoot
local shopFrame = Tema.Kartu(layoutRoot, "PanelStok", UDim2.fromOffset(760,560), UDim2.fromScale(.5,.5), true)
shopFrame.AnchorPoint = Vector2.new(.5,.5)
shopFrame.Visible = false
shopFrame.ZIndex = Tema.Lapisan.Tirai
local shopScale = Instance.new("UIScale")
shopScale.Parent = shopFrame
local stockHeader = Instance.new("Frame")
stockHeader.Name = "KepalaStok"
stockHeader.Size = UDim2.new(1,0,0,74)
stockHeader.BackgroundColor3 = C.PilHijau
stockHeader.BorderSizePixel = 0
stockHeader.ZIndex = Tema.Lapisan.Tirai + 1
stockHeader.Parent = shopFrame
Tema.Sudut(stockHeader, Tema.Radius.Panel)
Tema.Gradien(stockHeader, Color3.fromRGB(150, 165, 155))
local stockTitle = Tema.Label(stockHeader, "Judul", "Belanja stok", UDim2.new(1,-65,0,32), UDim2.fromOffset(16,6), 24, true)
stockTitle.TextXAlignment = Enum.TextXAlignment.Left
stockTitle.FontFace = Tema.Font.Logo
stockTitle.TextColor3, stockTitle.ZIndex = C.TulisanLogo, Tema.Lapisan.Tirai+2
local stockBalance = Tema.Label(stockHeader, "Saldo", "", UDim2.new(1,-72,0,25), UDim2.fromOffset(16,40), 16, true)
stockBalance.TextXAlignment = Enum.TextXAlignment.Left
stockBalance.TextColor3, stockBalance.ZIndex = C.Kertas, Tema.Lapisan.Tirai+2
local closeShop = button(stockHeader, "TutupStok", "×", "Hantu")
closeShop.Size = UDim2.fromOffset(48,48)
closeShop.Position = UDim2.new(1,-60,0,12)
closeShop.ZIndex = Tema.Lapisan.Tirai + 2

local stockTabs = Instance.new("Frame")
stockTabs.Name = "FilterStok"
stockTabs.Size = UDim2.new(1,-24,0,44)
stockTabs.Position = UDim2.fromOffset(12,84)
stockTabs.BackgroundTransparency = 1
stockTabs.ZIndex = Tema.Lapisan.Tirai + 1
stockTabs.Parent = shopFrame
local filterNames = {"Semua","Menipis","Terkunci"}
local filterButtons = {}
local stockFilter = "Semua"
for i, name in filterNames do
	local tab = button(stockTabs, name, name, i==1 and "Sekunder" or "Hantu")
	tab.Size = UDim2.new(1/3,-6,1,0)
	tab.Position = UDim2.new((i-1)/3,3,0,0)
	tab.ZIndex = Tema.Lapisan.Tirai+2
	filterButtons[name] = tab
end
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "DaftarStok"
scroll.Size = UDim2.new(1,-24,1,-152)
scroll.Position = UDim2.fromOffset(12,140)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.ScrollBarImageColor3 = C.Daun
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.ZIndex = Tema.Lapisan.Tirai+1
scroll.Parent = shopFrame
local grid = Instance.new("UIGridLayout")
grid.Name = "GridStok"
grid.CellPadding = UDim2.fromOffset(10,10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = scroll
local emptyStock = Tema.Label(shopFrame,"TidakAdaStok","Tidak ada stok menipis.",UDim2.new(1,-24,0,48),UDim2.fromOffset(12,152),16,true)
emptyStock.Visible = false
emptyStock.ZIndex = Tema.Lapisan.Tirai+2

-- Bon Pesanan kertas mockup: header krem tua, baris checkbox, footer
-- progress + counter, pill timer kesabaran kuning.
local orderFrame = Instance.new("Frame")
orderFrame.Name = "BonPesanan"
orderFrame.AnchorPoint = Vector2.new(1, 0)
orderFrame.Size = UDim2.fromOffset(307, 222)
orderFrame.BackgroundColor3 = C.BonKertas
orderFrame.BorderSizePixel = 0
orderFrame.Active = false
orderFrame.Visible = false
orderFrame.Parent = layoutRoot
Tema.Sudut(orderFrame, 16)
Tema.Bingkai(orderFrame, C.BonOutline, 2)
Tema.GradienAsli(orderFrame, C.BonKertas, C.KertasLembut)
local orderHeader = Instance.new("Frame")
orderHeader.Name = "KepalaBon"
orderHeader.Size = UDim2.new(1, 0, 0, 52)
orderHeader.BackgroundColor3 = C.BonHeader
orderHeader.BorderSizePixel = 0
orderHeader.Active = false
orderHeader.Parent = orderFrame
Tema.Sudut(orderHeader, 16)
local orderTitle = Tema.Label(orderHeader, "Judul", "📋 Bon Pesanan", UDim2.new(1,-28,0,44), UDim2.fromOffset(14, 4), 30, true)
orderTitle.FontFace = Tema.Font.Logo
orderTitle.TextColor3 = C.BonJudul
orderTitle.TextXAlignment = Enum.TextXAlignment.Left
Tema.Muat(orderTitle) -- judul bon panjang ("+Teh Hangat") mengecil, tidak dipotong
local rowsFrame = Instance.new("ScrollingFrame")
rowsFrame.Name = "BarisPesanan"
rowsFrame.Size = UDim2.new(1, -20, 1, -116)
rowsFrame.Position = UDim2.fromOffset(10, 56)
rowsFrame.BackgroundTransparency = 1
rowsFrame.BorderSizePixel = 0
rowsFrame.Active = false
rowsFrame.ClipsDescendants = true
rowsFrame.Parent = orderFrame
rowsFrame.ScrollingDirection = Enum.ScrollingDirection.Y
rowsFrame.ScrollBarThickness = 4
rowsFrame.ScrollBarImageColor3 = C.BonOutline
rowsFrame.CanvasSize = UDim2.new()
local orderFooter = Instance.new("Frame")
orderFooter.Name = "KakiBon"
orderFooter.AnchorPoint = Vector2.new(0, 1)
orderFooter.Size = UDim2.new(1, -20, 0, 54)
orderFooter.Position = UDim2.new(0, 10, 1, -6)
orderFooter.BackgroundTransparency = 1
orderFooter.BorderSizePixel = 0
orderFooter.Active = false
orderFooter.Parent = orderFrame
local patienceBar, patienceFill = Tema.Bar(orderFooter, "ProgresPesanan", UDim2.new(1,-64,0,14), UDim2.fromOffset(0, 4))
local progressCounter = Tema.Label(orderFooter, "HitungProgres", "0/0", UDim2.fromOffset(56,24), UDim2.new(1,-56,0,-2), 20, true)
progressCounter.FontFace = Tema.Font.EkstraTebal
progressCounter.TextColor3 = C.BonJudul
local timerPill = Instance.new("Frame")
timerPill.Name = "TimerKesabaran"
timerPill.AnchorPoint = Vector2.new(1, 1)
timerPill.Size = UDim2.fromOffset(132, 30)
timerPill.Position = UDim2.new(1, 0, 1, 0)
timerPill.BackgroundColor3 = C.TimerKuning
timerPill.BorderSizePixel = 0
timerPill.Active = false
timerPill.Parent = orderFooter
Tema.Sudut(timerPill, Tema.Radius.Pil)
Tema.Bingkai(timerPill, C.BonOutline, 1.5)
local patienceTime = Tema.Label(timerPill, "Detik", "🕒 70 detik", UDim2.fromScale(1,1), UDim2.new(), 20, true)
patienceTime.FontFace = Tema.Font.EkstraTebal
patienceTime.TextColor3 = C.TimerTeks

-- Pisahkan perubahan isi dari reflow saat kamera bergerak. Centang tidak
-- dibuat ulang pada setiap frame dan tidak ada baris di bawah footer.
local layoutTerakhir = {Desktop=true, SkalaTeks=1}
local function tataHint()
	local tersedia = layoutTerakhir.Desktop and not (ukuranBon and ukuranBon.diBar)
	hintLabel.Visible = tersedia and hintLabel.Size.X.Offset >= 320
	serveReason.Visible = tersedia and barBawah.Visible and serveReason.Text ~= ""
	hintLabel.Position = UDim2.new(0, hintLabel.Position.X.Offset, .5, serveReason.Visible and -12 or 0)
end

-- Komputer kasir berdiri di kanan atas; bon pemain pindah ke samping saldo
-- supaya tidak menutupi layarnya (hanya layar lebar).
local function bonDiKiri(lebarLayar)
	if not layoutTerakhir.Desktop or lebarLayar < 1100 or not workspace:FindFirstChild("KomputerKasirJW") then return nil end
	return math.floor(moneyFrame.AbsolutePosition.X - layoutRoot.AbsolutePosition.X + moneyFrame.AbsoluteSize.X) + 12
end

local function tataBon()
	if not currentOrder then return end
	local size = layoutRoot.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local s, desktop = layoutTerakhir.SkalaTeks, layoutTerakhir.Desktop
	local atas = HUD.atas(size.X, size.Y, s, desktop)
	local kiri = bonDiKiri(size.X)
	if kiri then atas.yBon = 8 end
	local b = HUD.bon(atas, size.Y, desktop, s, #currentOrder.Items, #(currentOrder.WrongItems or {}), batasBaki, barBawah.Size.Y.Offset)
	local padat = b.ringkas
	local lama = ukuranBon
	if lama and lama.h == b.h and lama.w == b.w and lama.y == b.y and lama.ringkas == padat and lama.kiri == kiri then return end
	b.kiri = kiri
	ukuranBon = b
	orderFrame.Size = UDim2.fromOffset(b.w, b.h)
	if b.diBar then
		local bar = HUD.bar(size.X,desktop,s)
		orderFrame.Position = UDim2.fromOffset(bar.hintX+math.floor(b.w/2), b.y)
	elseif kiri then
		orderFrame.Position = UDim2.fromOffset(kiri + b.w, b.y)
	else
		orderFrame.Position = UDim2.new(1,desktop and -math.floor(size.X*.008) or -8,0,b.y)
	end
	tataHint()
	orderHeader.Size = UDim2.new(1, 0, 0, b.kepala)
	orderTitle.Position = UDim2.fromOffset(padat and 9 or 12, 0)
	orderTitle.Size = UDim2.new(1, padat and -136 or -18, 1, 0)
	local total = currentOrder.Bon and Tema.Rupiah(currentOrder.Bon.Total)
	orderTitle.Text = padat and (b.w >= 245 and "Bon Pesanan" or "Bon") or "📋 Bon Pesanan"
	if total then
		local judul = currentOrder.Bon.Bungkus and (padat and "Bungkus · " or "🛍 Bungkus · ") or (padat and "Bon · " or "📋 Bon · ")
		orderTitle.Text = judul .. total
	end
	if total and currentOrder.Bon.Minum then orderTitle.Text ..= " · +" .. currentOrder.Bon.Minum end
	orderTitle.TextSize = padat and 15 or math.floor(30*s)
	-- Bon bertulisan tangan (Caveat) hanya bila hurufnya cukup besar; angka total tetap tegas.
	orderTitle.FontFace = orderTitle.TextSize >= Tema.BON_MINIMAL and Tema.Font.Bon or Tema.Font.Tebal
	if total then
		orderTitle.RichText = true
		orderTitle.Text = orderTitle.Text:gsub(total, '<font family="rbxasset://fonts/families/GothamSSm.json" weight="Bold">' .. total .. '</font>', 1)
	end
	local gulir = b.kanvas > b.ruang
	rowsFrame.Position = UDim2.fromOffset(6, b.kepala+4)
	rowsFrame.Size = UDim2.new(1, -12, 0, b.ruang)
	rowsFrame.CanvasSize = UDim2.fromOffset(0, b.kanvas)
	rowsFrame.Active = gulir
	rowsFrame.ScrollingEnabled = gulir
	rowsFrame.ScrollBarThickness = gulir and 4 or 0
	if not lama then
		rowsFrame.CanvasPosition = Vector2.new(0, gulir and #(currentOrder.WrongItems or {}) > 0 and b.kanvas-b.ruang or 0)
	end
	local timerW = padat and 90 or math.floor(110*s)
	orderFooter.Size = UDim2.new(1, -16, 0, padat and b.kepala or b.kaki)
	orderFooter.Position = UDim2.new(0, 8, padat and 0 or 1, padat and b.kepala or -3)
	patienceBar.Size = padat and UDim2.new(1, 0, 0, 3) or UDim2.new(1,-timerW-62,0,12)
	patienceBar.Position = padat and UDim2.new(0,0,1,-1) or UDim2.new(0,0,.5,-6)
	progressCounter.Size = UDim2.fromOffset(padat and 32 or 50, 22)
	progressCounter.Position = UDim2.new(1,-timerW-(padat and 34 or 55),.5,-11)
	progressCounter.TextSize = padat and 13 or math.floor(19*s)
	timerPill.AnchorPoint = Vector2.new(1, .5)
	timerPill.Size = UDim2.fromOffset(timerW, padat and 20 or math.floor(30*s))
	timerPill.Position = UDim2.new(1,0,.5,0)
	patienceTime.TextSize = padat and 13 or math.floor(17*s)

	local lebar = math.floor((b.w - 12 - (gulir and 6 or 0))/b.kolom)
	local kotak = math.min(21,b.baris-5)
	for _, row in ipairs(rowsFrame:GetChildren()) do
		local i = row.LayoutOrder-1
		row.Position = UDim2.fromOffset(i%b.kolom*lebar, math.floor(i/b.kolom)*(b.baris+2))
		row.Size = UDim2.fromOffset(lebar-2,b.baris)
		row.Centang.Size = UDim2.fromOffset(kotak,kotak)
		row.Centang.Position = UDim2.new(0,4,.5,-math.floor(kotak/2))
		row.Centang.TextSize = math.min(kotak-2,15)
		row.Nama.Position = UDim2.fromOffset(kotak+9,0)
		row.Nama.Size = UDim2.new(1,-kotak-12,1,0)
		row.Nama.Text = row:GetAttribute(padat and "Pendek" or "Panjang")
		local ukuran = padat and (b.kolom==3 and 11 or 13) or math.min(math.floor(26*s), b.baris-3)
		local tulisTangan = not padat and ukuran >= Tema.BON_MINIMAL
		row.Nama.FontFace = tulisTangan and Tema.Font.Bon or Tema.Font.Tebal
		row.Nama.TextSize = tulisTangan and ukuran or math.min(ukuran, math.floor(22*s))
	end
end

local function bangunBarisBon()
	ukuranBon = nil
	for _, anak in rowsFrame:GetChildren() do
		if anak:IsA("Frame") then anak:Destroy() end
	end
	if not currentOrder then return end
	local urutan = 0
	local function baris(nama, selesai, salah)
		urutan += 1
		local row = Instance.new("Frame")
		row.Name = "Baris"..urutan
		row.LayoutOrder = urutan
		row.BorderSizePixel = 0
		row.Active = false
		row.BackgroundColor3 = selesai and C.BonSelesai or C.BonKertas
		row.BackgroundTransparency = selesai and 0 or 1
		row.Parent = rowsFrame
		Tema.Sudut(row, 10)
		local kotak = Tema.Label(row, "Centang", selesai and "✓" or (salah and "✗" or ""),
			UDim2.fromOffset(21, 21), UDim2.new(0, 6, .5, -10), 15, true)
		kotak.BackgroundTransparency = 0
		kotak.BackgroundColor3 = selesai and C.CentangHijau or (salah and C.Sambal or C.BonKertas)
		kotak.TextColor3 = C.TeksTerang
		Tema.Sudut(kotak, Tema.Radius.Pil)
		Tema.Bingkai(kotak, selesai and C.CentangHijau or C.BonOutline, 1.5)
		if selesai then
			local skalaCentang = Instance.new("UIScale")
			skalaCentang.Scale = 1.15
			skalaCentang.Parent = kotak
			Tema.Animasikan(skalaCentang, .18, {Scale=1})
		end
		local info = menu[nama]
		local hidangan = info and info.Nama or nama
		local ikon = info and info.Ikon or ""
		-- Jangan ulangi nama dengan placeholder seperti "TAHU Tahu Goreng".
		local awalan = not salah and not ikon:match("^%a+$") and ikon ~= "" and (ikon.." ") or ""
		row:SetAttribute("Panjang", awalan .. hidangan .. (salah and " (salah)" or ""))
		row:SetAttribute("Pendek", hidangan)
		local label = Tema.Label(row, "Nama", hidangan, UDim2.new(), UDim2.new(), 15, true)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = salah and C.Sambal or C.BonJudul
	end
	local selesaiCount = 0
	for _, nama in ipairs(currentOrder.Items) do
		local selesai = currentOrder.Taken[nama] == true
		if selesai then selesaiCount += 1 end
		baris(nama, selesai, false)
	end
	for _, nama in ipairs(currentOrder.WrongItems or {}) do
		baris(nama, false, true)
	end
	local total = #currentOrder.Items
	patienceFill.Size = UDim2.fromScale(total > 0 and selesaiCount/total or 0, 1)
	progressCounter.Text = selesaiCount.."/"..total
	tataBon()
end

local aimGui = Instance.new("ScreenGui")
aimGui.Name = "BidikMelayani"
aimGui.ResetOnSpawn = false
aimGui.Parent = playerGui
local crosshair = Instance.new("Frame")
crosshair.Name = "Crosshair"
crosshair.Size = UDim2.fromOffset(20, 20)
crosshair.BackgroundTransparency = 1
crosshair.Visible = false
crosshair.Parent = aimGui
Tema.SiapkanBidik(aimGui, crosshair)
local crossParts = {}
local function crossPart(size, offset)
	local part = Instance.new("Frame")
	part.AnchorPoint = Vector2.new(.5,.5)
	part.Size = size
	part.Position = UDim2.new(.5,offset.X,.5,offset.Y)
	part.BorderSizePixel = 0
	part.BackgroundColor3 = C.Putih
	part.Parent = crosshair
	Tema.Sudut(part, Tema.Radius.Pil)
	Tema.Bingkai(part, C.Tinta, 1)
	table.insert(crossParts, part)
end
crossPart(UDim2.fromOffset(4,4), Vector2.zero)
for _,sign in {-1,1} do
	crossPart(UDim2.fromOffset(6,2), Vector2.new(sign*8,0))
	crossPart(UDim2.fromOffset(2,6), Vector2.new(0,sign*8))
end
local crossScale = Instance.new("UIScale")
crossScale.Parent = crosshair
-- Label crosshair lama dimatikan permanen: diganti label baki + badge stok.
local targetName = Tema.Label(aimGui, "TargetLauk", "", UDim2.fromOffset(260, 34), UDim2.fromScale(.5,.73), 17, true)
targetName.AnchorPoint = Vector2.new(.5, 0)
targetName.BackgroundColor3 = C.DaunGelap
targetName.BackgroundTransparency = .16
targetName.TextColor3 = C.Kertas
targetName.Visible = false
Tema.Sudut(targetName, Tema.Radius.Pil)

orderFrame.ZIndex, barBawah.ZIndex, moneyFrame.ZIndex, logo.ZIndex, modeLabel.ZIndex = 12, 10, 10, 10, 10
local updateServingCursor -- forward declaration, diisi di bawah
local tirai -- dialog konfirmasi keluar, dibuat di bawah

local function updateLayout()
	local size = layoutRoot.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local layout = Tema.Ukuran(size)
	layoutTerakhir = layout
	local s = layout.SkalaTeks
	local desktop = layout.Desktop
	local atas = HUD.atas(size.X, size.Y, s, desktop)
	batasBaki, ukuranBon = nil, nil
	local function px(nilai, minimum) return math.max(minimum or 0, math.floor(nilai*s)) end

	-- Logo kecil tengah atas (desktop saja).
	local lebarLogo = math.min(170, math.floor(size.X * .12))
	logoScale.Scale = lebarLogo / 357
	logo.Position = UDim2.new(.5, 0, 0, 2)

	-- Pill uang + LOCK di bawahnya.
	if desktop then
		moneyFrame.Size = UDim2.fromOffset(px(246), px(54))
		moneyFrame.Position = UDim2.new(.009, 0, .108, 0)
	else
		moneyFrame.Size = UDim2.fromOffset(atas.uang, 48)
		moneyFrame.Position = UDim2.fromOffset(10, 8)
	end
	coinLabel.Visible = desktop or atas.uang >= 180
	coinLabel.Position = UDim2.new(0, 6, .5, -22)
	local kiri = coinLabel.Visible and 52 or 10
	local tambah = desktop and 38 or 48
	plusButton.Size = UDim2.fromOffset(tambah, tambah)
	plusButton.Position = UDim2.new(1, desktop and -8 or 0, .5, 0)
	moneyLabel.Position = UDim2.fromOffset(kiri, 0)
	moneyLabel.Size = UDim2.new(1, -kiri-tambah-10, 1, 0)
	coinLabel.TextSize = px(30, 20)
	moneyLabel.TextSize = px(28, 18)
	modeLabel.Size = UDim2.fromOffset(px(145), px(31, 26))
	modeLabel.Position = UDim2.new(.009, 0, .108, px(54)+8)
	modeLabel.TextSize = px(16, 13)

	local tinggiBar = desktop and math.max(80, math.floor(size.Y*.136)) or 68
	barBawah.Size = UDim2.new(1, 0, 0, tinggiBar)
	local bar = HUD.bar(size.X, desktop, s)
	exitButton.Size = UDim2.fromOffset(bar.keluar, desktop and px(62,48) or 52)
	exitButton.Position = UDim2.new(0, bar.tepi, .5, 0)
	exitButton.Text = desktop and "🚪 Keluar (Q)" or "Keluar"
	shopToggle.AnchorPoint = Vector2.new(0,.5)
	shopToggle.Size = UDim2.fromOffset(bar.stok, desktop and px(64,48) or 52)
	shopToggle.Position = UDim2.new(0, bar.xStok, .5, 0)
	shopToggle.Text = desktop and "📱 Stok (B)" or "Stok"
	serveButton.Size = UDim2.fromOffset(bar.sajikan, desktop and px(75,52) or 52)
	serveButton.Position = UDim2.new(1,-bar.tepi,.5,0)
	exitButton.TextSize, shopToggle.TextSize, serveButton.TextSize = px(19,15), px(22,16), px(31,20)
	hintLabel.Visible = desktop and bar.hintW >= 320
	hintLabel.Size = UDim2.fromOffset(bar.hintW,34)
	hintLabel.Position = UDim2.new(0,bar.hintX,.5,0)
	hintLabel.TextSize = px(12,11)
	serveReason.Size = UDim2.fromOffset(math.min(340,size.X-32),24)
	serveReason.Position = UDim2.new(0,bar.hintX,.5,20)
	tataBon()

	startButton.Size = UDim2.fromOffset(220, 54)
	startButton.TextSize = 19
	startButton.Position = UDim2.new(.5, 0, 1, -20)
	local edge = layout.Tepi
	local shopWidth = math.min(760, math.floor(size.X*(layout.Kompak and .94 or 1))-2*edge)
	local shopHeight = math.min(560, math.floor(size.Y*(layout.Kompak and .94 or 1))-2*edge)
	shopFrame.Size = UDim2.fromOffset(math.max(0,shopWidth),math.max(0,shopHeight))
	local columns = size.X < 360 and 1 or (size.X >= 900 and size.X > size.Y and 3 or 2)
	grid.FillDirectionMaxCells = columns
	grid.CellSize = UDim2.fromOffset(math.max(75,math.floor((shopWidth-32-(columns-1)*10)/columns)),136)
	if updateServingCursor then updateServingCursor() end
end
layoutRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
task.defer(updateLayout)
exitButton.Visible, shopToggle.Visible, serveButton.Visible, serveReason.Visible = false, false, false, false
barBawah.Visible, logo.Visible = false, false
moneyFrame.Visible, modeLabel.Visible = false, false

local highlight = Instance.new("Highlight")
highlight.Name = "SorotBaki"
highlight.FillColor = C.Kunyit
highlight.FillTransparency = 0.55
highlight.OutlineColor = C.Putih
highlight.OutlineTransparency = 0
highlight.Enabled = false
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
highlight.Parent = workspace

local wrongSound = Instance.new("Sound")
wrongSound.SoundId = "rbxasset://sounds/uuhhh.mp3"
wrongSound.Volume = 0.7
wrongSound.Parent = SoundService
local correctSound = Instance.new("Sound")
correctSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
correctSound.Volume = 0.55
correctSound.Parent = SoundService

local stockRows = {}
local sortedNames = {}
for name in pairs(menu) do table.insert(sortedNames, name) end
table.sort(sortedNames, function(a, b)
	if menu[a].Level == menu[b].Level then return a < b end
	return menu[a].Level < menu[b].Level
end)

for order, name in ipairs(sortedNames) do
	local info = menu[name]
	local row = Tema.Kartu(scroll, name, UDim2.new(), UDim2.new(), false)
	row.LayoutOrder, row.ZIndex = order, Tema.Lapisan.Tirai+1
	-- TODO: ganti monogram dan emoji sementara dengan ikon lauk custom.
	local glyph = info.Ikon:match("^%a+$") and info.Ikon:sub(1,2) or info.Ikon
	local icon = Tema.Label(row,"Ikon",glyph,UDim2.fromOffset(38,32),UDim2.fromOffset(5,6),18,true)
	icon.ZIndex = Tema.Lapisan.Tirai+2
	local nameLabel = Tema.Label(row,"Nama",info.Nama or name,UDim2.new(1,-47,0,28),UDim2.fromOffset(42,7),18,true)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.ZIndex = Tema.Lapisan.Tirai+2
	local count = Tema.Label(row,"Jumlah","",UDim2.new(1,-18,0,22),UDim2.fromOffset(9,38),16,true)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.ZIndex = Tema.Lapisan.Tirai+2
	local price = Tema.Label(row,"Harga","",UDim2.new(1,-18,0,22),UDim2.fromOffset(9,60),15)
	price.TextXAlignment = Enum.TextXAlignment.Left
	price.ZIndex = Tema.Lapisan.Tirai+2
	local buy = button(row,"Beli","Beli","Sekunder")
	buy.Size = UDim2.new(1,-18,0,44)
	buy.Position = UDim2.new(0,9,1,-52)
	buy.ZIndex = Tema.Lapisan.Tirai+2
	stockRows[name] = {Frame=row, Count=count, Price=price, Buy=buy, Info=info}
	buy.Activated:Connect(function()
		if buy.Active then BuyStock:FireServer(name) end
	end)
end

local function getLevel()
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Level")
	return value and value.Value or initial.Level or 1
end

local function refreshShop()
	local level = getLevel()
	local shown = 0
	for name, row in pairs(stockRows) do
		local unlocked = level >= row.Info.Level
		local amount = stocks[name] or 0
		local visible = stockFilter == "Semua"
			or (stockFilter == "Menipis" and unlocked and amount <= 5)
			or (stockFilter == "Terkunci" and not unlocked)
		row.Frame.Visible = visible
		if visible then shown += 1 end
		row.Frame.BackgroundColor3 = unlocked and C.Kertas or C.KertasLembut
		row.Count.Text = unlocked and ("Stok "..amount) or ("Terkunci • Lv "..row.Info.Level)
		row.Count.TextColor3 = amount <= 5 and unlocked and C.Sambal or C.Tinta
		row.Price.Text = Tema.Rupiah(row.Info.HargaBeliStok).." / +"..restockAmount
		row.Price.TextColor3 = C.Sekunder
		row.Buy.Text = unlocked and "Beli" or "🔒  Level "..row.Info.Level
		row.Buy.Active = unlocked
		row.Buy.Interactable = unlocked
		Tema.GayaTombol(row.Buy, unlocked and "Sekunder" or "Mati")
	end
	emptyStock.Visible = shown == 0
	emptyStock.Text = stockFilter == "Menipis" and "Tidak ada stok menipis." or "Tidak ada lauk terkunci."
	for name, tab in pairs(filterButtons) do
		Tema.GayaTombol(tab, name == stockFilter and "Sekunder" or "Hantu")
	end
end
for name, tab in pairs(filterButtons) do
	tab.Activated:Connect(function()
		stockFilter = name
		scroll.CanvasPosition = Vector2.zero
		refreshShop()
	end)
end
refreshShop()

-- Label tiap baki (nama + harga asli menu Rp4-18) mengikuti posisi hitbox.
-- Active=false semua: tidak pernah menghalangi klik. Label crosshair lama
-- dimatikan; info stok tampil sebagai badge di label baki yang di-hover.
local labelBaki = {}
local targetSaatIni = nil
local urutanBaki = {}
local poseTerakhir, fovTerakhir, layarTerakhir
local function kedalaman(hitbox)
	return (hitbox.Position - cameraOrigin.Position):Dot(cameraOrigin.LookVector)
end
sinkronLabel = function()
	-- Baris ditentukan oleh kedalaman kamera dasar, bukan jarak radial.
	-- Baki depan paling pinggir bisa lebih jauh dari baki belakang tengah.
	local dekat, jauh = math.huge, -math.huge
	local hitboxes = {}
	for name in pairs(menu) do
		local item = bakiFolder:FindFirstChild(name)
		local hitbox = item and item:FindFirstChild("Hitbox")
		if hitbox and hitbox:IsA("BasePart") then
			local d = kedalaman(hitbox)
			dekat, jauh = math.min(dekat,d), math.max(jauh,d)
			hitboxes[name] = hitbox
		end
	end
	poseTerakhir = nil
	table.clear(urutanBaki)
	for name, info in pairs(menu) do
		local hitbox = hitboxes[name]
		local depan = hitbox and kedalaman(hitbox) <= (dekat+jauh)/2
		local lama = labelBaki[name]
		if lama and (lama.Hitbox ~= hitbox or lama.Depan ~= depan) then
			lama.Frame:Destroy()
			labelBaki[name] = nil
		end
		if hitbox then table.insert(urutanBaki, name) end
		if hitbox and not labelBaki[name] then
			local frame = Instance.new("Frame")
			frame.Name = "LabelBaki"..name
			frame.AnchorPoint = Vector2.new(.5, 0)
			frame.Size = depan and UDim2.fromOffset(123, 37) or UDim2.fromOffset(99, 32)
			frame.BackgroundColor3 = C.LabelBakiAtas
			frame.BorderSizePixel = 0
			frame.Active = false
			frame.Visible = false
			frame.ZIndex = 5
			frame.Parent = layoutRoot
			Tema.Sudut(frame, Tema.Radius.LabelBaki)
			local bingkai = Tema.Bingkai(frame, C.BonOutline, 1)
			Tema.GradienAsli(frame, C.LabelBakiAtas, C.LabelBakiBawah)
			local skalaLabel = Instance.new("UIScale")
			skalaLabel.Parent = frame
			local namaLabel = Tema.Label(frame, "Nama", info.Nama or name,
				UDim2.new(1, -6, 0, 19), UDim2.fromOffset(3, 1), depan and 14 or 13, true)
			namaLabel.TextColor3 = C.LabelBakiTeks
			namaLabel.Active = false
			Tema.Muat(namaLabel) -- "Bakwan Jagung" mengecil, tidak jadi "Bakwan..."
			local hargaLabel = Tema.Label(frame, "Harga", Tema.Rupiah(info.Harga),
				UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, depan and 19 or 16), 13, true)
			hargaLabel.TextColor3 = C.LabelBakiTeks
			hargaLabel.Active = false
			local badge = Tema.Label(frame, "BadgeStok", "", UDim2.fromOffset(52, 15),
				UDim2.new(1, -56, 1, -16), 11, true)
			badge.BackgroundTransparency = 0
			badge.BackgroundColor3 = C.PilHijau
			badge.TextColor3 = C.TeksTerang
			badge.Active = false
			badge.Visible = false
			Tema.Sudut(badge, Tema.Radius.Pil)
			Tema.Bingkai(badge, C.Emas, 1.5)
			labelBaki[name] = {Frame=frame, Nama=namaLabel, Harga=hargaLabel, Badge=badge,
				Bingkai=bingkai, Skala=skalaLabel, Hitbox=hitbox, Depan=depan, Keadaan=""}
		end
	end
	table.sort(urutanBaki, function(a,b)
		if labelBaki[a].Depan ~= labelBaki[b].Depan then return labelBaki[a].Depan end
		return a < b
	end)
end
sinkronLabel()

-- Proyeksikan sudut kotak dalam koordinat GUI yang sama dengan label.
-- Ray untuk memilih lauk tetap menggunakan koordinat viewport asli.
local function proyeksi(hitbox)
	local cf, half = hitbox.CFrame, hitbox.Size*.5
	local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
	for i=0,7 do
		local p = camera:WorldToScreenPoint(cf * Vector3.new(
			i%2 == 0 and -half.X or half.X,
			i%4 < 2 and -half.Y or half.Y,
			i < 4 and -half.Z or half.Z))
		if p.Z <= 0 then return nil end
		x1, y1 = math.min(x1,p.X), math.min(y1,p.Y)
		x2, y2 = math.max(x2,p.X), math.max(y2,p.Y)
	end
	return {x1=x1,y1=y1,x2=x2,y2=y2}
end

local waktuKetuk = 0
local function perbaruiLabelBaki()
	if not active or shopOpen then
		for _, label in pairs(labelBaki) do label.Frame.Visible = false end
		return
	end
	coinLabel.Visible = layoutTerakhir.Desktop or moneyFrame.Size.X.Offset >= 180
	moneyLabel.Visible = true
	local ukuran = layoutRoot.AbsoluteSize
	local bawah = ukuran.Y - barBawah.AbsoluteSize.Y
	local desktop = layoutTerakhir.Desktop
	local s = desktop and math.min(1,layoutTerakhir.SkalaTeks) or 1
	local batas = ukuran.Y
	local atas = HUD.atas(ukuran.X,ukuran.Y,layoutTerakhir.SkalaTeks,desktop)
	local kiriBon, kananBon = ukuran.X-atas.lebarBon-18, ukuran.X
	local kiri = bonDiKiri(ukuran.X)
	if kiri then kiriBon, kananBon = kiri - 8, kiri + atas.lebarBon + 8 end
	local ruang = {}
	local berubah = poseTerakhir ~= camera.CFrame or fovTerakhir ~= camera.FieldOfView or layarTerakhir ~= ukuran
	poseTerakhir, fovTerakhir, layarTerakhir = camera.CFrame, camera.FieldOfView, ukuran
	for _, name in ipairs(urutanBaki) do
		local label = labelBaki[name]
		if berubah or label.Pose ~= label.Hitbox.CFrame or label.Dimensi ~= label.Hitbox.Size then
			label.Pose, label.Dimensi = label.Hitbox.CFrame, label.Hitbox.Size
			label.Area = proyeksi(label.Hitbox)
		end
		local r = label.Area
		if r and r.x2 >= 0 and r.x1 <= ukuran.X and r.y2 > 0 and r.y1 < bawah then
			table.insert(ruang,r)
			if ukuranBon and r.x2 >= kiriBon and r.x1 <= kananBon then
				batas = math.min(batas,r.y1)
			end
		end
	end
	if currentOrder then
		-- Sisakan ruang untuk label belakang, termasuk ketika kamera menoleh.
		local ruangAtas = desktop and 40*s or 0
		local limit = math.floor(batas - ruangAtas)
		if desktop and limit < (kiri and 8 or atas.yBon) + 60 then limit = math.floor(batas) end
		if limit ~= batasBaki then
			batasBaki = limit
			tataBon()
		end
	end
	local kananJam = ukuran.X-atas.kananJam
	local kiriJam = kananJam-atas.jam-(desktop and math.floor(136*layoutTerakhir.SkalaTeks)+12 or 0)
	table.insert(ruang,{x1=kiriJam, y1=atas.yJam, x2=kananJam, y2=atas.yJam+atas.tinggiJam})
	-- Label baki tidak boleh menimpa monitor kasir.
	local monitor = workspace:FindFirstChild("KomputerKasirJW")
	local layarKasir = monitor and monitor:FindFirstChild("LayarGUI")
	local areaKasir = layarKasir and proyeksi(layarKasir)
	if areaKasir then table.insert(ruang, areaKasir) end
	for _, obj in ipairs({orderFrame, moneyFrame, modeLabel, logo}) do
		if obj.Visible then
			local pos = obj.AbsolutePosition - layoutRoot.AbsolutePosition
			local size = obj.AbsoluteSize
			table.insert(ruang,{x1=pos.X,y1=pos.Y,x2=pos.X+size.X,y2=pos.Y+size.Y})
		end
	end
	for _, name in ipairs(urutanBaki) do
		local label = labelBaki[name]
		local r = label.Area
		if not r or r.x1 >= ukuran.X or r.x2 <= 0 or r.y2 <= 0 or r.y1 >= bawah
			or (not desktop and targetSaatIni ~= name) then
			label.Frame.Visible = false
			continue
		end
		local aktifLabel = targetSaatIni == name
		local skala = math.min(s, desktop and math.max(.73, (r.x2-r.x1)/(label.Depan and 129 or 105)) or 1)
		local lebar = (label.Depan and 123 or 99)*skala
		local tinggi = (label.Depan and 37 or 32)*skala
		local x,y = HUD.label(r, ruang, ukuran.X, bawah, lebar, tinggi, aktifLabel)
		-- Jika tidak ada ruang kosong, pinjam area nominal selama
		-- sentuhan aktif, tetap biarkan tombol + di sebelahnya dapat ditekan.
		local pinjam = not x and aktifLabel
		if pinjam then
			local area = moneyFrame.Size.X.Offset - 56
			skala = math.min(1,area/lebar)
			local pos = moneyFrame.AbsolutePosition-layoutRoot.AbsolutePosition
			x,y = pos.X+4+area/2, pos.Y+(moneyFrame.Size.Y.Offset-tinggi*skala)/2
			moneyLabel.Visible, coinLabel.Visible = false, false
		end
		label.Frame.ZIndex = pinjam and 11 or 5
		label.Frame.Visible = x ~= nil
		if not x then continue end
		label.Frame.Position = UDim2.fromOffset(x,y)
		local stok = stocks[name] or 0
		local diinginkan = currentOrder and table.find(currentOrder.Items, name)
			and not currentOrder.Taken[name]
		local keadaan = (stok <= 0 and "habis") or (aktifLabel and "aktif")
			or (diinginkan and "ingin") or "biasa"
		if label.Keadaan ~= keadaan then
			label.Keadaan = keadaan
			if keadaan == "habis" then
				label.Frame.BackgroundColor3 = C.Mati
				Tema.GradienAsli(label.Frame, C.Mati, C.TeksMati)
				label.Harga.Text = "HABIS"
				label.Harga.TextColor3 = C.Sambal
				label.Bingkai.Color, label.Bingkai.Thickness = C.BonOutline, 1
			elseif keadaan == "aktif" then
				label.Frame.BackgroundColor3 = C.LabelAktif
				Tema.GradienAsli(label.Frame, C.LabelAktif, C.GlowEmas)
				label.Harga.Text = Tema.Rupiah(menu[name].Harga)
				label.Harga.TextColor3 = C.LabelBakiTeks
				label.Bingkai.Color, label.Bingkai.Thickness = C.GlowEmas, 2.5
			else
				label.Frame.BackgroundColor3 = C.LabelBakiAtas
				Tema.GradienAsli(label.Frame, C.LabelBakiAtas, C.LabelBakiBawah)
				label.Harga.Text = Tema.Rupiah(menu[name].Harga)
				label.Harga.TextColor3 = C.LabelBakiTeks
				label.Bingkai.Color = keadaan == "ingin" and C.CentangHijau or C.BonOutline
				label.Bingkai.Thickness = keadaan == "ingin" and 2 or 1
			end
		end
		-- Harga dan badge berbagi baris, bukan menutupi lauk di atas label.
		local badge = aktifLabel and stok > 0
		label.Badge.Visible = badge
		label.Harga.Size = UDim2.new(1, badge and -61 or -6, 0, 16)
		if badge then
			label.Badge.Text = "Stok "..stok
		end
		label.Skala.Scale = skala
		label.Bingkai.Transparency = aktifLabel and Tema.GerakAktif and .16*(1+math.sin(os.clock()*7)) or 0
	end
end

local leaderstats = player:WaitForChild("leaderstats", 15)
local levelValue = leaderstats and leaderstats:WaitForChild("Level", 15)
if levelValue then levelValue.Changed:Connect(refreshShop) end

local moneyValue = leaderstats and leaderstats:WaitForChild("Uang", 10)
local function refreshBalance()
	moneyLabel.Text = Tema.Rupiah(moneyValue and moneyValue.Value or 0)
	stockBalance.Text = "💰 "..moneyLabel.Text.."  ·  KURSOR  ·  B / Esc tutup"
end
if moneyValue then moneyValue.Changed:Connect(refreshBalance) end
refreshBalance()

local toast = Tema.Toast(layoutRoot, 118)
local function showNotification(message, kind)
	toast(message, kind ~= "Error")
end

local function paintCrosshair(color, scale)
	for _, part in crossParts do
		if part.BackgroundColor3 ~= color then part.BackgroundColor3 = color end
	end
	if crossScale.Scale ~= scale then crossScale.Scale = scale end
	local rotation = color == C.Sambal and 45 or 0
	if crosshair.Rotation ~= rotation then crosshair.Rotation = rotation end
end

local skalaSajikan = serveButton:WaitForChild("SkalaTombol")
local berdenyut = false
local function applyCursorMode()
	local behavior = locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	if UserInputService.MouseBehavior ~= behavior then UserInputService.MouseBehavior = behavior end
	if UserInputService.MouseIconEnabled == locked then UserInputService.MouseIconEnabled = not locked end
end

local function plateCount()
	if not currentOrder then return 0 end
	if currentOrder.Plate then return #currentOrder.Plate end
	local n = 0
	for _ in pairs(currentOrder.Taken or {}) do n += 1 end
	return n
end

updateServingCursor = function()
	local nextLocked = active and preferLock and not shopOpen and not tirai.Visible
	if locked and not nextLocked then cursorView = servingView end
	if locked ~= nextLocked then
		cursorPoint = nil
		skipLookFrame = true
	end
	locked = nextLocked
	local show = active and not shopOpen
	crosshair.Visible = locked
	moneyFrame.Visible = show
	logo.Visible = show and layoutTerakhir.Desktop
	modeLabel.Visible = show and layoutTerakhir.Desktop
	modeLabel.Text = (locked and "🔒 LOCK" or "🖱 KURSOR") .. "  ·  Tab"
	targetName.Visible = false
	barBawah.Visible = show
	exitButton.Visible, shopToggle.Visible, serveButton.Visible = show, show, show
	orderFrame.Visible = show and currentOrder ~= nil
	-- SAJIKAN aktif begitu piring tidak kosong, walau tidak sesuai/lengkap;
	-- pembayaran dipotong server untuk item salah/kurang.
	local ready = currentOrder ~= nil and plateCount() >= 1
	serveButton.Text = layoutTerakhir.Desktop and (locked and "🍽️ SAJIKAN (F)" or "🍽️ SAJIKAN") or "SAJIKAN"
	if berdenyut and not (show and ready and currentOrder.Complete) then
		skalaSajikan.Scale, berdenyut = 1, false
	end
	serveButton.Active = ready
	Tema.GayaTombol(serveButton, ready and "Utama" or "Mati")
	local adaSalah = currentOrder and currentOrder.WrongItems and #currentOrder.WrongItems > 0
	if not currentOrder then
		serveReason.Text = "Menunggu pelanggan"
	elseif plateCount() < 1 then
		serveReason.Text = "Piring kosong"
	elseif adaSalah then
		serveReason.Text = "Ada lauk tidak sesuai, pembayaran dipotong"
	elseif not currentOrder.Complete then
		serveReason.Text = "Pesanan belum lengkap, pembayaran dipotong"
	else
		serveReason.Text = ""
	end
	tataHint()
	paintCrosshair(C.Putih, 1)
	highlight.Enabled = false
	highlight.Adornee = nil
	targetSaatIni = nil
	applyCursorMode()
end

local function updateOrder(data)
	batasBaki = nil
	currentOrder = data
	bangunBarisBon()
	updateServingCursor()
end

-- Toko lama diganti aplikasi Pasok W (PasokHP.client.lua): tidak ada beli instan.
-- Selama HP terbuka kursor dilepas dan baki tidak bisa dipilih.
local function sinkronPasokHP()
	shopOpen = player:GetAttribute("PasokHPBuka") == true
	shopFrame.Visible, shopShade.Visible = false, false
	if shopOpen then draggingTouch, lastTouchPosition = false, nil end
	if active then updateServingCursor() end
end
player:GetAttributeChangedSignal("PasokHPBuka"):Connect(sinkronPasokHP)
sinkronPasokHP()

local function setShopOpen(open)
	local buka = ReplicatedStorage:FindFirstChild("BukaHPPasok")
	if buka then buka:Fire(open == true) end
	sinkronPasokHP()
end

local function hideLocalAvatar(character)
	local function hide(part)
		if part:IsA("BasePart") then
			avatarTransparency[part] = part.LocalTransparencyModifier
			part.LocalTransparencyModifier = 1
		end
	end
	if not character then return end
	for _, part in character:GetDescendants() do hide(part) end
	avatarListener = character.DescendantAdded:Connect(hide)
end

local function showLocalAvatar()
	if avatarListener then
		avatarListener:Disconnect()
		avatarListener = nil
	end
	for part, transparency in avatarTransparency do
		if part.Parent then part.LocalTransparencyModifier = transparency end
	end
	table.clear(avatarTransparency)
end

local function fitServingFov()
	if not active then return end
	local viewport = camera.ViewportSize
	local base = initial.CameraFov or Skala.KAMERA_FOV
	if viewport.X <= 0 or viewport.Y <= 0 then return end
	local aspect = viewport.X / viewport.Y
	-- The outer trays still need room on a portrait screen.
	local fitAspect = aspect < 1 and 1.62 or 1.24
	local tangent = math.tan(math.rad(base * .5)) * math.max(1, fitAspect / aspect)
	camera.FieldOfView = math.min(120, math.deg(2 * math.atan(tangent)))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitServingFov)

local function pudarkanLogo()
	logo.GroupTransparency = 0
	task.delay(2.5, function()
		if active then game:GetService("TweenService"):Create(logo, TweenInfo.new(1), {GroupTransparency = .6}):Play() end
	end)
end

-- ===== Konfirmasi keluar kasir =====
tirai = Instance.new("TextButton")
tirai.Name, tirai.Text, tirai.AutoButtonColor, tirai.Visible = "TanyaKeluar", "", false, false
tirai.Size, tirai.BackgroundColor3, tirai.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(0, 0, 0), .45
tirai.ZIndex = 40
tirai.Modal = true -- membebaskan kursor dari mode Lock selama dialog tampil
tirai.Parent = layoutRoot
do
	local kartu = Instance.new("Frame")
	kartu.AnchorPoint, kartu.Position = Vector2.new(.5, .5), UDim2.fromScale(.5, .45)
	kartu.Size, kartu.BackgroundColor3, kartu.ZIndex = UDim2.fromOffset(340, 170), C.Kertas, 41
	kartu.Parent = tirai
	Tema.Sudut(kartu, 16)
	Tema.Bingkai(kartu, C.DaunGelap, 3)
	local function tulis(y, h, isi, ukuran)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(16, y), UDim2.fromOffset(308, h)
		l.FontFace, l.TextSize, l.TextColor3, l.TextWrapped = Tema.Font.Tebal, ukuran, C.Tinta, true
		l.Text, l.ZIndex = isi, 42
		l.Parent = kartu
	end
	tulis(10, 30, "Yakin ingin keluar?", 21)
	tulis(42, 48, "Antrean tetap berjalan. Kesabaran pelanggan terus berkurang dan mereka bisa pergi.", 15)
	local function pilih(x, isi, warna, warnaTeks, aksi)
		local t = Instance.new("TextButton")
		t.Position, t.Size = UDim2.fromOffset(x, 104), UDim2.fromOffset(150, 50)
		t.BackgroundColor3, t.TextColor3, t.Text = warna, warnaTeks, isi
		t.FontFace, t.TextSize, t.ZIndex = Tema.Font.EkstraTebal, 17, 42
		t.Parent = kartu
		Tema.Sudut(t, 12)
		t.Activated:Connect(aksi)
	end
	local function keluar()
		tirai.Visible = false
		suppressAutoStart = true
		RequestExit:FireServer()
	end
	local function tetap()
		tirai.Visible = false
		updateServingCursor()
	end
	pilih(14, "Ya, keluar (Y)", C.Sambal, C.Putih, keluar)
	pilih(176, "Tetap (N)", C.DaunGelap, C.Putih, tetap)
	UserInputService.InputBegan:Connect(function(input)
		if not tirai.Visible then return end
		if input.KeyCode == Enum.KeyCode.Y then keluar()
		elseif input.KeyCode == Enum.KeyCode.N then tetap() end
	end)
end

local function mintaKeluar()
	if tirai.Visible then
		tirai.Visible = false
	elseif (Lighting:GetAttribute("AntreWarteg") or 0) > 0 then
		tirai.Visible = true
	else
		suppressAutoStart = true
		RequestExit:FireServer()
	end
	updateServingCursor()
end

local function setActive(value, suppliedCamera)
	if active == value then
		if suppliedCamera and suppliedCamera ~= cameraOrigin then
			cameraOrigin = suppliedCamera
			cursorView = cameraOrigin
			servingView = cameraOrigin
		end
		return
	end
	active = value
	if suppliedCamera then cameraOrigin = suppliedCamera end
	startButton.Visible = false
	if value then
		savedCameraType = camera.CameraType
		savedCameraSubject = camera.CameraSubject
		savedFieldOfView = camera.FieldOfView
		savedPlayerList = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		camera.CameraType = Enum.CameraType.Scriptable
		fitServingFov()
		hideLocalAvatar(player.Character)
		yaw, pitch = 0, 0
		parallax = 0
		cursorView = cameraOrigin
		servingView = cameraOrigin
		cursorPoint = nil
		-- Mobile/sentuh bawaan mode Kursor ketuk langsung; desktop Lock.
		preferLock = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		updateServingCursor()
		pudarkanLogo()
	else
		tirai.Visible = false
		draggingTouch = false
		lastTouchPosition = nil
		updateOrder(nil)
		setShopOpen(false)
		showLocalAvatar()
		camera.FieldOfView = savedFieldOfView or camera.FieldOfView
		camera.CameraType = savedCameraType or Enum.CameraType.Custom
		camera.CameraSubject = savedCameraSubject or (player.Character and player.Character:FindFirstChildOfClass("Humanoid"))
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, savedPlayerList)
		applyCursorMode()
	end
end

-- input.Position tidak menghitung inset bar atas, sedangkan ViewportPointToRay
-- memakai koordinat viewport penuh. Tanpa ini baki terpilih 58 px di atas penunjuk.
local function titikViewport(input)
	local inset = GuiService:GetGuiInset()
	return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
end

local function raycastTarget(pointerPosition)
	local position = locked and camera.ViewportSize * 0.5 or pointerPosition or cursorPoint
	if not position then
		targetSaatIni = nil
		highlight.Enabled, highlight.Adornee = false, nil
		return nil
	end
	local ray = camera:ViewportPointToRay(position.X, position.Y)
	local result = workspace:Raycast(ray.Origin, ray.Direction * 80, hitboxRaycast)
	local part = result and result.Instance
	-- Pada baki dengan tinggi seleksi eksplisit, sisi vertikal kotak bisa
	-- tertembak lewat celah. Hanya permukaan atas adalah bidang pilihan.
	local tinggi = part and part:GetAttribute("TraySelectionHeight")
	if type(tinggi) == "number" and tinggi > 0 and result.Normal:Dot(part.CFrame.UpVector) < .99 then
		part = nil
	end
	local itemName = part and part:GetAttribute("ServingItem")
	if type(itemName) == "string" and menu[itemName] then
		targetSaatIni = itemName
		highlight.Adornee = part.Parent
		local empty = (stocks[itemName] or 0) <= 0
		local wanted = currentOrder and table.find(currentOrder.Items, itemName) and not currentOrder.Taken[itemName]
		local diPiring = currentOrder and currentOrder.Plate and table.find(currentOrder.Plate, itemName)
		local color = empty and C.Sambal or (diPiring and C.Sekunder or (wanted and C.GlowEmas or C.Waspada))
		highlight.FillColor = empty and C.Sambal or C.LabelAktif
		highlight.OutlineColor = color
		paintCrosshair(color, 1.2)
		highlight.Enabled = true
		return itemName
	else
		targetSaatIni = nil
		highlight.Enabled = false
		highlight.Adornee = nil
		paintCrosshair(C.Putih, 1)
	end
end

-- Server menolak pilihan yang berjarak < 0,22 dtk. Klik cepat ditahan sebentar, bukan dibuang.
local pilihBerikut = 0
local function kirimPilihan(item, id)
	local sekarang = os.clock()
	local kapan = math.max(sekarang, pilihBerikut)
	if kapan - sekarang > 0.6 then return end -- klik beruntun berlebihan diabaikan
	pilihBerikut = kapan + 0.26
	if kapan == sekarang then
		PickItem:FireServer(item, id)
	else
		task.delay(kapan - sekarang, function() PickItem:FireServer(item, id) end)
	end
end

local function pickTarget(touchPosition)
	local item = raycastTarget(touchPosition)
	-- Baki kosong tetap dikirim: server yang menjawab "Stok habis", jadi klik tidak hilang diam-diam.
	if item and currentOrder then
		kirimPilihan(item, currentOrder.Id)
	end
end

local function rotateCamera(delta, sensitivitasDerajat)
	local sens = math.rad(sensitivitasDerajat or Skala.KAMERA_SENS_MOUSE)
	yaw = math.clamp(yaw - delta.X * sens, math.rad(-Skala.KAMERA_YAW_MAKS), math.rad(Skala.KAMERA_YAW_MAKS))
	-- pitch = simpangan dari sudut dasar 30 derajat turun; total 22-46 turun.
	local minSimpang = Skala.KAMERA_SUDUT_TURUN - Skala.KAMERA_PITCH_MAKS_TURUN
	local maksSimpang = Skala.KAMERA_SUDUT_TURUN - Skala.KAMERA_PITCH_MIN_TURUN
	pitch = math.clamp(pitch - delta.Y * sens, math.rad(minSimpang), math.rad(maksSimpang))
end

UserInputService.InputChanged:Connect(function(input)
	if active and not locked and input.UserInputType == Enum.UserInputType.MouseMovement then
		-- Use the same viewport coordinates for hover and the MouseButton1 event.
		waktuKetuk = 0
		cursorPoint = titikViewport(input)
		return
	end
	if not locked then return end
	if input.UserInputType == Enum.UserInputType.Touch and draggingTouch and lastTouchPosition then
		local delta = input.Position - lastTouchPosition
		if delta.Magnitude > 3 then touchMoved = true end
		rotateCamera(delta, Skala.KAMERA_SENS_SENTUH)
		lastTouchPosition = input.Position
	end
end)

local function toggleServingMode()
	if not active or shopOpen then return end
	preferLock = not preferLock
	updateServingCursor()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not active then return end
	-- The Roblox player list can mark Tab as processed before this script sees it.
	if input.KeyCode == Enum.KeyCode.Tab then
		if not UserInputService:GetFocusedTextBox() then toggleServingMode() end
		return
	end
	if processed then return end
	if shopOpen then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local position = titikViewport(input)
		if not locked then cursorPoint = position end
		pickTarget(position)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		draggingTouch = true
		touchMoved = false
		lastTouchPosition = input.Position
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.Touch and draggingTouch then
		draggingTouch = false
		lastTouchPosition = nil
		if active and not processed and not shopOpen and not touchMoved then
			-- Pertahankan badge setelah ketuk, sampai ketuk berikutnya.
			cursorPoint = titikViewport(input)
			waktuKetuk = os.clock() + 1.5
			pickTarget(cursorPoint)
		end
	end
end)

ContextActionService:BindAction("SajikanPesanan", function(_, state)
	if not locked then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin and currentOrder and plateCount() >= 1 then
		ServeOrder:FireServer(currentOrder.Id)
	end
	return Enum.ContextActionResult.Sink
end, false, Tema.Pintasan.Sajikan)

ContextActionService:BindAction("KeluarMelayani", function(_, state, input)
	if not active then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then
		if shopOpen and input.KeyCode == Enum.KeyCode.Escape then
			setShopOpen(false)
		else
			mintaKeluar()
		end
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.Q, Enum.KeyCode.Escape)



local function updateStartButton()
	local ready = player:GetAttribute("DataLoaded") == true
	local failed = player:GetAttribute("DataLoadFailed") == true
	local tutup = Lighting:GetAttribute("WartegBuka") == false
	local belum = Lighting:GetAttribute("FaseWarung") == "Standby" and "Tekan BUKA WARUNG dulu" or "Warung sudah tutup"
	startButton.Text = ready and (tutup and belum or "Mulai melayani")
		or (failed and "Coba muat ulang" or "Memuat data…")
	startButton.Active = (ready and not tutup) or failed
end
Lighting:GetAttributeChangedSignal("WartegBuka"):Connect(updateStartButton)
Lighting:GetAttributeChangedSignal("FaseWarung"):Connect(updateStartButton)
player:GetAttributeChangedSignal("DataLoaded"):Connect(updateStartButton)
player:GetAttributeChangedSignal("DataLoadFailed"):Connect(updateStartButton)
updateStartButton()
startButton.Activated:Connect(function()
	if startButton.Active then RequestStart:FireServer() end
end)
modeLabel.Activated:Connect(toggleServingMode)
exitButton.Activated:Connect(mintaKeluar)
serveButton.Activated:Connect(function()
	if not locked and not shopOpen and currentOrder and plateCount() >= 1 then ServeOrder:FireServer(currentOrder.Id) end
end)
shopToggle.Activated:Connect(function() setShopOpen(not shopOpen) end)
plusButton.Activated:Connect(function() if active then setShopOpen(true) end end)
closeShop.Activated:Connect(function() setShopOpen(false) end)

local function findItemObject(name)
	local folder = workspace:FindFirstChild("BakiLauk")
	return folder and folder:FindFirstChild(name, true)
end

local function cloneForVisual(source)
	if source:IsA("BasePart") then
		local clone = source:Clone()
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone.CanQuery = false
		for _, child in ipairs(clone:GetChildren()) do
			if child:IsA("BillboardGui") or child:IsA("SurfaceGui") then child:Destroy() end
		end
		return clone
	elseif source:IsA("Model") then
		local clone = source:Clone()
		local hitbox = clone:FindFirstChild("Hitbox")
		if hitbox then hitbox:Destroy() end
		for _, descendant in ipairs(clone:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
			elseif descendant:IsA("BillboardGui") or descendant:IsA("SurfaceGui") then
				descendant:Destroy()
			end
		end
		return clone
	end
end

local function tweenObject(object, targetPosition, duration)
	local startCFrame = object:IsA("Model") and object:GetPivot() or object.CFrame
	local finish = CFrame.new(targetPosition) * startCFrame.Rotation
	local value = Instance.new("CFrameValue")
	value.Value = startCFrame
	local connection = value:GetPropertyChangedSignal("Value"):Connect(function()
		if not object.Parent then return end
		if object:IsA("Model") then object:PivotTo(value.Value) else object.CFrame = value.Value end
	end)
	local tween = TweenService:Create(value, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = finish})
	tween:Play()
	tween.Completed:Connect(function()
		connection:Disconnect()
		value:Destroy()
		if object.Parent then object:Destroy() end
	end)
end

local function flyFood(name)
	local source = findItemObject(name)
	local plate = workspace:FindFirstChild("PiringSaji")
	if not source or not plate then return end
	local clone = cloneForVisual(source)
	if not clone then return end
	clone.Parent = workspace
	if clone:IsA("Model") then clone:PivotTo(source:IsA("Model") and source:GetPivot() or source.CFrame)
	else clone.CFrame = source:IsA("Model") and source:GetPivot() or source.CFrame end
	local target = plate:IsA("Model") and plate:GetPivot().Position or plate.Position
	tweenObject(clone, target + Vector3.new(0, 1, 0), 0.45)
end

local function servePlateVisual(position)
	local plate = workspace:FindFirstChild("PiringSaji")
	if not plate then return end
	local clone = cloneForVisual(plate)
	if not clone then return end
	clone.Parent = workspace
	if clone:IsA("Model") then clone:PivotTo(plate:IsA("Model") and plate:GetPivot() or plate.CFrame)
	else clone.CFrame = plate:IsA("Model") and plate:GetPivot() or plate.CFrame end
	tweenObject(clone, position + Vector3.new(0, 2.2, 0), 0.6)
end

Event.OnClientEvent:Connect(function(action, data)
	if action == "Service" then
		if active and not data.Active then suppressAutoStart = true end
		setActive(data.Active, data.Camera)
	elseif action == "Order" then
		updateOrder(data)
	elseif action == "Stock" then
		stocks[data.Name] = data.Amount
		refreshShop()
	elseif action == "FullStock" then
		stocks = data
		refreshShop()
	elseif action == "Notify" then
		showNotification(data.Text, data.Kind)
	elseif action == "Correct" then
		correctSound:Play()
		flyFood(data.Name)
	elseif action == "Wrong" then
		wrongSound:Play()
		if data.Name then flyFood(data.Name) end
		showNotification(data.Text, "Error")
	elseif action == "Served" then
		servePlateVisual(data.CustomerPosition)
		if (data.Potongan or 0) > 0 then
			showNotification(string.format("Dibayar Rp%d • Potongan Rp%d • +%d XP", data.Payment, data.Potongan, data.XP), "Error")
		else
			showNotification(string.format("Dibayar Rp%d + tip Rp%d • +%d XP", data.Payment, data.Tip, data.XP), "Success")
		end
	end
end)

RunService:BindToRenderStep("MelayaniCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if active then
		camera.CameraType = Enum.CameraType.Scriptable
		applyCursorMode()
		if locked and not skipLookFrame and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			rotateCamera(UserInputService:GetMouseDelta())
		end
		skipLookFrame = false
		if waktuKetuk > 0 and os.clock() >= waktuKetuk then
			cursorPoint, waktuKetuk = nil, 0
		end
		-- Parallax horizontal kecil mengikuti kursor di mode Kursor saja;
		-- posisi dasar Lock dan Kursor sama, tanpa head bob/shake/roll.
		local targetParallax = 0
		if not locked and cursorPoint and waktuKetuk == 0 and camera.ViewportSize.X > 0 then
			local nisbah = math.clamp(cursorPoint.X / camera.ViewportSize.X * 2 - 1, -1, 1)
			targetParallax = nisbah * Skala.KAMERA_PARALLAX_MAKS
		end
		local alpha = math.clamp((dt or 0) / Skala.KAMERA_PARALLAX_HALUS, 0, 1)
		parallax += (targetParallax - parallax) * alpha
		if locked then
			local basePitch, baseYaw = cameraOrigin:ToOrientation()
			local viewPitch = math.clamp(basePitch + pitch,
				math.rad(-Skala.KAMERA_PITCH_MAKS_TURUN), math.rad(-Skala.KAMERA_PITCH_MIN_TURUN))
			servingView = CFrame.new(cameraOrigin.Position) * CFrame.fromOrientation(viewPitch, baseYaw + yaw, 0)
		else
			servingView = cursorView
		end
		if parallax ~= 0 then
			servingView += servingView.RightVector * parallax
		end
		camera.CFrame = servingView
		camera.Focus = servingView + servingView.LookVector * 9
		if not shopOpen then raycastTarget() end
		perbaruiLabelBaki()
		if highlight.Enabled then
			highlight.FillTransparency = .72 + .1*math.sin(os.clock()*7)
		end
		local denyut = not shopOpen and currentOrder and currentOrder.Complete and plateCount() >= 1
			and Tema.GerakAktif and not GuiService.ReducedMotionEnabled
		if denyut then
			skalaSajikan.Scale = 1 + .045*(.5 + .5*math.sin(os.clock()*6))
		elseif berdenyut then
			skalaSajikan.Scale = 1
		end
		berdenyut = denyut
		if currentOrder then
			local elapsed = workspace:GetServerTimeNow() - (currentOrder.FrontSinceServerTime or workspace:GetServerTimeNow())
			local left = currentOrder.Patience - elapsed
			local _, color, seconds = Tema.Kesabaran(left, currentOrder.Patience)
			local rasio = currentOrder.Patience > 0 and math.clamp(left/currentOrder.Patience, 0, 1) or 0
			timerPill.BackgroundColor3 = rasio < .2 and C.Sambal or (rasio < .5 and color or C.TimerKuning)
			timerPill.BackgroundTransparency = rasio < .2 and Tema.GerakAktif and .22*(1+math.sin(elapsed*7)) or 0
			patienceTime.TextColor3 = rasio < .2 and C.TeksTerang or C.TimerTeks
			patienceTime.Text = "🕒 "..seconds
		end
	else
		perbaruiLabelBaki()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and initial.ZoneFrame then
			local localPosition = initial.ZoneFrame:PointToObjectSpace(root.Position)
			local half = initial.ZoneSize * 0.5
			local inside = math.abs(localPosition.X) <= half.X and math.abs(localPosition.Y) <= half.Y and math.abs(localPosition.Z) <= half.Z
			startButton.Visible = inside and not playerGui:GetAttribute("PanelJuraganTerbuka")
			if inside then
				outsideZoneSince = nil
			else
				outsideZoneSince = outsideZoneSince or os.clock()
				if os.clock() - outsideZoneSince >= 0.35 then suppressAutoStart = false end
			end
			if startButton.Visible and player:GetAttribute("DataLoaded") and not suppressAutoStart and Lighting:GetAttribute("WartegBuka") ~= false and os.clock() - lastZoneRequest > 3 then
				lastZoneRequest = os.clock()
				RequestStart:FireServer()
			end
		end
	end
end)

player.CharacterAdded:Connect(function()
	if active then RequestExit:FireServer() end
	setActive(false)
end)

if initial.Active then setActive(true, initial.Camera) end
