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
	PATIENCE_SECONDS = 85,
	SPAWN_INTERVAL_NORMAL = {8, 13},
	SPAWN_INTERVAL_BUSY = {4, 7},
	BUSY_HOURS = {{11, 14}, {17, 20}},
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
		NasiPutih = {Nama = "Nasi Putih", Harga = 6, StokAwal = 30, HargaBeliStok = 25, Level = 1, Ikon = "🍚"},
		TelurBalado = {Nama = "Telur Balado", Harga = 9, StokAwal = 20, HargaBeliStok = 35, Level = 1, Ikon = "🥚"},
		TempeOrek = {Nama = "Tempe Orek", Harga = 7, StokAwal = 24, HargaBeliStok = 28, Level = 1, Ikon = "TEMPE"},
		TahuGoreng = {Nama = "Tahu Goreng", Harga = 7, StokAwal = 24, HargaBeliStok = 28, Level = 1, Ikon = "TAHU"},
		Kangkung = {Nama = "Kangkung", Harga = 8, StokAwal = 20, HargaBeliStok = 32, Level = 2, Ikon = "🥬"},
		Sambal = {Nama = "Sambal", Harga = 4, StokAwal = 30, HargaBeliStok = 18, Level = 2, Ikon = "🌶"},
		Kerupuk = {Nama = "Kerupuk", Harga = 4, StokAwal = 35, HargaBeliStok = 18, Level = 2, Ikon = "KRPK"},
		AyamGoreng = {Nama = "Ayam Goreng", Harga = 14, StokAwal = 18, HargaBeliStok = 48, Level = 3, Ikon = "🍗"},
		Perkedel = {Nama = "Perkedel", Harga = 8, StokAwal = 20, HargaBeliStok = 30, Level = 3, Ikon = "PERK"},
		SayurLodeh = {Nama = "Sayur Lodeh", Harga = 9, StokAwal = 18, HargaBeliStok = 36, Level = 4, Ikon = "LODEH"},
		IkanGoreng = {Nama = "Ikan Goreng", Harga = 15, StokAwal = 16, HargaBeliStok = 52, Level = 5, Ikon = "🐟"},
		Rendang = {Nama = "Rendang", Harga = 18, StokAwal = 14, HargaBeliStok = 60, Level = 6, Ikon = "REND"},
		EsTeh = {Nama = "Es Teh", Harga = 6, StokAwal = 25, HargaBeliStok = 25, Level = 2, Ikon = "🧋"},
		Kopi = {Nama = "Kopi", Harga = 7, StokAwal = 20, HargaBeliStok = 30, Level = 3, Ikon = "☕"},
		EsJeruk = {Nama = "Es Jeruk", Harga = 8, StokAwal = 20, HargaBeliStok = 34, Level = 4, Ikon = "🍊"},
	},
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService:WaitForChild("DataService", 10))
local siapkanLauk = require(ServerScriptService:WaitForChild("SiapkanBaki", 10))
local Skala = require(ReplicatedStorage:WaitForChild("SkalaWarteg", 10))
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
local BuyStock = remote("BuyStock", "RemoteEvent")
local Event = remote("Event", "RemoteEvent")
local GetInitialState = remote("GetInitialState", "RemoteFunction")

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
local queue = {}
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
			if descendant:IsA("BasePart") and descendant ~= hitbox then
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

local function ensurePrimary(model)
	if model.PrimaryPart then return model.PrimaryPart end
	local preferred = model:FindFirstChild("Root", true) or model:FindFirstChild("HumanoidRootPart", true) or getFirstPart(model)
	if preferred and preferred:IsA("BasePart") then model.PrimaryPart = preferred end
	return model.PrimaryPart
end

