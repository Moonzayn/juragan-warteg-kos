-- LocalScript: StarterPlayer/StarterPlayerScripts/JuraganClient.client.lua

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local C = Tema.Warna

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("JuraganRemote", 15)
if not remote then warn("[JuraganClient] JuraganRemote tidak ditemukan"); return end

local COLORS = {
	Orange=C.Kunyit, OrangeLight=C.Sorot, Cream=C.Kertas, CreamDark=C.KertasLembut,
	Brown=C.Kayu, BrownLight=C.Sekunder, Green=C.Daun, Red=C.Sambal, White=C.Putih,
}
local oldGui = playerGui:FindFirstChild("JuraganWartegGUI")
if oldGui then
	oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "JuraganWartegGUI"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 10
gui.Parent = playerGui

local addCorner = Tema.Sudut
local function addStroke(parent, color, thickness, transparency)
	local edge = Tema.Bingkai(parent, color or C.Kayu, thickness or 2)
	edge.Transparency = transparency or 0
	return edge
end

local function createLabel(parent, text, size, position, textSize, alignment)
	local row = Tema.Label(parent, "Teks", text, size, position, textSize or 18, true)
	row.TextXAlignment = alignment or Enum.TextXAlignment.Center
	return row
end

local function createButton(parent, text, size, position, color)
	local kind = color == C.Kunyit and "Utama" or (color == C.Sambal and "Bahaya" or "Sekunder")
	return Tema.BuatTombol(parent, "Tombol", text, size, position, kind)
end

local formatMoney = Tema.Rupiah

local function formatTime(seconds)
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = seconds % 60
	if hours > 0 then
		return string.format("%02dj %02dm", hours, minutes)
	end
	return string.format("%02dm %02dd", minutes, secs)
end

local background = Instance.new("Frame")
background.Name = "Background"
background.Size = UDim2.fromScale(1, 1)
background.BackgroundTransparency = 1
background.Parent = gui

local topPanel = Instance.new("Frame")
topPanel.Name = "TopPanel"
topPanel.AnchorPoint = Vector2.new(0.5, 0)
topPanel.Position = UDim2.new(0.5, 0, 0, 8)
topPanel.Size = UDim2.new(0.96, 0, 0, 100)
topPanel.BackgroundColor3 = COLORS.Cream
topPanel.Parent = background
addCorner(topPanel, 16)
addStroke(topPanel, COLORS.Brown, 3, 0.1)

local titleLabel = createLabel(
	topPanel,
	"JURAGAN WARTEG & KOS",
	UDim2.new(1, -20, 0, 26),
	UDim2.fromOffset(10, 4),
	20
)
titleLabel.TextColor3 = COLORS.Orange

local statsRow = Instance.new("Frame")
statsRow.BackgroundTransparency = 1
statsRow.Position = UDim2.fromOffset(8, 31)
statsRow.Size = UDim2.new(1, -16, 0, 28)
statsRow.Parent = topPanel

local statsLayout = Instance.new("UIListLayout")
statsLayout.FillDirection = Enum.FillDirection.Horizontal
statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
statsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
statsLayout.Padding = UDim.new(0, 6)
statsLayout.Parent = statsRow

local function makeStat(text)
	local label = createLabel(statsRow, text, UDim2.new(0.25, -5, 1, 0), UDim2.new(), 16)
	label.BackgroundColor3 = COLORS.CreamDark
	label.BackgroundTransparency = 0
	addCorner(label, 8)
	return label
end

local moneyLabel = makeStat("Uang: Rp0")
local levelLabel = makeStat("Level: 1")
local rebirthLabel = makeStat("Rebirth: 0")
local passiveLabel = makeStat("Pasif: Rp0/dtk")

local xpBackground = Instance.new("Frame")
xpBackground.Position = UDim2.new(0, 12, 1, -31)
xpBackground.Size = UDim2.new(1, -24, 0, 20)
xpBackground.BackgroundColor3 = COLORS.BrownLight
xpBackground.ClipsDescendants = true
xpBackground.Parent = topPanel
addCorner(xpBackground, 8)

local xpFill = Instance.new("Frame")
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.BackgroundColor3 = COLORS.Orange
xpFill.Parent = xpBackground
addCorner(xpFill, 8)

local xpLabel = createLabel(xpBackground, "XP: 0 / 100", UDim2.fromScale(1, 1), UDim2.new(), 14)
xpLabel.TextColor3 = COLORS.White
xpLabel.ZIndex = 3

