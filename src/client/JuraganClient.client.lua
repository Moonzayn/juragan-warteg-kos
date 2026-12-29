local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("JuraganRemote", 15)
local theme = ReplicatedStorage:WaitForChild("TemaWarteg", 15)
if not remote or not theme then warn("[JuraganClient] Remote atau TemaWarteg belum tersedia"); return end
local Tema = require(theme)
local C = Tema.Warna
local HUD = require(script.Parent:WaitForChild("TataLetakHUD"))

local gui = Instance.new("ScreenGui")
gui.Name = "JuraganWartegGUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD - 1
gui.Parent = playerGui

local hud = Instance.new("Frame")
hud.Name = "HUDJuragan"
hud.Size = UDim2.fromScale(1,1)
hud.BackgroundTransparency = 1
hud.Parent = gui
local showToast = Tema.Toast(gui, 24)

-- HUD normal gaya mockup: pill uang kiri atas, logo tengah, tombol menu
-- di bawah pill Hari/jam kanan atas (CuacaClient).
local logo = Tema.Logo(hud)
logo.AnchorPoint = Vector2.new(.5, 0)
logo.Position = UDim2.new(.5, 0, 0, 2)
local logoScale = Instance.new("UIScale")
logoScale.Parent = logo
local money = Tema.Pill(hud,"UangPasif",UDim2.fromOffset(246,54),UDim2.fromOffset(16,16))
local coinText = Tema.Label(money,"Koin","🪙",UDim2.fromOffset(44,44),UDim2.fromOffset(8,5),30,true)
local cashText = Tema.Label(money,"Uang","Rp0",UDim2.new(1,-62,1,0),UDim2.fromOffset(54,0),28,true)
cashText.FontFace = Tema.Font.EkstraTebal
cashText.TextColor3 = C.TeksTerang
cashText.TextXAlignment = Enum.TextXAlignment.Left
Tema.Muat(cashText)
local passiveText = Tema.Label(hud,"Pasif","Rp0/dtk pasif",UDim2.fromOffset(170,24),UDim2.fromOffset(16,76),14,true)
passiveText.BackgroundColor3 = C.HintLatar
passiveText.BackgroundTransparency = .3
passiveText.TextColor3 = C.TeksTerang
Tema.Sudut(passiveText, Tema.Radius.Pil)
local levelCard = Tema.Kartu(hud,"LevelXP",UDim2.fromOffset(220,52),UDim2.fromOffset(16,106),false)
local hudLevel = Tema.Label(levelCard,"Level","Level 1",UDim2.new(1,-20,0,22),UDim2.fromOffset(10,3),16,true)
hudLevel.TextXAlignment = Enum.TextXAlignment.Left
local _, hudXP = Tema.Bar(levelCard,"XP",UDim2.new(1,-20,0,10),UDim2.fromOffset(10,28))
local reputation = Tema.Kartu(hud,"ReputasiRebirth",UDim2.fromOffset(220,40),UDim2.fromOffset(16,164),false)
local reputationText = Tema.Label(reputation,"Nilai","",UDim2.fromScale(1,1),UDim2.new(),15,true)
local menuButton = Tema.BuatTombol(hud,"MenuJuragan","Juragan (J)",UDim2.fromOffset(118,46),UDim2.new(),"Sekunder")
local dailyShortcut = Tema.BuatTombol(hud,"Harian","Harian",UDim2.fromOffset(84,46),UDim2.new(),"Hantu")
local settingsShortcut = Tema.BuatTombol(hud,"Setting","Setting",UDim2.fromOffset(88,46),UDim2.new(),"Hantu")

local settings = Tema.Kartu(gui,"SettingJuragan",UDim2.fromOffset(260,116),UDim2.new(1,-16,0,122),true)
settings.AnchorPoint = Vector2.new(1,0)
settings.Visible = false
Tema.Label(settings,"Judul","Pengaturan",UDim2.new(1,-66,0,48),UDim2.fromOffset(12,0),20,true)
local closeSettings = Tema.BuatTombol(settings,"Tutup","×",UDim2.fromOffset(48,48),UDim2.new(1,-54,0,5),"Hantu")
local motion = Tema.BuatTombol(settings,"Gerak","Animasi UI: aktif",UDim2.new(1,-24,0,44),UDim2.fromOffset(12,58),"Sekunder")
motion.Activated:Connect(function()
	Tema.GerakAktif = not Tema.GerakAktif
	motion.Text = Tema.GerakAktif and "Animasi UI: aktif" or "Animasi UI: nonaktif"
end)
closeSettings.Activated:Connect(function() settings.Visible = false end)

