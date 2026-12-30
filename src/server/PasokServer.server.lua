--[[
PENEMPATAN: ServerScriptService/PasokServer (Script)
Pasok W: pesanan stok dengan kurir, dan ulasan warteg. Semua harga, saldo, waktu
kirim, stok, masakan, dan ulasan ditentukan di sini; client hanya mengirim niat.
Membayar membuat pesanan, BUKAN menambah stok. Paket dari kurir berisi bahan
mentah; stok lauk bertambah saat masakan matang diangkat dari tungku.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local DataService = require(ServerScriptService:WaitForChild("DataService"))
local Ulasan = require(ServerScriptService:WaitForChild("Ulasan"))
local Dapur = require(ServerScriptService:WaitForChild("Dapur"))
local Langganan = require(ServerScriptService:WaitForChild("Langganan"))
local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))
local Perabot = require(ReplicatedStorage:WaitForChild("KatalogPerabot"))
local stokWarteg = ServerScriptService:WaitForChild("StokWarteg", 30)
local kejadian = ServerScriptService:WaitForChild("KejadianPelanggan", 30)
if not stokWarteg or not kejadian then warn("[PasokServer] MelayaniServer belum siap; Pasok W mati."); return end

local folder = Instance.new("Folder")
folder.Name = "PasokRemotes"
local function buat(kelas, nama)
	local o = Instance.new(kelas) o.Name = nama o.Parent = folder return o
end
local Aksi = buat("RemoteFunction", "Aksi") -- ("keadaan"|"pesan"|"batal"|"terima"|"masak"|"angkat"|"hp", ...)
local Kabar = buat("RemoteEvent", "Kabar")
folder.Parent = ReplicatedStorage

local terakhir = {} -- [player] = {pesan=clock, terima=clock, tx={[idTx]=true}}
local dapurSiap = {} -- [player] = true setelah sisa masakan sesi lalu dikembalikan
local function sesi(player)
	terakhir[player] = terakhir[player] or {tx = {}}
	return terakhir[player]
end

local function pasokData(player)
	local d = DataService.Get(player)
	if not d then return nil end
	d.Pasok = d.Pasok or {Pesanan = {}, Ulasan = {}, Jumlah = {0, 0, 0, 0, 0}}
	d.Pasok.Bahan = d.Pasok.Bahan or table.clone(K.BAHAN_AWAL)
	Dapur.siapkan(d.Pasok)
	-- Data sementara (belum termuat) tidak boleh dipakai untuk mengembalikan bahan.
	if not dapurSiap[player] and DataService.IsLoaded(player) then
		dapurSiap[player] = true
		Dapur.kembalikan(d.Pasok)
	end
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

local Harga = require(ServerScriptService:WaitForChild("HargaWarung"))

-- Harga jual tiap menu yang sudah terbuka, dan kabar bahan yang naik/turun.
local function daftarHarga(d)
	local daftar, kabar = {}, {}
	for _, m in Harga.DAFTAR do
		if d.Level >= m.Level then
			local bawah, atas = Harga.batas(m.Id)
			local modal = Harga.modalPerPorsi(m.Id, d.HariPasar)
			local wajar = Harga.wajar(m.Id, d.HariPasar)
			table.insert(daftar, {Id = m.Id, Nama = m.Nama, Harga = Harga.harga(d, m.Id), Min = bawah, Max = atas,
				Wajar = math.floor(wajar + 0.5), Modal = modal and math.max(1, math.floor(modal + 0.5)),
				Tingkat = Harga.reaksi(Harga.rasio(d, {m.Id}, d.HariPasar)).Tingkat,
				-- Harga tertinggi tiap tingkat (sama dengan batas di HargaWarung.reaksi), untuk tampilan HP.
				Ambang = {Murah = math.floor(wajar * 0.9 + 1e-6), Wajar = math.floor(wajar * 1.15 + 1e-6),
					Mahal = math.floor(wajar * 1.35 + 1e-6)},
				Tren = wajar > m.Dasar * 1.02 and 1 or (wajar < m.Dasar * 0.98 and -1 or 0),
				Minuman = modal == nil}) -- minuman tidak punya resep masak
		end
	end
	local pasar = K.pasar(d.HariPasar)
	for _, b in K.BAHAN do
		local f = pasar[b.Id]
		if f then
			local persen = math.floor(math.abs(f - 1) * 100 + 0.5)
			table.insert(kabar, {Id = b.Id, Nama = b.Nama, Persen = f > 1 and persen or -persen})
		end
	end
	return daftar, kabar
