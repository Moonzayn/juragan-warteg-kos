--[[
PENEMPATAN: ServerScriptService/PasokServer (Script)
Pasok W: pesanan stok dengan kurir, dan ulasan warteg. Semua harga, saldo, waktu
kirim, stok, dan ulasan ditentukan di sini; client hanya mengirim niat.
Membayar membuat pesanan, BUKAN menambah stok. Stok bertambah saat pemain
menerima paket dari kurir.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local DataService = require(ServerScriptService:WaitForChild("DataService"))
local Ulasan = require(ServerScriptService:WaitForChild("Ulasan"))
local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))
local stokWarteg = ServerScriptService:WaitForChild("StokWarteg", 30)
local kejadian = ServerScriptService:WaitForChild("KejadianPelanggan", 30)
if not stokWarteg or not kejadian then warn("[PasokServer] MelayaniServer belum siap; Pasok W mati."); return end

local folder = Instance.new("Folder")
folder.Name = "PasokRemotes"
local function buat(kelas, nama)
	local o = Instance.new(kelas) o.Name = nama o.Parent = folder return o
end
local Aksi = buat("RemoteFunction", "Aksi") -- ("keadaan"|"pesan"|"batal"|"hp", ...)
local Kabar = buat("RemoteEvent", "Kabar")
folder.Parent = ReplicatedStorage

local terakhir = {} -- [player] = {pesan=clock, terima=clock, tx={[idTx]=true}}
local function sesi(player)
	terakhir[player] = terakhir[player] or {tx = {}}
	return terakhir[player]
end

local function pasokData(player)
	local d = DataService.Get(player)
	if not d then return nil end
	d.Pasok = d.Pasok or {Pesanan = {}, Ulasan = {}, Jumlah = {0, 0, 0, 0, 0}}
	d.Pasok.Bahan = d.Pasok.Bahan or table.clone(K.BAHAN_AWAL)
	return d.Pasok, d
end

local function aktif(p)
	local n = 0
	for _, o in p.Pesanan do
		if o.Status == "Dikemas" or o.Status == "Berangkat" or o.Status == "Sampai" then n += 1 end
	end
	return n
end

local function terapkanRating(player, p)
	local rating = Ulasan.rating(p.Ulasan)
	local jeda, tip = Ulasan.efek(rating)
	player:SetAttribute("RatingWarteg", rating)
	player:SetAttribute("PengaliJeda", jeda)
	player:SetAttribute("PengaliTip", tip)
	return rating
end

local function keadaan(player)
	local p, d = pasokData(player)
	if not p then return nil end
	local sekarang = os.time()
	local pesanan = {}
	for _, o in p.Pesanan do
		table.insert(pesanan, {Id = o.Id, Pemasok = o.Pemasok, Item = o.Item, Total = o.Total, Status = o.Status,
			Sisa = math.max(0, o.Tiba - sekarang), Lama = o.Tiba - o.Bayar,
			BisaBatal = o.Status == "Dikemas" and sekarang - o.Bayar < K.BATAL_DETIK})
	end
	return {Uang = d.Uang, Pesanan = pesanan, Stok = stokWarteg:Invoke("baca"), Bahan = p.Bahan,
		Ulasan = p.Ulasan, Jumlah = p.Jumlah, Rating = terapkanRating(player, p), Aktif = aktif(p)}
end

local function kirim(player, pesan, jenis)
	if player.Parent then Kabar:FireClient(player, keadaan(player), pesan, jenis) end
end

-- ===== Checkout =====
local function pesan(player, keranjang, idPemasok, idTx)
	local p, d = pasokData(player)
	if not p then return false, "Data belum termuat." end
	local s = sesi(player)
	if type(idTx) ~= "string" or #idTx > 60 then return false, "Pesanan tidak sah." end
	if s.tx[idTx] then return false, "Pesanan ini sudah diproses." end
	if s.pesan and os.clock() - s.pesan < 2 then return false, "Tunggu sebentar." end
	s.pesan = os.clock()
	local hasil, alasan = K.hitung(keranjang, idPemasok)
	if not hasil then return false, alasan end
	if aktif(p) >= K.MAKS_AKTIF then return false, "Maksimal " .. K.MAKS_AKTIF .. " pesanan aktif." end

	local hutang = false
	if d.Uang < hasil.Total then
		-- Jalan keluar dari buntu: tidak punya uang dan lauk hampir habis total.
		local sisa = 0
		for _, s2 in pairs(stokWarteg:Invoke("baca")) do sisa += s2.Sisa end
		local satu = hasil.Baris[1]
		local darurat = aktif(p) == 0 and sisa < 10 and #hasil.Baris == 1 and satu.Jumlah == 1
		if not darurat then return false, "Kurang Rp" .. (hasil.Total - d.Uang) .. "." end
		if not DataService.AddStockDebt(player, hasil.Total) then return false, "Gagal." end
		hutang = true
	elseif not DataService.SpendMoney(player, hasil.Total) then
		return false, "Pembayaran gagal."
	end
	s.tx[idTx] = true
	player:SetAttribute("BelanjaPasok", (player:GetAttribute("BelanjaPasok") or 0) + hasil.Total) -- ringkasan hari
	local sekarang = os.time()
	local salinan = {}
	for id, n in pairs(keranjang) do salinan[id] = n end
	table.insert(p.Pesanan, 1, {Id = HttpService:GenerateGUID(false), Tx = idTx, Pemasok = idPemasok, Item = salinan,
		Total = hasil.Total, Bayar = sekarang, Tiba = sekarang + hasil.Detik, Status = "Dikemas", Hutang = hutang})
	while #p.Pesanan > 12 do table.remove(p.Pesanan) end
	task.spawn(DataService.Save, player)
	kirim(player, hutang and "Pesanan darurat dibuat (hutang)." or "Dibayar. Stok bertambah setelah paket diterima.", "Sukses")
	return true