local upgradePanel = Instance.new("Frame")
upgradePanel.Name = "UpgradePanel"
upgradePanel.Position = UDim2.new(0.02, 0, 0, 116)
upgradePanel.Size = UDim2.new(0.57, -6, 1, -286)
upgradePanel.BackgroundColor3 = COLORS.Cream
upgradePanel.Parent = background
addCorner(upgradePanel, 16)
addStroke(upgradePanel, COLORS.Brown, 3, 0.1)

local upgradeTitle = createLabel(
	upgradePanel,
	"UPGRADE USAHA",
	UDim2.new(1, -16, 0, 34),
	UDim2.fromOffset(8, 3),
	20
)
upgradeTitle.TextColor3 = COLORS.Orange

local upgradeScroll = Instance.new("ScrollingFrame")
upgradeScroll.Name = "UpgradeScroll"
upgradeScroll.Position = UDim2.fromOffset(8, 40)
upgradeScroll.Size = UDim2.new(1, -16, 1, -48)
upgradeScroll.BackgroundTransparency = 1
upgradeScroll.BorderSizePixel = 0
upgradeScroll.ScrollBarThickness = 7
upgradeScroll.ScrollBarImageColor3 = COLORS.Orange
upgradeScroll.CanvasSize = UDim2.fromOffset(0, 0)
upgradeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
upgradeScroll.Parent = upgradePanel

local upgradeLayout = Instance.new("UIListLayout")
upgradeLayout.Padding = UDim.new(0, 8)
upgradeLayout.SortOrder = Enum.SortOrder.LayoutOrder
upgradeLayout.Parent = upgradeScroll

local upgradePadding = Instance.new("UIPadding")
upgradePadding.PaddingBottom = UDim.new(0, 8)
upgradePadding.Parent = upgradeScroll

local sidePanel = Instance.new("Frame")
sidePanel.Name = "SidePanel"
sidePanel.Position = UDim2.new(0.60, 0, 0, 116)
sidePanel.Size = UDim2.new(0.38, 0, 1, -286)
sidePanel.BackgroundColor3 = COLORS.Cream
sidePanel.Parent = background
addCorner(sidePanel, 16)
addStroke(sidePanel, COLORS.Brown, 3, 0.1)

local menuLabel = createLabel(
	sidePanel,
	"Menu aktif: Nasi Telur",
	UDim2.new(1, -16, 0, 42),
	UDim2.fromOffset(8, 6),
	16
)
menuLabel.TextWrapped = true
menuLabel.TextColor3 = COLORS.Orange

local rebirthButton = createButton(
	sidePanel,
	"REBIRTH\nButuh Level 10",
	UDim2.new(1, -20, 0, 62),
	UDim2.fromOffset(10, 52),
	COLORS.BrownLight
)

local dailyButton = createButton(
	sidePanel,
	"KLAIM HARIAN",
	UDim2.new(1, -20, 0, 58),
	UDim2.fromOffset(10, 122),
	COLORS.Green
)

local gamepassTitle = createLabel(
	sidePanel,
	"GAMEPASS",
	UDim2.new(1, -16, 0, 28),
	UDim2.fromOffset(8, 187),
	17
)
gamepassTitle.TextColor3 = COLORS.Orange

local gamepassFrame = Instance.new("ScrollingFrame")
gamepassFrame.Position = UDim2.fromOffset(8, 218)
gamepassFrame.Size = UDim2.new(1, -16, 1, -226)
gamepassFrame.BackgroundTransparency = 1
gamepassFrame.BorderSizePixel = 0
gamepassFrame.ScrollBarThickness = 5
gamepassFrame.ScrollBarImageColor3 = COLORS.Orange
gamepassFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
gamepassFrame.CanvasSize = UDim2.fromOffset(0, 0)
gamepassFrame.Parent = sidePanel

local gamepassLayout = Instance.new("UIListLayout")
gamepassLayout.Padding = UDim.new(0, 7)
gamepassLayout.Parent = gamepassFrame

local servePanel = Instance.new("Frame")
servePanel.AnchorPoint = Vector2.new(0.5, 1)
servePanel.Position = UDim2.new(0.5, 0, 1, -10)
servePanel.Size = UDim2.new(0.96, 0, 0, 150)
servePanel.BackgroundColor3 = COLORS.Cream
servePanel.Parent = background
addCorner(servePanel, 18)
addStroke(servePanel, COLORS.Brown, 3, 0.1)