end

local function keadaan(player)
	local p, d = pasokData(player)
	if not p then return nil end
	local sekarang = os.time()
	local pesanan = {}
	for _, o in p.Pesanan do
		table.insert(pesanan, {Id = o.Id, Pemasok = o.Pemasok, Item = o.Item, Total = o.Total, Status = o.Status,
			Sisa = math.max(0, o.Tiba - sekarang), Lama = o.Tiba - o.Bayar, Bayar = o.Bayar, Tiba = o.Tiba,
			BisaBatal = o.Status == "Dikemas" and sekarang - o.Bayar < K.BATAL_DETIK})
	end
	local stok = stokWarteg:Invoke("baca")
	local harga, kabarPasar = daftarHarga(d)
	return {Uang = d.Uang, Pesanan = pesanan, Stok = stok, Bahan = p.Bahan,
		Harga = harga, KabarPasar = kabarPasar, Hari = d.HariPasar,
		Langganan = Langganan.Buku(d, stok, d.Level, sekarang),
		Ulasan = p.Ulasan, Jumlah = p.Jumlah, Rating = terapkanRating(player, p), Aktif = aktif(p),
		Mentah = p.Mentah, Tungku = p.Tungku, Sekarang = sekarang, Level = d.Level}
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
	local hasil, alasan = K.hitung(keranjang, idPemasok, d.HariPasar)
	if not hasil then return false, alasan end
	if aktif(p) >= K.MAKS_AKTIF then return false, "Maksimal " .. K.MAKS_AKTIF .. " pesanan aktif." end

	local hutang = false
	if d.Uang < hasil.Total then
		-- Jalan keluar dari buntu: tidak punya uang dan lauk hampir habis total.
		local sisa = 0
		for _, s2 in pairs(stokWarteg:Invoke("baca")) do sisa += s2.Sisa end
		local satu = hasil.Baris[1]
		local darurat = aktif(p) == 0 and sisa < 10 and not Dapur.adaBahan(p) and #hasil.Baris == 1 and satu.Jumlah == 1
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

-- ===== Kurir di depan warung =====
-- Datang naik motor lewat jalan, turun, berdiri di trotoar depan. Tidak pernah
-- masuk ke warung atau dapur.
local Kendaraan = require(ServerScriptService:WaitForChild("Kendaraan"))
local Gerak = require(ServerScriptService:WaitForChild("GerakPelanggan"))
local CollectionService = game:GetService("CollectionService")

local kurir = {} -- [player] = {Motor, Model (saat sudah berdiri), Batal}
local function titikAntar()
	local titik = workspace:FindFirstChild("WartegPoints")
	local p = titik and titik:FindFirstChild("TitikAntar")
	return p and p.Position or Vector3.new(-33, 0, 12.5)
end

local function contohKurir()
	local npc = ServerStorage:FindFirstChild("NPCVariants")
	return npc and npc:FindFirstChild("NPC07")
end