local shade = Instance.new("Frame")
shade.Name = "TiraiJuragan"
shade.Size = UDim2.fromScale(1,1)
shade.BackgroundColor3 = C.Bayang
shade.BackgroundTransparency = .45
shade.BorderSizePixel = 0
shade.Active = true
shade.Visible = false
shade.Parent = gui
local panel = Tema.Kartu(shade,"PanelJuragan",UDim2.fromOffset(900,580),UDim2.fromScale(.5,.5),true)
panel.AnchorPoint = Vector2.new(.5,.5)
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local header = Instance.new("Frame")
header.Name = "Kepala"
header.Size = UDim2.new(1,0,0,66)
header.BackgroundColor3 = C.PilHijau
header.BorderSizePixel = 0
header.Parent = panel
Tema.Sudut(header,Tema.Radius.Panel)
Tema.Gradien(header, Color3.fromRGB(150, 165, 155))
local title = Tema.Label(header,"Judul","Usaha Juragan",UDim2.new(1,-76,0,32),UDim2.fromOffset(16,5),25,true)
title.FontFace = Tema.Font.Logo
title.TextColor3, title.TextXAlignment = C.TulisanLogo, Enum.TextXAlignment.Left
local panelMoney = Tema.Label(header,"Saldo","",UDim2.new(1,-76,0,24),UDim2.fromOffset(16,38),16,true)
panelMoney.TextColor3, panelMoney.TextXAlignment = C.Kertas, Enum.TextXAlignment.Left
local close = Tema.BuatTombol(header,"Tutup","×",UDim2.fromOffset(48,48),UDim2.new(1,-56,0,8),"Hantu")
local tabs = Instance.new("Frame")
tabs.Name = "TabJuragan"
tabs.Size = UDim2.new(1,-24,0,44)
tabs.Position = UDim2.fromOffset(12,76)
tabs.BackgroundTransparency = 1
tabs.Parent = panel
local pages = Instance.new("Frame")
pages.Name = "Halaman"
pages.Size = UDim2.new(1,-24,1,-142)
pages.Position = UDim2.fromOffset(12,130)
pages.BackgroundTransparency = 1
pages.Parent = panel

local selected
local tabButtons, views = {}, {}
local tabList = {{"Upgrade","Upgrade"},{"Rebirth","Rebirth"},{"Harian","Bonus Harian"},{"Gamepass","Gamepass"}}
local function switchTab(name)
	selected = name
	for _, item in tabList do
		local key = item[1]
		views[key].Visible = key == name
		Tema.GayaTombol(tabButtons[key],key == name and "Sekunder" or "Hantu")
	end
end

for i,item in tabList do
	local name,caption = table.unpack(item)
	local tab = Tema.BuatTombol(tabs,name,caption,UDim2.new(.25,-6,1,0),UDim2.new((i-1)*.25,3,0,0),"Hantu")
	tab.TextSize = 16
	tabButtons[name] = tab
	tab.Activated:Connect(function() switchTab(name) end)

	local page = Instance.new("ScrollingFrame")
	page.Name = name
	page.Size = UDim2.fromScale(1,1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 5
	page.ScrollBarImageColor3 = C.Daun
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new()
	page.Visible = false
	page.Parent = pages
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0,3), UDim.new(0,9)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0,3), UDim.new(0,8)
	padding.Parent = page
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0,10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = page
	views[name] = page
end

local function infoCard(view, name, heading, height)
	local card = Tema.Kartu(view,name,UDim2.new(1,0,0,height),UDim2.new(),false)
	local label = Tema.Label(card,"Judul",heading,UDim2.new(1,-28,0,34),UDim2.fromOffset(14,7),21,true)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return card
end

local rebirth = infoCard(views.Rebirth,"RingkasanRebirth","Bonus permanen Rebirth",204)
local rebirthBonus = Tema.Label(rebirth,"Bonus","",UDim2.new(1,-28,0,36),UDim2.fromOffset(14,46),24,true)
rebirthBonus.TextXAlignment = Enum.TextXAlignment.Left
local requirement = Tema.Label(rebirth,"Syarat","",UDim2.new(1,-28,0,48),UDim2.fromOffset(14,88),17)
requirement.TextXAlignment = Enum.TextXAlignment.Left
requirement.TextWrapped = true
local rebirthButton = Tema.BuatTombol(rebirth,"MulaiRebirth","Lanjut ke konfirmasi",UDim2.new(1,-28,0,48),UDim2.fromOffset(14,142),"Mati")

