--[[
PasokHP: pengendali Pasok W. Tampilan ada di HudHandphone (ModuleScript sebelah);
di sini hanya mengambil keadaan dari server dan mengirim niat (pesan, batal,
terima). Tidak bisa menambah stok, uang, atau ulasan.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")

local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Font_ = require(ReplicatedStorage:WaitForChild("FontWarteg"))
local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))
local HP = require(script.Parent:WaitForChild("HudHandphone"))
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("PasokRemotes", 30)
if not remotes then return end
local Aksi, Kabar = remotes:WaitForChild("Aksi"), remotes:WaitForChild("Kabar")

local buka = ReplicatedStorage:FindFirstChild("BukaHPPasok") or Instance.new("BindableEvent")
buka.Name, buka.Parent = "BukaHPPasok", ReplicatedStorage

-- ID gambar Roblox dari paket aset/hud-hp (angka saja). Yang kosong digambar dengan Frame.
local GAMBAR = {
	-- Ikon garis putih (aset/hud-hp/hp2), diwarnai oleh HUD.
	stok = "110835320467762", pesanan = "78833959637882", review = "119921437098234",
	akun = "138837377083865", lonceng = "81030098938532", tutup = "120525555565039",
	cari = "125289434640428", uang = "103102750351900", langganan = "122971420878695",
	panah = "125776594265279", wifi = "103091492344567", keranjang = "125568491360844",
}

-- ===== Toast di layar (tetap muncul walau HP tertutup) =====
local bunyi = Instance.new("Sound")
bunyi.SoundId, bunyi.Volume, bunyi.Parent = "rbxasset://sounds/electronicpingshort.wav", 0.3, SoundService
local guiToast = Instance.new("ScreenGui")
guiToast.Name, guiToast.ResetOnSpawn = "PasokToast", false
guiToast.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
guiToast.DisplayOrder = Tema.Lapisan.Toast
guiToast.Parent = player:WaitForChild("PlayerGui")
local toast = Instance.new("TextLabel")
toast.Name, toast.Visible = "Toast", false
toast.AnchorPoint, toast.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 96)
toast.Size = UDim2.new(0.9, 0, 0, 0)
toast.AutomaticSize = Enum.AutomaticSize.Y
toast.BorderSizePixel, toast.TextWrapped = 0, true
toast.FontFace, toast.TextSize, toast.TextColor3 = Font_.Tebal, 17, Color3.fromHex("FFF0CB")
toast.Parent = guiToast
do
	local lebar = Instance.new("UISizeConstraint")
	lebar.MaxSize = Vector2.new(440, 200)
	lebar.Parent = toast
	local sudut = Instance.new("UICorner")
	sudut.CornerRadius = UDim.new(0, 14)
	sudut.Parent = toast
	local ruang = Instance.new("UIPadding")
	ruang.PaddingLeft, ruang.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	ruang.PaddingTop, ruang.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
	ruang.Parent = toast
end
local nomorToast = 0
local function tampilToast(pesan, jenis)
	nomorToast += 1
	local n = nomorToast
	bunyi.PlaybackSpeed = jenis == "Gagal" and 0.7 or 1
	bunyi:Play()
	-- Saat HP terbuka toast akan menimpa judulnya, jadi kabarnya ditaruh di judul HP.
	if HP.SedangBuka() then
		toast.Visible = false
		HP.Kabar(pesan, jenis == "Gagal")
		return
	end
	local dapur = player.PlayerGui:FindFirstChild("DapurGui")
	local panelDapur = dapur and dapur:FindFirstChild("Dapur")
	if panelDapur and panelDapur.Visible then -- panel dapur menampilkannya sendiri
		toast.Visible = false
		return
	end
	toast.Text, toast.Visible = pesan, true
	toast.BackgroundColor3 = Color3.fromHex(jenis == "Gagal" and "D83A2C" or "145643")
	task.delay(4, function() if n == nomorToast then toast.Visible = false end end)
end

-- ===== Keadaan server -> data tampilan =====
local data, revisi, transaksi = nil, 0, false
local pesanServer -- pesan Kabar yang datang selagi transaksi berjalan
local menipisLama = {}

local function nilaiStat(nama)
	local stats = player:FindFirstChild("leaderstats")
	local nilai = stats and stats:FindFirstChild(nama)
	return nilai and nilai.Value
end

