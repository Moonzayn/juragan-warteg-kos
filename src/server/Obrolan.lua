--[[
Obrolan: kalimat pelanggan dan warga menurut kejadian. Murni data + pemilihan acak.
Sumber: KataWarga (500 kalimat pemilik) dan beberapa kalimat bawaan.
Kalimat yang menyebut lauk, waktu, atau cuaca hanya dipakai bila cocok.
Kapan diucapkan diputuskan server; di sini tidak ada aturan uang/reputasi.
]]
local Kata = require(game:GetService("ServerScriptService"):WaitForChild("KataWarga", 10))

local Obrolan = {}

-- Kalimat bawaan. {menu} diganti nama lauk dari kejadian.
local BAWAAN = {
	SapaKantoran = {"Juragan, cepat ya, jam istirahat mepet."},
	SapaMahasiswa = {"Juragan, yang hemat tapi kenyang ya."},
	SapaOjol = {"Sambil nunggu orderan, isi perut dulu."},
	SapaIbuBelanja = {"Habis dari pasar nih, lapar juga."},
	SapaAnakKos = {"Juragan, porsi anak kos ya."},
	Tunggu = {"Juragan, punya saya ya."},
	Mendesak = {"Kalau masih lama, saya pergi nih."},
	Salah = {"Lho, saya nggak pesan {menu}.", "Eh, {menu} buat siapa itu?", "Bukan {menu}, Juragan."},
	StokHabis = {"Yah, {menu} habis?", "Waduh, {menu}-nya kosong ya."},
	Puas = {"Mantap, cepat banget!", "Gini dong, sat set."},
	Cukup = {"Akhirnya. Makasih ya.", "Pas sih, cuma agak lama."},
	Kurang = {"Lho, {menu}-nya mana?", "Pesanan saya kurang {menu}."},
	SalahBayar = {"Lauknya ketukar, saya potong ya.", "Lain kali dicek dulu, Juragan."},
	PergiKotor = {"Jorok ah, saya pulang aja.", "Nggak ada meja bersih, batal deh."},
	-- Warga yang lewat saat warung tidak melayani.
	TegurBelumBuka = {"Juragan, kok belum buka?", "Warungnya jaga dong, Juragan.", "Lapar nih, buka dong."},
	TegurTutup = {"Sudah tutup ya, Juragan?", "Yah, besok pagi saya mampir.", "Malam-malam masih beberes, Juragan?"},
	TegurKotor = {"Juragan, mejanya dibersihin dulu tuh.", "Piring kotornya numpuk tuh, Juragan."},
	TegurRating = {"Katanya pelayanannya lama, ya?", "Ayo diperbaiki, Juragan, biar ramai lagi."},
}

local function nomor(daftar, pilihan)
	local hasil = {}
	for _, i in pilihan do table.insert(hasil, daftar[i]) end
	return hasil
end

-- sebab -> daftar sumber. Indeks mengacu urutan dalam kategori KataWarga.
local SUMBER = {
	Sapa = {Kata.Datang, Kata.Pesan, Kata.Langganan},
	Tunggu = {Kata.Sabar, Kata.Tanya},
	Mendesak = {Kata.Keluh},
	Antre = {Kata.Sabar, Kata.Keluh, Kata.Cuaca, Kata.Jam},
	Salah = {nomor(Kata.SalahSaji, {1, 7, 17, 26})},
	Kurang = {Kata.SalahSaji},
	StokHabis = {Kata.Habis},
	Puas = {Kata.Puji},
	Tip = {Kata.Tip},
	Makan = {Kata.Lauk, Kata.Ngobrol, Kata.Puji},
	MakanSambal = {Kata.Lauk, {"Huah, pedasnya nampol!"}},
	MejaKotor = {Kata.Kotor},
	Pamit = {nomor(Kata.Pamit, {1, 2, 4, 5, 6, 7, 10, 11, 12, 14, 15, 17, 18, 19, 20})},
	PergiLama = {nomor(Kata.Pamit, {3})},
	Sapaan = {Kata.Langganan, Kata.Tanya, Kata.Jam, Kata.Cuaca},
	Berdua = {Kata.Ajak, Kata.Ngobrol, Kata.Bungkus},
}

