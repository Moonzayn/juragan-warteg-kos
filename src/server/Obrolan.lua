--[[
Obrolan: kalimat pelanggan dan warga menurut kejadian. Murni data + pemilihan acak.
Sumber: KataWarga (500 kalimat pemilik) dan beberapa kalimat bawaan.
Kalimat yang menyebut lauk, waktu, atau cuaca hanya dipakai bila cocok.
Kapan diucapkan diputuskan server; di sini tidak ada aturan uang/reputasi.
]]
local Kata = require(game:GetService("ServerScriptService"):WaitForChild("KataWarga", 10))

local Obrolan = {}

-- Acakan sendiri: obrolan tidak boleh menggeser acakan antrean dan gerak pelanggan.
local rng = Random.new()
local function acakBawaan(a, b) return rng:NextInteger(a, b) end


-- Kalimat bawaan. {menu} diganti nama lauk dari kejadian.
local BAWAAN = {
	-- Sudah memesan, menunggu piringnya di depan etalase.
	Tunggu = {"Punya saya ya, Juragan.", "Saya tunggu, Juragan.", "Lauknya yang masih hangat ya.",
		"Nasinya jangan pelit ya, Juragan.", "Santai, Juragan, saya tunggu."},
	Mendesak = {"Kalau masih lama, saya pergi nih."},
	Antre = {"Wah, antre dulu ya.", "Sambil antre, lihat lauknya dulu."},
	Salah = {"Lho, saya nggak pesan {menu}.", "Eh, {menu} buat siapa itu?", "Bukan {menu}, Juragan."},
	StokHabis = {"Yah, {menu} habis?", "Waduh, {menu}-nya kosong ya."},
	Puas = {"Mantap, cepat banget!", "Gini dong, sat set."},
	Cukup = {"Akhirnya. Makasih ya.", "Pas sih, cuma agak lama."},
	Kurang = {"Lho, {menu}-nya mana?", "Pesanan saya kurang {menu}."},
	SalahBayar = {"Lauknya ketukar, saya potong ya.", "Lain kali dicek dulu, Juragan."},
	Makan = {"Hmm, enak juga.", "Perut lapar langsung tenang.", "Pas buat ganjal perut."},
	MakanSambal = {"Huah, pedasnya nampol!"},
	PergiKotor = {"Jorok ah, saya pulang aja.", "Nggak ada meja bersih, batal deh."},
	MejaPenuh = {"Mejanya penuh semua, nggak jadi deh.", "Nggak ada tempat duduk, lain kali saja."},
	-- Warga yang lewat: hanya menyapa atau menegur, tidak memesan.
	Sapaan = {"Permisi, Juragan.", "Mari, Juragan, numpang lewat.", "Laris manis ya, Juragan.",
		"Semangat jualannya, Juragan!", "Wangi masakannya sampai jalan.", "Nanti saya mampir ya, Juragan.",
		"Pagi, Juragan! Rajin amat.", "Siang, Juragan. Ramai ya?", "Sore, Juragan. Masih buka?",
		"Malam, Juragan. Belum tutup?"},
	TegurBelumBuka = {"Juragan, kok belum buka?", "Warungnya jaga dong, Juragan.", "Lapar nih, buka dong."},
	TegurTutup = {"Sudah tutup ya, Juragan?", "Yah, besok pagi saya mampir.", "Malam-malam masih beberes, Juragan?"},
	TegurKotor = {"Juragan, mejanya dibersihin dulu tuh.", "Piring kotornya numpuk tuh, Juragan."},
	TegurRating = {"Katanya pelayanannya lama, ya?", "Ayo diperbaiki, Juragan, biar ramai lagi."},
}

-- Kalimat memesan disusun dari bon, supaya selalu sama dengan yang diminta.
local SEBUTAN = {
	NasiPutih = "nasi", AyamGoreng = "ayam goreng", Rendang = "rendang", TelurBalado = "telur balado",
	TempeGoreng = "tempe", TahuGoreng = "tahu", IkanKembung = "ikan kembung", Sambal = "sambal",
	SopSayur = "sop sayur", Kangkung = "kangkung", Perkedel = "perkedel", TelurDadar = "telur dadar",
	SateUsus = "sate usus", TerongBalado = "terong balado", BakwanJagung = "bakwan",
	EsTeh = "es teh", EsJeruk = "es jeruk", TehHangat = "teh hangat", Kopi = "kopi",
}
local POLA = {"Saya mau %s ya.", "Juragan, %s ya.", "Pesan %s, Juragan.", "Minta %s ya.", "%s ya, Juragan."}
local EKOR = {
	Kantoran = "Cepat ya.", Mahasiswa = "Yang hemat ya.", Ojol = "Keburu orderan.",
	IbuBelanja = "Yang segar ya.", AnakKos = "Porsi anak kos.",
}
local MUAT = 56 -- huruf; tiga baris gelembung