local serveButton = createButton(
	servePanel,
	"🍽  MELAYANI: KE ETALASE",
	UDim2.new(1, -20, 0, 82),
	UDim2.fromOffset(10, 10),
	COLORS.Orange
)
serveButton.TextSize = 25

local hud = Instance.new("Frame")
hud.Name = "HUDJuragan"
hud.Size = UDim2.fromScale(1, 1)
hud.BackgroundTransparency = 1
hud.Parent = gui
local money = Tema.Kartu(hud, "UangPasif", UDim2.fromOffset(186,53), UDim2.fromOffset(16,16), false)
local cashText = Tema.Label(money, "Uang", "Rp0", UDim2.new(1,-20,0,27), UDim2.fromOffset(10,3), 22, true)
cashText.TextXAlignment = Enum.TextXAlignment.Left
local passiveText = Tema.Label(money, "Pasif", "", UDim2.new(1,-20,0,18), UDim2.fromOffset(10,29), 13)
passiveText.TextXAlignment = Enum.TextXAlignment.Left
local levelCard = Tema.Kartu(hud, "LevelXP", UDim2.fromOffset(186,48), UDim2.fromOffset(16,76), false)
local hudLevel = Tema.Label(levelCard, "Level", "", UDim2.new(1,-20,0,20), UDim2.fromOffset(10,3), 14, true)
hudLevel.TextXAlignment = Enum.TextXAlignment.Left
local _, hudXP = Tema.Bar(levelCard, "XP", UDim2.new(1,-20,0,10), UDim2.fromOffset(10,28))
local reputation = Tema.Kartu(hud, "ReputasiRebirth", UDim2.fromOffset(200,48), UDim2.new(.5,0,0,16), false)
reputation.AnchorPoint = Vector2.new(.5,0)
local reputationText = Tema.Label(reputation, "Nilai", "", UDim2.fromScale(1,1), UDim2.new(), 14, true)
local menuButton = Tema.BuatTombol(hud, "MenuJuragan", "Juragan (J)", UDim2.fromOffset(106,48), UDim2.new(), "Sekunder")
local dailyShortcut = Tema.BuatTombol(hud, "Harian", "Harian", UDim2.fromOffset(77,48), UDim2.new(), "Hantu")
local settingsShortcut = Tema.BuatTombol(hud, "Setting", "Setting", UDim2.fromOffset(78,48), UDim2.new(), "Hantu")
local settingsPanel = Tema.Kartu(gui, "SettingJuragan", UDim2.fromOffset(280,115), UDim2.new(1,-16,0,77), true)
settingsPanel.AnchorPoint = Vector2.new(1,0)
settingsPanel.Visible = false
Tema.Label(settingsPanel, "Judul", "Pengaturan", UDim2.new(1,-70,0,48), UDim2.fromOffset(12,0), 18, true)
local closeSettings = Tema.BuatTombol(settingsPanel, "Tutup", "×", UDim2.fromOffset(48,48), UDim2.new(1,-52,0,4), "Hantu")
local motion = Tema.BuatTombol(settingsPanel, "Gerak", "Animasi UI: aktif", UDim2.new(1,-24,0,48), UDim2.fromOffset(12,54), "Sekunder")
motion.Activated:Connect(function()
	Tema.GerakAktif = not Tema.GerakAktif
	motion.Text = Tema.GerakAktif and "Animasi UI: aktif" or "Animasi UI: nonaktif"
end)
closeSettings.Activated:Connect(function() settingsPanel.Visible = false end)
local function resizeHUD()
	local size = hud.AbsoluteSize
	local narrow = size.X < 640
	local top = narrow and 16 or 24
	reputation.Position = narrow and UDim2.fromOffset(16,132) or UDim2.new(.5,0,0,top)
	reputation.AnchorPoint = narrow and Vector2.zero or Vector2.new(.5,0)
	menuButton.Position = UDim2.new(1,-122,0,top)
	dailyShortcut.Position = narrow and UDim2.new(1,-93,0,top+56) or UDim2.new(1,-207,0,top)
	settingsShortcut.Position = narrow and UDim2.new(1,-94,0,top+112) or UDim2.new(1,-293,0,top)
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeHUD)
task.defer(resizeHUD)
background.Visible = false

local function setMenuOpen(open)
	local serving = player:GetAttribute("SedangMelayani") == true
	background.Visible = open and not serving
	hud.Visible = not serving
	if background.Visible or serving then settingsPanel.Visible = false end
	menuButton.Text = background.Visible and "Tutup (J)" or "Juragan (J)"
	menuButton.Modal = background.Visible