-- Kata lauk/minuman -> kunci menu. Yang lebih panjang dicocokkan lebih dulu.
local LAUK = {
	{"ayam goreng", "AyamGoreng"}, {"telur dadar", "TelurDadar"}, {"telur balado", "TelurBalado"},
	{"tempe goreng", "TempeGoreng"}, {"tahu goreng", "TahuGoreng"}, {"ikan kembung", "IkanKembung"},
	{"sate usus", "SateUsus"}, {"es teh", "EsTeh"}, {"es jeruk", "EsJeruk"}, {"teh hangat", "TehHangat"},
	{"rendang", "Rendang"}, {"sambal", "Sambal"}, {"lodeh", "SopSayur"}, {"kangkung", "Kangkung"},
	{"perkedel", "Perkedel"}, {"bakwan", "BakwanJagung"}, {"terong", "TerongBalado"},
	{"kopi", "Kopi"}, {"nasi", "NasiPutih"},
}
-- Makanan yang tidak ada di menu: kalimatnya tidak dipakai bila konteksnya lauk.
local LAIN = {"ayam", "telur", "tempe", "tahu", "ikan", "kerupuk", "sayur", "mie", "teh", "jeruk", "kuah"}

local function lauk(teks)
	local sisa, ada, asing = teks:lower(), {}, false
	for _, pasangan in LAUK do
		local jumlah
		sisa, jumlah = sisa:gsub(pasangan[1], " ")
		if jumlah > 0 then table.insert(ada, pasangan[2]) end
	end
	for _, kata in LAIN do
		if sisa:find("%f[%a]" .. kata) then asing = true end
	end
	return ada, asing
end

local function cocokWaktu(teks, jam, cuaca)
	local t = teks:lower()
	local function ada(...)
		for _, p in {...} do if t:find(p) then return true end end
		return false
	end
	if jam then
		if ada("%f[%a]pagi", "sarapan") and not (jam >= 5 and jam < 11) then return false end
		if ada("%f[%a]siang", "tengah hari", "jam dua belas") and not (jam >= 10 and jam < 15) then return false end
		if ada("%f[%a]sore", "pulang kerja") and not (jam >= 15 and jam < 19) then return false end
		if ada("%f[%a]malam", "magrib") and not (jam >= 18 or jam < 5) then return false end
	end
	if cuaca then
		if ada("hujan", "gerimis", "kehujanan", "di luar basah") and cuaca ~= "Hujan" then return false end
		if ada("panas sekali", "panas%-panas", "panas banget", "panasnya", "terik", "menyengat", "matahari") and cuaca ~= "Panas" then return false end
		if ada("angin sore", "anginnya") and cuaca ~= "Berangin" and cuaca ~= "Cerah" then return false end
	end
	return true
end

-- Konteks: Lauk = {kunci = true}, Jam, Cuaca.
-- perluLauk: kalimat yang menyebut lauk wajib menyebut lauk dari konteks.
local function cocok(teks, sebab, k)
	if not cocokWaktu(teks, k.Jam, k.Cuaca) then return false end
	if sebab == "MejaKotor" then return true end
	local ada, asing = lauk(teks)
	if asing then return false end
	local set = k.Lauk or {}
	for _, kunci in ada do
		if kunci ~= "NasiPutih" and not set[kunci] then return false end
		if kunci == "NasiPutih" and not (set.NasiPutih or sebab == "Antre" or sebab == "Makan"
			or sebab == "Puas" or sebab == "Berdua" or sebab == "Sapaan") then return false end
	end
	if sebab == "Kurang" then
		local t = teks:lower()
		-- Hanya kalimat "barang belum ada"; sisanya soal salah saji lain.
		if not (t:find("mana") or t:find("belum") or t:find("ketinggalan") or t:find("hilang")
			or t:find("kurang satu") or t:find("di piring nggak ada")) then return false end
	end
	return true
end

local baruSaja = {} -- hindari kalimat yang sama berulang dalam waktu dekat

function Obrolan.Daftar(sebab, konteks)
	konteks = konteks or {}
	local hasil = {}
	local menu = konteks.NamaLauk
	for _, teks in BAWAAN[sebab] or {} do
		if not teks:find("{menu}") or menu then
			table.insert(hasil, (teks:gsub("{menu}", menu or "")))
		end
	end
	local kunci = sebab:sub(1, 4) == "Sapa" and sebab ~= "Sapaan" and "Sapa" or sebab
	for _, sumber in SUMBER[kunci] or {} do
		for _, teks in sumber do
			if cocok(teks, kunci, konteks) then table.insert(hasil, teks) end
		end
	end
	return hasil
end

-- nil bila sebab tidak dikenal.
function Obrolan.Pilih(sebab, konteks, acak)
	local daftar = Obrolan.Daftar(sebab, konteks)
	if #daftar == 0 then return nil end
	acak = acak or math.random
	local teks
	for _ = 1, 8 do
		teks = daftar[acak(1, #daftar)]
		if not table.find(baruSaja, teks) then break end
	end
	table.insert(baruSaja, teks)
	if #baruSaja > 12 then table.remove(baruSaja, 1) end
	return teks
end

return Obrolan
