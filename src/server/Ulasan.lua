--[[
Ulasan pelanggan dari kejadian nyata. Fungsi murni: tidak menyentuh Workspace
atau DataStore, sehingga bisa diuji luring. Hanya server yang membuat ulasan.
Kejadian: {Nama, Menu={..}, Salah=n, Kurang=n, Rasio=0..1 (lama/kesabaran),
  LambatKasir=bool, Habis=bool, Pergi=bool, MejaKotor=bool}
]]
local U = {}
-- Bobot penyebab menurut spesifikasi; yang terbesar menjadi label ulasan.
local BOBOT = {Salah=24, Lama=22, Kurang=16, Habis=14, Meja=10, Kasir=7, Mahal=20}
U.LABEL = {Salah="Salah ambil makanan", Lama="Lama antre/pelayanan", Kurang="Item kurang",
	Habis="Stok habis", Meja="Meja kotor", Kasir="Kasir lambat", Mahal="Harga kemahalan", Bagus="Pelayanan bagus"}

local KOMENTAR = {
	Salah = {
		"Pesan {menu} dikasih yang lain, mata dipakai dong!",
		"Antre lama, hasilnya malah salah ambil. Niat jualan nggak sih?",
		"Ini lauk siapa yang nyasar ke piring saya? Ngawur parah!",
	},
	Lama = {
		"Antre dari lapar sampai kenyang sendiri. Ini warteg atau ujian kesabaran?",
		"Ditungguin sampai jenggotan, pelayannya masih santai aja!",
		"Lambatnya keterlaluan. Siput pun sudah kelar makan.",
	},
	Kurang = {
		"Item kurang! Ditanya malah bengong. Ini kasir atau pajangan?",
		"Pesan lengkap, datangnya separuh. Sisanya dimakan siapa?",
		"Piringnya setengah kosong, pelayanannya kosong total.",
	},
	Habis = {
		"Nunggu setengah abad, sampai depan stoknya habis. Zonk banget!",
		"{menu} habis terus. Belanja dong, Juragan, jangan cuma buka tirai!",
		"Warteg kok etalasenya kayak habis dijarah. Kapok!",
	},
	Meja = {
		"Meja masih ada piring orang sebelumnya. Jorok banget!",
		"Disuruh duduk di sisa-sisa kenangan orang lain. Lap, woi!",
	},
	Kasir = {
		"Piring sudah lengkap tapi disajikannya lama. Melamun, Juragan?",
		"Kasirnya lelet, makanan keburu dingin.",
	},
	Campur = {
		"Pesanan benar, tapi antrenya lumayan bikin kesal.",
		"Lauknya pas, pelayanannya masih bisa lebih gesit.",
	},
	Mahal = {
		"Harganya bikin dompet kaget. Warteg rasa restoran!",
		"{menu} semahal itu? Turunin dikit, Juragan.",
	},
	Bagus = {
		"Cepat banget, pesanan tepat. Langganan tetap!",
		"Pelayanan ramah, {menu}-nya pas. Mantap, Juragan.",
		"Sat set, nggak pakai drama. Besok ke sini lagi.",
		"Pesanan komplet dan cepat. Warteg idaman!",
	},
}

local function sebabUtama(k)
	local nilai = {}
	if k.Salah > 0 then nilai.Salah = BOBOT.Salah * k.Salah end
	if k.Kurang > 0 then nilai.Kurang = BOBOT.Kurang * k.Kurang end
	if k.Habis then nilai.Habis = BOBOT.Habis * 2 end
	if k.MejaKotor then nilai.Meja = BOBOT.Meja * 2 end
	if k.LambatKasir then nilai.Kasir = BOBOT.Kasir * 2 end
	if k.Mahal then nilai.Mahal = 100 end
	if k.Pergi and not k.Mahal or k.Rasio > 0.7 then nilai.Lama = BOBOT.Lama * (k.Pergi and 3 or 1) end
	local terbaik, skor = nil, 0
	for _, sebab in {"Salah", "Lama", "Kurang", "Habis", "Meja", "Kasir", "Mahal"} do
		if (nilai[sebab] or 0) > skor then terbaik, skor = sebab, nilai[sebab] end
	end
	local total = 0
	for _, v in pairs(nilai) do total += v end
	return terbaik, total
end

function U.buat(k, acak)
	acak = acak or math.random
	local sebab, total = sebabUtama(k)
	local bintang
	if k.Pergi then bintang = 1
	elseif total >= 40 then bintang = 1
	elseif total >= 20 then bintang = 2
	elseif total > 0 then bintang = 3
	elseif k.Rasio > 0.45 then bintang = 4
	else bintang = 5 end
	local kumpulan = bintang >= 4 and KOMENTAR.Bagus
		or (bintang == 3 and (sebab == "Kasir" or sebab == "Lama") and KOMENTAR.Campur)
		or KOMENTAR[sebab or "Bagus"]
	local menu = k.Menu[1] or "lauk"
	local komentar = kumpulan[math.clamp(math.floor(acak() * #kumpulan) + 1, 1, #kumpulan)]
	komentar = komentar:gsub("{menu}", menu)
	return {Nama = k.Nama, Bintang = bintang, Komentar = komentar, Menu = table.concat(k.Menu, ", "),
		Sebab = bintang >= 4 and "Bagus" or sebab}
end

-- Ulasan terbaru berbobot lebih besar. Tanpa ulasan = 4,0 (netral).
function U.rating(daftar)
	local jumlah, bobot = 4.0 * 3, 3
	for i, u in ipairs(daftar) do -- urutan: terbaru dulu
		local w = math.max(0.2, 1 - (i - 1) / 25)
		jumlah += u.Bintang * w
		bobot += w
	end
	return math.floor(jumlah / bobot * 10 + 0.5) / 10
end

-- Pengaruh rating: pengali jeda kedatangan dan pengali tip.
function U.efek(rating)
	if rating >= 4.5 then return 0.8, 1.3 end
	if rating <= 3.0 then return 1.4, 0.5 end
	return 1.0, 1.0
end
return U