local terima -- diisi di bawah
local function pasangPaket(player, model, di)
	local paket = Instance.new("Part")
	paket.Name, paket.Size = "PaketKurir", Vector3.new(1.6, 1.2, 1.2)
	paket.Color, paket.Material = Color3.fromRGB(176, 122, 70), Enum.Material.Cardboard
	paket.Anchored, paket.CanCollide = true, false
	paket.CFrame = CFrame.new(di + Vector3.new(1.4, 0.6, 0))
	paket.Parent = model
	Kendaraan.tulisan(paket, Enum.NormalId.Back, "PASOK W", Color3.fromRGB(60, 36, 18))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Kurir Pasok W", "Terima Barang"
	prompt.HoldDuration, prompt.MaxActivationDistance = 1, 6
	prompt.RequiresLineOfSight = false
	-- Bukan E: "Mulai Melayani" (E) terjangkau dari sini dan akan merebut tombolnya.
	prompt.KeyboardKeyCode = Enum.KeyCode.R
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Parent = paket
	prompt.Triggered:Connect(function(siapa) if siapa == player then terima(player) end end)
end

local function datang(player, rekam)
	local motor = Kendaraan.motor()
	rekam.Motor = motor
	local tujuan = titikAntar()
	Kendaraan.taruh(motor, Kendaraan.AWAL_X)
	motor.Parent = workspace
	Kendaraan.jalan(motor, Kendaraan.AWAL_X, tujuan.X, 3)
	if rekam.Batal then return end
	local model = contohKurir():Clone()
	model.Name = "KurirDatang"
	Gerak.Siapkan(model, Vector3.new(tujuan.X, 0, Kendaraan.JALUR_Z - 1.8), 0)
	model.Parent = workspace
	rekam.Model = model
	task.defer(function() CollectionService:AddTag(model, "PelangganWarteg") end)
	Gerak.Jalan(model, {tujuan}, 7, math.pi)
	if rekam.Batal or not model.Parent then return end
	pasangPaket(player, model, tujuan)
	model.Name = "KurirPasok"
end

local function pulang(rekam)
	rekam.Batal = true
	local model, motor = rekam.Model, rekam.Motor
	if model then
		model.Name = "KurirPulang" -- paketnya sudah diambil; tidak bisa diterima lagi
		local paket = model:FindFirstChild("PaketKurir")
		if paket then paket:Destroy() end
	end
	task.spawn(function()
		if model and model.Parent and motor then
			Gerak.Jalan(model, {Vector3.new(motor:GetPivot().Position.X, 0, Kendaraan.JALUR_Z - 1.8)}, 7, 0)
			Gerak.Lupakan(model)
		end
		if model then model:Destroy() end
		if motor and motor.Parent then
			Kendaraan.jalan(motor, motor:GetPivot().Position.X, Kendaraan.AKHIR_X, 3)
			motor:Destroy()
		end
	end)
end

local function aturKurir(player, p)
	local ada = false
	for _, o in p.Pesanan do if o.Status == "Sampai" then ada = true break end end
	local rekam = kurir[player]
	if ada and not rekam then
		if not contohKurir() then -- kurir tidak bisa dibuat: kembalikan pembayaran sekali
			for _, o in p.Pesanan do
				if o.Status == "Sampai" then
					o.Status = "Gagal"
					if not o.Hutang then DataService.Refund(player, o.Total) end
					kirim(player, "Pengiriman gagal, uang dikembalikan.", "Gagal")
				end
			end
			return
		end
		kurir[player] = {}
		task.spawn(datang, player, kurir[player])
	elseif not ada and rekam then
		kurir[player] = nil
		pulang(rekam)
	end
end

-- Dipakai prompt kurir (paket tertua) dan tombol di HP (id pesanan tertentu).
local function dekatKurir(player)
	local model = kurir[player] and kurir[player].Model
	local paket = model and model.Parent and model:FindFirstChild("PaketKurir")
	local prompt = paket and paket:FindFirstChildOfClass("ProximityPrompt")
	local karakter = player.Character
	local akar = karakter and karakter:FindFirstChild("HumanoidRootPart")
	local manusia = karakter and karakter:FindFirstChildOfClass("Humanoid")
	if not prompt or not akar or (manusia and manusia.Health <= 0) then return false end
	-- Sedikit toleransi: posisi karakter di server tertinggal dari client.
	return (akar.Position - paket.Position).Magnitude <= prompt.MaxActivationDistance + 2