end

local function batal(player, id)
	local p = pasokData(player)
	if not p then return false, "Data belum termuat." end
	for _, o in p.Pesanan do
		if o.Id == id then
			if o.Status ~= "Dikemas" or os.time() - o.Bayar >= K.BATAL_DETIK then
				return false, "Sudah tidak bisa dibatalkan."
			end
			o.Status = "Batal" -- status diubah dulu supaya refund hanya sekali
			if o.Hutang then
				local d = DataService.Get(player)
				d.HutangStok = math.max(0, d.HutangStok - o.Total)
			else
				DataService.Refund(player, o.Total)
				player:SetAttribute("BelanjaPasok", math.max(0, (player:GetAttribute("BelanjaPasok") or 0) - o.Total))
			end
			task.spawn(DataService.Save, player)
			kirim(player, "Pesanan dibatalkan, uang kembali Rp" .. o.Total .. ".", "Info")
			return true
		end
	end
	return false, "Pesanan tidak ditemukan."
end

-- ===== Kurir di pintu servis =====
local kurir = {} -- [player] = Model
local function titikKurir()
	local titik = workspace:FindFirstChild("WartegPoints")
	local p = titik and titik:FindFirstChild("PintuKurir")
	if p then return p.CFrame end
	local zona = titik and titik:FindFirstChild("ZoneMelayani")
	-- Pintu servis belakang, jauh dari etalase dan meja kasir.
	return zona and CFrame.new(zona.Position.X - 9.2, 0, zona.Position.Z - 2.5) * CFrame.Angles(0, -math.pi / 2, 0) or CFrame.new(0, 0, 0)
end

local terima -- diisi di bawah
local function buatKurir(player)
	local npc = ServerStorage:FindFirstChild("NPCVariants")
	local contoh = npc and npc:FindFirstChild("NPC07")
	if not contoh then return nil end
	local model = contoh:Clone()
	model.Name = "KurirPasok"
	local lantai = titikKurir()
	local kotak, ukuran = model:GetBoundingBox()
	model:PivotTo(lantai + Vector3.new(0, model:GetPivot().Position.Y - (kotak.Position.Y - ukuran.Y / 2), 0))
	for _, b in model:GetDescendants() do
		if b:IsA("BasePart") then b.Anchored, b.CanCollide, b.CanQuery = true, false, false end
	end
	local paket = Instance.new("Part")
	paket.Name, paket.Size = "PaketKurir", Vector3.new(1.6, 1.2, 1.2)
	paket.Color, paket.Material = Color3.fromRGB(176, 122, 70), Enum.Material.Cardboard
	paket.Anchored, paket.CanCollide = true, false
	paket.CFrame = lantai * CFrame.new(1.4, 0.6, 0)
	paket.Parent = model
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Kurir Pasok W", "Terima Barang"
	prompt.HoldDuration, prompt.MaxActivationDistance = 1, 6
	prompt.RequiresLineOfSight = false
	-- Bukan E: "Mulai Melayani" (E) terjangkau dari sini dan akan merebut tombolnya.
	prompt.KeyboardKeyCode = Enum.KeyCode.R
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Parent = paket
	prompt.Triggered:Connect(function(siapa) if siapa == player then terima(player) end end)
	model.Parent = workspace
	return model
end

local function aturKurir(player, p)
	local ada = false
	for _, o in p.Pesanan do if o.Status == "Sampai" then ada = true break end end
	local model = kurir[player]
	if ada and (not model or not model.Parent) then
		kurir[player] = buatKurir(player)
		if not kurir[player] then -- kurir tidak bisa dibuat: kembalikan pembayaran sekali
			for _, o in p.Pesanan do
				if o.Status == "Sampai" then
					o.Status = "Gagal"
					if not o.Hutang then DataService.Refund(player, o.Total) end
					kirim(player, "Pengiriman gagal, uang dikembalikan.", "Gagal")
				end
			end
		end
	elseif not ada and model then
		model:Destroy()
		kurir[player] = nil
	end