local confirmation = Instance.new("Frame")
confirmation.Name = "KonfirmasiRebirth"
confirmation.Size = UDim2.fromScale(1,1)
confirmation.BackgroundColor3 = C.Bayang
confirmation.BackgroundTransparency = .4
confirmation.Active = true
confirmation.Visible = false
confirmation.ZIndex = Tema.Lapisan.Dialog
confirmation.Parent = shade
local dialog = Tema.Kartu(confirmation,"Dialog",UDim2.new(.88,0,0,205),UDim2.fromScale(.5,.5),true)
dialog.AnchorPoint = Vector2.new(.5,.5)
dialog.ZIndex = Tema.Lapisan.Dialog+1
local maxDialog = Instance.new("UISizeConstraint")
maxDialog.MaxSize = Vector2.new(440,205)
maxDialog.Parent = dialog
local dialogTitle = Tema.Label(dialog,"Judul","Konfirmasi Rebirth",UDim2.new(1,-28,0,35),UDim2.fromOffset(14,9),22,true)
dialogTitle.ZIndex = Tema.Lapisan.Dialog+2
local dialogCopy = Tema.Label(dialog,"Dampak","Uang, level, XP, dan upgrade kembali ke awal. Bonus penghasilan permanen bertambah.",UDim2.new(1,-28,0,78),UDim2.fromOffset(14,49),17)
dialogCopy.TextWrapped = true
dialogCopy.ZIndex = Tema.Lapisan.Dialog+2
local cancelRebirth = Tema.BuatTombol(dialog,"Batal","Batal",UDim2.new(.42,-18,0,48),UDim2.new(0,14,1,-60),"Hantu")
local confirmRebirth = Tema.BuatTombol(dialog,"Konfirmasi","Ya, Rebirth",UDim2.new(.58,-14,0,48),UDim2.new(.42,0,1,-60),"Utama")
cancelRebirth.ZIndex, confirmRebirth.ZIndex = Tema.Lapisan.Dialog+2, Tema.Lapisan.Dialog+2

local daily = infoCard(views.Harian,"BonusHarian","Bonus harian",236)
local dailyValue = Tema.Label(daily,"NilaiBonus","",UDim2.new(1,-28,0,26),UDim2.fromOffset(14,42),18,true)
dailyValue.TextXAlignment = Enum.TextXAlignment.Left
local calendar = Instance.new("Frame")
calendar.Name = "Kalender"
calendar.BackgroundTransparency = 1
calendar.Size = UDim2.new(1,-28,0,56)
calendar.Position = UDim2.fromOffset(14,76)
calendar.Parent = daily
local calendarGrid = Instance.new("UIGridLayout")
calendarGrid.CellPadding = UDim2.fromOffset(6,6)
calendarGrid.SortOrder = Enum.SortOrder.LayoutOrder
calendarGrid.Parent = calendar
local dayCards = {}
for i,name in {"Sen","Sel","Rab","Kam","Jum","Sab","Min"} do
	local day = Tema.Kartu(calendar,"Hari"..i,UDim2.new(),UDim2.new(),false)
	day.LayoutOrder = i
	local dayText = Tema.Label(day,"Nama",name,UDim2.new(1,0,0,21),UDim2.fromOffset(0,3),15,true)
	local marker = Tema.Label(day,"Tanggal","",UDim2.new(1,0,0,24),UDim2.fromOffset(0,24),17,true)
	dayCards[i] = {frame=day,label=dayText,marker=marker}
end
local claim = Tema.BuatTombol(daily,"Klaim","Klaim bonus",UDim2.new(1,-28,0,48),UDim2.new(0,14,1,-64),"Utama")

