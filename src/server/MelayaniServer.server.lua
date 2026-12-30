--[[
PENEMPATAN v2:
1. Simpan file ini sebagai ServerScriptService/MelayaniServer.server.lua.
   WAJIB ada ServerScriptService/DataService (ModuleScript) dan JuraganServer.
   Ekonomi (uang/XP/Level/Reputasi) hanya lewat DataService, bukan di sini.
   Stok warteg GLOBAL satu warteg, tersimpan di DataStore JuraganWartegStokV2.
2. Pindahkan NPC01 sampai NPC30 ke ServerStorage/NPCVariants.
3. Workspace harus memiliki EtalaseWarteg, MejaKursi, Kasir, PiringSaji, dan BakiLauk.
4. BakiLauk harus berupa Folder/Model berisi objek bernama persis seperti item pada CONFIG.MENU.
   Setiap objek lauk minimal mempunyai satu BasePart/MeshPart yang dapat diarahkan crosshair.
5. Opsional: buat Workspace/WartegPoints berisi BasePart bernama Camera, ZoneMelayani,
   Spawn, Queue1..Queue5, Eat1..Eat5, dan Exit. Jika tidak ada, script membuat titik otomatis.
6. Ganti HANYA ID animasi 0 di CONFIG.ANIMATIONS setelah animasi Roblox di-upload.
]]

local CONFIG = {
	MAX_QUEUE = 5,
	PATIENCE_SECONDS = 26, -- dasar; dikali sifat tipe dan hujan
	PATIENCE_MAX = 30, -- permintaan pemilik: pelanggan tidak menunggu lebih lama dari ini
	SPAWN_INTERVAL_NORMAL = {8, 13},
	SPAWN_INTERVAL_BUSY = {4, 7},
	SPAWN_INTERVAL_SEPI = {14, 22},
	BUSY_HOURS = {{11, 14}, {17, 20}},
	JAM_SEPI = {{0, 6}, {22, 24}},
	LAJU_ANTRE = 5, -- sama untuk semua di lajur antre supaya tidak saling susul
	ANTRE_SABAR = 60, -- bar ANTRE (menunggu giliran); dikali sifat tipe dan hujan
	JEDA_OBROLAN = 3.5, -- jarak antar celoteh santai (antre, makan)
	JEDA_MAJU = 0.15, -- jeda reaksi sebelum maju selangkah
	TUNGGU_SLOT_DETIK = 5, -- paling lama menunggu slot depan kosong
	BATAS_JALAN_DETIK = 120, -- lewat ini pelanggan di jalan dianggap macet
	BATAS_MAJU_DETIK = 30, -- pelanggan depan paling lama segini mencapai etalase
	PICK_COOLDOWN = 0.22,
	SERVE_COOLDOWN = 0.8,
	BUY_COOLDOWN = 0.3,
	MAX_ITEM_DISTANCE = 30,
	IDLE_TIMEOUT = 180,
	RESTOCK_AMOUNT = 10,
	EMERGENCY_RESTOCK = 5,
	-- Salah-saji: pemain boleh menyajikan piring apa pun (min. 1 item).
	-- Item sesuai dibayar penuh; tiap item salah memotong harga item itu
	-- ditambah denda tetap ini; tiap item pesanan yang kurang memotong
	-- denda kurang. Harga menu Rp4-18, jadi denda terasa tapi tidak
	-- menghapus seluruh pembayaran pesanan 2-4 item. Total min. Rp0,
	-- tip hanya untuk pesanan lengkap tanpa item salah.
	DENDA_ITEM_SALAH = 5,
	DENDA_ITEM_KURANG = 3,

	-- GANTI angka 0 dengan ID animasi milik Anda setelah upload.
	ANIMATIONS = {
		Jalan = 0,
		AntreIdle = 0,
		Makan = 0,
	},

	MENU = {
		-- Susunan 15 baki aset 3D v1.0 (depan 7, belakang 8).
		Kangkung = {Nama = "Tumis Kangkung", Harga = 8, StokAwal = 20, HargaBeliStok = 32, Level = 2, Ikon = "🥬"},
		Perkedel = {Nama = "Perkedel", Harga = 8, StokAwal = 20, HargaBeliStok = 30, Level = 3, Ikon = "PERK"},
		TempeGoreng = {Nama = "Tempe Goreng", Harga = 7, StokAwal = 24, HargaBeliStok = 28, Level = 1, Ikon = "TEMPE"},
		AyamGoreng = {Nama = "Ayam Goreng", Harga = 14, StokAwal = 18, HargaBeliStok = 48, Level = 3, Ikon = "🍗"},
		Rendang = {Nama = "Rendang", Harga = 18, StokAwal = 14, HargaBeliStok = 60, Level = 6, Ikon = "REND"},
		TelurBalado = {Nama = "Telur Balado", Harga = 9, StokAwal = 20, HargaBeliStok = 35, Level = 1, Ikon = "🥚"},
		NasiPutih = {Nama = "Nasi Putih", Harga = 6, StokAwal = 30, HargaBeliStok = 25, Level = 1, Ikon = "🍚"},
		SopSayur = {Nama = "Sop Sayur", Harga = 9, StokAwal = 18, HargaBeliStok = 36, Level = 4, Ikon = "SOP"},
		TahuGoreng = {Nama = "Tahu Goreng", Harga = 7, StokAwal = 24, HargaBeliStok = 28, Level = 1, Ikon = "TAHU"},
		IkanKembung = {Nama = "Ikan Kembung", Harga = 15, StokAwal = 16, HargaBeliStok = 52, Level = 5, Ikon = "🐟"},
		Sambal = {Nama = "Sambal Terasi", Harga = 4, StokAwal = 30, HargaBeliStok = 18, Level = 2, Ikon = "🌶"},
		TelurDadar = {Nama = "Telur Dadar", Harga = 8, StokAwal = 22, HargaBeliStok = 30, Level = 2, Ikon = "DADAR"},
		SateUsus = {Nama = "Sate Usus", Harga = 7, StokAwal = 22, HargaBeliStok = 28, Level = 3, Ikon = "SATE"},
		TerongBalado = {Nama = "Terong Balado", Harga = 8, StokAwal = 20, HargaBeliStok = 32, Level = 4, Ikon = "🍆"},
		BakwanJagung = {Nama = "Bakwan Jagung", Harga = 5, StokAwal = 30, HargaBeliStok = 20, Level = 2, Ikon = "🌽"},
	},
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService:WaitForChild("DataService", 10))
local siapkanLauk = require(ServerScriptService:WaitForChild("SiapkanBaki", 10))
local Skala = require(ReplicatedStorage:WaitForChild("SkalaWarteg", 10))
local Gerak = require(ServerScriptService:WaitForChild("GerakPelanggan", 10))
local Tempat = require(ServerScriptService:WaitForChild("TempatPelanggan", 10))
local Tipe = require(ServerScriptService:WaitForChild("TipePelanggan", 10))
local Hari = require(ServerScriptService:WaitForChild("HariWarteg", 10))
local Langganan = require(ServerScriptService:WaitForChild("Langganan", 10))
local CollectionService = game:GetService("CollectionService")
-- Stok global warteg (satu warteg bersama), persisten antar restart.
local localPlaytest = RunService:IsStudio() and game.PlaceId == 0
local stockStore = not localPlaytest and DataStoreService:GetDataStore("JuraganWartegStokV2") or nil
local stockLoaded = false
local stockSaveQueued = false

local remotes = ReplicatedStorage:FindFirstChild("MelayaniRemotes") or Instance.new("Folder")
remotes.Name = "MelayaniRemotes"
remotes.Parent = ReplicatedStorage

local function remote(name, className)
	local object = remotes:FindFirstChild(name) or Instance.new(className)
	object.Name = name
	object.Parent = remotes
	return object
end

local RequestStart = remote("RequestStart", "RemoteEvent")
local RequestExit = remote("RequestExit", "RemoteEvent")
local PickItem = remote("PickItem", "RemoteEvent")
local ServeOrder = remote("ServeOrder", "RemoteEvent")
local BuyStock = remote("BuyStock", "RemoteEvent") -- tidak dipakai lagi; server tidak mendengarkan
local Event = remote("Event", "RemoteEvent")
local GetInitialState = remote("GetInitialState", "RemoteFunction")
-- Panduan hari pertama: "selesai" menandai, "ulang" membuka lagi, selain itu membaca.
remote("Tutorial", "RemoteFunction").OnServerInvoke = function(player, aksi)
	local data = DataService.Get(player)
	if not data or not DataService.IsLoaded(player) then return nil end -- belum termuat: client bertanya lagi
	if aksi == "selesai" then data.Tutorial = true end
	if aksi == "ulang" then data.Tutorial = false end
	return data.Tutorial
end

local function waitOrWarn(parent, name)
	local object = parent:WaitForChild(name, 15)
	if not object then warn("[MelayaniServer] Objek hilang: " .. name .. " (periksa Workspace/ServerStorage)") end
	return object
end
local etalase = waitOrWarn(workspace, "EtalaseWarteg")
local mejaKursi = waitOrWarn(workspace, "MejaKursi")
local kasir = waitOrWarn(workspace, "Kasir")
local piringSaji = waitOrWarn(workspace, "PiringSaji")
local bakiFolder = waitOrWarn(workspace, "BakiLauk")
local npcFolder = waitOrWarn(ServerStorage, "NPCVariants")
if not (etalase and mejaKursi and kasir and piringSaji and bakiFolder and npcFolder) then
	warn("[MelayaniServer] Setup tidak lengkap, mekanik melayani dinonaktifkan.")
	return
end

local function getPivotPosition(object)
	if object:IsA("Model") then
		return object:GetPivot().Position
	elseif object:IsA("BasePart") then
		return object.Position
	end
	return Vector3.zero
end

local function getFirstPart(object)
	if object:IsA("BasePart") then return object end
	return object:FindFirstChildWhichIsA("BasePart", true)
end

local function createPoint(parent, name, position, lookAt)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(4, 1, 4)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.lookAt(position, lookAt)
	part.Parent = parent
	return part
end