local function akun()
	local daftar = {}
	local json = player:GetAttribute("TargetHari")
	if type(json) == "string" then
		local ok, t = pcall(function() return HttpService:JSONDecode(json) end)
		if ok and type(t) == "table" then
			local function target(nama, kini, tujuan, uang, maksimum)
				if type(tujuan) == "number" then
					table.insert(daftar, {Nama = nama, Sekarang = kini or 0, Target = tujuan,
						Rupiah = uang, Maksimum = maksimum})
				end
			end
			target("Pelanggan dilayani", t.Dilayani, t.Pelanggan)
			target("Pendapatan", t.Uang, t.Pendapatan, true)
			target("Batas pelanggan pergi dan salah saji", t.PergiAda, t.Pergi, false, true)
		end
	end
	local isi = {Level = nilaiStat("Level"), Reputasi = nilaiStat("Reputasi"), TargetHarian = daftar}
	if data then
		local rating = data.Rating or 5
		isi.Catatan = string.format("Rating %.1f: %s", rating,
			rating >= 4.5 and "pelanggan lebih ramai, tip lebih besar."
			or (rating <= 3.0 and "pelanggan berkurang, tip kecil." or "pelanggan dan tip normal."))
		local gudang = data.Bahan or {}
		isi.Gudang = {
			{Nama = "Bumbu & minyak (porsi)", Jumlah = gudang.Bumbu or 0},
			{Nama = "Teh", Jumlah = gudang.Teh or 0},
			{Nama = "Jeruk", Jumlah = gudang.Jeruk or 0},
			{Nama = "Gula & es", Jumlah = gudang.Gula or 0},
		}
		local mentah = {}
		for _, b in K.BAHAN do
			local n = data.Mentah and data.Mentah[b.Id] or 0
			if n > 0 then table.insert(mentah, b.Nama .. " " .. n) end
		end
		isi.Mentah = "Bahan mentah (masak di kompor): " .. (#mentah > 0 and table.concat(mentah, ", ") or "kosong")
	end
	HP.SetAkun(isi)
end

local function namaMenu(stok, id)
	local lauk = stok[id]
	if lauk and lauk.Nama then return lauk.Nama end
	return (id:gsub("(%l)(%u)", "%1 %2"))
end

-- Kartu stok per bahan: sisa lauk yang dihasilkan, isi per pembelian, yang dikirim, yang mentah.
local function daftarStok(d)
	local daftar, total = {}, 0
	local gudang, stok = d.Bahan or {}, d.Stok or {}
	local dikirim = {}
	for _, o in d.Pesanan or {} do
		if o.Status == "Dikemas" or o.Status == "Berangkat" or o.Status == "Sampai" then
			for id, n in o.Item do dikirim[id] = (dikirim[id] or 0) + n end
		end
	end
	for _, v in stok do total += v.Sisa end
	for _, b in K.BAHAN do
		local terkecil, sisa, porsi, lauk = nil, {}, {}, {}
		for nama, hasil in b.Hasil or {} do table.insert(lauk, {nama, hasil}) end
		table.sort(lauk, function(a, c) return a[1] < c[1] end)
		for _, v in lauk do
			local nama, n = namaMenu(stok, v[1]), stok[v[1]] and stok[v[1]].Sisa or 0
			terkecil = math.min(terkecil or n, n)
			table.insert(sisa, {nama, n})
			table.insert(porsi, v[2] .. " porsi " .. nama)
		end
		for id, hasil in b.Bahan or {} do
			local n = gudang[id] or 0
			terkecil = math.min(terkecil or n, n)
			table.insert(sisa, {b.Nama, n})
			table.insert(porsi, hasil .. " porsi")
		end
		local stokTeks
		if #sisa == 1 then
			stokTeks = "Stok " .. sisa[1][2] .. " porsi"
		else
			local bagian = {}
			for _, v in sisa do table.insert(bagian, v[1] .. " " .. v[2]) end
			stokTeks = "Stok " .. table.concat(bagian, " · ")
		end
		local info = b.Satuan .. ": " .. table.concat(porsi, " / ")
		if dikirim[b.Id] then info ..= "\nSedang dikirim: " .. dikirim[b.Id] end
		local mentah = b.Hasil and d.Mentah and d.Mentah[b.Id] or 0
		local faktor = K.pasar(d.Hari)[b.Id] or 1
		table.insert(daftar, {Id = b.Id, Nama = b.Nama, Harga = K.hargaSatuan(b.Id, d.Hari), Satuan = b.Satuan,
			Ubah = math.floor((faktor - 1) * 100 + 0.5),
			Jumlah = terkecil, BatasRendah = K.MENIPIS, StokTeks = stokTeks, Info = info,
			Mentah = mentah > 0 and (mentah .. " bahan mentah siap dimasak di kompor") or nil,
			Cari = table.concat(porsi, " ")})
	end
	return daftar, total
end

local function cekMenipis(d)
	local sekarang, baru = {}, nil
	for kunci, s in d.Stok or {} do
		if s.Sisa <= K.MENIPIS then
			sekarang[kunci] = true
			if not menipisLama[kunci] then baru = s end
		end
	end
	menipisLama = sekarang
	if baru then tampilToast("Stok menipis: " .. baru.Nama .. " tinggal " .. baru.Sisa, "Gagal") end
end

local function pasang(d)
	if type(d) ~= "table" then return end
	revisi += 1
	data = d
	local daftar, total = daftarStok(d)
	local langganan = {}
	for _, o in d.Langganan or {} do
		local catatan
		if o.Terbuka == false then
			catatan = "Mulai datang di level " .. o.Level
		elseif o.Kecewa then
			catatan = "Sedang kecewa, belum mau mampir"
		elseif o.Berikut then
			catatan = "Hadiah " .. Tema.Rupiah(o.Hadiah) .. " di kunjungan ke-" .. o.Berikut
		else
			catatan = "Semua hadiah sudah diambil"
		end
		table.insert(langganan, {Nama = o.Nama, Favorit = o.Favorit, Kunjungan = o.Kunjungan,
			TerakhirDatang = o.TerakhirDatang, Catatan = catatan})
	end
	cekMenipis(d)
	HP.SetSaldo(d.Uang)
	HP.SetHarga(d.Harga, d.KabarPasar, d.Hari)
	HP.SetStok(daftar, total)
	HP.SetPesanan(d.Pesanan or {})
	HP.SetReview(d.Ulasan or {}, d.Rating)
	HP.SetLangganan(langganan)
	akun()
end

local membaca = false
local function minta()
	if membaca or transaksi then return end
	membaca = true
	local versi = revisi
	local ok, hasil = pcall(function() return Aksi:InvokeServer("keadaan") end)
	membaca = false
	-- Jika Kabar sudah masuk, jangan timpa dengan respons lama.
	if revisi ~= versi or transaksi then return end
	if ok then pasang(hasil) end
end

local function kirim(jenis, a, b, c)
	if transaksi then return false, "Transaksi lain sedang diproses." end
	transaksi, pesanServer = true, nil
	revisi += 1
	local ok, hasil, alasan = pcall(function() return Aksi:InvokeServer(jenis, a, b, c) end)
	transaksi = false
	task.defer(minta)
	if not ok then return false, "Koneksi terputus. Periksa pesanan sebelum mengulang." end
	return hasil == true, alasan or pesanServer
end

local mintaPerabot -- diisi di bagian Lapak Perabot

local function tampil(terbuka)
	player:SetAttribute("PasokHPBuka", terbuka)
	if terbuka then
		toast.Visible = false
		task.spawn(minta)
		task.spawn(function()
			while HP.SedangBuka() do
				mintaPerabot()
				task.wait(2)
			end
		end)
	end
	task.spawn(function()
		pcall(function() Aksi:InvokeServer("hp", terbuka) end)
	end)
end

-- ===== Lapak Perabot =====
local AksiPerabot, KabarPerabot
local Perabot = require(ReplicatedStorage:WaitForChild("KatalogPerabot"))

function mintaPerabot()
	if not AksiPerabot then return end
	local ok, d = pcall(function() return AksiPerabot:InvokeServer("keadaan") end)
	if not ok or type(d) ~= "table" then return end
	local daftar = {}
	for _, b in Perabot.DAFTAR do
		local x = d.Barang[b.Id] or {Status = "Jual", Sisa = 0}
		table.insert(daftar, {Id = b.Id, Nama = b.Nama, Harga = b.Harga, Efek = b.Efek, Ikon = b.Ikon,
			Status = x.Status, Sisa = x.Sisa})
	end
	HP.SetToko(daftar, d.Utang)
end

local function beliPerabot(id)
	if not AksiPerabot then return false, "Toko belum siap." end
	local ok, berhasil, info = pcall(function() return AksiPerabot:InvokeServer("beli", id) end)
	if not ok then return false, "Koneksi terputus." end
	mintaPerabot()
	task.spawn(minta) -- saldo di kartu ikut diperbarui
	return berhasil == true, info
end

-- Tutup HP lalu serahkan ke mode atur warung.
local function aturPerabot(id)
	local perintah = player.PlayerGui:FindFirstChild("AturWarungPerintah")
	if not perintah then return end
	HP.Tutup()
	if player:GetAttribute("SedangMelayani") then
		tampilToast("Atur warung setelah selesai melayani.", "Gagal")
		return
	end
	local fase = game:GetService("Lighting"):GetAttribute("FaseWarung")
	if fase ~= nil and fase ~= "Standby" then
		tampilToast("Barang dipasang sebelum warung dibuka (atau besok).", "Gagal")
		return
	end
	perintah:Fire(id)
end

local function pratinjauPerabot(id)
	local f = ReplicatedStorage:FindFirstChild("PratinjauPerabot")
	local m = f and f:FindFirstChild(id)
	return m and m:Clone() or nil
end

player:SetAttribute("PasokHPBuka", false)
HP.Init({
	Katalog = K, Pemasok = "Pasar", Gambar = GAMBAR, DisplayOrder = Tema.Lapisan.HUD + 6,
	PetunjukKurir = "Dekati kurir di depan warung, lalu tekan Terima Barang di sini atau pada kurir.",
	OnTampil = tampil,
	OnCheckout = function(tas, pemasok)
		if not data then return false, "Tunggu sampai data warteg termuat." end
		return kirim("pesan", tas, pemasok, HttpService:GenerateGUID(false))
	end,
	OnBatalPesanan = function(id) return kirim("batal", id) end,
	OnBeliPerabot = function(id) return beliPerabot(id) end,
	OnAturPerabot = function(id) aturPerabot(id) end,
	OnAturHarga = function(id, harga) return Aksi:InvokeServer("harga", id, harga) end, -- tanpa kunci transaksi: boleh ditekan beruntun
	Pratinjau = function(id) return pratinjauPerabot(id) end,
	OnTerimaBarang = function(id) return kirim("terima", id) end,
})

-- Saat melayani tombol Stok ada di bar bawah, jadi ikon HUD disembunyikan.
local function ikonHUD()
	HP.TampilkanIkon(not player:GetAttribute("SedangMelayani"))
end
ikonHUD()
player:GetAttributeChangedSignal("SedangMelayani"):Connect(ikonHUD)
player:GetAttributeChangedSignal("TargetHari"):Connect(akun)
player.CharacterRemoving:Connect(HP.Tutup)

local function alih(inginBuka)
	if player:GetAttribute("AturWarung") then return end
	if inginBuka == false or (inginBuka == nil and HP.SedangBuka()) then
		HP.Tutup()
	elseif not HP.SedangBuka() then
		-- Saat melayani langsung ke stok; selain itu ke layar utama.
		HP.Buka(player:GetAttribute("SedangMelayani") and "Stok" or "Beranda")
	end
end
buka.Event:Connect(alih)
task.spawn(function()
	local f = ReplicatedStorage:WaitForChild("PerabotRemotes", 30)
	if not f then return end
	AksiPerabot, KabarPerabot = f:WaitForChild("Aksi"), f:WaitForChild("Kabar")
	KabarPerabot.OnClientEvent:Connect(function(isi)
		if type(isi) == "table" then
			if isi.Pasang then aturPerabot(isi.Pasang) end
			return
		end
		tampilToast(isi, "Success")
		mintaPerabot()
	end)
	mintaPerabot()
end)
UserInputService.InputBegan:Connect(function(input, diproses)
	if diproses or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Tema.Pintasan.Stok then
		alih()
	elseif HP.SedangBuka() and player:GetAttribute("SedangMelayani")
		and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		HP.Tutup() -- ketuk di luar HP: kembali melayani
	end
end)
Kabar.OnClientEvent:Connect(function(baru, pesan, jenis)
	if pesan then
		if transaksi then pesanServer = pesan end
		tampilToast(pesan, jenis)
	end
	pasang(baru)
end)
task.spawn(function()
	while script.Parent do
		minta()
		task.wait(HP.SedangBuka() and 1.5 or 4)
	end
end)