local perks = {
	DoubleMoney="Penghasilan uang 2×.",
	DoubleXP="XP dari aktivitas 2×.",
	VIP="Penghasilan uang +25%.",
}
local passCards = {}
for i,name in {"DoubleMoney","DoubleXP","VIP"} do
	local card = infoCard(views.Gamepass,name,"",126)
	card.LayoutOrder = i
	local description = Tema.Label(card,"Manfaat",perks[name],UDim2.new(1,-28,0,30),UDim2.fromOffset(14,39),17)
	description.TextXAlignment = Enum.TextXAlignment.Left
	description.TextWrapped = true
	local buy = Tema.BuatTombol(card,"Beli","Belum tersedia",UDim2.new(1,-28,0,44),UDim2.fromOffset(14,72),"Mati")
	passCards[name] = {frame=card,buy=buy,id=0}
end

local state
local dailyAvailableAt = 0
local upgradeRows = {}
local lastCash
local profit
local function showCashGain(amount)
	if profit then profit:Destroy() end
	local label = Tema.Label(hud,"UangMasuk","+"..Tema.Rupiah(amount),UDim2.fromOffset(168,26),UDim2.fromOffset(18,212),20,true)
	label.TextColor3 = C.DaunGelap
	label.BackgroundColor3 = C.Kertas
	label.BackgroundTransparency = .15
	Tema.Sudut(label,Tema.Radius.Pil)
	profit = label
	Tema.Animasikan(label,.18,{Position=UDim2.fromOffset(18,198)})
	task.delay(.62,function()
		if profit ~= label then return end
		Tema.Animasikan(label,.18,{TextTransparency=1,BackgroundTransparency=1}).Completed:Once(function()
			if profit == label then profit = nil end
			label:Destroy()
		end)
	end)
end

local upgradeIcons = {MenuEnak="ME",DapurCepat="DC",Karyawan="KA",KamarKos="KO",Parkiran="PK",Dekorasi="DK",Cabang="CB"}
local function addUpgrade(info, order)
	local row = Tema.Kartu(views.Upgrade,info.Name,UDim2.new(1,0,0,108),UDim2.new(),false)
	row.LayoutOrder = order
	-- TODO: ganti monogram dengan ikon upgrade custom.
	local icon = Tema.Label(row,"Ikon",upgradeIcons[info.Name] or "+",UDim2.fromOffset(54,54),UDim2.fromOffset(10,14),22,true)
	icon.BackgroundTransparency, icon.BackgroundColor3, icon.TextColor3 = 0, C.DaunGelap, C.Kertas
	Tema.Sudut(icon,Tema.Radius.Kartu)
	Tema.Gradien(icon, Color3.fromRGB(150, 165, 155))
	local name = Tema.Label(row,"Nama","",UDim2.new(1,-177,0,26),UDim2.fromOffset(76,7),18,true)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local level = Tema.Label(row,"Lv","",UDim2.new(1,-177,0,21),UDim2.fromOffset(76,33),15,true)
	level.TextColor3, level.TextXAlignment = C.Daun, Enum.TextXAlignment.Left
	local effect = Tema.Label(row,"Efek","",UDim2.new(1,-94,0,43),UDim2.fromOffset(76,55),15)
	effect.TextXAlignment = Enum.TextXAlignment.Left
	effect.TextWrapped = true
	effect.TextTruncate = Enum.TextTruncate.None
	local buy = Tema.BuatTombol(row,"Beli","",UDim2.fromOffset(86,48),UDim2.new(1,-96,0,10),"Utama")
	buy.Activated:Connect(function()
		if buy.Active then remote:FireServer("BuyUpgrade",info.Name) end
	end)
	return {name=name,level=level,effect=effect,buy=buy}
end

local function refreshDaily()
	if not state then return end
	local left = math.max(0, math.ceil(dailyAvailableAt-workspace:GetServerTimeNow()))
	claim.Text = left > 0 and string.format("Tersedia dalam %dj %02dm",math.floor(left/3600),math.floor((left%3600)/60))
		or ("Klaim "..Tema.Rupiah(state.DailyReward or 0))
	Tema.GayaTombol(claim,left > 0 and "Mati" or "Utama")
	local now = os.time()
	local day = os.date("*t",now)
	local weekday = (day.wday+5)%7+1
	local claimedAt = state.LastDailyAt or 0
	for i,cell in dayCards do
		local onDay = os.date("*t",now+(i-weekday)*86400)
		local lastDay = claimedAt > 0 and os.date("*t",claimedAt) or nil
		local claimed = lastDay and lastDay.yday == onDay.yday and lastDay.year == onDay.year
		cell.frame.BackgroundColor3 = i == weekday and C.KertasLembut or C.Kertas
		cell.marker.Text = claimed and "✓" or tostring(onDay.day)
		cell.marker.TextColor3 = claimed and C.Daun or C.Tinta
	end