local movementTweens = {}
local function moveNPC(model, targetPart, speed)
	if not model.Parent or not targetPart then return false end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.RootPart then
		humanoid.WalkSpeed = speed or 10
		humanoid:MoveTo(targetPart.Position)
		local finished = false
		local connection
		connection = humanoid.MoveToFinished:Connect(function()
			finished = true
			connection:Disconnect()
		end)
		local deadline = os.clock() + 15
		while model.Parent and not finished and os.clock() < deadline do task.wait(0.1) end
		return model.Parent ~= nil
	end

	local primary = ensurePrimary(model)
	if not primary then return false end
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
		end
	end
	local previous = movementTweens[model]
	if previous then previous:Cancel() end
	local start = model:GetPivot()
	local destination = targetPart.CFrame
	local offset = destination.Position - start.Position
	local travel = Vector3.new(offset.X, 0, offset.Z)
	local facing = travel.Magnitude > 0.05 and CFrame.lookAt(Vector3.zero, travel).Rotation or destination.Rotation
	local value = Instance.new("NumberValue")
	local connection = value.Changed:Connect(function(alpha)
		if not model.Parent then return end
		local rotation = facing:Lerp(destination.Rotation, math.clamp((alpha - 0.72) / 0.28, 0, 1))
		if alpha < 0.16 then rotation = start.Rotation:Lerp(facing, alpha / 0.16) end
		model:PivotTo(CFrame.new(start.Position:Lerp(destination.Position, alpha)) * rotation)
	end)
	local tween = TweenService:Create(value, TweenInfo.new(math.max(0.2, offset.Magnitude / (speed or 10)), Enum.EasingStyle.Linear), {Value = 1})
	movementTweens[model] = tween
	tween:Play()
	local result = tween.Completed:Wait()
	if movementTweens[model] == tween then movementTweens[model] = nil end
	connection:Disconnect()
	value:Destroy()
	return result == Enum.PlaybackState.Completed and model.Parent ~= nil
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

