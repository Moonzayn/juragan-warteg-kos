--[[
PENEMPATAN: ServerScriptService/JuraganServer.server.lua
v2 ramping: upgrade, passive income karyawan/kos, rebirth, daily, gamepass.
TIDAK ada serve manual dan TIDAK ada pelanggan Part. Pelanggan hanya NPC
MelayaniServer (FPS). Semua ekonomi lewat DataService.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService:WaitForChild("DataService", 10))

local remote = ReplicatedStorage:FindFirstChild("JuraganRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "JuraganRemote"
	remote.Parent = ReplicatedStorage
end

-- Rate limit per aksi, bukan satu timestamp bersama.
local RATE_LIMITS = {
	RequestState = 0.5,
	BuyUpgrade = 0.25,
	Rebirth = 1,
	ClaimDaily = 1,
}
local lastRequest = {} -- [player][action] = os.clock()

local function rateLimited(player, action)
	local limit = RATE_LIMITS[action]
	if not limit then return true end -- aksi tak dikenal ditolak
	lastRequest[player] = lastRequest[player] or {}
	local now = os.clock()
	if now - (lastRequest[player][action] or 0) < limit then return true end
	lastRequest[player][action] = now
	return false
end

local function sendState(player)
	if player.Parent ~= Players then return end
	local state = DataService.BuildState(player)
	if state then remote:FireClient(player, "State", state) end
end

local function notify(player, message, success)
	if player.Parent == Players then
		remote:FireClient(player, "Notify", message, success == true)
	end
end

-- State dikirim saat data berubah, tapi passive income tiap detik
-- tidak perlu broadcast penuh: throttle per pemain.
local lastStateSent = {}
local tertunda = {} -- perubahan yang datang < 1 dtk dikirim menyusul, tidak dibuang
DataService.OnChanged(function(player)
	local sisa = 1 - (os.clock() - (lastStateSent[player] or 0))
	if sisa <= 0 then
		lastStateSent[player] = os.clock()
		sendState(player)
	elseif not tertunda[player] then
		tertunda[player] = true
		task.delay(sisa, function()
			tertunda[player] = nil
			lastStateSent[player] = os.clock()
			sendState(player)
		end)
	end
end)

remote.OnServerEvent:Connect(function(player, action, argument)
	if type(action) ~= "string" then return end
	if not RATE_LIMITS[action] then return end -- termasuk "Serve" lama: ditolak
	if rateLimited(player, action) then return end
	if not DataService.IsLoaded(player) then
		if action ~= "RequestState" then notify(player, "Data belum siap, coba lagi sebentar.", false) end
		return
	end

	if action == "RequestState" then
		lastStateSent[player] = os.clock()
		sendState(player)
	elseif action == "BuyUpgrade" then
		if type(argument) ~= "string" or #argument > 32 then return end
		local ok, message = DataService.BuyUpgrade(player, argument)
		notify(player, message, ok)
		sendState(player)
	elseif action == "Rebirth" then
		local ok, message = DataService.Rebirth(player)
		notify(player, message, ok)
		sendState(player)
	elseif action == "ClaimDaily" then
		local ok, message = DataService.ClaimDaily(player)
		notify(player, message, ok)
		sendState(player)
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
	if not wasPurchased then return end
	for name, configuredId in pairs(DataService.GAMEPASS_IDS) do
		if configuredId > 0 and configuredId == gamePassId then
			DataService.MarkPassOwned(player, name)
			notify(player, DataService.GAMEPASS_NAMES[name] .. " berhasil dimiliki!", true)
			sendState(player)
			break
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
	lastStateSent[player] = nil
end)

-- Passive income karyawan + sewa kos. Tidak ada pelanggan di sini.
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			if DataService.IsLoaded(player) then
				local income = DataService.PassivePerSecond(player)
				if income > 0 then DataService.AddMoney(player, income) end
			end
		end
	end
end)