end

local function setMenu(open, tab)
	local serving = player:GetAttribute("SedangMelayani") == true
	shade.Visible = open and not serving
	playerGui:SetAttribute("PanelJuraganTerbuka",shade.Visible)
	hud.Visible = not serving and not shade.Visible
	confirmation.Visible = false
	if shade.Visible or serving then settings.Visible = false end
	if shade.Visible then
		switchTab(tab or selected or "Upgrade")
		panelScale.Scale = .96
		Tema.Animasikan(panelScale, Tema.Durasi.Panel, {Scale=1})
	end
end
menuButton.Activated:Connect(function() setMenu(true,"Upgrade") end)
dailyShortcut.Activated:Connect(function() setMenu(true,"Harian") end)
settingsShortcut.Activated:Connect(function() settings.Visible = not settings.Visible end)
close.Activated:Connect(function() setMenu(false) end)
cancelRebirth.Activated:Connect(function() confirmation.Visible = false end)
confirmRebirth.Activated:Connect(function()
	confirmation.Visible = false
	remote:FireServer("Rebirth")
end)
rebirthButton.Activated:Connect(function()
	if not state then return end
	if state.Level < state.RebirthRequirement then
		showToast("Rebirth membutuhkan Level "..state.RebirthRequirement..".",false)
		return
	end
	confirmation.Visible = true
end)
claim.Activated:Connect(function()
	if dailyAvailableAt > workspace:GetServerTimeNow() then
		showToast("Bonus harian masih dalam masa tunggu.",false)
	else
		remote:FireServer("ClaimDaily")
	end
end)
for _,card in passCards do
	card.buy.Activated:Connect(function()
		if card.owned or card.id <= 0 then return end
		local ok = pcall(MarketplaceService.PromptGamePassPurchase,MarketplaceService,player,card.id)
		if not ok then showToast("Pembelian gamepass belum bisa dibuka.",false) end
	end)
end
UserInputService.InputBegan:Connect(function(input,processed)
	if processed or player:GetAttribute("SedangMelayani") then return end
	if input.KeyCode == Enum.KeyCode.J and not UserInputService:GetFocusedTextBox() then
		setMenu(not shade.Visible)
	end
end)
player:GetAttributeChangedSignal("SedangMelayani"):Connect(function() setMenu(false) end)

local function resize()
	local size = hud.AbsoluteSize
	local edge = size.X<650 and 12 or 16
	local layout = Tema.Ukuran(size)
	local desktop = layout.Desktop
	local atas = HUD.atas(size.X, size.Y, layout.SkalaTeks, desktop, true)
	logo.Visible = desktop
	logoScale.Scale = math.floor(size.X*.279)/357
	local y = desktop and 16 or 8
	money.Size = UDim2.fromOffset(desktop and 246 or atas.uang, desktop and 54 or 48)
	money.Position = UDim2.fromOffset(edge, y)
	coinText.Position = UDim2.fromOffset(6, desktop and 5 or 2)
	cashText.TextSize = desktop and 28 or (atas.sempit and 17 or 22)
	local menuY = math.max(64, atas.yMenu)
	local infoY = atas.sempit and menuY + 58 or (desktop and 76 or 62)
	passiveText.Position = UDim2.fromOffset(edge, infoY)
	levelCard.Position = UDim2.fromOffset(edge, infoY + 30)
	reputation.Position = UDim2.fromOffset(edge, infoY + 88)
	local lebar = math.min(306, size.X - 2*edge)
	local kanan = size.X - edge
	for i, tombol in ipairs({menuButton, dailyShortcut, settingsShortcut}) do
		local lebarTombol = math.floor((lebar - 16)*({118,84,88})[i]/290)
		tombol.Size = UDim2.fromOffset(lebarTombol, desktop and 46 or 48)
		tombol.Position = UDim2.fromOffset(kanan - lebarTombol, menuY)
		kanan -= lebarTombol + 8
	end
	menuButton.Text = desktop and "Juragan (J)" or "Juragan"
	settings.Position = UDim2.new(1,-edge,0,menuY+58)
	panel.Size = UDim2.fromOffset(math.max(0,math.min(900,size.X-2*edge)),math.max(0,math.min(580,size.Y-2*edge)))
	local panelWidth = panel.Size.X.Offset
	local cols = panelWidth<500 and 4 or 7
	calendarGrid.FillDirectionMaxCells = cols
	calendarGrid.CellSize = UDim2.fromOffset(math.max(32,math.floor((panelWidth-69-(cols-1)*6)/cols)),50)
	calendar.Size = UDim2.new(1,-28,0,cols==7 and 50 or 106)
	daily.Size = UDim2.new(1,0,0,cols==7 and 196 or 250)
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
task.defer(resize)