local function sendFrontState()
	if not activeServer then return end
	local customer = queue[1]
	if not customer then
		Event:FireClient(activeServer, "Order", nil)
		return
	end
	Event:FireClient(activeServer, "Order", {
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

local function shiftQueue()
	for index, customer in ipairs(queue) do
		customer.QueueIndex = index
		if index == 1 and not customer.FrontSince then
			-- Kesabaran & tip dihitung sejak pelanggan di depan antrean.
			-- Hujan: pelanggan lebih sabar (+30%).
			customer.Patience = cuacaSaatIni() == "Hujan"
				and math.floor(CONFIG.PATIENCE_SECONDS * 1.3) or CONFIG.PATIENCE_SECONDS
			customer.FrontSince = os.clock()
			customer.FrontSinceServerTime = workspace:GetServerTimeNow()
		end
		task.spawn(function()
			setAnimation(customer.Model, "Jalan")
			if moveNPC(customer.Model, queuePoints[index], 10) then
				setAnimation(customer.Model, "AntreIdle")
			end
		end)
	end
	sendFrontState()
end

local function removeCustomer(customer)
	local index = table.find(queue, customer)
	if index then table.remove(queue, index) end
	shiftQueue()
end

local function leaveNPC(customer, destination, eatFirst)
	customer.Done = true
	task.spawn(function()
		if not customer.Model.Parent then return end
		setAnimation(customer.Model, "Jalan")
		if eatFirst then
			moveNPC(customer.Model, destination, 10)
			if not customer.Model.Parent then return end
			setAnimation(customer.Model, "Makan")
			task.wait(math.random(10, 16))
			setAnimation(customer.Model, "Jalan")
		end
		moveNPC(customer.Model, exitPoint, 11)
		if customer.Model.Parent then customer.Model:Destroy() end
	end)
end

local function spawnCustomer()
	if not activeServer or #queue >= CONFIG.MAX_QUEUE then return end
	local data = DataService.Get(activeServer)
	if not data then return end
	local available = {}
	for _, name in ipairs(allMenuNamesForLevel(data.Level)) do
		if itemObjects[name] then table.insert(available, name) end
	end
	if #available < 2 then return end
	local template = npcFolder:FindFirstChild(string.format("NPC%02d", math.random(1, 30)))
	if not template then return end
	local model = template:Clone()
	model.Name = "Pelanggan_" .. HttpService:GenerateGUID(false)
	model.Parent = workspace
	ensurePrimary(model)
	model:PivotTo(spawnPoint.CFrame)

	local count = math.min(math.random(2, 4), #available)
	local order = {}
	-- Utamakan item berstok supaya pesanan selalu bisa diselesaikan.
	local stocked, empty = {}, {}
	for _, name in ipairs(available) do
		table.insert((stocks[name] or 0) > 0 and stocked or empty, name)
	end
	local pool = {}
	for _, name in ipairs(stocked) do table.insert(pool, name) end
	for _, name in ipairs(empty) do table.insert(pool, name) end
	local pickFrom = math.min(#stocked, count)
	for _ = 1, count do
		local limit = pickFrom > 0 and pickFrom or #pool
		local pick = math.random(1, limit)
		table.insert(order, table.remove(pool, pick))
		if pickFrom > 0 then pickFrom -= 1 end
	end
	-- Cuaca panas: pesanan hampir selalu menyertakan minuman berstok.
	if cuacaSaatIni() == "Panas" and count >= 2 then
		local minuman = {"EsTeh", "Kopi", "EsJeruk"}
		local adaMinuman = false
		for _, name in ipairs(order) do
			if table.find(minuman, name) then adaMinuman = true break end
		end
		if not adaMinuman then
			for _, name in ipairs(minuman) do
				if itemObjects[name] and (stocks[name] or 0) > 0 and data.Level >= CONFIG.MENU[name].Level
					and not table.find(order, name) then
					order[#order] = name
					break
				end
			end
		end
	end
	local customer = {
		Id = HttpService:GenerateGUID(false),
		Model = model,
		Order = order,
		Taken = {},
		Plate = {},
		WrongItems = {},
		Wrong = 0,
		FrontSince = nil,
		FrontSinceServerTime = nil,
		Done = false,
		QueueIndex = #queue + 1,
	}
	table.insert(queue, customer)
	setAnimation(model, "Jalan")
	if #queue == 1 then
		shiftQueue()
	else
		task.spawn(function()
			if moveNPC(model, queuePoints[customer.QueueIndex], 10) then
				setAnimation(model, "AntreIdle")
			end
		end)
	end
end

local function beginService(player)
	if not cooldownReady(player, "Start", 1) then return end
	commitCooldown(player, "Start")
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
	activeServer = player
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
	for _, customer in ipairs(queue) do
		leaveNPC(customer, exitPoint, false)
	end
	table.clear(queue)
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
	cooldowns[player] = nil
	lastActionAt[player] = nil
end)

startPrompt.Triggered:Connect(beginService)
RequestStart.OnServerEvent:Connect(beginService)
RequestExit.OnServerEvent:Connect(endService)

PickItem.OnServerEvent:Connect(function(player, itemName, customerId)
	if player ~= activeServer or type(itemName) ~= "string" or type(customerId) ~= "string" then return end
	if not cooldownReady(player, "Pick", CONFIG.PICK_COOLDOWN) then return end
	if not isInsideZone(player) then return end
	local info = CONFIG.MENU[itemName]
	local customer = queue[1]
	local data = DataService.Get(player)
	if not info or not customer or not data or data.Level < info.Level then return end
	if customer.Id ~= customerId then return end -- pelanggan sudah berganti
	local object = itemObjects[itemName]
	local part = object and object:FindFirstChild("Hitbox")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not part or not root or (root.Position - part.Position).Magnitude > CONFIG.MAX_ITEM_DISTANCE then return end
	commitCooldown(player, "Pick")
	lastActionAt[player] = os.clock()
	if (stocks[itemName] or 0) <= 0 then
		notify(player, "Stok " .. (info.Nama or itemName) .. " habis. Beli stok (tombol B).", "Error")
		Event:FireClient(player, "Wrong", {Text = "Stok habis!"})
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
		Event:FireClient(player, "Correct", {Name = itemName})
	else
		customer.Wrong += 1
		table.insert(customer.WrongItems, itemName)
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
	if not customer or not data or customer.Id ~= customerId or plateCount(customer) < 1 then return end
	commitCooldown(player, "Serve")
	lastActionAt[player] = os.clock()

	local elapsed = os.clock() - (customer.FrontSince or os.clock())
	-- Nilai item yang sesuai pesanan dibayar penuh.
	local nilaiSesuai, jumlahSesuai, jumlahKurang = 0, 0, 0
	for _, itemName in ipairs(customer.Order) do
		if customer.Taken[itemName] then
			nilaiSesuai += CONFIG.MENU[itemName].Harga
			jumlahSesuai += 1
		else
			jumlahKurang += 1
		end
	end
	local subtotal = math.floor(nilaiSesuai * (1 + (data.Upgrades.MenuEnak or 0) * 0.15) + 0.5)
	-- Potongan: item salah = harga item + denda tetap; item kurang = denda kurang.
	local potongan = jumlahKurang * CONFIG.DENDA_ITEM_KURANG
	for _, itemName in ipairs(customer.WrongItems) do
		potongan += CONFIG.MENU[itemName].Harga + CONFIG.DENDA_ITEM_SALAH
	end
	local sempurna = jumlahKurang == 0 and customer.Wrong == 0
	local speedRatio = math.clamp(1 - elapsed / CONFIG.PATIENCE_SECONDS, 0, 1)
	local tip = 0
	if sempurna then
		local tipBonus = 1 + (data.Upgrades.Parkiran or 0) * 0.10 + (data.Upgrades.DapurCepat or 0) * 0.05
		tip = math.floor(subtotal * 0.35 * speedRatio * tipBonus)
	end
	local dasar = math.max(0, subtotal - potongan)
	local payment = math.floor((dasar + tip) * DataService.MoneyMultiplier(player) + 0.5)
	local xpGain = sempurna and (12 + #customer.Order * 5 + math.floor(speedRatio * 8))
		or (6 + jumlahSesuai * 3)
	local bersih = DataService.AddMoney(player, payment)
	DataService.AddXP(player, xpGain)
	DataService.AddReputation(player, sempurna and 1 or -1)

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
	removeCustomer(customer)
	leaveNPC(customer, eatPoints[math.random(1, #eatPoints)], true)
end)

BuyStock.OnServerEvent:Connect(function(player, itemName)
	if player ~= activeServer or type(itemName) ~= "string" then return end
	if not cooldownReady(player, "Buy", CONFIG.BUY_COOLDOWN) then return end
	if not isInsideZone(player) then return end
	local info = CONFIG.MENU[itemName]
	local data = DataService.Get(player)
	if not info or not data or data.Level < info.Level or not itemObjects[itemName] then return end
	commitCooldown(player, "Buy")
	lastActionAt[player] = os.clock()
	if DataService.SpendMoney(player, info.HargaBeliStok) then
		stocks[itemName] = (stocks[itemName] or 0) + CONFIG.RESTOCK_AMOUNT
		notify(player, string.format("Stok %s +%d", info.Nama or itemName, CONFIG.RESTOCK_AMOUNT), "Success")
	else
		-- Jaminan jalur selesai: item dibutuhkan pesanan depan dan stok habis
		-- boleh hutang stok darurat, dilunasi dari penghasilan berikutnya.
		local customer = queue[1]
		local dibutuhkan = customer and table.find(customer.Order, itemName)
			and not customer.Taken[itemName] and (stocks[itemName] or 0) <= 0
		if not dibutuhkan then
			notify(player, "Uang tidak cukup untuk membeli stok.", "Error")
			return
		end
		DataService.AddStockDebt(player, info.HargaBeliStok)
		stocks[itemName] = (stocks[itemName] or 0) + CONFIG.EMERGENCY_RESTOCK
		notify(player, string.format("Stok darurat %s +%d, hutang Rp%d dilunasi dari penghasilan.",
			info.Nama or itemName, CONFIG.EMERGENCY_RESTOCK, info.HargaBeliStok), "Info")
	end
	updateStockVisual(itemName)
	broadcastStock(itemName)
	queueStockSave()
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
	local customer = queue[1]
	if customer and customer.FrontSince and now - customer.FrontSince >= (customer.Patience or CONFIG.PATIENCE_SECONDS) then
		table.remove(queue, 1)
		if activeServer then
			DataService.AddReputation(activeServer, -2)
			notify(activeServer, "Pelanggan kehabisan kesabaran. Reputasi -2", "Error")
		end
		leaveNPC(customer, exitPoint, false)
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
		local busy = false
		local hour = Lighting.ClockTime
		for _, range in ipairs(CONFIG.BUSY_HOURS) do
			if hour >= range[1] and hour < range[2] then busy = true break end
		end
		local interval = busy and CONFIG.SPAWN_INTERVAL_BUSY or CONFIG.SPAWN_INTERVAL_NORMAL
		local jeda = math.random(interval[1], interval[2])
		if cuacaSaatIni() == "Hujan" then jeda = math.floor(jeda * 1.5) end
		task.wait(jeda)
		spawnCustomer()
	end
end)
