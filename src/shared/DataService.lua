--[[
PENEMPATAN: ServerScriptService/DataService (ModuleScript)
SATU sumber kebenaran ekonomi Juragan Warteg & Kos v2.
Semua uang/XP/Level/Reputasi/Rebirth/upgrade/gamepass lewat modul ini.
Jangan buat leaderstats atau DataStore pemain di script lain.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")

local DataService = {}
local REBIRTH_BONUS = 0.25

DataService.CONFIG = {
	DATASTORE_NAME = "JuraganWartegV2",
	STARTING_MONEY = 200,
	BASE_REPUTATION = 100,
	REBIRTH_LEVEL = 10,
	DAILY_COOLDOWN = 20 * 60 * 60,
	AUTOSAVE_INTERVAL = 60,
	LOAD_RETRIES = 3,
}

-- Isi ID gamepass setelah dibuat di Creator Dashboard. 0 = belum aktif.
DataService.GAMEPASS_IDS = {
	DoubleMoney = 0,
	DoubleXP = 0,
	VIP = 0,
}
DataService.GAMEPASS_NAMES = {
	DoubleMoney = "Uang 2x",
	DoubleXP = "XP 2x",
	VIP = "VIP Juragan",
}

-- Karyawan dan penghasilan pasif dihapus atas permintaan pemilik (29 Des).
-- Data level lama tetap disimpan, tetapi tidak berefek.
DataService.UPGRADE_ORDER = {
	"MenuEnak", "DapurCepat", "KamarKos", "Parkiran", "Dekorasi", "Cabang",
}
DataService.SEGERA_HADIR = {KamarKos = true, Parkiran = true, Dekorasi = true, Cabang = true, Karyawan = true}
DataService.UPGRADES = {
	MenuEnak = {Display = "Menu Enak", BasePrice = 600, MaxLevel = 20, Effect = "+15% harga jual per level"},
	DapurCepat = {Display = "Dapur Cepat", BasePrice = 900, MaxLevel = 15, Effect = "Tip kesabaran +5% per level"},
	Karyawan = {Display = "Karyawan", BasePrice = 700, MaxLevel = 20, Effect = "+Rp25 uang pasif/detik per level"},
	KamarKos = {Display = "Kamar Kos", BasePrice = 1800, MaxLevel = 20, Effect = "+Rp90 sewa pasif/detik per level"},
	Parkiran = {Display = "Parkiran", BasePrice = 1200, MaxLevel = 15, Effect = "+10% tip pelanggan per level"},
	Dekorasi = {Display = "Dekorasi", BasePrice = 3000, MaxLevel = 15, Effect = "+10% semua uang per level"},
	Cabang = {Display = "Cabang", BasePrice = 12000, MaxLevel = 10, Effect = "+35% semua uang per level"},
}

local localPlaytest = game:GetService("RunService"):IsStudio() and game.PlaceId == 0
local dataStore = not localPlaytest and DataStoreService:GetDataStore(DataService.CONFIG.DATASTORE_NAME) or nil
local sessions = {} -- [player] = {Data=..., Loaded=bool, RetryAt=number?, Passes={}}
local changedCallbacks = {}

local function roundMoney(value)
	return math.max(0, math.floor((tonumber(value) or 0) + 0.5))
end

local function defaultUpgrades()
	local result = {}
	for _, name in ipairs(DataService.UPGRADE_ORDER) do result[name] = 0 end
	return result
end

local function defaultData()
	return {
		Uang = DataService.CONFIG.STARTING_MONEY,
		XP = 0, -- XP progres menuju level berikutnya (bukan kumulatif)
		Level = 1,
		Rebirth = 0,
		Reputasi = DataService.CONFIG.BASE_REPUTATION,
		Upgrades = defaultUpgrades(),
		TotalEarned = 0,
		LastDaily = 0,
		HutangStok = 0, -- hutang stok darurat, dilunasi otomatis dari penghasilan
		Pasok = {Pesanan = {}, Ulasan = {}, Jumlah = {0, 0, 0, 0, 0}}, -- diisi PasokServer
		Hari = {Tingkat = 0}, -- target harian, diisi MelayaniServer
		Langganan = {}, -- [id] = {Kunjungan, Absen, TerakhirDatang}, diisi MelayaniServer
		Perabot = {}, -- [id barang] = waktu sampai, diisi PerabotServer
		TataLetak = {}, -- [kunci] = {x, z, r}, diisi TataLetakServer
		HargaJual = {}, -- [menu] = harga pilihan pemain, diisi HargaWarung
		HariPasar = 1, -- menentukan harga bahan di pasar
		Tutorial = false, -- true setelah petunjuk hari pertama selesai atau dilewati
	}
end

local function sanitize(raw)
	local result = defaultData()
	if type(raw) ~= "table" then return result end
	result.Uang = math.min(roundMoney(raw.Uang), 2^31 - 1)
	result.XP = math.clamp(math.floor(tonumber(raw.XP) or 0), 0, 10^7)
	result.Level = math.clamp(math.floor(tonumber(raw.Level) or 1), 1, 500)
	result.Rebirth = math.clamp(math.floor(tonumber(raw.Rebirth) or 0), 0, 1000)
	result.Reputasi = math.clamp(math.floor(tonumber(raw.Reputasi) or result.Reputasi), 0, 100000)
	result.TotalEarned = roundMoney(raw.TotalEarned)
	result.LastDaily = math.clamp(math.floor(tonumber(raw.LastDaily) or 0), 0, os.time())
	result.HutangStok = roundMoney(raw.HutangStok)
	if type(raw.Perabot) == "table" then
		local n = 0
		for id, tiba in pairs(raw.Perabot) do
			if n < 40 and type(id) == "string" and #id <= 30 and type(tiba) == "number" then
				result.Perabot[id] = math.floor(tiba)
				n += 1
			end
		end
	end
	if type(raw.TataLetak) == "table" then
		local n = 0
		for kunci, p in pairs(raw.TataLetak) do
			local x, z, r = type(p) == "table" and tonumber(p.x), type(p) == "table" and tonumber(p.z), type(p) == "table" and tonumber(p.r)
			if n < 40 and type(kunci) == "string" and #kunci <= 30 and x and z and r and x == x and z == z then
				result.TataLetak[kunci] = {x = math.clamp(x, -200, 200), z = math.clamp(z, -200, 200), r = math.floor(r) % 4}
				n += 1
			end
		end
	end
	if type(raw.HargaJual) == "table" then
		local n = 0
		for menu, harga in pairs(raw.HargaJual) do
			harga = tonumber(harga)
			if n < 40 and type(menu) == "string" and #menu <= 30 and harga and harga == harga then
				result.HargaJual[menu] = math.clamp(math.floor(harga), 1, 100)
				n += 1
			end
		end
	end
	result.HariPasar = math.clamp(math.floor(tonumber(raw.HariPasar) or 1), 1, 100000)
	if type(raw.Pasok) == "table" then
		local p = raw.Pasok
		for i, pesanan in ipairs(type(p.Pesanan) == "table" and p.Pesanan or {}) do
			if i <= 12 and type(pesanan) == "table" and type(pesanan.Id) == "string" and type(pesanan.Item) == "table" then
				table.insert(result.Pasok.Pesanan, pesanan)
			end
		end
		for i, u in ipairs(type(p.Ulasan) == "table" and p.Ulasan or {}) do
			if i <= 30 and type(u) == "table" and tonumber(u.Bintang) then table.insert(result.Pasok.Ulasan, u) end
		end
		for i = 1, 5 do
			result.Pasok.Jumlah[i] = math.max(0, math.floor(tonumber(type(p.Jumlah) == "table" and p.Jumlah[i]) or 0))
		end
		-- Dapur: bahan mentah dan isi tungku.
		result.Pasok.Mentah, result.Pasok.Tungku = {}, {}
		local jumlahMentah = 0
		for id, n in pairs(type(p.Mentah) == "table" and p.Mentah or {}) do
			if type(id) == "string" and #id <= 20 and jumlahMentah < 30 then
				jumlahMentah += 1
				result.Pasok.Mentah[id] = math.clamp(math.floor(tonumber(n) or 0), 0, 100000)
			end
		end
		for _, k in ipairs({"T1", "T2"}) do
			local isi = type(p.Tungku) == "table" and p.Tungku[k]
			if type(isi) == "table" and type(isi.Menu) == "string" and tonumber(isi.Mulai) then
				result.Pasok.Tungku[k] = {Menu = isi.Menu, Mulai = math.floor(isi.Mulai)}
			end
		end
		if type(p.Bahan) == "table" then
			result.Pasok.Bahan = {}
			for _, nama in ipairs({"Bumbu", "Teh", "Jeruk", "Gula"}) do
				result.Pasok.Bahan[nama] = math.clamp(math.floor(tonumber(p.Bahan[nama]) or 0), 0, 100000)
			end
		end
	end
	if type(raw.Hari) == "table" then
		result.Hari.Tingkat = math.clamp(math.floor(tonumber(raw.Hari.Tingkat) or 0), 0, 14)
		local k = raw.Hari.Kemarin
		if type(k) == "table" then
			result.Hari.Kemarin = {Dilayani = math.clamp(math.floor(tonumber(k.Dilayani) or 0), 0, 1000),
				Berhasil = k.Berhasil == true, Review = tonumber(k.Review), JumlahUlasan = tonumber(k.JumlahUlasan)}
		end
	end
	result.Tutorial = raw.Tutorial == true
	if type(raw.Langganan) == "table" then
		local jumlah = 0
		for id, c in pairs(raw.Langganan) do
			if type(id) == "string" and #id <= 20 and type(c) == "table" and jumlah < 50 then
				jumlah += 1
				result.Langganan[id] = {Kunjungan = math.clamp(math.floor(tonumber(c.Kunjungan) or 0), 0, 10^6),
					Absen = math.max(0, math.floor(tonumber(c.Absen) or 0)),
					TerakhirDatang = math.max(0, math.floor(tonumber(c.TerakhirDatang) or 0))}
			end
		end
	end
	if type(raw.Upgrades) == "table" then
		for name, def in pairs(DataService.UPGRADES) do
			result.Upgrades[name] = math.clamp(math.floor(tonumber(raw.Upgrades[name]) or 0), 0, def.MaxLevel)
		end
	end
	return result
end

function DataService.XPNeeded(level)
	return math.floor(100 * (math.max(1, level) ^ 1.5))
end

function DataService.UpgradePrice(name, level)
	local def = DataService.UPGRADES[name]
	if not def then return nil end
	return math.floor(def.BasePrice * (1.75 ^ level) + 0.5)
end

local function session(player)
	return sessions[player]
end

function DataService.IsLoaded(player)
	local s = session(player)
	return s ~= nil and s.Loaded == true
end

-- Mengembalikan tabel data hanya bila sudah termuat. Aksi ekonomi WAJIB cek ini.
function DataService.Get(player)
	local s = session(player)
	if not s or not s.Loaded then return nil end
	return s.Data
end

function DataService.OnChanged(callback)
	table.insert(changedCallbacks, callback)
end

local function fireChanged(player)
	for _, callback in ipairs(changedCallbacks) do
		task.spawn(callback, player)
	end
end

local function syncLeaderstats(player)
	local s = session(player)
	if not s or not s.Loaded then return end
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then return end
	local d = s.Data
	local values = {Uang = d.Uang, XP = d.XP, Level = d.Level, Reputasi = d.Reputasi, Rebirth = d.Rebirth}
	for name, value in pairs(values) do
		local object = leaderstats:FindFirstChild(name)
		if object then object.Value = value end
	end
end

local function createLeaderstats(player)
	if player:FindFirstChild("leaderstats") then return end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in ipairs({"Uang", "XP", "Level", "Reputasi", "Rebirth"}) do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Value = name == "Level" and 1 or (name == "Reputasi" and DataService.CONFIG.BASE_REPUTATION or 0)
		value.Parent = leaderstats
	end
	leaderstats.Parent = player
end

function DataService.OwnsPass(player, passName)
	local s = session(player)
	return s ~= nil and s.Passes[passName] == true
end

local function loadPasses(player)
	local s = session(player)
	if not s then return end
	for passName, passId in pairs(DataService.GAMEPASS_IDS) do
		if passId > 0 and s.Passes[passName] ~= true then
			local ok, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
			end)
			-- Jangan timpa true dari pembelian yang terjadi selama yield.
			if player.Parent == Players and sessions[player] == s and s.Passes[passName] ~= true then
				s.Passes[passName] = ok and owned == true
			end
		end
	end
	if player.Parent == Players then fireChanged(player) end
end

function DataService.MarkPassOwned(player, passName)
	local s = session(player)
	if s then
		s.Passes[passName] = true
		fireChanged(player)
	end
end

-- Multiplier uang dari rebirth/upgrade/gamepass. Dipakai reward melayani,
-- passive income, daily, dan bonus level. Harga beli stok TIDAK dikali ini.
function DataService.MoneyMultiplier(player)
	local d = DataService.Get(player)
	if not d then return 1 end
	local multiplier = 1 + d.Rebirth * REBIRTH_BONUS
	if DataService.OwnsPass(player, "DoubleMoney") then multiplier *= 2 end
	if DataService.OwnsPass(player, "VIP") then multiplier *= 1.25 end
	return multiplier
end

function DataService.PassivePerSecond()
	return 0 -- penghasilan pasif dihapus
end

-- Tambah uang (sudah termasuk multiplier bila pemanggil menghitungnya).
-- Hutang stok darurat dilunasi lebih dulu. Mengembalikan jumlah bersih masuk.
function DataService.AddMoney(player, amount)
	local d = DataService.Get(player)
	if not d then return 0 end
	amount = roundMoney(amount)
	if amount <= 0 then return 0 end
	d.TotalEarned = roundMoney(d.TotalEarned + amount)
	if d.HutangStok > 0 then
		local bayar = math.min(d.HutangStok, amount)
		d.HutangStok -= bayar
		amount -= bayar
	end
	d.Uang = math.min(roundMoney(d.Uang + amount), 2^31 - 1)
	syncLeaderstats(player)
	fireChanged(player)
	return amount
end

-- Kurangi uang. false bila data belum termuat atau uang kurang. Atomik di server.
function DataService.SpendMoney(player, amount)
	local d = DataService.Get(player)
	if not d then return false end
	amount = roundMoney(amount)
	if amount <= 0 then return true end
	if d.Uang < amount then return false end
	d.Uang -= amount
	syncLeaderstats(player)
	fireChanged(player)
	return true
end

-- Pengembalian dana: hanya menambah saldo (bukan penghasilan, tidak memotong hutang).
function DataService.Refund(player, amount)
	local d = DataService.Get(player)
	if not d then return false end
	d.Uang = math.min(roundMoney(d.Uang + roundMoney(amount)), 2^31 - 1)
	syncLeaderstats(player)
	fireChanged(player)
	return true
end

-- Stok darurat: catat hutang, dilunasi dari penghasilan berikutnya.
function DataService.AddStockDebt(player, amount)
	local d = DataService.Get(player)
	if not d then return false end
	d.HutangStok = roundMoney(d.HutangStok + roundMoney(amount))
	fireChanged(player)
	return true
end

-- Tambah XP progres; naik level berulang dengan batas aman.
-- Mengembalikan jumlah level yang naik.
function DataService.AddXP(player, amount)
	local d = DataService.Get(player)
	if not d then return 0 end
	amount = math.clamp(math.floor(tonumber(amount) or 0), 0, 10^6)
	if DataService.OwnsPass(player, "DoubleXP") then amount *= 2 end
	d.XP += amount
	local gained = 0
	while d.XP >= DataService.XPNeeded(d.Level) and gained < 100 do
		d.XP -= DataService.XPNeeded(d.Level)
		d.Level += 1
		gained += 1
	end
	syncLeaderstats(player)
	fireChanged(player)
	if gained > 0 then
		DataService.AddMoney(player, roundMoney(20 * d.Level * DataService.MoneyMultiplier(player)))
	end
	return gained
end

function DataService.AddReputation(player, delta)
	local d = DataService.Get(player)
	if not d then return end
	d.Reputasi = math.clamp(d.Reputasi + math.floor(delta or 0), 0, 100000)
	syncLeaderstats(player)
	fireChanged(player)
end

function DataService.BuyUpgrade(player, name)
	local d = DataService.Get(player)
	if not d or type(name) ~= "string" then return false, "Data belum siap." end
	local def = DataService.UPGRADES[name]
	if not def then return false, "Upgrade tidak valid." end
	if DataService.SEGERA_HADIR[name] then return false, def.Display .. " segera hadir." end
	local level = d.Upgrades[name] or 0
	if level >= def.MaxLevel then return false, def.Display .. " sudah level maksimum." end
	local price = DataService.UpgradePrice(name, level)
	if not DataService.SpendMoney(player, price) then
		return false, "Uang belum cukup. Butuh Rp" .. price
	end
	d.Upgrades[name] = level + 1
	fireChanged(player)
	return true, def.Display .. " naik ke level " .. (level + 1) .. "!"
end

function DataService.Rebirth(player)
	local d = DataService.Get(player)
	if not d then return false, "Data belum siap." end
	if d.Level < DataService.CONFIG.REBIRTH_LEVEL then
		return false, "Rebirth membutuhkan Level " .. DataService.CONFIG.REBIRTH_LEVEL .. "."
	end
	d.Uang = DataService.CONFIG.STARTING_MONEY
	d.XP = 0
	d.Level = 1
	d.Upgrades = defaultUpgrades()
	d.Rebirth += 1
	-- Reputasi dan HutangStok dipertahankan.
	syncLeaderstats(player)
	fireChanged(player)
	return true, "Rebirth berhasil! Penghasilan permanen +25%."
end

local function dailyReward(player, data)
	return roundMoney((20 + data.Level * 10) * DataService.MoneyMultiplier(player))
end

function DataService.ClaimDaily(player)
	local d = DataService.Get(player)
	if not d then return false, "Data belum siap." end
	local now = os.time()
	local elapsed = now - d.LastDaily
	if elapsed < DataService.CONFIG.DAILY_COOLDOWN then
		local remaining = DataService.CONFIG.DAILY_COOLDOWN - elapsed
		return false, string.format("Bonus harian tersedia dalam %dj %dm.",
			math.floor(remaining / 3600), math.ceil((remaining % 3600) / 60))
	end
	d.LastDaily = now
	local reward = dailyReward(player, d)
	DataService.AddMoney(player, reward)
	return true, "Bonus harian diklaim: Rp" .. reward .. "!"
end

function DataService.BuildState(player)
	local d = DataService.Get(player)
	if not d then return nil end
	local catalog = {}
	for _, name in ipairs(DataService.UPGRADE_ORDER) do
		local def = DataService.UPGRADES[name]
		local level = d.Upgrades[name] or 0
		table.insert(catalog, {
			Name = name, Display = def.Display, Level = level, MaxLevel = def.MaxLevel,
			Price = level < def.MaxLevel and DataService.UpgradePrice(name, level) or 0,
			Effect = def.Effect,
			Segera = DataService.SEGERA_HADIR[name] == true,
		})
	end
	local passes = {}
	for name, id in pairs(DataService.GAMEPASS_IDS) do
		passes[name] = {Id = id, Display = DataService.GAMEPASS_NAMES[name], Owned = DataService.OwnsPass(player, name)}
	end
	return {
		Uang = d.Uang, XP = d.XP, XPNeeded = DataService.XPNeeded(d.Level),
		Level = d.Level, Rebirth = d.Rebirth, Reputasi = d.Reputasi,
		HutangStok = d.HutangStok, TotalEarned = d.TotalEarned,
		Upgrades = table.clone(d.Upgrades), UpgradeCatalog = catalog, Gamepasses = passes,
		DailyRemaining = math.max(0, DataService.CONFIG.DAILY_COOLDOWN - (os.time() - d.LastDaily)),
		DailyReward = dailyReward(player, d),
		LastDailyAt = d.LastDaily,
		RebirthRequirement = DataService.CONFIG.REBIRTH_LEVEL,
		RebirthBonus = d.Rebirth * REBIRTH_BONUS,
		NextRebirthBonus = (d.Rebirth + 1) * REBIRTH_BONUS,
		PassivePerSecond = DataService.PassivePerSecond(player),
		CurrentMenu = "Melayani FPS di etalase",
	}
end

local function snapshot(d)
	return {
		Uang = d.Uang, XP = d.XP, Level = d.Level, Rebirth = d.Rebirth,
		Reputasi = d.Reputasi, Upgrades = table.clone(d.Upgrades),
		TotalEarned = d.TotalEarned, LastDaily = d.LastDaily, HutangStok = d.HutangStok,
		Pasok = d.Pasok, Hari = d.Hari, Langganan = d.Langganan, Tutorial = d.Tutorial,
		Perabot = d.Perabot, TataLetak = d.TataLetak, HargaJual = d.HargaJual, HariPasar = d.HariPasar,
	}
end

-- Save hanya untuk sesi yang load-nya sukses. Sesi gagal load tidak pernah
-- menimpa data asli dengan nilai default.
function DataService.Save(player)
	local s = session(player)
	if not s or not s.Loaded or not dataStore then return false end
	local data = snapshot(s.Data)
	local ok, err = pcall(function()
		dataStore:UpdateAsync("Player_" .. player.UserId, function() return data end)
	end)
	if not ok then warn("[DataService] Gagal menyimpan " .. player.Name .. ": " .. tostring(err)) end
	return ok
end

local function loadSession(player, s)
	player:SetAttribute("DataLoadFailed", false)
	local loadedData = localPlaytest and sanitize(nil) or nil
	for attempt = 1, localPlaytest and 0 or DataService.CONFIG.LOAD_RETRIES do
		if player.Parent ~= Players or sessions[player] ~= s then return end
		local ok, result = pcall(function()
			return dataStore:GetAsync("Player_" .. player.UserId)
		end)
		if ok then
			loadedData = sanitize(result)
			break
		end
		warn("[DataService] Load gagal (" .. attempt .. ") " .. player.Name .. ": " .. tostring(result))
		if attempt < DataService.CONFIG.LOAD_RETRIES then task.wait(2 ^ attempt) end
	end

	if player.Parent ~= Players or sessions[player] ~= s then return end
	if not loadedData then
		-- Jangan membuka ekonomi atau menyimpan saldo default selama load gagal.
		s.RetryAt = os.clock() + 10
		player:SetAttribute("DataLoadFailed", true)
		warn("[DataService] Gagal memuat " .. player.Name .. " di PlaceId " .. game.PlaceId .. ". Coba lagi lewat kasir.")
		return
	end
	s.Data = loadedData
	s.Loaded = true
	player:SetAttribute("DataLoaded", true)
	syncLeaderstats(player)
	fireChanged(player)
	task.spawn(loadPasses, player)
end

local function setupPlayer(player)
	if sessions[player] or player.Parent ~= Players then return end
	local s = {Loaded = false, Passes = {}}
	sessions[player] = s
	player:SetAttribute("DataLoaded", false)
	createLeaderstats(player)
	loadSession(player, s)
end

-- Hanya sesi gagal yang bisa diulang. Hapus izin sebelum GetAsync bisa yield.
function DataService.RetryLoad(player)
	local s = session(player)
	if not s or s.Loaded or not s.RetryAt then return nil end
	local remaining = s.RetryAt - os.clock()
	if remaining > 0 then return math.ceil(remaining) end
	s.RetryAt = nil
	task.spawn(loadSession, player, s)
	return 0
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(setupPlayer, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(setupPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	DataService.Save(player)
	sessions[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(DataService.CONFIG.AUTOSAVE_INTERVAL)
		for player in pairs(sessions) do
			if player.Parent == Players then task.spawn(DataService.Save, player) end
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for player, s in pairs(sessions) do
		if s.Loaded then
			pending += 1
			task.spawn(function()
				DataService.Save(player)
				pending -= 1
			end)
		end
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do task.wait(0.1) end
end)

return DataService
