--[[
PENEMPATAN:
Simpan file ini sebagai StarterPlayer/StarterPlayerScripts/MelayaniClient.client.lua.
GUI, highlight, kamera FPS, input mouse, input sentuh, dan panel stok dibuat otomatis.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Skala = require(ReplicatedStorage:WaitForChild("SkalaWarteg"))
local C = Tema.Warna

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

local function refreshHitboxes()
	local hitboxes = {}
	for _, item in bakiFolder:GetChildren() do
		local hitbox = item:FindFirstChild("Hitbox")
		if hitbox and hitbox:IsA("BasePart") then table.insert(hitboxes, hitbox) end
	end
	hitboxRaycast.FilterDescendantsInstances = hitboxes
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
local tinggiBonDiinginkan = 160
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
local exitButton = button(layoutRoot, "Keluar", "Keluar (Q)", "Hantu")
exitButton.AnchorPoint = Vector2.new(0, 1)
local serveButton = button(layoutRoot, "Sajikan", "Sajikan", "Utama")
serveButton.AnchorPoint = Vector2.new(1, 1)
serveButton.TextSize = 21
local shopToggle = button(layoutRoot, "BeliStok", "Beli stok (B)", "Sekunder")
shopToggle.AnchorPoint = Vector2.new(1, 1)
local serveReason = Tema.Label(layoutRoot, "AlasanSajikan", "", UDim2.fromOffset(280, 22), UDim2.new(), 15, true)
serveReason.AnchorPoint = Vector2.new(1, 1)
serveReason.TextColor3 = C.Kertas
local modeLabel = button(layoutRoot, "ModeMelayani", "", "Hantu")
modeLabel.TextSize = 15

local moneyFrame = Tema.Kartu(layoutRoot, "SaldoMelayani", UDim2.fromOffset(160, 44), UDim2.new(), false)
local moneyLabel = Tema.Label(moneyFrame, "Saldo", "Rp0", UDim2.fromScale(1, 1), UDim2.new(), 22, true)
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
stockHeader.BackgroundColor3 = C.DaunGelap
stockHeader.BorderSizePixel = 0
stockHeader.ZIndex = Tema.Lapisan.Tirai + 1
stockHeader.Parent = shopFrame
Tema.Sudut(stockHeader, Tema.Radius.Panel)
Tema.Gradien(stockHeader, Color3.fromRGB(150, 165, 155))
local stockTitle = Tema.Label(stockHeader, "Judul", "Belanja stok", UDim2.new(1,-65,0,32), UDim2.fromOffset(16,6), 24, true)
stockTitle.TextXAlignment = Enum.TextXAlignment.Left
stockTitle.TextColor3, stockTitle.ZIndex = C.Kertas, Tema.Lapisan.Tirai+2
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

local orderFrame = Tema.Kartu(layoutRoot, "BonPesanan", UDim2.fromOffset(240, 160), UDim2.new(), true)
orderFrame.AnchorPoint = Vector2.new(1, 0)
orderFrame.Visible = false
local orderTitle = Tema.Label(orderFrame, "Judul", "BON PESANAN", UDim2.new(1,-28,0,32), UDim2.fromOffset(14, 5), 19, true)
orderTitle.TextColor3 = C.DaunGelap
orderTitle.TextXAlignment = Enum.TextXAlignment.Left
local divider = Instance.new("Frame")
divider.BackgroundColor3 = C.Garis
divider.BorderSizePixel = 0
divider.Size = UDim2.new(1,-28,0,1)
divider.Position = UDim2.fromOffset(14, 38)
divider.Parent = orderFrame
local orderText = Tema.Label(orderFrame, "DaftarPesanan", "", UDim2.new(1,-28,1,-88), UDim2.fromOffset(14, 46), 17, true)
orderText.RichText = true
orderText.TextXAlignment = Enum.TextXAlignment.Left
orderText.TextYAlignment = Enum.TextYAlignment.Top
local patienceBar, patienceFill = Tema.Bar(orderFrame, "Kesabaran", UDim2.new(1,-76,0,10), UDim2.new(0,14,1,-20))
local patienceTime = Tema.Label(orderFrame, "Detik", "", UDim2.fromOffset(52,22), UDim2.new(1,-65,1,-26), 15, true)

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
local targetName = Tema.Label(aimGui, "TargetLauk", "", UDim2.fromOffset(260, 34), UDim2.fromScale(.5,.73), 17, true)
targetName.AnchorPoint = Vector2.new(.5, 0)
targetName.BackgroundColor3 = C.DaunGelap
targetName.BackgroundTransparency = .16
targetName.TextColor3 = C.Kertas
targetName.Visible = false
Tema.Sudut(targetName, Tema.Radius.Pil)

local function updateLayout()
	local size = layoutRoot.AbsoluteSize
	local layout = Tema.Ukuran(size)
	local edge = layout.Tepi
	local narrow = size.X < 380
	local compactLandscape = size.X > size.Y and size.Y < 365
	orderFrame.Position = UDim2.new(1,-edge,0,compactLandscape and edge-24 or edge)
	local maksTinggiBon = math.max(compactLandscape and 68 or 90, math.floor(size.Y*.38) - edge)
	local tinggiBon = compactLandscape and tinggiBonDiinginkan-35 or tinggiBonDiinginkan
	orderFrame.Size = UDim2.fromOffset(math.min(layout.LebarBon, size.X*.44), math.min(tinggiBon, maksTinggiBon))
	orderTitle.Position = UDim2.fromOffset(14, compactLandscape and 2 or 5)
	orderTitle.Size = UDim2.new(1,-28,0,compactLandscape and 22 or 32)
	orderTitle.TextSize = compactLandscape and 15 or 19
	divider.Position = UDim2.fromOffset(14, compactLandscape and 25 or 38)
	orderText.Position = UDim2.fromOffset(14, compactLandscape and 30 or 46)
	orderText.Size = UDim2.new(1,-28,1,compactLandscape and -49 or -88)
	orderText.TextSize = compactLandscape and 15 or 17
	patienceBar.Position = UDim2.new(0,14,1,compactLandscape and -14 or -20)
	patienceTime.Position = UDim2.new(1,-61,1,compactLandscape and -19 or -25)
	moneyFrame.Position = UDim2.fromOffset(edge,edge)
	modeLabel.Position = UDim2.fromOffset(edge,edge+(compactLandscape and 48 or 52))
	modeLabel.Size = UDim2.fromOffset(compactLandscape and 124 or 150,compactLandscape and 36 or 44)
	exitButton.Size = UDim2.fromOffset(narrow and 72 or (layout.Kompak and 88 or 112),44)
	exitButton.Position = UDim2.new(0,edge,1,-edge)
	local serveWidth = narrow and 116 or (layout.Kompak and 132 or 192)
	local tinggiSajikan = math.clamp(math.floor(size.Y - edge - size.Y*.82), 40, layout.TinggiAksi)
	serveButton.Size = UDim2.fromOffset(serveWidth,tinggiSajikan)
	serveButton.Position = UDim2.new(1,-edge,1,-edge)
	serveReason.Position = UDim2.new(1,-edge,1,-edge-tinggiSajikan-4)
	shopToggle.Size = UDim2.fromOffset(narrow and 90 or (layout.Kompak and 100 or 132),44)
	shopToggle.Position = UDim2.new(1,-edge-serveWidth-layout.Jarak,1,-edge)
	startButton.Size = UDim2.fromOffset(204,50)
	startButton.Position = UDim2.new(.5,0,1,-edge)
	local shopWidth = math.min(760, math.floor(size.X*(layout.Kompak and .94 or 1))-2*edge)
	local shopHeight = math.min(560, math.floor(size.Y*(layout.Kompak and .94 or 1))-2*edge)
	shopFrame.Size = UDim2.fromOffset(math.max(0,shopWidth),math.max(0,shopHeight))
	local columns = size.X < 360 and 1 or (size.X >= 900 and size.X > size.Y and 3 or 2)
	grid.FillDirectionMaxCells = columns
	grid.CellSize = UDim2.fromOffset(math.max(75,math.floor((shopWidth-32-(columns-1)*10)/columns)),136)
end
layoutRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
task.defer(updateLayout)
exitButton.Visible, shopToggle.Visible, serveButton.Visible, serveReason.Visible = false, false, false, false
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

local leaderstats = player:WaitForChild("leaderstats", 15)
local levelValue = leaderstats and leaderstats:WaitForChild("Level", 15)
if levelValue then levelValue.Changed:Connect(refreshShop) end

local moneyValue = leaderstats and leaderstats:WaitForChild("Uang", 10)
local function refreshBalance()
	moneyLabel.Text = "🪙 " .. Tema.Rupiah(moneyValue and moneyValue.Value or 0)
	stockBalance.Text = moneyLabel.Text.."  ·  KURSOR  ·  B / Esc tutup"
end
if moneyValue then moneyValue.Changed:Connect(refreshBalance) end
refreshBalance()

local toast = Tema.Toast(layoutRoot, 86)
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

local function updateServingCursor()
	local nextLocked = active and preferLock and not shopOpen
	if locked and not nextLocked then cursorView = servingView end
	if locked ~= nextLocked then
		cursorPoint = nil
		skipLookFrame = true
	end
	locked = nextLocked
	local show = active and not shopOpen
	crosshair.Visible = locked
	moneyFrame.Visible = show
	modeLabel.Visible = show
	modeLabel.Text = (locked and "LOCK" or "KURSOR") .. "  ·  Tab"
	targetName.Visible = false
	exitButton.Visible, shopToggle.Visible, serveButton.Visible = show, show, show
	orderFrame.Visible = show and currentOrder ~= nil
	-- SAJIKAN aktif begitu piring tidak kosong, walau tidak sesuai/lengkap;
	-- pembayaran dipotong server untuk item salah/kurang.
	local ready = currentOrder ~= nil and plateCount() >= 1
	serveButton.Text = locked and "SAJIKAN (F)" or "SAJIKAN"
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
	serveReason.Visible = show and serveReason.Text ~= ""
	paintCrosshair(C.Putih, 1)
	highlight.Enabled = false
	highlight.Adornee = nil
	targetName.Text = ""
	applyCursorMode()
end

local function updateOrder(data)
	currentOrder = data
	if data then
		local lines = {}
		for _, name in ipairs(data.Items) do
			local checked = data.Taken[name] == true
			-- TODO: ganti ikon sementara dengan ikon lauk custom.
			lines[#lines+1] = string.format("%s  %s %s", checked and "✓" or "○", menu[name].Ikon, menu[name].Nama or name)
		end
		for _, name in ipairs(data.WrongItems or {}) do
			lines[#lines+1] = string.format('<font color="#B32D25">✗  %s %s (salah)</font>',
				menu[name] and menu[name].Ikon or "", menu[name] and (menu[name].Nama or name) or name)
		end
		orderText.Text = table.concat(lines, "\n")
		tinggiBonDiinginkan = 90 + #lines*21
		updateLayout()
	else
		orderText.Text = ""
	end
	updateServingCursor()
end

local function setShopOpen(open)
	shopOpen = open and active
	shopFrame.Visible = shopOpen
	shopShade.Visible = shopOpen
	if shopOpen then
		shopScale.Scale = .96
		Tema.Animasikan(shopScale, Tema.Durasi.Panel, {Scale=1})
	end
	updateServingCursor()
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
	else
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

local function raycastTarget(pointerPosition)
	local position = locked and camera.ViewportSize * 0.5 or pointerPosition or cursorPoint
	if not position then return nil end
	local ray = camera:ViewportPointToRay(position.X, position.Y)
	local result = workspace:Raycast(ray.Origin, ray.Direction * 80, hitboxRaycast)
	local part = result and result.Instance
	local itemName = part and part:GetAttribute("ServingItem")
	if type(itemName) == "string" and menu[itemName] then
		highlight.Adornee = part.Parent
		local empty = (stocks[itemName] or 0) <= 0
		local wanted = currentOrder and table.find(currentOrder.Items, itemName) and not currentOrder.Taken[itemName]
		local diPiring = currentOrder and currentOrder.Plate and table.find(currentOrder.Plate, itemName)
		local color = empty and C.Sambal or (diPiring and C.Sekunder or (wanted and C.Kunyit or C.Waspada))
		highlight.FillColor = color
		paintCrosshair(color, 1.2)
		targetName.Visible = true
		highlight.Enabled = true
		targetName.Text = string.format("%s %s  ·  %s", empty and "×" or "", menu[itemName].Nama or itemName, empty and "Habis" or "Stok "..(stocks[itemName] or 0))
		return itemName
	else
		highlight.Enabled = false
		highlight.Adornee = nil
		targetName.Visible = false
		targetName.Text = ""
		paintCrosshair(C.Putih, 1)
	end
end

local function pickTarget(touchPosition)
	local item = raycastTarget(touchPosition)
	if item and currentOrder and (stocks[item] or 0) > 0 then
		PickItem:FireServer(item, currentOrder.Id)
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
		cursorPoint = Vector2.new(input.Position.X, input.Position.Y)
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
		local position = Vector2.new(input.Position.X, input.Position.Y)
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
			pickTarget(Vector2.new(input.Position.X, input.Position.Y))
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
			suppressAutoStart = true
			RequestExit:FireServer()
		end
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.Q, Enum.KeyCode.Escape)

ContextActionService:BindAction("BukaTokoStok", function(_, state)
	if not active then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then setShopOpen(not shopOpen) end
	return Enum.ContextActionResult.Sink
end, false, Tema.Pintasan.Stok)

startButton.Activated:Connect(function() RequestStart:FireServer() end)
modeLabel.Activated:Connect(toggleServingMode)
exitButton.Activated:Connect(function() suppressAutoStart = true; RequestExit:FireServer() end)
serveButton.Activated:Connect(function()
	if not locked and not shopOpen and currentOrder and plateCount() >= 1 then ServeOrder:FireServer(currentOrder.Id) end
end)
shopToggle.Activated:Connect(function() setShopOpen(not shopOpen) end)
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
		-- Parallax horizontal kecil mengikuti kursor di mode Kursor saja;
		-- posisi dasar Lock dan Kursor sama, tanpa head bob/shake/roll.
		local targetParallax = 0
		if not locked and cursorPoint and camera.ViewportSize.X > 0 then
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
		if currentOrder then
			local elapsed = workspace:GetServerTimeNow() - (currentOrder.FrontSinceServerTime or workspace:GetServerTimeNow())
			local left = currentOrder.Patience - elapsed
			local size, color, seconds = Tema.Kesabaran(left, currentOrder.Patience)
			patienceFill.Size = size
			patienceFill.BackgroundColor3 = color
			patienceFill.BackgroundTransparency = color == C.Sambal and Tema.GerakAktif and .18*(1+math.sin(elapsed*7)) or 0
			patienceTime.Text = seconds
		end
	else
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
			if inside and not suppressAutoStart and os.clock() - lastZoneRequest > 3 then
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