end

function terima(player, id)
	local p = pasokData(player)
	if not p then return false, "Data belum termuat." end
	-- Lewat HP jarak diperiksa di sini; prompt fisik sudah dibatasi jaraknya oleh Roblox.
	if id ~= nil and not dekatKurir(player) then return false, "Dekati kurir di depan warung dulu." end
	local s = sesi(player)
	if s.terima and os.clock() - s.terima < 1 then return false, "Tunggu sebentar." end
	for i = #p.Pesanan, 1, -1 do -- yang paling lama dulu
		local o = p.Pesanan[i]
		if o.Status == "Sampai" and (id == nil or o.Id == id) then
			s.terima = os.clock()
			o.Status = "Diterima" -- diubah sebelum stok ditambah: tidak bisa diterima dua kali
			local _, bahan = K.isi(o.Item)
			for id, n in pairs(K.mentah(o.Item)) do p.Mentah[id] = (p.Mentah[id] or 0) + n end
			for nama, n in pairs(bahan) do p.Bahan[nama] = (p.Bahan[nama] or 0) + n end
			local ringkas = {}
			for id, n in pairs(o.Item) do table.insert(ringkas, K.PerId[id].Nama .. " ×" .. n) end
			task.spawn(DataService.Save, player)
			kirim(player, "Diterima: " .. table.concat(ringkas, ", ")
				.. (next(K.mentah(o.Item)) and ". Masak di kompor." or ""), "Sukses")
			aturKurir(player, p)
			return true
		end
	end
	aturKurir(player, p)
	return false, "Paket belum sampai atau sudah diterima."
end

-- ===== Dapur: tombol di kompor warung =====
local JARAK_DAPUR = 12
local function posisiDapur()
	local titik = workspace:FindFirstChild("WartegPoints")
	local khusus = titik and titik:FindFirstChild("Dapur")
	if khusus then return khusus.Position end
	-- Kompor dua tungku di dapur belakang warung, bukan kompor hiasan di gerobak.
	for _, benda in workspace:GetDescendants() do
		if benda.Name:match("^KomporPanci") and (benda:IsA("Model") or benda:IsA("BasePart")) then
			return benda:GetPivot().Position
		end
	end
	local zona = titik and titik:FindFirstChild("ZoneMelayani")
	return zona and zona.Position + Vector3.new(10, 2, -2.5) or Vector3.new(0, 4, 0)
end

local titikDapur = Instance.new("Part")
titikDapur.Name, titikDapur.Size = "TitikDapur", Vector3.new(0.4, 0.4, 0.4)
titikDapur.Transparency, titikDapur.Anchored = 1, true
titikDapur.CanCollide, titikDapur.CanQuery, titikDapur.CanTouch = false, false, false
titikDapur.CFrame = CFrame.new(posisiDapur())
local promptDapur = Instance.new("ProximityPrompt")
promptDapur.ObjectText, promptDapur.ActionText = "Kompor", "Masak"
promptDapur.HoldDuration, promptDapur.MaxActivationDistance = 0, 8
promptDapur.RequiresLineOfSight = false
-- Bukan E/R/F: sudah dipakai melayani, kurir, dan sajikan.
promptDapur.KeyboardKeyCode = Enum.KeyCode.G
promptDapur.GamepadKeyCode = Enum.KeyCode.ButtonX
promptDapur.Parent = titikDapur
titikDapur.Parent = workspace
promptDapur.Triggered:Connect(function(player) Kabar:FireClient(player, keadaan(player), nil, "Dapur") end)

local function diDapur(player)
	local akar = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return akar ~= nil and (akar.Position - titikDapur.Position).Magnitude <= JARAK_DAPUR
end