local points = workspace:FindFirstChild("WartegPoints") or Instance.new("Folder")
points.Name = "WartegPoints"
points.Parent = workspace

local etalasePos = getPivotPosition(etalase)
local kasirPos = getPivotPosition(kasir)
local forward = Vector3.new(0, 0, -1)
if etalase:IsA("Model") then
	forward = etalase:GetPivot().LookVector
elseif etalase:IsA("BasePart") then
	forward = etalase.CFrame.LookVector
end
local right = forward:Cross(Vector3.yAxis).Unit

local cameraPoint = points:FindFirstChild("Camera")
	or createPoint(points, "Camera", etalasePos - forward * 5 + Vector3.new(0, 3.5, 0), etalasePos + forward * 7)
-- Kamera preset semi-top-down 30 derajat: tinggi 7,4 stud dari lantai,
-- 3,4 stud dari bibir etalase sisi pemain (AcuanEtalase), pandang turun 30
-- derajat. Menimpa titik kamera lama di place. Konstanta di SkalaWarteg.
do
	local floorY = etalasePos.Y
	if etalase:IsA("Model") then
		local cf, size = etalase:GetBoundingBox()
		floorY = cf.Position.Y - size.Y / 2
	elseif etalase:IsA("BasePart") then
		floorY = etalase.Position.Y - etalase.Size.Y / 2
	end
	local reference = points:FindFirstChild("AcuanEtalase")
	local counterCenter = etalasePos
	local counterForward = forward
	if reference and reference:IsA("BasePart") then
		counterCenter = reference.Position
		counterForward = reference.CFrame.LookVector
		floorY = reference.Position.Y
	end
	local flatForward = Vector3.new(counterForward.X, 0, counterForward.Z)
	flatForward = flatForward.Magnitude > 0.01 and flatForward.Unit or Vector3.new(0, 0, -1)
	local eye = Vector3.new(counterCenter.X, floorY + Skala.KAMERA_TINGGI, counterCenter.Z)
		- flatForward * Skala.KAMERA_JARAK_KE_ETALASE
	local turun = math.rad(Skala.KAMERA_SUDUT_TURUN)
	local look = eye + (flatForward * math.cos(turun) - Vector3.yAxis * math.sin(turun)) * 6
	cameraPoint.CFrame = CFrame.lookAt(eye, look)
	cameraPoint:SetAttribute("FieldOfView", Skala.KAMERA_FOV)
	cameraPoint:SetAttribute("EyeHeightStud", Skala.KAMERA_TINGGI)
end
local zonePoint = points:FindFirstChild("ZoneMelayani")
	or createPoint(points, "ZoneMelayani", etalasePos - forward * 4, etalasePos)
zonePoint.Size = Vector3.new(12, 7, 8)
zonePoint.CanTouch = true
local spawnPoint = points:FindFirstChild("Spawn")
	or createPoint(points, "Spawn", etalasePos + forward * 34 + right * 8, etalasePos)
local exitPoint = points:FindFirstChild("Exit")
	or createPoint(points, "Exit", etalasePos + forward * 38 - right * 8, etalasePos + forward * 45)

local queuePoints = {}
local eatPoints = {}
for index = 1, CONFIG.MAX_QUEUE do
	queuePoints[index] = points:FindFirstChild("Queue" .. index)
		or createPoint(points, "Queue" .. index, etalasePos + forward * (7 + (index - 1) * 4), etalasePos)
	eatPoints[index] = points:FindFirstChild("Eat" .. index)
		or createPoint(points, "Eat" .. index, getPivotPosition(mejaKursi) + right * ((index - 3) * 3), etalasePos)
end

local tempat = Tempat.Baca(points, queuePoints, spawnPoint, exitPoint)
do
	local daftar = {}
	for nama in pairs(tempat.Asal) do table.insert(daftar, nama) end
	table.sort(daftar)
	print("[MelayaniServer] Asal pelanggan tersedia: " .. table.concat(daftar, ", "))
end

local promptParent = getFirstPart(kasir) or getFirstPart(etalase) or Instance.new("Part")
local startPrompt = promptParent:FindFirstChild("MulaiMelayaniPrompt") or Instance.new("ProximityPrompt")
startPrompt.Name = "MulaiMelayaniPrompt"
startPrompt.ActionText = "Mulai Melayani"
startPrompt.ObjectText = "Warteg"
startPrompt.KeyboardKeyCode = Enum.KeyCode.E
startPrompt.HoldDuration = 0
startPrompt.MaxActivationDistance = 14
startPrompt.RequiresLineOfSight = false
startPrompt.Parent = promptParent

local stocks = {}
local itemObjects = {}
local activeServer = nil
local pemilik = nil -- pelayan terakhir: meja kotor tetap tanggungannya setelah berhenti melayani
local queue = {}
local perjalanan = {} -- pelanggan yang masih berjalan menuju antrean
local Perabot = require(game:GetService("ReplicatedStorage"):WaitForChild("KatalogPerabot"))
local Harga = require(ServerScriptService:WaitForChild("HargaWarung"))
-- Efek perabot milik pemilik warung (satu warung satu pemain).
local function efekPerabot()
	local p = Players:GetPlayers()[1]
	local d = p and DataService.Get(p)
	return Perabot.efek(d and d.Perabot, nil, d and d.TataLetak)
end

local meja -- MejaWarteg: satu state per meja (dibuat setelah activeServer ada)
local cooldowns = {}
local savedOriginals = {}

local function allMenuNamesForLevel(level)
	local result = {}
	for name, info in pairs(CONFIG.MENU) do
		if level >= info.Level then
			table.insert(result, name)
		end
	end
	table.sort(result)
	return result
end

local function updateStockVisual(name)
	local object = itemObjects[name]
	local amount = stocks[name] or 0
	if object then
		local hitbox = object.Hitbox
		hitbox:SetAttribute("StockHabis", amount <= 0)
		for _, descendant in ipairs(object:GetDescendants()) do
			if descendant:IsA("BasePart") and descendant ~= hitbox and descendant.Name ~= "Baki" then
				if savedOriginals[descendant] == nil then
					savedOriginals[descendant] = descendant.Transparency
				end
				descendant.Transparency = amount > 0 and savedOriginals[descendant] or math.max(savedOriginals[descendant], 0.72)
			end
		end
	end
end

for name, info in pairs(CONFIG.MENU) do
	local object = siapkanLauk(bakiFolder, name)
	if not object then
		warn("[MelayaniServer] BakiLauk tidak memiliki objek bernama " .. name .. ", item dinonaktifkan.")
	else
		itemObjects[name] = object
		stocks[name] = info.StokAwal
		updateStockVisual(name)
	end
end

-- Muat stok global tersimpan. Gagal muat = pakai stok awal dan TIDAK save,
-- supaya tidak menimpa stok asli.
task.spawn(function()
	if not stockStore then return end
	for attempt = 1, 3 do
		local ok, saved = pcall(function() return stockStore:GetAsync("StokGlobal") end)
		if ok then
			if type(saved) == "table" then
				for name in pairs(CONFIG.MENU) do
					if itemObjects[name] and tonumber(saved[name]) then
						stocks[name] = math.clamp(math.floor(saved[name]), 0, 100000)
						updateStockVisual(name)
					end
				end
			end
			stockLoaded = true
			return
		end
		warn("[MelayaniServer] Load stok gagal (" .. attempt .. "): " .. tostring(saved))
		task.wait(2 ^ attempt)
	end
end)

local function queueStockSave()
	if not stockLoaded or stockSaveQueued then return end
	stockSaveQueued = true
	task.delay(10, function()
		stockSaveQueued = false
		if not stockLoaded then return end
		local snapshot = {}
		for name, amount in pairs(stocks) do snapshot[name] = amount end
		pcall(function()
			stockStore:UpdateAsync("StokGlobal", function() return snapshot end)
		end)
	end)
end

local function publicStock()
	local copy = {}
	for name, amount in pairs(stocks) do copy[name] = amount end
	return copy
end


local function notify(player, text, kind)
	if player and player.Parent then
		Event:FireClient(player, "Notify", {Text = text, Kind = kind or "Info"})
	end
end

local function broadcastStock(name)
	for _, player in ipairs(Players:GetPlayers()) do
		Event:FireClient(player, "Stock", {Name = name, Amount = stocks[name]})
	end
end

-- Cooldown hanya terpakai setelah validasi lolos (commit terpisah).
local function cooldownReady(player, action, duration)
	local last = cooldowns[player] and cooldowns[player][action] or 0
	return os.clock() - last >= duration
end
local function commitCooldown(player, action)
	cooldowns[player] = cooldowns[player] or {}
	cooldowns[player][action] = os.clock()
end
local lastActionAt = {}

local function isInsideZone(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local offset = zonePoint.CFrame:PointToObjectSpace(root.Position)
	local half = zonePoint.Size * 0.5
	return math.abs(offset.X) <= half.X and math.abs(offset.Y) <= half.Y and math.abs(offset.Z) <= half.Z
end

local function setAnimation(model, animationName)
	if model:GetAttribute("RigNPC") then
		if model:GetAttribute("KlipNPC") ~= animationName then
			model:SetAttribute("MulaiKlipNPC", workspace:GetServerTimeNow())
			model:SetAttribute("KlipNPC", animationName)
		end
		return
	end
	local id = CONFIG.ANIMATIONS[animationName]
	if not id or id <= 0 then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator
	if humanoid then
		animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	else
		local controller = model:FindFirstChildOfClass("AnimationController") or Instance.new("AnimationController", model)
		animator = controller:FindFirstChildOfClass("Animator") or Instance.new("Animator", controller)
	end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0.15) end
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. id
	local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
	animation:Destroy()
	if ok then
		track.Looped = true
		track:Play(0.2)
	end
end

Gerak.Animasi = setAnimation
Gerak.Terlarang = tempat.Memotong

local function ensurePrimary(model)
	if model.PrimaryPart then return model.PrimaryPart end
	local preferred = model:FindFirstChild("Root", true) or model:FindFirstChild("HumanoidRootPart", true) or getFirstPart(model)
	if preferred and preferred:IsA("BasePart") then model.PrimaryPart = preferred end
	return model.PrimaryPart