local POLA_BUNGKUS = {"Bungkus %s ya.", "Juragan, %s, dibungkus.", "%s, bungkus ya."}

local function kalimatPesan(pesanan, minum, tipe, bungkus)
	local nama = {}
	for _, kunci in pesanan do table.insert(nama, SEBUTAN[kunci] or kunci) end
	if minum then table.insert(nama, SEBUTAN[minum] or minum) end
	if #nama == 0 then return {} end
	local daftar = table.concat(nama, ", ", 1, math.max(1, #nama - 1))
	if #nama > 1 then daftar ..= " sama " .. nama[#nama] end
	local hasil = {}
	for _, pola in bungkus and POLA_BUNGKUS or POLA do
		local teks = string.format(pola, daftar)
		teks = teks:sub(1, 1):upper() .. teks:sub(2)
		if #teks <= MUAT then
			table.insert(hasil, teks)
			local ekor = EKOR[tipe]
			if ekor and #teks + #ekor + 1 <= MUAT then table.insert(hasil, teks .. " " .. ekor) end
		end
	end
	if #hasil == 0 then
		local pendek = daftar:sub(1, 1):upper() .. daftar:sub(2) .. "."
		local cadangan = bungkus and "Yang di bon dibungkus ya, Juragan." or "Yang di bon itu ya, Juragan."
		hasil = {(#pendek <= MUAT and not bungkus) and pendek or cadangan}
	end
	return hasil
end

-- Orang lewat berdua: tanya-jawab bergantian (A, B, A, B).
local PERCAKAPAN = {
	{"Ayo makan di warteg dekat kos.", "Boleh, perutku juga sudah lapar.", "Nanti sore ya.", "Siap, aku jemput."},
	{"Kerjaanmu gimana?", "Lumayan, lagi banyak.", "Jangan lupa istirahat.", "Iya, habis ini makan."},
	{"Habis dari mana?", "Dari depan, beli pulsa.", "Sekarang mau ke mana?", "Pulang ke kos."},
	{"Warteg itu enak nggak?", "Enak, sambalnya nampol.", "Kapan-kapan kita coba.", "Ayo, aku traktir."},
	{"Kosmu yang di gang itu?", "Iya, dekat warteg.", "Enak dong, makan gampang.", "Gampang, boros juga."},
	{"Motormu sudah diservis?", "Belum, tunggu gajian.", "Awas mogok di jalan.", "Doakan saja awet."},
	{"Besok libur, mau ke mana?", "Di kos saja, rebahan.", "Jalan pagi, yuk.", "Kalau bangun ya."},
	{"Sudah makan belum?", "Belum, tadi nggak sempat.", "Mampir warteg dulu yuk.", "Nanti, urusan dulu."},
	{"Pelan jalannya, capek.", "Baru juga sebentar.", "Sandalku mau putus.", "Ganti di pasar saja."},
	{"Harga cabai naik lagi.", "Pantas sambal jadi mahal.", "Tanam sendiri saja.", "Di pot kos? Boleh juga."},
	{"Panas banget hari ini.", "Iya, enaknya minum es.", "Mampir warung dulu?", "Gas, aku haus."},
	{"Payungmu mana?", "Ketinggalan di kos.", "Jalannya agak cepat, yuk.", "Iya, keburu basah."},
	{"Nanti malam ada bola.", "Nonton di pos ronda saja.", "Bawa gorengan ya.", "Kamu yang bawa kopi."},
	{"Ibu titip belanja apa?", "Tempe sama sayur.", "Jangan lupa kembaliannya.", "Iya, tenang saja."},
}
-- Percakapan yang hanya cocok pada cuaca tertentu.
local CUACA_PERCAKAPAN = {["Panas banget hari ini."] = "Panas", ["Payungmu mana?"] = "Hujan"}

local function nomor(daftar, pilihan)
	local hasil = {}
	for _, i in pilihan do table.insert(hasil, daftar[i]) end
	return hasil
end

-- sebab -> daftar sumber. Indeks mengacu urutan dalam kategori KataWarga; hanya
-- kalimat yang pas dengan situasinya yang dipilih.
local SUMBER = {
	-- Berdiri di barisan, masih sabar.
	Antre = {
		nomor(Kata.Sabar, {1, 2, 3, 4, 7, 8, 10, 13, 15, 16, 18, 19, 20, 21, 24}),
		nomor(Kata.Cuaca, {4, 5, 12, 13, 15, 19, 20}),
		nomor(Kata.Jam, {1, 8, 16}),
	},
	-- Berdiri di barisan, sudah kelamaan.
	AntreLama = {nomor(Kata.Keluh, {1, 2, 3, 6, 12, 16, 21, 22, 24, 29, 32, 33, 35})},
	-- Di depan etalase, pesanannya belum jadi.
	Mendesak = {nomor(Kata.Keluh, {4, 7, 11, 12, 17, 28, 31})},
	Salah = {nomor(Kata.SalahSaji, {1, 7, 17, 26})},
	Kurang = {Kata.SalahSaji},
	StokHabis = {Kata.Habis},
	Puas = {Kata.Puji},
	Tip = {Kata.Tip},
	-- Sedang makan: komentar soal makanannya sendiri.
	Makan = {
		nomor(Kata.Puji, {1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 15, 18, 20, 24, 28, 29, 30, 32}),
		nomor(Kata.Ngobrol, {11, 23}),
	},
	MakanSambal = {nomor(Kata.Puji, {3, 24}), nomor(Kata.Ngobrol, {2})},
	MejaKotor = {Kata.Kotor},
	MejaPenuh = {nomor(Kata.Pamit, {9})},
	Pamit = {nomor(Kata.Pamit, {1, 2, 4, 6, 11, 15, 17, 19, 20})},
	PergiLama = {nomor(Kata.Pamit, {3})},
	Sapaan = {nomor(Kata.Langganan, {5, 13, 22, 25})},
	-- Sapaan pelanggan tetap saat sampai di depan.
	Langganan = {nomor(Kata.Langganan, {1, 2, 4, 5, 6, 7, 8, 11, 13, 14, 15, 18, 19, 20, 21, 22, 23, 25})},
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

-- Konteks: Lauk = {kunci = true}, Pesanan = {kunci}, Minum, Jam, Cuaca.
-- perluLauk: kalimat yang menyebut lauk wajib menyebut lauk dari konteks.
local function cocok(teks, sebab, k)
	if not cocokWaktu(teks, k.Jam, k.Cuaca) then return false end
	if sebab == "MejaKotor" then return true end
	local ada, asing = lauk(teks)
	if asing then return false end
	local set = k.Lauk or {}
	for _, kunci in ada do
		if kunci ~= "NasiPutih" and not set[kunci] then return false end
		if kunci == "NasiPutih" and not (set.NasiPutih or sebab == "Antre" or sebab == "AntreLama"
			or sebab == "Puas") then return false end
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
	if sebab:sub(1, 4) == "Sapa" and sebab ~= "Sapaan" then
		return kalimatPesan(konteks.Pesanan or {}, konteks.Minum, sebab:sub(5), konteks.Bungkus)
	end
	local hasil = {}
	local menu = konteks.NamaLauk
	for _, teks in BAWAAN[sebab] or {} do
		-- Sapaan bawaan menyebut pagi/siang/sore/malam: saring menurut jam.
		if (not teks:find("{menu}") or menu) and (sebab ~= "Sapaan" or cocokWaktu(teks, konteks.Jam, konteks.Cuaca)) then
			table.insert(hasil, (teks:gsub("{menu}", menu or "")))
		end
	end
	for _, sumber in SUMBER[sebab] or {} do
		for _, teks in sumber do
			if cocok(teks, sebab, konteks) then table.insert(hasil, teks) end
		end
	end
	return hasil
end

function Obrolan.Percakapan(konteks, acak)
	konteks = konteks or {}
	local pilihan = {}
	for _, baris in PERCAKAPAN do
		local syarat = CUACA_PERCAKAPAN[baris[1]]
		local cocokSemua = not syarat or syarat == konteks.Cuaca
		for _, teks in baris do
			cocokSemua = cocokSemua and cocokWaktu(teks, konteks.Jam, nil)
		end
		if cocokSemua then table.insert(pilihan, baris) end
	end
	acak = acak or acakBawaan
	return pilihan[acak(1, #pilihan)]
end

-- nil bila sebab tidak dikenal.
function Obrolan.Pilih(sebab, konteks, acak)
	local daftar = Obrolan.Daftar(sebab, konteks)
	if #daftar == 0 then return nil end
	acak = acak or acakBawaan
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