end

menuButton.Activated:Connect(function() setMenuOpen(not background.Visible) end)
dailyShortcut.Activated:Connect(function() setMenuOpen(true) end)
settingsShortcut.Activated:Connect(function()
	setMenuOpen(false)
	settingsPanel.Visible = not settingsPanel.Visible
end)
game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.J then
		setMenuOpen(not background.Visible)
	end
end)
player:GetAttributeChangedSignal("SedangMelayani"):Connect(function() setMenuOpen(false) end)
setMenuOpen(false)

local serveInfo = createLabel(
	servePanel,
	"Masuk area belakang etalase / prompt Mulai Melayani. Kamera FPS, klik baki sesuai pesanan, lalu SAJIKAN. Tombol B untuk beli stok.",
	UDim2.new(1, -20, 0, 38),
	UDim2.fromOffset(10, 99),
	14
)
serveInfo.TextWrapped = true

local currentState
local upgradeRows = {}
local gamepassButtons = {}
local dailyRemaining = 0
local lastDailyTick = os.clock()
local showNotification = Tema.Toast(gui, 28)
local function pressAnimation(_) end

local function createUpgradeRow(info, order)
	local row = Instance.new("Frame")
	row.Name = info.Name
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -5, 0, 92)
	row.BackgroundColor3 = COLORS.CreamDark
	row.Parent = upgradeScroll
	addCorner(row, 11)
	addStroke(row, COLORS.BrownLight, 1, 0.35)

	local nameLabel = createLabel(
		row,
		info.Display,
		UDim2.new(0.55, -8, 0, 25),
		UDim2.fromOffset(9, 5),
		17,
		Enum.TextXAlignment.Left
	)

	local levelText = createLabel(
		row,
		"Level 0/0",
		UDim2.new(0.45, -8, 0, 24),
		UDim2.new(0.55, 0, 0, 5),
		14,
		Enum.TextXAlignment.Right
	)

	local effectLabel = createLabel(
		row,
		info.Effect or "",
		UDim2.new(0.61, -12, 0, 48),
		UDim2.fromOffset(9, 34),
		12,
		Enum.TextXAlignment.Left
	)
	effectLabel.TextWrapped = true
	effectLabel.FontFace = Tema.Font.Isi

	local buyButton = createButton(
		row,
		"BELI",
		UDim2.new(0.35, -8, 0, 47),
		UDim2.new(0.65, 0, 0, 36),
		COLORS.Orange
	)
	buyButton.TextSize = 14

	buyButton.Activated:Connect(function()
		pressAnimation(buyButton)
		remote:FireServer("BuyUpgrade", info.Name)
	end)

	upgradeRows[info.Name] = {
		Frame = row,
		NameLabel = nameLabel,
		LevelLabel = levelText,
		EffectLabel = effectLabel,
		BuyButton = buyButton,
	}
	return upgradeRows[info.Name]
end

local gamepassOrder = {"DoubleMoney", "DoubleXP", "VIP"}