end

local function orderComplete(customer)
	for _, itemName in ipairs(customer.Order) do
		if not customer.Taken[itemName] then return false end
	end
	return true
end

-- Isi piring pelanggan depan: semua item yang sudah diambil pemain,
-- termasuk yang tidak sesuai pesanan. Satu item hanya sekali di piring.
local function plateCount(customer)
	return customer.Plate and #customer.Plate or 0
end

-- Cuaca otoritatif dari CuacaServer; nil bila belum siap.
local function cuacaSaatIni()
	local folder = ReplicatedStorage:FindFirstChild("CuacaState")
	return folder and folder:GetAttribute("Cuaca") or nil
end

-- Bon Pesanan: satu tabel dibuat di sini, dibaca GUI pemain (event Order) dan
-- layar komputer kasir (atribut ReplicatedStorage.BonKasir.State). Total tidak
-- pernah dihitung di client.
local bonKasir = ReplicatedStorage:FindFirstChild("BonKasir") or Instance.new("Folder")
bonKasir.Name = "BonKasir"
bonKasir.Parent = ReplicatedStorage
local bonTahanSampai, bonTahanKe = 0, 0
local nomorAntrean = 0

local function hargaJual(data, nilai)
	return math.floor(nilai * (1 + ((data and data.Upgrades.MenuEnak) or 0) * 0.15) + 0.5)
end

-- Minuman masuk bon dan tersaji otomatis; memakai bahan dari gudang (dibeli di HP).
local MINUMAN = {
	EsTeh = {Nama = "Es Teh", Harga = 3, Bahan = {"Teh", "Gula"}},
	EsJeruk = {Nama = "Es Jeruk", Harga = 5, Bahan = {"Jeruk", "Gula"}},
	TehHangat = {Nama = "Teh Hangat", Harga = 2, Bahan = {"Teh", "Gula"}},
	Kopi = {Nama = "Kopi", Harga = 4, Bahan = {"Gula"}},
}
for id, info in CONFIG.MENU do Harga.daftar(id, info.Nama, info.Harga, nil, info.Level) end
for id, info in MINUMAN do Harga.daftar(id, info.Nama, info.Harga, info.Bahan) end

local function gudang(player)
	local d = player and DataService.Get(player)
	return d and d.Pasok and d.Pasok.Bahan
end

local function bahanCukup(player, minum)
	local g = gudang(player)
	if not g then return true end -- gudang belum pernah dipakai: stok awal masih penuh
	for _, b in ipairs(MINUMAN[minum].Bahan) do
		if (g[b] or 0) < 1 then return false end
	end
	return true
end

local function pilihMinuman(player)
	if math.random() >= 0.55 then return nil end
	local tersedia = {}
	for _, nama in ipairs({"EsTeh", "EsJeruk", "TehHangat", "Kopi"}) do
		if bahanCukup(player, nama) then table.insert(tersedia, nama) end
	end
	return #tersedia > 0 and tersedia[math.random(1, #tersedia)] or nil
end

local function buatBon(customer)
	local data = pemilik and DataService.Get(pemilik)
	local items, nilai = {}, 0
	local function tambah(nama, status)
		table.insert(items, {Kunci = nama, Nama = CONFIG.MENU[nama].Nama, Jumlah = 1,
			Harga = hargaJual(data, Harga.harga(data, nama)), Status = status})
	end
	for _, nama in ipairs(customer.Order) do
		local selesai = customer.Taken[nama]
		tambah(nama, selesai and "selesai" or ((stocks[nama] or 0) <= 0 and "habis" or "belum"))
		nilai += Harga.harga(data, nama)
	end
	for _, nama in ipairs(customer.WrongItems) do tambah(nama, "salah") end
	local minum = customer.Minum and MINUMAN[customer.Minum]
	if minum then
		table.insert(items, {Kunci = "Minum", Nama = minum.Nama, Jumlah = 1,
			Harga = hargaJual(data, Harga.harga(data, customer.Minum)), Status = "selesai"})
		nilai += Harga.harga(data, customer.Minum)
	end
	local subtotal = hargaJual(data, nilai)
	local pengali = pemilik and DataService.MoneyMultiplier(pemilik) or 1
	local lengkap = true
	for _, nama in ipairs(customer.Order) do lengkap = lengkap and customer.Taken[nama] == true end
	return {
		Id = customer.Id, Bungkus = customer.Bungkus, Nama = customer.Nama, Nomor = customer.Nomor,
		Items = items, Subtotal = subtotal, Total = math.floor(subtotal * pengali + 0.5),
		Minum = minum and minum.Nama,
		Status = customer.Wrong > 0 and "SALAH" or (lengkap and "SIAP" or "BARU"),
		Sejak = customer.FrontSinceServerTime, Sabar = customer.Patience or CONFIG.PATIENCE_SECONDS,
	}
end

-- tahan > 0: keadaan akhir (lunas/kesal) dibiarkan tampil dulu sebelum idle.
local function terbitkanBon(bon, tahan)
	if not bon then
		if os.clock() < bonTahanSampai then return end
		bon = {Status = "IDLE"}
	end
	bonTahanKe += 1
	bonTahanSampai = tahan and os.clock() + tahan or 0
	bonKasir:SetAttribute("State", HttpService:JSONEncode(bon))
	if tahan then
		local ke = bonTahanKe
		task.delay(tahan + 0.05, function()
			if bonTahanKe == ke then bonKasir:SetAttribute("State", HttpService:JSONEncode({Status = "IDLE"})) end
		end)
	end
end
terbitkanBon(nil)

local function sendFrontState()
	if not activeServer then return end
	local customer = queue[1]
	-- Bon baru muncul setelah pelanggan benar-benar sampai di depan etalase.
	if not customer or not customer.FrontSince then
		terbitkanBon(nil)
		Event:FireClient(activeServer, "Order", nil)
		return
	end
	local bon = buatBon(customer)
	terbitkanBon(bon)
	Event:FireClient(activeServer, "Order", {
		Bon = bon,
		Id = customer.Id,
		Items = customer.Order,
		Taken = customer.Taken,
		Complete = orderComplete(customer),
		Wrong = customer.Wrong,
		Plate = customer.Plate,
		WrongItems = customer.WrongItems,
		FrontSinceServerTime = customer.FrontSinceServerTime or workspace:GetServerTimeNow(),
		Patience = customer.Patience or CONFIG.PATIENCE_SECONDS,
	})
end

-- Kalimat singkat di atas kepala, digambar PelangganClient.
local function ucap(customer, teks)
	if customer.Model.Parent then
		customer.Model:SetAttribute("Ucapan", teks)
		customer.Model:SetAttribute("UcapanSejak", workspace:GetServerTimeNow())
	end
end

-- Keadaan hari (lihat HariWarteg); diisi lengkap di bagian "Siklus hari".
local fase, statHari = "Standby", Hari.statBaru()
local bolehDatang, mulaiHari
if Lighting:GetAttribute("SelaluBuka") then fase = "Buka" end -- khusus tes
local Obrolan = require(ServerScriptService:WaitForChild("Obrolan", 10))
local obrolanSantai = 0 -- celoteh tidak penting diberi jarak agar gelembung tidak menumpuk

local function konteksUcapan(customer, menu)
	local lauk = {}
	if menu then
		lauk[menu] = true
	else
		for _, nama in ipairs(customer.Dimakan or customer.Order) do lauk[nama] = true end
		if customer.Minum then lauk[customer.Minum] = true end
	end
	local info = menu and CONFIG.MENU[menu]
	return {Lauk = lauk, Pesanan = customer.Order, Minum = customer.Minum, Bungkus = customer.Bungkus,
		NamaLauk = info and info.Nama, Jam = Lighting.ClockTime, Cuaca = cuacaSaatIni()}
end

local function ngobrol(customer, sebab, menu, santai)
	if santai then
		if os.clock() - obrolanSantai < CONFIG.JEDA_OBROLAN then return end
		obrolanSantai = os.clock()
	end
	ucap(customer, Obrolan.Pilih(sebab, konteksUcapan(customer, menu)))
end