local function masak(player, menu)
	local p, d = pasokData(player)
	if not p then return false, "Data belum termuat." end
	if not diDapur(player) then return false, "Dekati kompor dulu." end
	local stok = stokWarteg:Invoke("baca")
	if type(menu) ~= "string" or not stok[menu] or d.Level < stok[menu].Level then return false, "Resep belum terbuka." end
	local faktor = menu == "NasiPutih" and Perabot.efek(d.Perabot, nil, d.TataLetak).Nasi or 1
	local nomor, alasan = Dapur.masak(p, menu, os.time(), faktor)
	if not nomor then return false, alasan end
	task.spawn(DataService.Save, player)
	kirim(player, "Memasak " .. stok[menu].Nama .. " di tungku " .. nomor .. ".", "Info")
	return true
end

local function angkat(player, nomor)
	local p = pasokData(player)
	if not p then return false, "Data belum termuat." end
	if not diDapur(player) then return false, "Dekati kompor dulu." end
	local menu, porsi = Dapur.angkat(p, nomor, os.time())
	if not menu then return false, porsi end
	local nama = stokWarteg:Invoke("baca")[menu].Nama
	if porsi > 0 then
		stokWarteg:Invoke("tambah", {[menu] = porsi})
		kirim(player, nama .. " matang: +" .. porsi .. " porsi.", "Sukses")
	else
		kirim(player, nama .. " gosong, bahannya terbuang.", "Gagal")
	end
	task.spawn(DataService.Save, player)
	return true
end

-- Status tungku untuk layar (atribut JSON) dan kabar saat matang atau gosong.
local tahapTungku = {} -- [player] = {[nomor] = "Menu:tahap"}
local function pantauDapur(player, p, sekarang)
	local tampil = {}
	tahapTungku[player] = tahapTungku[player] or {}
	for nomor = 1, K.TUNGKU do
		local isi = p.Tungku["T" .. nomor]
		local tahap, sisa = Dapur.keadaan(isi, sekarang)
		if isi then
			local resep = K.RESEP[isi.Menu]
			table.insert(tampil, {Nomor = nomor, Menu = isi.Menu, Tahap = tahap, Sisa = sisa,
				Total = tahap == "Masak" and (isi.Detik or resep and resep.Detik) or K.MATANG_DETIK})
		end
		local tanda = isi and (isi.Menu .. ":" .. tahap) or ""
		if tahapTungku[player][nomor] ~= tanda then
			tahapTungku[player][nomor] = tanda
			if tahap == "Matang" then kirim(player, "Tungku " .. nomor .. " matang, angkat sekarang!", "Sampai")
			elseif tahap == "Gosong" then kirim(player, "Tungku " .. nomor .. " gosong!", "Gagal") end
		end
	end
	player:SetAttribute("Dapur", HttpService:JSONEncode(tampil))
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
						kirim(player, o.Status == "Sampai" and "Kurir sampai di depan warung!" or "Kurir berangkat.",
							o.Status == "Sampai" and "Sampai" or "Info")
					end
				end
				aturKurir(player, p)
				pantauDapur(player, p, sekarang)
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
	if aksi == "terima" then
		if type(a) ~= "string" or #a == 0 or #a > 64 then return false, "Pesanan tidak sah." end
		return terima(player, a)
	end
	if aksi == "masak" then return masak(player, a) end
	if aksi == "angkat" then return angkat(player, a) end
	if aksi == "hp" then aturHP(player, a == true) return true end
	if aksi == "harga" then
		local _, d = pasokData(player)
		if not d then return false, "Data belum termuat." end
		local ok, alasan = Harga.atur(d, a, b)
		kirim(player)
		return ok, alasan
	end
	return false, "Aksi tidak dikenal."
end

Players.PlayerRemoving:Connect(function(player)
	local rekam = kurir[player]
	if rekam then
		rekam.Batal = true
		if rekam.Model then rekam.Model:Destroy() end
		if rekam.Motor then rekam.Motor:Destroy() end
	end
	kurir[player], terakhir[player] = nil, nil
	dapurSiap[player], tahapTungku[player] = nil, nil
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