end

function terima(player)
	local p = pasokData(player)
	if not p then return end
	local s = sesi(player)
	if s.terima and os.clock() - s.terima < 1 then return end
	s.terima = os.clock()
	for i = #p.Pesanan, 1, -1 do -- yang paling lama dulu
		local o = p.Pesanan[i]
		if o.Status == "Sampai" then
			o.Status = "Diterima" -- diubah sebelum stok ditambah: tidak bisa diterima dua kali
			local lauk, bahan = K.isi(o.Item)
			stokWarteg:Invoke("tambah", lauk)
			for nama, n in pairs(bahan) do p.Bahan[nama] = (p.Bahan[nama] or 0) + n end
			local ringkas = {}
			for id, n in pairs(o.Item) do table.insert(ringkas, K.PerId[id].Nama .. " ×" .. n) end
			task.spawn(DataService.Save, player)
			kirim(player, "Diterima: " .. table.concat(ringkas, ", "), "Sukses")
			break
		end
	end
	aturKurir(player, p)
end

-- Status pesanan berjalan mengikuti waktu server.
task.spawn(function()
	while true do
		task.wait(1)
		local sekarang = os.time()
		for _, player in Players:GetPlayers() do
			local p = pasokData(player)
			if p then
				for _, o in p.Pesanan do
					local lama = o.Status
					if (o.Status == "Dikemas" or o.Status == "Berangkat") and sekarang >= o.Tiba then
						o.Status = "Sampai"
					elseif o.Status == "Dikemas" and sekarang - o.Bayar >= math.max(K.BATAL_DETIK, (o.Tiba - o.Bayar) * 0.25) then
						o.Status = "Berangkat"
					end
					if o.Status ~= lama then
						kirim(player, o.Status == "Sampai" and "Kurir sampai di pintu servis!" or "Kurir berangkat.",
							o.Status == "Sampai" and "Sampai" or "Info")
					end
				end
				aturKurir(player, p)
			end
		end
	end
end)

-- ===== Ulasan =====
kejadian.Event:Connect(function(player, k)
	local p = player and pasokData(player)
	if not p then return end
	local buruk = k.Pergi or k.Salah > 0 or k.Kurang > 0 or k.Habis or k.LambatKasir or k.MejaKotor
	if not buruk and math.random() < 0.5 then return end -- tidak semua pelanggan puas menulis
	local u = Ulasan.buat(k)
	u.Waktu = os.time()
	table.insert(p.Ulasan, 1, u)
	while #p.Ulasan > 30 do table.remove(p.Ulasan) end
	p.Jumlah[u.Bintang] = (p.Jumlah[u.Bintang] or 0) + 1
	terapkanRating(player, p)
	if u.Bintang == 1 then
		kirim(player, "Ulasan ★1: " .. (Ulasan.LABEL[u.Sebab] or "pelayanan"), "Gagal")
	end
end)

-- ===== Prop HP di tangan (kosmetik) =====
local function aturHP(player, buka)
	local karakter = player.Character
	if not karakter then return end
	local lama = karakter:FindFirstChild("HPPasok")
	if lama then lama:Destroy() end
	if not buka then return end
	local aset = ServerStorage:FindFirstChild("AsetWarteg3D2")
	local contoh = aset and aset:FindFirstChild("HP_Prop")
	local tangan = karakter:FindFirstChild("LeftHand") or karakter:FindFirstChild("Left Arm")
	if not contoh or not tangan then return end
	local hp = contoh:Clone()
	hp.Name, hp.Anchored, hp.CanCollide, hp.CanQuery, hp.CanTouch, hp.Massless = "HPPasok", false, false, false, false, true
	hp.CFrame = tangan.CFrame * CFrame.new(0, -0.2, -0.25)
	local las = Instance.new("WeldConstraint")
	las.Part0, las.Part1 = tangan, hp
	las.Parent = hp
	hp.Parent = karakter
end

Aksi.OnServerInvoke = function(player, aksi, a, b, c)
	if aksi == "keadaan" then return keadaan(player) end
	if aksi == "pesan" then return pesan(player, a, b, c) end
	if aksi == "batal" then return batal(player, a) end
	if aksi == "hp" then aturHP(player, a == true) return true end
	return false, "Aksi tidak dikenal."
end

Players.PlayerRemoving:Connect(function(player)
	if kurir[player] then kurir[player]:Destroy() end
	kurir[player], terakhir[player] = nil, nil
end)

-- Rating tersimpan langsung berpengaruh begitu data termuat.
local function awali(player)
	task.spawn(function()
		while player.Parent and not DataService.IsLoaded(player) do task.wait(1) end
		local p = player.Parent and pasokData(player)
		if p then terapkanRating(player, p) end
	end)
end
Players.PlayerAdded:Connect(awali)
for _, player in Players:GetPlayers() do awali(player) end
