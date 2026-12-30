--[[
PENEMPATAN: ServerScriptService/PerabotServer (Script)
Toko perabot: beli lewat HP, diantar mobil, diturunkan sebagai kardus berlabel.
Pemain membuka kardus lalu memilih sendiri tempatnya (TataLetakServer). Harga,
saldo, kepemilikan, dan waktu antar ditentukan server.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService:WaitForChild("DataService"))
local Kendaraan = require(ServerScriptService:WaitForChild("Kendaraan"))
local buatModel = require(ServerScriptService:WaitForChild("ModelPerabot"))
local P = require(ReplicatedStorage:WaitForChild("KatalogPerabot"))

local folder = Instance.new("Folder")
folder.Name = "PerabotRemotes"
local Aksi = Instance.new("RemoteFunction") Aksi.Name, Aksi.Parent = "Aksi", folder
local Kabar = Instance.new("RemoteEvent") Kabar.Name, Kabar.Parent = "Kabar", folder
folder.Parent = ReplicatedStorage

-- Pratinjau untuk client (ViewportFrame).
local pratinjau = Instance.new("Folder")
pratinjau.Name = "PratinjauPerabot"
for _, b in P.DAFTAR do buatModel(b).Parent = pratinjau end
pratinjau.Parent = ReplicatedStorage

-- ===== Beli =====
local function keadaan(player)
	local d = DataService.Get(player)
	if not d then return nil end
	local sekarang, barang = os.time(), {}
	for _, b in P.DAFTAR do
		local tiba = d.Perabot[b.Id]
		barang[b.Id] = {
			Status = tiba == nil and "Jual" or (tiba > sekarang and "Diantar" or (d.TataLetak[b.Id] and "Terpasang" or "Kardus")),
			Sisa = tiba and math.max(0, tiba - sekarang) or 0,
		}
	end
	return {Barang = barang, Uang = d.Uang, Utang = d.HutangStok}
end

local terakhir = {}
Aksi.OnServerInvoke = function(player, aksi, id)
	if aksi == "keadaan" then return keadaan(player) end
	if aksi ~= "beli" then return false, "Aksi tidak dikenal." end
	if os.clock() - (terakhir[player] or 0) < 0.5 then return false, "Terlalu cepat." end
	terakhir[player] = os.clock()
	local b = type(id) == "string" and P.PerId[id]
	local d = DataService.Get(player)
	if not b or not d or not DataService.IsLoaded(player) then return false, "Barang belum bisa dibeli." end
	if d.Perabot[b.Id] then return false, "Barang ini sudah kamu beli." end
	if d.HutangStok > 0 then return false, "Lunasi utang Rp" .. d.HutangStok .. " dulu." end
	if d.Uang < b.Harga then return false, "Kurang Rp" .. (b.Harga - d.Uang) .. "." end
	if not DataService.SpendMoney(player, b.Harga) then return false, "Pembayaran gagal." end
	d.Perabot[b.Id] = os.time() + P.DETIK_ANTAR
	task.spawn(DataService.Save, player)
	return true, b.Nama .. " dibeli. Diantar " .. P.DETIK_ANTAR .. " detik lagi."
end

-- ===== Antar: mobil datang, kardus diturunkan di depan warung =====
local wadah = Instance.new("Folder")
wadah.Name, wadah.Parent = "KardusPerabot", workspace
local mengantar = false
local TITIK_TURUN_X = -16

local function buatKardus(player, b, nomor)
	local sisi = math.clamp(math.max(b.Ukuran.X, b.Ukuran.Y, b.Ukuran.Z) * 0.5, 1.4, 2.4)
	local di = Vector3.new(TITIK_TURUN_X + ((nomor - 1) % 5) * 2.8, 0, 13 + math.floor((nomor - 1) / 5) * 2.8)
	local p = Kendaraan.bagian(wadah, b.Id, Vector3.new(sisi, sisi, sisi), CFrame.new(di + Vector3.new(0, sisi / 2, 0)),
		Color3.fromRGB(181, 132, 78), Enum.Material.Cardboard)
	p.CanQuery = true
	Kendaraan.tulisan(p, Enum.NormalId.Back, "📦\n" .. b.Nama, Color3.fromRGB(56, 32, 14))
	Kendaraan.tulisan(p, Enum.NormalId.Front, "📦\n" .. b.Nama, Color3.fromRGB(56, 32, 14))
	local bb = Instance.new("BillboardGui")
	bb.Name, bb.Size, bb.StudsOffsetWorldSpace = "Nama", UDim2.fromOffset(170, 26), Vector3.new(0, sisi / 2 + 0.8, 0)
	bb.MaxDistance, bb.LightInfluence = 28, 0
	if nomor % 2 == 0 then bb.StudsOffsetWorldSpace += Vector3.new(0, 1.3, 0) end -- label bersebelahan tidak bertumpuk
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundColor3, l.TextColor3 = UDim2.fromScale(1, 1), Color3.fromRGB(255, 247, 230), Color3.fromRGB(43, 27, 16)
	l.Text, l.Font, l.TextSize = "📦 " .. b.Nama, Enum.Font.GothamBold, 14
	l.Parent = bb
	bb.Parent = p
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = b.Nama, "Buka Kardus & Pasang"
	prompt.HoldDuration, prompt.MaxActivationDistance = 0.5, 7
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.Parent = p
	prompt.Triggered:Connect(function(siapa)
		if siapa == player then Kabar:FireClient(player, {Pasang = b.Id}) end
	end)
end

local function antar(player, daftar)
	mengantar = true
	local mobil = Kendaraan.mobil()
	Kendaraan.taruh(mobil, Kendaraan.AWAL_X)
	mobil.Parent = workspace
	Kendaraan.jalan(mobil, Kendaraan.AWAL_X, TITIK_TURUN_X + 3, 3.5)
	local d = player.Parent and DataService.Get(player)
	if d then
		local nomor = #wadah:GetChildren()
		for _, b in daftar do
			if not d.TataLetak[b.Id] and not wadah:FindFirstChild(b.Id) then
				task.wait(0.6)
				nomor += 1
				buatKardus(player, b, nomor)
			end
		end
		Kabar:FireClient(player, "Mobil Lapak Perabot sudah datang. Buka kardus di depan warung untuk memasang.")
	end
	task.wait(1)
	Kendaraan.jalan(mobil, TITIK_TURUN_X + 3, Kendaraan.AKHIR_X, 3)
	mobil:Destroy()
	mengantar = false
end

task.spawn(function()
	while true do
		for _, player in Players:GetPlayers() do
			local d = DataService.IsLoaded(player) and DataService.Get(player)
			if d then
				local daftar = {}
				for _, b in P.DAFTAR do
					local tiba, kardus = d.Perabot[b.Id], wadah:FindFirstChild(b.Id)
					if d.TataLetak[b.Id] then
						if kardus then kardus:Destroy() end
					elseif tiba and tiba <= os.time() and not kardus then
						table.insert(daftar, b)
					end
				end
				if #daftar > 0 and not mengantar then task.spawn(antar, player, daftar) end
			end
		end
		task.wait(1)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	terakhir[player] = nil
	wadah:ClearAllChildren()
end)