local function rebuildGamepasses(gamepasses)
	for _, child in ipairs(gamepassFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	table.clear(gamepassButtons)

	for index, passName in ipairs(gamepassOrder) do
		local passInfo = gamepasses and gamepasses[passName]
		if passInfo then
			local text
			local color = COLORS.BrownLight
			if passInfo.Owned then
				text = "✓ " .. passInfo.Display .. " — DIMILIKI"
				color = COLORS.Green
			elseif (passInfo.Id or 0) <= 0 then
				text = passInfo.Display .. " — SEGERA"
				color = COLORS.BrownLight
			else
				text = "BELI " .. passInfo.Display
				color = COLORS.Orange
			end

			local button = createButton(
				gamepassFrame,
				text,
				UDim2.new(1, -5, 0, 48),
				UDim2.new(),
				color
			)
			button.LayoutOrder = index
			button.TextSize = 14
			gamepassButtons[passName] = button

			button.Activated:Connect(function()
				pressAnimation(button)
				if passInfo.Owned then
					showNotification(passInfo.Display .. " sudah dimiliki.", true)
				elseif (passInfo.Id or 0) <= 0 then
					showNotification("Gamepass ini segera hadir.", false)
				else
					local success, err = pcall(function()
						MarketplaceService:PromptGamePassPurchase(player, passInfo.Id)
					end)
					if not success then
						warn(err)
						showNotification("Prompt pembelian gagal dibuka.", false)
					end
				end
			end)
		end
	end
end

local function updateState(state)
	if type(state) ~= "table" then
		return
	end
	currentState = state

	moneyLabel.Text = "Uang: " .. formatMoney(state.Uang)
	levelLabel.Text = "Level: " .. tostring(state.Level or 1)
	rebirthLabel.Text = "Rebirth: " .. tostring(state.Rebirth or 0)
	passiveLabel.Text = "Pasif: " .. formatMoney(state.PassivePerSecond) .. "/dtk"
	menuLabel.Text = "Menu aktif: " .. tostring(state.CurrentMenu or "Nasi Telur")

	local xp = math.max(0, tonumber(state.XP) or 0)
	local needed = math.max(1, tonumber(state.XPNeeded) or 100)
	local ratio = math.clamp(xp / needed, 0, 1)
	cashText.Text = formatMoney(state.Uang)
	passiveText.Text = formatMoney(state.PassivePerSecond).."/dtk pasif"
	hudLevel.Text = "Level "..tostring(state.Level).."  ·  "..xp.."/"..needed.." XP"
	reputationText.Text = "Reputasi "..tostring(state.Reputasi).."  ·  Rebirth "..tostring(state.Rebirth)
	Tema.Animasikan(hudXP,.15,{Size=UDim2.fromScale(ratio,1)})
	xpLabel.Text = string.format("XP: %d / %d", xp, needed)
	TweenService:Create(xpFill, TweenInfo.new(0.25), {
		Size = UDim2.fromScale(ratio, 1),
	}):Play()

	local requirement = state.RebirthRequirement or 10
	rebirthButton.Text = "REBIRTH\nButuh Level " .. requirement
	if (state.Level or 1) >= requirement then
		rebirthButton.BackgroundColor3 = COLORS.Orange
	else
		rebirthButton.BackgroundColor3 = COLORS.BrownLight
	end

	dailyRemaining = math.max(0, tonumber(state.DailyRemaining) or 0)
	lastDailyTick = os.clock()
	if dailyRemaining <= 0 then
		dailyButton.Text = "KLAIM HARIAN"
		dailyButton.BackgroundColor3 = COLORS.Green
	else
		dailyButton.Text = "HARIAN: " .. formatTime(dailyRemaining)
		dailyButton.BackgroundColor3 = COLORS.BrownLight
	end

	if type(state.UpgradeCatalog) == "table" then
		for order, info in ipairs(state.UpgradeCatalog) do
			local row = upgradeRows[info.Name]
			if not row then
				row = createUpgradeRow(info, order)
			end

			row.Frame.LayoutOrder = order
			row.NameLabel.Text = info.Display
			row.LevelLabel.Text = string.format("Level %d/%d", info.Level or 0, info.MaxLevel or 0)
			row.EffectLabel.Text = info.Effect or ""

			if (info.Level or 0) >= (info.MaxLevel or 0) then
				row.BuyButton.Text = "MAKSIMUM"
				row.BuyButton.BackgroundColor3 = COLORS.Green
			else
				row.BuyButton.Text = "BELI\n" .. formatMoney(info.Price)
				row.BuyButton.BackgroundColor3 = COLORS.Orange
			end
		end
	end

	rebuildGamepasses(state.Gamepasses or {})
end

-- Tombol info saja, tidak ada serve manual. Melayani hanya FPS di etalase.
serveButton.Activated:Connect(function()
	showNotification("Ke belakang etalase, lalu Mulai Melayani.", true)
end)

rebirthButton.Activated:Connect(function()
	pressAnimation(rebirthButton)
	remote:FireServer("Rebirth")
end)

dailyButton.Activated:Connect(function()
	pressAnimation(dailyButton)
	remote:FireServer("ClaimDaily")
end)

remote.OnClientEvent:Connect(function(action, payload, success)
	if action == "State" then
		updateState(payload)
	elseif action == "Notify" then
		showNotification(payload, success == true)
	end
end)

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if dailyRemaining > 0 then
			local elapsed = os.clock() - lastDailyTick
			lastDailyTick = os.clock()
			dailyRemaining = math.max(0, dailyRemaining - elapsed)
			if dailyRemaining <= 0 then
				dailyButton.Text = "KLAIM HARIAN"
				dailyButton.BackgroundColor3 = COLORS.Green
			else
				dailyButton.Text = "HARIAN: " .. formatTime(dailyRemaining)
			end
		end
	end
end)

remote:FireServer("RequestState")
task.delay(2, function()
	if not currentState then
		remote:FireServer("RequestState")
	end
end)