local function ucapAlasan(customer, sebab)
	local pilihan = Tipe.ALASAN_PERGI[sebab]
	local teks = pilihan[math.random(1, #pilihan)]
	if sebab ~= "Tutup" and math.random() < 0.4 then
		teks = Obrolan.Pilih("PergiLama", konteksUcapan(customer)) or teks
	end
	ucap(customer, teks)
end

-- Bar kesabaran di atas kepala digambar PelangganClient dari atribut ini.
local function aturBar(customer, fase, lama)
	local model = customer.Model
	if not model.Parent and fase then
		customer.Bar = {fase, lama, workspace:GetServerTimeNow()}
		return
	end
	model:SetAttribute("BarLama", lama)
	model:SetAttribute("BarMulai", fase and workspace:GetServerTimeNow() or nil)
	model:SetAttribute("BarFase", fase)
end

local tolakMejaPenuh -- diisi setelah leaveNPC ada
local tolakKemahalan -- idem
local KEMAHALAN = {"Waduh, kemahalan. Nggak jadi deh.", "Harganya segitu? Saya cari warteg lain aja.", "Mahal amat, Juragan. Batal ya."}

local function mulaiDilayani(customer)
	if customer.FrontSince or customer.Done then return end
	-- Makan di tempat: harus ada meja kosong bersih sebelum memesan.
	if not customer.Bungkus and not customer.Kursi and tolakMejaPenuh(customer) then return end
	if tolakKemahalan(customer) then return end
	-- Kesabaran & tip dihitung sejak pelanggan sampai di depan etalase.
	-- Hujan: pelanggan lebih sabar (+30%).
	local sabar = CONFIG.PATIENCE_SECONDS * Tipe.DAFTAR[customer.Tipe].Sabar
	customer.Patience = math.min(CONFIG.PATIENCE_MAX,
		math.floor(cuacaSaatIni() == "Hujan" and sabar * 1.3 or sabar) + efekPerabot().Sabar)
	customer.FrontSince = os.clock()
	customer.FrontSinceServerTime = workspace:GetServerTimeNow()
	aturBar(customer, "DILAYANI", customer.Patience)
	if customer.Langganan then
		-- Menyapa dulu, baru menyebut pesanannya.
		ngobrol(customer, "Langganan")
		task.delay(2.6, function()
			if not customer.Done and queue[1] == customer then ngobrol(customer, "Sapa" .. customer.Tipe) end
		end)
	else
		ngobrol(customer, "Sapa" .. customer.Tipe)
	end
	sendFrontState()
end

-- Tiap pelanggan maju ke slotnya sendiri, yang depan bergerak lebih dulu.
local function shiftQueue()
	for index, customer in ipairs(queue) do
		if customer.Slot ~= index then
			local pindah = customer.Slot ~= nil
			customer.Slot = index
			task.spawn(function()
				local model = customer.Model
				if pindah then task.wait(CONFIG.JEDA_MAJU) end
				if customer.Done or customer.Slot ~= index then return end
				-- Masih di lajur masuk: susuri dulu sampai sejajar slotnya.
				local lajur = tempat.LajurKeSlot((Gerak.Posisi(model)), index)
				if lajur then
					if not Gerak.Jalan(model, {lajur}, CONFIG.LAJU_ANTRE, nil,
						not pindah and {Tunda = 1, Tetap = math.huge} or nil) then return end
					setAnimation(model, "AntreIdle")
				end
				-- Tunggu orang di depan benar-benar meninggalkan slotnya.
				local batas = os.clock() + CONFIG.TUNGGU_SLOT_DETIK
				while os.clock() < batas and Gerak.AdaOrang(tempat.Slot[index], tempat.JarakSlot, model) do
					task.wait(0.1)
				end
				if customer.Done or customer.Slot ~= index then return end
				if Gerak.Jalan(model, {tempat.Slot[index]}, CONFIG.LAJU_ANTRE, tempat.YawAntre)
					and not customer.Done and customer.Slot == index then
					setAnimation(model, "AntreIdle")
					if index == 1 then mulaiDilayani(customer) end
				end
			end)
		end
	end
	sendFrontState()
end

local function removeCustomer(customer)
	local index = table.find(queue, customer)
	if index then table.remove(queue, index) end
	shiftQueue()
end

local function gabung(...)
	local hasil = {}
	for _, daftar in ipairs({...}) do
		for _, titik in ipairs(daftar) do table.insert(hasil, titik) end
	end
	return hasil
end

meja = require(ServerScriptService:WaitForChild("MejaWarteg", 10)).baru({
	Titik = eatPoints, MejaKursi = mejaKursi, Induk = workspace,
	Aset = game:GetService("ServerStorage"):FindFirstChild("AsetWarteg3D2"),
})
-- Meja yang dibeli di Lapak Perabot menambah titik Eat6 dan seterusnya.
local function daftarkanKursi(titik)
	local nomor = tonumber(titik.Name:match("^Eat(%d+)$"))
	if nomor and nomor > 5 and not eatPoints[nomor] then
		eatPoints[nomor] = titik
		meja:Tambah(nomor, titik)
	end
end
points.ChildAdded:Connect(daftarkanKursi)
for _, titik in points:GetChildren() do daftarkanKursi(titik) end
do -- tata letak diubah pemain (TataLetakServer)
	local berubah = ServerScriptService:FindFirstChild("TataLetakBerubah") or Instance.new("BindableEvent")
	berubah.Name, berubah.Parent = "TataLetakBerubah", ServerScriptService
	berubah.Event:Connect(function()
		Gerak.LupakanRute()
		meja:Perbarui()
	end)
end

local catatMejaPenuh -- diisi setelah kejadianPelanggan dibuat
local langgananHadir, langgananPulang = {}, {} -- [id] = true / os.time terakhir pulang

local function acakTemplate()
	local nomor
	repeat nomor = math.random(1, 30) until not Langganan.WajahDipakai(nomor)
	return npcFolder:FindFirstChild(string.format("NPC%02d", nomor))
end

-- Dilayani buruk atau pergi karena antre: langganan lama tidak datang.
local function kecewakan(customer)
	local o = customer.Langganan
	if not o or not (pemilik and pemilik.Parent) then return end
	local data = DataService.Get(pemilik)
	if not data then return end
	Langganan.CatatKecewa(data, o.Id, os.time())
	notify(pemilik, o.Nama .. " kecewa. Mungkin lama tidak mampir.", "Error")
end

local function hapusPelanggan(customer)
	if customer.Langganan and langgananHadir[customer.Langganan.Id] then
		langgananHadir[customer.Langganan.Id] = nil
		langgananPulang[customer.Langganan.Id] = os.time()
	end
	for index, kursi in pairs(meja.kursi) do
		if kursi.pemesan == customer then meja:Selesai(index) end
	end
	Gerak.Lupakan(customer.Model)
	if customer.Model.Parent then customer.Model:Destroy() end
end

-- Pergi dari antrean: menepi ke lajur keluar, makan dulu bila ada tempat,
-- lalu pulang ke arah asalnya. Model selalu dihapus di akhir.
local function leaveNPC(customer, eatFirst)
	customer.Done = true
	-- Batal makan: kursi yang sudah dipesan langsung bebas untuk orang lain.
	if not eatFirst and customer.Kursi then
		meja:Selesai(customer.Kursi)
		customer.Kursi = nil
	end
	aturBar(customer, nil)
	task.spawn(function()
		local model = customer.Model
		if not model.Parent then return end
		local pulang = tempat.Pulang[customer.Asal]
		local menepi = tempat.KeluarAntrean((Gerak.Posisi(model)))

		local nomor = eatFirst and customer.Kursi or nil
		if nomor then
			local kursi = eatPoints[nomor]
			local arah = kursi.CFrame.LookVector
			local lewat = menepi
			if not tempat.DiSisiKeluar(kursi.Position) then
				lewat = gabung(menepi, {tempat.GerbangKeluar}, tempat.Memutar(tempat.GerbangKeluar, kursi.Position))
			end
			-- Titik makan boleh punya atribut Dekati: datang dari luar bangku, lalu duduk.
			local dekati = kursi:GetAttribute("Dekati")
			local tuju = typeof(dekati) == "Vector3" and dekati or kursi.Position
			local rute = gabung(lewat, Gerak.Rute("Meja" .. nomor, lewat[#lewat], tuju))
			local hadap = math.atan2(-arah.X, -arah.Z)
			if tuju ~= kursi.Position then table.insert(rute, kursi.Position) end
			local ok = Gerak.Jalan(model, rute, customer.Laju, hadap, {Tunda = 1.5, Tetap = 1})
			if ok and model.Parent and not meja:Terhalang(nomor) then
				model:SetAttribute("Duduk", tuju ~= kursi.Position)
				-- Client memakai keduanya untuk gerak menyendok dan minum.
				model:SetAttribute("MakanSisa", 1)
				model:SetAttribute("MakanMinum", customer.Minum)
				setAnimation(model, "Makan")
				meja:Mulai(nomor, customer.Dimakan or {}, customer.Minum)
				local lama = math.random(10, 16)
				local awal = os.clock()
				local komentar = math.random() < 0.6 and awal + math.random(4, 8)
				repeat
					task.wait(0.5)
					if komentar and os.clock() >= komentar and model.Parent then
						komentar = nil
						local pedas = table.find(customer.Dimakan or {}, "Sambal")
						ngobrol(customer, pedas and "MakanSambal" or "Makan", nil, true)
					end
					meja:Progres(nomor, (os.clock() - awal) / lama)
					model:SetAttribute("MakanSisa", math.clamp(1 - (os.clock() - awal) / lama, 0, 1))
				until os.clock() - awal >= lama or not model.Parent
				meja:Selesai(nomor)
				ngobrol(customer, "Pamit", nil, true)
				model:SetAttribute("Duduk", false)
				model:SetAttribute("Pulang", true) -- client memudarkan di ujung rute
				local putar = tempat.Memutar(tuju, pulang)
				local keluar = tuju ~= kursi.Position and {tuju} or {}
				if putar[1] then -- menuju titik putar lewat pathfinding, bukan garis lurus menembus meja
					keluar = gabung(keluar, Gerak.Rute("Meja" .. nomor .. "Putar" .. customer.Asal, tuju, putar[1]),
						{table.unpack(putar, 2)})
				end
				Gerak.Jalan(model, gabung(keluar, Gerak.Rute("Meja" .. nomor .. "Pulang" .. customer.Asal,
					keluar[#keluar] or kursi.Position, pulang)), customer.Laju, nil,
					{Tunda = 6, Tetap = tuju ~= kursi.Position and 1 or nil}) -- titik Dekati jangan digeser ke arah meja
			elseif ok and model.Parent then
				meja:Selesai(nomor)
				model:SetAttribute("Pulang", true)
				Gerak.Jalan(model, Gerak.Rute("Meja" .. nomor .. "Pulang" .. customer.Asal, tuju, pulang), customer.Laju, nil,
					{Tunda = 6})
			end
		else
			model:SetAttribute("Pulang", true)
			Gerak.Jalan(model, gabung(menepi, {tempat.GerbangKeluar},
				Gerak.Rute("Pulang" .. customer.Asal, tempat.GerbangKeluar, pulang)), customer.Laju, nil, {Tunda = customer.Bubar and 6 or 1.5, Tetap = 2})
		end
		hapusPelanggan(customer)
	end)
end

-- Pastikan pelanggan makan di tempat punya kursi bersih. Kalau tidak ada,
-- ia tidak jadi beli dan langsung pergi (true). Membersihkan meja tugas pemain.
function tolakMejaPenuh(customer)
	if customer.Kursi and not meja:Terhalang(customer.Kursi) then return false end
	if customer.Kursi then meja:Selesai(customer.Kursi) customer.Kursi = nil end
	local nomor, adaKotor = meja:Pilih()
	if nomor then
		meja:Pesan(nomor, customer)
		customer.Kursi = nomor
		return false
	end
	ngobrol(customer, adaKotor and "PergiKotor" or "MejaPenuh")
	leaveNPC(customer, false)
	catatMejaPenuh(customer, adaKotor)
	local index = table.find(queue, customer)
	if index then table.remove(queue, index) end
	shiftQueue()
	return true
end

-- Belum masuk antrean: berbalik dan pulang lewat rute keluar.
local function balikPulang(customer, sebab)
	customer.Done = true
	perjalanan[customer] = nil
	ucapAlasan(customer, sebab)
	task.spawn(function()
		customer.Model:SetAttribute("Pulang", true)
		local posisi = Gerak.Posisi(customer.Model)
		local titik = {}
		if customer.DiGerbang then
			titik = Gerak.Rute("Balik" .. customer.Asal, tempat.Gerbang, tempat.Pulang[customer.Asal])
		else
			-- Susuri balik bagian rute datang yang sudah dilewati.
			local asal = tempat.Asal[customer.Asal]
			local jarak = (posisi - asal).Magnitude
			for index = #customer.RuteDatang, 1, -1 do
				local t = customer.RuteDatang[index]
				if (t - asal).Magnitude < jarak then table.insert(titik, t) end
			end
			table.insert(titik, tempat.Pulang[customer.Asal])
		end
		Gerak.Jalan(customer.Model, titik, customer.Laju, nil, {Tunda = 1})
		hapusPelanggan(customer)
	end)
end

local function jumlahPerjalanan()
	local jumlah = 0
	for _ in pairs(perjalanan) do jumlah += 1 end
	return jumlah
end

local function berangkat(customer)
	local asal = tempat.Asal[customer.Asal]
	local rute = Gerak.Rute("Datang" .. customer.Asal, asal, tempat.Gerbang)
	customer.RuteDatang = rute
	if customer.Done or not bolehDatang() then
		perjalanan[customer] = nil
		hapusPelanggan(customer)
		return
	end
	local model = customer.Model
	local arah = rute[1] - asal
	Gerak.Siapkan(model, asal, math.atan2(-arah.X, -arah.Z))
	setAnimation(model, "AntreIdle")
	model.Parent = workspace
	task.defer(function() CollectionService:AddTag(model, "PelangganWarteg") end) -- setelah jalur ditulis
	local tiba = Gerak.Jalan(model, rute, customer.Laju, nil, {Tunda = 8, Singgah = true})
	if customer.Done then return end
	perjalanan[customer] = nil
	if not tiba or not (pemilik and pemilik.Parent) then
		hapusPelanggan(customer)
		return
	end
	customer.DiGerbang = true
	-- Yang buru-buru batal kalau antrean sudah panjang. Tanpa penalti reputasi.
	-- Langganan setia: tetap ikut antre.
	if not customer.Langganan and #queue >= 3 and math.random() < Tipe.DAFTAR[customer.Tipe].BatalAntre then
		balikPulang(customer, "Panjang")
		return
	end
	if fase == "Tutup" or fase == "Ringkasan" then
		balikPulang(customer, "Tutup")
		return
	end
	nomorAntrean += 1
	customer.Nomor = nomorAntrean
	local sabar = CONFIG.ANTRE_SABAR * Tipe.DAFTAR[customer.Tipe].Sabar
	customer.AntreLama = math.floor(cuacaSaatIni() == "Hujan" and sabar * 1.3 or sabar) + efekPerabot().Sabar
	customer.AntreSejak = os.clock()
	aturBar(customer, "ANTRE", customer.AntreLama)
	table.insert(queue, customer)
	if customer.Langganan and pemilik then
		local d = DataService.Get(pemilik)
		if d then Langganan.CatatDatang(d, customer.Langganan.Id, os.time()) end
	end
	shiftQueue()
end

local NAMA_PELANGGAN = {
	"Ratna", "Budi", "Agus", "Yani", "Jali", "Tini", "Wawan", "Fajar",
	"Wulan", "Nisa", "Ucok", "Mira", "Bayu", "Endang", "Slamet", "Rara",
}
-- Pelanggan baru hanya saat warung buka, ada atau tidak ada yang berdiri di kasir.
function bolehDatang()
	return fase == "Buka" and pemilik ~= nil and pemilik.Parent ~= nil
end
local function spawnCustomer()
	-- Yang masih di jalan ikut dihitung, jadi slot antrean selalu cukup.
	if not bolehDatang() or #queue + jumlahPerjalanan() >= CONFIG.MAX_QUEUE then return end
	local data = DataService.Get(pemilik)
	if not data then return end
	local available = {}
	for _, name in ipairs(allMenuNamesForLevel(data.Level)) do
		if itemObjects[name] then table.insert(available, name) end
	end
	if #available < 2 then return end
	local terbuka = {}
	for _, name in ipairs(available) do terbuka[name] = true end
	local langganan = math.random() < Langganan.PELUANG
		and Langganan.Pilih(data, terbuka, langgananHadir, langgananPulang, os.time()) or nil
	local template
	if langganan then
		template = npcFolder:FindFirstChild(string.format("NPC%02d", langganan.Wajah))
	end
	template = template or acakTemplate()
	if not template then return end
	local model = template:Clone()
	model.Name = "Pelanggan_" .. HttpService:GenerateGUID(false)
	ensurePrimary(model)
	local tipe = langganan and langganan.Tipe or Tipe.Pilih(Lighting.ClockTime, cuacaSaatIni(), math.random())
	local info = Tipe.DAFTAR[tipe]
	local pilihanAsal = {}
	for _, nama in ipairs(info.Asal) do
		if tempat.Asal[nama] then table.insert(pilihanAsal, nama) end
	end
	local asal = pilihanAsal[math.random(1, math.max(1, #pilihanAsal))] or "Jalan"
	model:SetAttribute("TipePelanggan", tipe)

	local count = math.min(math.random(info.Jumlah[1], info.Jumlah[2]), #available)
	local order = {}
	-- Utamakan item berstok supaya pesanan selalu bisa diselesaikan.
	local stocked, empty = {}, {}
	for _, name in ipairs(available) do
		table.insert((stocks[name] or 0) > 0 and stocked or empty, name)
	end
	local pool = {}
	-- Menu kesukaan tipe ini didahulukan pada 60% pilihan.
	local suka = {}
	for _, name in ipairs(stocked) do
		if table.find(info.Suka, name) then table.insert(suka, name) end
	end
	for _, name in ipairs(stocked) do table.insert(pool, name) end
	for _, name in ipairs(empty) do table.insert(pool, name) end
	-- Pilih acak dari seluruh lauk berstok; yang kosong hanya bila terpaksa.
	local sisaStok = #stocked
	for _ = 1, count do
		local pick
		if #suka > 0 and math.random() < 0.6 then
			pick = table.find(pool, table.remove(suka, math.random(1, #suka)))
		else
			pick = math.random(1, sisaStok > 0 and sisaStok or #pool)
			local indexSuka = table.find(suka, pool[pick])
			if indexSuka then table.remove(suka, indexSuka) end
		end
		table.insert(order, table.remove(pool, pick))
		if sisaStok > 0 then sisaStok -= 1 end
	end
	-- Langganan biasanya memesan menu favoritnya.
	if langganan then
		local favorit = {}
		if math.random() < Langganan.PELUANG_FAVORIT then
			for _, name in ipairs(langganan.Favorit) do
				if table.find(stocked, name) then table.insert(favorit, name) end
			end
		end
		for index = #favorit, 1, -1 do
			local lama = table.find(order, favorit[index])
			if lama then table.remove(order, lama) end
			table.insert(order, 1, favorit[index])
		end
		while #order > math.max(info.Jumlah[1], #favorit) do table.remove(order) end
		langgananHadir[langganan.Id] = true
		model:SetAttribute("NamaLangganan", langganan.Nama)
	end
	local customer = {
		Bungkus = math.random() < info.Bungkus,
		Id = HttpService:GenerateGUID(false),
		Model = model,
		Order = order,
		Taken = {},
		Plate = {},
		Minum = pilihMinuman(pemilik),
		WrongItems = {},
		Wrong = 0,
		FrontSince = nil,
		FrontSinceServerTime = nil,
		Done = false,
		Tipe = tipe,
		Asal = asal,
		Nama = langganan and langganan.Nama or NAMA_PELANGGAN[math.random(1, #NAMA_PELANGGAN)],
		Langganan = langganan,
		Laju = info.Laju * (0.95 + math.random() * 0.1),
	}
	perjalanan[customer] = os.clock()
	task.spawn(berangkat, customer)
end

local function jamBuka()
	if Lighting:GetAttribute("SelaluBuka") then return true end -- khusus tes
	return fase == "Buka" or fase == "Tutup"
end

local function beginService(player)
	if not cooldownReady(player, "Start", 1) then return end
	commitCooldown(player, "Start")
	if not jamBuka() then
		notify(player, fase == "Standby" and "Warung masih tutup! Tekan BUKA WARUNG (bisa mulai jam 09.00), pelanggan sudah lapar 🍛" or "Sudah tutup, Juragan. Sampai besok! 🌙", "Info")
		return
	end
	if not DataService.IsLoaded(player) then
		if not isInsideZone(player) then
			notify(player, "Dekati area belakang etalase terlebih dahulu.", "Error")
			return
		end
		local waitSeconds = DataService.RetryLoad(player)
		if waitSeconds and waitSeconds > 0 then
			notify(player, ("Data gagal dimuat. Coba lagi dalam %d detik."):format(waitSeconds), "Error")
		elseif not waitSeconds then
			notify(player, "Sedang memuat data…", "Info")
		end
		return
	end
	if activeServer == player then
		Event:FireClient(player, "Service", {Active = true, Camera = cameraPoint.CFrame})
		return
	end
	if activeServer and activeServer.Parent then
		notify(player, "Tempat melayani sedang dipakai pemain lain.", "Error")
		return
	end
	if not isInsideZone(player) then
		notify(player, "Dekati area belakang etalase terlebih dahulu.", "Error")
		return
	end
	activeServer, pemilik = player, player
	startPrompt.Enabled = false
	lastActionAt[player] = os.clock()
	player:SetAttribute("SedangMelayani", true)
	Event:FireClient(player, "Service", {Active = true, Camera = cameraPoint.CFrame})
	Event:FireClient(player, "FullStock", publicStock())
	if #queue == 0 then task.delay(1, spawnCustomer) else sendFrontState() end
end

local function endService(player)
	if activeServer ~= player then return end
	activeServer = nil
	startPrompt.Enabled = true
	player:SetAttribute("SedangMelayani", false)
	Event:FireClient(player, "Service", {Active = false})
	bonTahanSampai = 0
	terbitkanBon(nil)
end

-- Membubarkan antrean (pemilik keluar game). Keluar dari kasir TIDAK membubarkan.
local function bubarkan()
	for urutan, customer in ipairs(queue) do
		if urutan <= 2 then ucapAlasan(customer, "Tutup") end
		customer.Bubar = true
		customer.Laju = CONFIG.LAJU_ANTRE -- bubar beriringan, tidak saling susul
		leaveNPC(customer, false)
	end
	table.clear(queue)
	for customer in pairs(table.clone(perjalanan)) do
		if customer.Model.Parent then
			balikPulang(customer, "Tutup")
		else
			customer.Done = true -- belum tampil; dibersihkan di berangkat()
			perjalanan[customer] = nil
		end
	end
end

-- Pelayan aktif tidak boleh terkunci: mati, jauh, idle, atau keluar = sesi berakhir.
task.spawn(function()
	while true do
		task.wait(0.25)
		local player = activeServer
		if player then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local idle = os.clock() - (lastActionAt[player] or 0) > CONFIG.IDLE_TIMEOUT
			if player.Parent ~= Players or not humanoid or humanoid.Health <= 0
				or not isInsideZone(player) or idle then
				endService(player)
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	if activeServer == player then endService(player) end
	if pemilik == player then
		pemilik = nil
		bubarkan()
		if fase ~= "Standby" then mulaiHari() end
	end
	cooldowns[player] = nil
	lastActionAt[player] = nil
end)

startPrompt.Triggered:Connect(beginService)
RequestStart.OnServerEvent:Connect(beginService)
RequestExit.OnServerEvent:Connect(endService)

-- Stok hanya bertambah lewat PasokServer saat kurir diterima (tidak ada beli instan).
local stokWarteg = Instance.new("BindableFunction")
stokWarteg.Name = "StokWarteg"
stokWarteg.OnInvoke = function(aksi, tambahan)
	if aksi == "tambah" and type(tambahan) == "table" then
		for name, amount in pairs(tambahan) do
			if itemObjects[name] then
				stocks[name] = math.clamp((stocks[name] or 0) + math.floor(amount), 0, 100000)
				updateStockVisual(name)
				broadcastStock(name)
			end
		end
		queueStockSave()
		sendFrontState()
	end
	local salinan = {}
	for name, amount in pairs(stocks) do
		salinan[name] = {Sisa = amount, Nama = CONFIG.MENU[name].Nama, Level = CONFIG.MENU[name].Level}
	end
	return salinan
end
stokWarteg.Parent = ServerScriptService
local kejadianPelanggan = Instance.new("BindableEvent")
kejadianPelanggan.Name = "KejadianPelanggan"
kejadianPelanggan.Parent = ServerScriptService

-- Menunggu kursi bersih terlalu lama; pergi = tidak jadi duduk (reputasi -2).
-- Reputasi hanya turun bila meja kotor (kelalaian pemain) ikut menyebabkannya.
function catatMejaPenuh(customer, adaKotor)
	if not (pemilik and pemilik.Parent) then return end
	statHari.PergiMeja += 1
	if not adaKotor then
		notify(pemilik, "Pelanggan pergi: meja penuh.", "Info")
		return
	end
	DataService.AddReputation(pemilik, -2)
	notify(pemilik, "Pelanggan pergi: meja penuh, bersihkan meja kotor. Reputasi -2", "Error")
	local menuNama = {}
	for _, name in ipairs(customer.Order) do table.insert(menuNama, CONFIG.MENU[name].Nama) end
	kejadianPelanggan:Fire(pemilik, {
		Nama = customer.Nama, Menu = menuNama, Salah = 0, Kurang = 0, Habis = false,
		Pergi = false, Rasio = 0, LambatKasir = false, MejaKotor = true,
	})
end

-- Satu kejadian nyata per pelanggan, dipakai PasokServer untuk membuat ulasan.
local function catatKejadian(player, customer, lama, pergi, mahal)
	if not player then return end
	local menuNama, kurang, habis = {}, 0, false
	for _, name in ipairs(customer.Order) do
		table.insert(menuNama, CONFIG.MENU[name].Nama)
		if not customer.Taken[name] then
			kurang += 1
			if (stocks[name] or 0) <= 0 then habis = true end
		end
	end
	kejadianPelanggan:Fire(player, {
		Nama = customer.Nama, Menu = menuNama, Salah = customer.Wrong,
		Kurang = (pergi or habis) and 0 or kurang, Habis = habis, Pergi = pergi == true,
		Rasio = math.clamp(lama / (customer.Patience or CONFIG.PATIENCE_SECONDS), 0, 1),
		LambatKasir = not pergi and customer.LengkapSejak ~= nil and os.clock() - customer.LengkapSejak > 6,
		MejaKotor = false, -- dicatat terpisah oleh catatMejaPenuh
		Mahal = mahal == true,
	})
end

-- Harga dibandingkan dengan harga wajar hari itu; kemahalan bisa batal beli.
function tolakKemahalan(customer)
	local data = pemilik and pemilik.Parent and DataService.Get(pemilik)
	if not data then return false end
	local pesanan = table.clone(customer.Order)
	if customer.Minum then table.insert(pesanan, customer.Minum) end
	local reaksi = Harga.reaksi(Harga.rasio(data, pesanan, data.HariPasar))
	customer.PengaliHarga = reaksi.Tip
	if reaksi.Pergi <= 0 or math.random() >= reaksi.Pergi then return false end
	ucap(customer, KEMAHALAN[math.random(1, #KEMAHALAN)])
	statHari.PergiAntre += 1
	DataService.AddReputation(pemilik, -1)
	notify(pemilik, "Pelanggan batal beli: harganya kemahalan. Cek HP > Harga Jual.", "Error")
	catatKejadian(pemilik, customer, 0, true, true)
	if customer.Kursi then meja:Selesai(customer.Kursi) customer.Kursi = nil end
	leaveNPC(customer, false)
	local index = table.find(queue, customer)
	if index then table.remove(queue, index) end
	shiftQueue()
	return true
end

PickItem.OnServerEvent:Connect(function(player, itemName, customerId)
	if player ~= activeServer or type(itemName) ~= "string" or type(customerId) ~= "string" then return end
	if not cooldownReady(player, "Pick", CONFIG.PICK_COOLDOWN) then return end
	if not isInsideZone(player) then return end
	local info = CONFIG.MENU[itemName]
	local customer = queue[1]
	local data = DataService.Get(player)
	if not info or not customer or not data or data.Level < info.Level then return end
	if customer.Id ~= customerId or not customer.FrontSince then return end -- berganti / belum sampai
	local object = itemObjects[itemName]
	local part = object and object:FindFirstChild("Hitbox")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not part or not root or (root.Position - part.Position).Magnitude > CONFIG.MAX_ITEM_DISTANCE then return end
	commitCooldown(player, "Pick")
	lastActionAt[player] = os.clock()
	if (stocks[itemName] or 0) <= 0 then
		notify(player, "Stok " .. (info.Nama or itemName) .. " habis. Pesan di HP (tombol B).", "Error")
		Event:FireClient(player, "Wrong", {Text = "Stok habis!"})
		if table.find(customer.Order, itemName) then ngobrol(customer, "StokHabis", itemName) end
		return
	end
	if table.find(customer.Plate, itemName) then
		notify(player, (info.Nama or itemName) .. " sudah ada di piring.", "Info")
		return
	end
	-- Item apa pun boleh masuk piring, termasuk yang tidak dipesan.
	-- Stok tetap berkurang; item salah dipotong saat pembayaran.
	stocks[itemName] -= 1
	table.insert(customer.Plate, itemName)
	updateStockVisual(itemName)
	broadcastStock(itemName)
	queueStockSave()
	local requested = table.find(customer.Order, itemName) ~= nil
	if requested then
		customer.Taken[itemName] = true
		if orderComplete(customer) then customer.LengkapSejak = os.clock() end
		Event:FireClient(player, "Correct", {Name = itemName})
	else
		customer.Wrong += 1
		table.insert(customer.WrongItems, itemName)
		ngobrol(customer, "Salah", itemName)
		local protests = {"Bukan itu pesananku!", "Aduh, lauknya salah!", "Yang benar dong, Juragan!"}
		local protest = protests[math.random(1, #protests)]
		Event:FireClient(player, "Wrong", {Text = protest .. " Pembayaran akan dipotong.", Name = itemName})
	end
	sendFrontState()
end)

ServeOrder.OnServerEvent:Connect(function(player, customerId)
	if player ~= activeServer or type(customerId) ~= "string" then return end
	if not cooldownReady(player, "Serve", CONFIG.SERVE_COOLDOWN) then return end
	if not isInsideZone(player) then return end
	local customer = queue[1]
	local data = DataService.Get(player)
	if not customer or not data or customer.Id ~= customerId or not customer.FrontSince or plateCount(customer) < 1 then return end
	-- Kursinya bisa jadi kotor saat ia menunggu (meja yang dipakai berdua).
	if not customer.Bungkus and tolakMejaPenuh(customer) then return end
	commitCooldown(player, "Serve")
	lastActionAt[player] = os.clock()

	local elapsed = os.clock() - (customer.FrontSince or os.clock())
	-- Nilai item yang sesuai pesanan dibayar penuh.
	local nilaiSesuai, jumlahSesuai, jumlahKurang = 0, 0, 0
	for _, itemName in ipairs(customer.Order) do
		if customer.Taken[itemName] then
			nilaiSesuai += Harga.harga(data, itemName)
			jumlahSesuai += 1
		else
			jumlahKurang += 1
		end
	end
	-- Minuman yang bahannya habis sebelum disajikan dicoret dari bon.
	if customer.Minum and not bahanCukup(player, customer.Minum) then customer.Minum = nil end
	if customer.Minum then
		nilaiSesuai += Harga.harga(data, customer.Minum)
		local g = gudang(player)
		if g then
			for _, b in ipairs(MINUMAN[customer.Minum].Bahan) do g[b] = math.max(0, (g[b] or 0) - 1) end
		end
	end
	customer.Dimakan = {}
	for _, itemName in ipairs(customer.Order) do
		if customer.Taken[itemName] then table.insert(customer.Dimakan, itemName) end
	end
	local subtotal = math.floor(nilaiSesuai * (1 + (data.Upgrades.MenuEnak or 0) * 0.15) + 0.5)
	-- Potongan: item salah = harga item + denda tetap; item kurang = denda kurang.
	local potongan = jumlahKurang * CONFIG.DENDA_ITEM_KURANG
	for _, itemName in ipairs(customer.WrongItems) do
		potongan += Harga.harga(data, itemName) + CONFIG.DENDA_ITEM_SALAH
	end
	local sempurna = jumlahKurang == 0 and customer.Wrong == 0
	local speedRatio = math.clamp(1 - elapsed / (customer.Patience or CONFIG.PATIENCE_SECONDS), 0, 1)
	local tip = 0
	if sempurna then
		local tipBonus = 1 + (data.Upgrades.DapurCepat or 0) * 0.05
		local setia = customer.Langganan and Langganan.PengaliTip(Langganan.Kunjungan(data, customer.Langganan.Id)) or 1
		tip = math.floor(subtotal * 0.2 * speedRatio * tipBonus * (player:GetAttribute("PengaliTip") or 1) * setia)
	end
	local perabot = Perabot.efek(data.Perabot, nil, data.TataLetak)
	tip = math.floor(tip * (1 + perabot.Tip) * (customer.PengaliHarga or 1))
	-- Kerupuk ikut terjual bila pesanan sempurna.
	local dasar = math.max(0, subtotal - potongan) + (sempurna and perabot.Kerupuk or 0)
	local payment = math.floor((dasar + tip) * DataService.MoneyMultiplier(player) + 0.5)
	local xpGain = sempurna and (12 + #customer.Order * 5 + math.floor(speedRatio * 8))
		or (6 + jumlahSesuai * 3)
	local bersih = DataService.AddMoney(player, payment)
	DataService.AddXP(player, xpGain)
	DataService.AddReputation(player, sempurna and 1 or -1)
	if sempurna and customer.PengaliHarga and customer.PengaliHarga > 1 then DataService.AddReputation(player, 1) end -- murah hati
	if customer.Langganan then
		local kali = Langganan.CatatDilayani(data, customer.Langganan.Id)
		notify(player, string.format("%s (langganan), kunjungan ke-%d", customer.Langganan.Nama, kali), "Success")
		local hadiah = Langganan.HADIAH[kali]
		if hadiah then
			DataService.AddMoney(player, hadiah.Uang)
			DataService.AddXP(player, hadiah.XP)
			notify(player, string.format("Hadiah langganan dari %s: Rp%d dan %d XP", customer.Langganan.Nama, hadiah.Uang, hadiah.XP), "Success")
		end
		if not sempurna then kecewakan(customer) end
	end
	do
		local tipUang = math.floor(tip * DataService.MoneyMultiplier(player) + 0.5)
		statHari.Dilayani += 1
		statHari.Tip += tipUang
		statHari.Pendapatan += payment - tipUang
		if not sempurna then statHari.SalahSaji += 1 end
		for _, itemName in ipairs(customer.Dimakan) do
			local nama = CONFIG.MENU[itemName].Nama
			statHari.Menu[nama] = (statHari.Menu[nama] or 0) + 1
		end
		local j = math.floor(Lighting.ClockTime)
		statHari.Jam[j] = (statHari.Jam[j] or 0) + 1
	end

	do
		local bon = buatBon(customer)
		local tunai = payment
		for _, pecahan in {5, 10, 20, 50, 100} do
			if payment <= pecahan then tunai = pecahan break end
			tunai = math.ceil(payment / pecahan) * pecahan
		end
		bon.Status, bon.Tip, bon.Total, bon.Potongan = "LUNAS", tip, payment, potongan
		bon.Tunai, bon.Kembalian = tunai, tunai - payment
		terbitkanBon(bon, 3.5)
	end

	Event:FireClient(player, "Served", {
		CustomerPosition = customer.Model:GetPivot().Position,
		Subtotal = subtotal, Tip = tip, Payment = bersih, XP = xpGain,
		Potongan = potongan, Sempurna = sempurna,
	})
	if potongan > 0 then
		notify(player, string.format("Dibayar Rp%d • Potongan lauk salah/kurang Rp%d • +%d XP", bersih, potongan, xpGain), "Error")
	else
		notify(player, string.format("Dibayar Rp%d • Tip Rp%d • +%d XP", bersih, tip, xpGain), "Success")
	end
	catatKejadian(player, customer, elapsed, false)
	do
		local hilang
		for _, nama in ipairs(customer.Order) do
			if not customer.Taken[nama] then hilang = nama break end
		end
		if hilang then ngobrol(customer, "Kurang", hilang)
		elseif customer.Wrong > 0 then ngobrol(customer, "SalahBayar")
		elseif tip > 0 and math.random() < 0.5 then ngobrol(customer, "Tip")
		else ngobrol(customer, speedRatio >= 0.4 and "Puas" or "Cukup") end
	end
	leaveNPC(customer, not customer.Bungkus)
	removeCustomer(customer)
end)

GetInitialState.OnServerInvoke = function(player)
	if not cooldownReady(player, "Initial", 1) then return nil end
	commitCooldown(player, "Initial")
	local data = DataService.Get(player)
	local menu = {}
	for name, info in pairs(CONFIG.MENU) do
		if itemObjects[name] then
			menu[name] = {Nama = info.Nama or name, Harga = info.Harga, HargaBeliStok = info.HargaBeliStok, Level = info.Level, Ikon = info.Ikon}
		end
	end
	return {
		Stock = publicStock(), Menu = menu, RestockAmount = CONFIG.RESTOCK_AMOUNT,
		Level = data and data.Level or 1, Active = activeServer == player,
		Camera = cameraPoint.CFrame, CameraFov = cameraPoint:GetAttribute("FieldOfView") or Skala.KAMERA_FOV,
		ZoneFrame = zonePoint.CFrame, ZoneSize = zonePoint.Size,
	}
end

-- Kesabaran hanya pelanggan terdepan, dihitung sejak di depan antrean.
local lastPatienceCheck = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lastPatienceCheck < 0.25 then return end
	lastPatienceCheck = now
	-- Pemulihan: yang hilang di jalan atau macet tidak boleh memblokir antrean.
	for customer, sejak in pairs(perjalanan) do
		if now - sejak > CONFIG.BATAS_JALAN_DETIK then
			customer.Done = true
			perjalanan[customer] = nil
			hapusPelanggan(customer)
		end
	end
	local customer = queue[1]
	if customer and customer.FrontSince then
		local bagian = (now - customer.FrontSince) / (customer.Patience or CONFIG.PATIENCE_SECONDS)
		if bagian >= 0.8 and not customer.Mendesak then
			customer.Mendesak = true
			ngobrol(customer, "Mendesak")
		elseif bagian >= 0.5 and bagian < 0.8 and not customer.Menunggu then
			customer.Menunggu = true
			ngobrol(customer, "Tunggu")
		end
	end
	if #queue >= 2 and math.random() < 0.02 then
		ngobrol(queue[math.random(2, #queue)], "Antre", nil, true)
	end
	-- Bar ANTRE: habis = marah, keluar antrean, reputasi turun.
	for urutan = #queue, 2, -1 do
		local c = queue[urutan]
		local bagian = (now - c.AntreSejak) / c.AntreLama
		if bagian >= 1 then
			table.remove(queue, urutan)
			statHari.PergiAntre += 1
			if pemilik and pemilik.Parent then
				DataService.AddReputation(pemilik, -2)
				notify(pemilik, "Pelanggan marah, antrean terlalu lama. Reputasi -2", "Error")
			end
			ngobrol(c, "AntreLama")
			kecewakan(c)
			catatKejadian(pemilik, c, c.AntreLama, true)
			leaveNPC(c, false)
			shiftQueue()
		elseif bagian >= 0.7 and not c.KeluhAntre then
			c.KeluhAntre = true
			ngobrol(c, "AntreLama", nil, true)
		end
	end
	Lighting:SetAttribute("AntreWarteg", #queue)
	if customer and not customer.FrontSince then
		if not customer.Model.Parent then
			customer.Done = true
			removeCustomer(customer)
			return
		end
		customer.JadiDepan = customer.JadiDepan or now
		if now - customer.JadiDepan > CONFIG.BATAS_MAJU_DETIK then mulaiDilayani(customer) end
	end
	if customer and customer.FrontSince and now - customer.FrontSince >= (customer.Patience or CONFIG.PATIENCE_SECONDS) then
		table.remove(queue, 1)
		statHari.PergiAntre += 1
		if pemilik and pemilik.Parent then
			DataService.AddReputation(pemilik, -2)
			notify(pemilik, "Pelanggan protes dan pergi. Reputasi -2", "Error")
		end
		ucapAlasan(customer, "Habis")
		kecewakan(customer)
		catatKejadian(pemilik, customer, customer.Patience or CONFIG.PATIENCE_SECONDS, true)
		do
			local bon = buatBon(customer)
			bon.Status = "KESAL"
			terbitkanBon(bon, 2.5)
		end
		leaveNPC(customer, false)
		shiftQueue()
	end
end)

game:BindToClose(function()
	if stockLoaded then
		local snapshot = {}
		for name, amount in pairs(stocks) do snapshot[name] = amount end
		pcall(function()
			stockStore:UpdateAsync("StokGlobal", function() return snapshot end)
		end)
	end
end)

task.spawn(function()
	while true do
		local hour = Lighting.ClockTime
		local function dalamJam(daftar)
			for _, range in ipairs(daftar) do
				if hour >= range[1] and hour < range[2] then return true end
			end
			return false
		end
		local interval = dalamJam(CONFIG.BUSY_HOURS) and CONFIG.SPAWN_INTERVAL_BUSY
			or (dalamJam(CONFIG.JAM_SEPI) and CONFIG.SPAWN_INTERVAL_SEPI or CONFIG.SPAWN_INTERVAL_NORMAL)
		local jeda = math.random(interval[1], interval[2])
		if cuacaSaatIni() == "Hujan" then jeda = math.floor(jeda * 1.5) end
		-- Rating warteg: bagus = lebih ramai, jelek = lebih sepi.
		if pemilik and pemilik.Parent then jeda *= pemilik:GetAttribute("PengaliJeda") or 1 end
		task.wait(jeda)
		spawnCustomer()
	end
end)

-- ===== Siklus hari =====
do
	local RequestBuka = remote("RequestBuka", "RemoteEvent")
	local HariBerikutnya = remote("HariBerikutnya", "RemoteEvent")
	local nomor, mulaiOs, ringkasanSejak = 1, os.time(), 0
	local targetPemain, belanjaAwal, repAwal = {}, {}, {}

	local function targetUntuk(player)
		local d = DataService.Get(player)
		if not d then return nil end
		if not targetPemain[player] then
			targetPemain[player] = Hari.target({
				Level = d.Level, Reputasi = d.Reputasi, MenuEnak = d.Upgrades.MenuEnak,
				Pengali = DataService.MoneyMultiplier(player),
				Tingkat = d.Hari and d.Hari.Tingkat, Kemarin = d.Hari and d.Hari.Kemarin,
			})
			repAwal[player] = d.Reputasi
		end
		return targetPemain[player], d
	end

	-- Atribut pemain dipakai client untuk kartu target dan progres.
	local function terbitkanTarget()
		local juragan = fase ~= "Standby" and pemilik and pemilik.Parent and pemilik or nil
		for _, player in ipairs(Players:GetPlayers()) do
			local t, d = targetUntuk(juragan or player)
			if t then
				local teks = HttpService:JSONEncode({
					Pelanggan = t.Pelanggan, Pendapatan = t.Pendapatan, Pergi = t.Pergi,
					Dilayani = statHari.Dilayani, Uang = statHari.Pendapatan,
					PergiAda = statHari.PergiAntre + statHari.PergiMeja + statHari.SalahSaji,
					Kemarin = d.Hari and d.Hari.Kemarin,
					Nomor = nomor, Bonus = Hari.bonus(t).Uang,
				})
				player:SetAttribute("TargetHari", teks)
			end
		end
	end

	local function aturJam(jam)
		Lighting.ClockTime = jam
		Lighting:SetAttribute("JamPaksa", jam)
	end

	function mulaiHari()
		nomor += 1
		fase, statHari, pemilik = "Standby", Hari.statBaru(), activeServer
		mulaiOs, targetPemain, repAwal = os.time(), {}, {}
		for _, player in ipairs(Players:GetPlayers()) do
			belanjaAwal[player] = player:GetAttribute("BelanjaPasok") or 0
			player:SetAttribute("RingkasanHari", nil)
		end
		Lighting:SetAttribute("JamJeda", false)
		aturJam(Hari.JAM_STANDBY)
	end

	local function akhiriHari()
		local dibuka = fase ~= "Standby"
		fase, ringkasanSejak = "Ringkasan", os.clock()
		Lighting:SetAttribute("JamJeda", true)
		if activeServer then endService(activeServer) end
		local juragan = pemilik and pemilik.Parent and pemilik or Players:GetPlayers()[1]
		local data = {Nomor = nomor, TidakBuka = true}
		local t, d
		if juragan then t, d = targetUntuk(juragan) end
		if t then
			local hasil = Hari.nilai(t, statHari)
			local bonus = hasil.Semua and Hari.bonus(t) or nil
			if bonus then
				DataService.AddMoney(juragan, bonus.Uang)
				DataService.AddXP(juragan, bonus.XP)
				DataService.AddReputation(juragan, bonus.Reputasi)
			end
			local bintang, jumlahUlasan = Hari.reviewSejak(d.Pasok and d.Pasok.Ulasan, mulaiOs)
			local belanja = math.max(0, (juragan:GetAttribute("BelanjaPasok") or 0) - (belanjaAwal[juragan] or 0))
			-- Biaya harian: dibayar dari saldo, sisanya jadi utang yang dipotong dari pendapatan berikutnya.
			local biaya, utang = 0, 0
			if dibuka then
				biaya = Hari.biaya(d.Level)
				local tunai = math.min(d.Uang, biaya)
				if tunai > 0 then DataService.SpendMoney(juragan, tunai) end
				utang = biaya - tunai
				if utang > 0 then DataService.AddStockDebt(juragan, utang) end
				local reputasi = Perabot.efek(d.Perabot, nil, d.TataLetak).Reputasi
				if reputasi > 0 then DataService.AddReputation(juragan, reputasi) end
			end
			data = {
				Nomor = nomor, Pendapatan = statHari.Pendapatan, Tip = statHari.Tip, Belanja = belanja,
				Biaya = biaya, Utang = d.HutangStok,
				Laba = statHari.Pendapatan + statHari.Tip - belanja - biaya, Dilayani = statHari.Dilayani,
				PergiAntre = statHari.PergiAntre, PergiMeja = statHari.PergiMeja, SalahSaji = statHari.SalahSaji,
				Reputasi = d.Reputasi, ReputasiUbah = d.Reputasi - (repAwal[juragan] or d.Reputasi),
				Terlaris = Hari.terlaris(statHari), Tersibuk = Hari.tersibuk(statHari),
				Review = bintang, JumlahUlasan = jumlahUlasan,
				Target = t, Hasil = hasil, Bonus = bonus,
			}
			d.Hari = {
				Tingkat = Hari.tingkatBaru(d.Hari and d.Hari.Tingkat, hasil.Semua),
				Kemarin = {Dilayani = statHari.Dilayani, Berhasil = hasil.Semua, Review = bintang, JumlahUlasan = jumlahUlasan},
			}
			d.HariPasar += 1
			task.spawn(DataService.Save, juragan)
		end
		local teks = HttpService:JSONEncode(data)
		for _, player in ipairs(juragan and {juragan} or Players:GetPlayers()) do
			player:SetAttribute("RingkasanHari", teks)
		end
	end

	RequestBuka.OnServerEvent:Connect(function(player)
		if fase ~= "Standby" or not cooldownReady(player, "Buka", 1) then return end
		commitCooldown(player, "Buka")
		local jam = Lighting.ClockTime
		if jam < Hari.JAM_BUKA or jam >= Hari.JAM_TUTUP then
			notify(player, "Warung baru bisa dibuka jam 09.00.", "Info")
			return
		end
		if not targetUntuk(player) then return end
		pemilik, fase = player, "Buka"
		notify(player, "Warung dibuka! Masuk ke belakang etalase untuk melayani.", "Success")
		task.delay(2, spawnCustomer)
	end)

	HariBerikutnya.OnServerEvent:Connect(function(player)
		if fase ~= "Ringkasan" then return end
		if pemilik and pemilik.Parent and pemilik ~= player then return end
		mulaiHari()
	end)

	task.spawn(function()
		while true do
			if not Lighting:GetAttribute("SelaluBuka") then
				local jam = Lighting.ClockTime
				if fase == "Standby" then
					-- Warung tidak dibuka sampai sore: tetap tutup buku.
					if jam >= Hari.JAM_TUTUP and #Players:GetPlayers() > 0 then akhiriHari() end
				elseif fase == "Buka" then
					if jam >= Hari.JAM_TUTUP then
						fase = "Tutup"
						if pemilik then notify(pemilik, "Jam 17.00, antrean ditutup. Selesaikan yang sudah antre.", "Info") end
						for customer in pairs(table.clone(perjalanan)) do
							if customer.Model.Parent then balikPulang(customer, "Tutup")
							else customer.Done = true; perjalanan[customer] = nil end
						end
					end
				elseif fase == "Tutup" then
					if #queue == 0 then akhiriHari()
					elseif jam >= Hari.JAM_TAHAN then Lighting:SetAttribute("JamJeda", true) end
				elseif fase == "Ringkasan" and os.clock() - ringkasanSejak > Hari.AUTO_LANJUT_DETIK then
					mulaiHari()
				end
			end
			terbitkanTarget()
			startPrompt.Enabled = activeServer == nil and jamBuka()
			Lighting:SetAttribute("WartegBuka", jamBuka())
			Lighting:SetAttribute("FaseWarung", fase)
			Lighting:SetAttribute("PemilikWarung", pemilik and pemilik.UserId or 0)
			task.wait(0.5)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		targetPemain[player], belanjaAwal[player], repAwal[player] = nil, nil, nil
	end)
end

-- Orang lalu-lalang di depan warteg.
if not Lighting:GetAttribute("TanpaWarga") then
	require(ServerScriptService:WaitForChild("Warga", 10)).Mulai({
		Tempat = tempat,
		Animasi = setAnimation,
		Buat = function()
			local template = acakTemplate()
			if not template then return nil end
			local model = template:Clone()
			ensurePrimary(model)
			return model
		end,
		Keadaan = function()
			local sajian, kotor = workspace:FindFirstChild("SajianMeja"), false
			for _, t in ipairs(sajian and sajian:GetChildren() or {}) do
				local p = t:FindFirstChild("ProximityPrompt")
				kotor = kotor or (p ~= nil and p.Enabled)
			end
			return {
				Buka = Lighting:GetAttribute("SelaluBuka") or (Lighting.ClockTime >= Hari.JAM_STANDBY and Lighting.ClockTime < Hari.JAM_TUTUP),
				Melayani = fase == "Buka", MejaKotor = kotor,
				RatingJelek = pemilik ~= nil and (pemilik:GetAttribute("RatingWarteg") or 5) < 3,
				Jam = Lighting.ClockTime, Cuaca = cuacaSaatIni(),
			}
		end,
	})
end