local function refresh(data)
	state = data
	local cash = Tema.Rupiah(data.Uang)
	cashText.Text, panelMoney.Text = cash, "🪙 " .. cash
	passiveText.Visible = false -- penghasilan pasif dihapus
	hudLevel.Text = string.format("Level %d  ·  %d/%d XP",data.Level,data.XP,data.XPNeeded)
	reputationText.Text = string.format("Reputasi %d  ·  Rebirth %d",data.Reputasi,data.Rebirth)
	Tema.Animasikan(hudXP,Tema.Durasi.Bar,{Size=UDim2.fromScale(math.clamp(data.XP/data.XPNeeded,0,1),1)})
	if lastCash and data.Uang>lastCash and hud.Visible then showCashGain(data.Uang-lastCash) end
	lastCash = data.Uang

	for i,info in data.UpgradeCatalog do
		local row = upgradeRows[info.Name] or addUpgrade(info,i)
		upgradeRows[info.Name] = row
		row.name.Text, row.effect.Text = info.Display, info.Effect
		row.level.Text = string.format("Lv %d/%d",info.Level,info.MaxLevel)
		local maxed = info.Level>=info.MaxLevel or info.Segera == true
		if info.Segera then row.level.Text = "Segera hadir" end
		row.buy.Text = info.Segera and "SEGERA" or (maxed and "MAKS" or Tema.Rupiah(info.Price))
		row.buy.Active, row.buy.Interactable = not maxed, not maxed
		Tema.GayaTombol(row.buy,maxed and "Mati" or "Utama")
		if not maxed and data.Uang<info.Price then row.buy.TextColor3 = C.Sambal end
	end

	local eligible = data.Level >= data.RebirthRequirement
	rebirthBonus.Text = string.format("+%.0f%% sekarang  →  +%.0f%% berikutnya",data.RebirthBonus*100,data.NextRebirthBonus*100)
	requirement.Text = string.format("Syarat Level %d  ·  Level kamu %d",data.RebirthRequirement,data.Level)
	Tema.GayaTombol(rebirthButton,eligible and "Utama" or "Mati")
	dailyAvailableAt = workspace:GetServerTimeNow()+(data.DailyRemaining or 0)
	dailyValue.Text = "Nilai bonus saat ini  "..Tema.Rupiah(data.DailyReward or 0)
	refreshDaily()

	for name,card in passCards do
		local pass = data.Gamepasses[name]
		if not pass then continue end
		local previousId = card.id
		card.frame.Judul.Text = pass.Display
		card.id, card.owned = pass.Id, pass.Owned
		if previousId ~= card.id and card.id > 0 then
			task.spawn(function()
				local id = pass.Id
				local ok,product = pcall(MarketplaceService.GetProductInfoAsync,MarketplaceService,id,Enum.InfoType.GamePass)
				if ok and card.id == id and not card.owned and product.PriceInRobux then
					card.buy.Text = "Beli · "..product.PriceInRobux.." Robux"
				end
			end)
		end
		local disabled = card.id <= 0 or card.owned
		if disabled or previousId ~= card.id or card.buy.Text == "Dimiliki" then
			card.buy.Text = card.owned and "Dimiliki" or (card.id <= 0 and "Belum tersedia" or "Lihat harga")
		end
		Tema.GayaTombol(card.buy,disabled and "Mati" or "Sekunder")
		card.buy.Active, card.buy.Interactable = not disabled, not disabled
	end
end

remote.OnClientEvent:Connect(function(action,payload,success)
	if action == "State" and type(payload)=="table" then
		refresh(payload)
	elseif action == "Notify" then
		showToast(payload,success==true)
	end
end)
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if shade.Visible and selected=="Harian" then refreshDaily() end
	end
end)
setMenu(false)
remote:FireServer("RequestState")
task.delay(2,function() if not state then remote:FireServer("RequestState") end end)
