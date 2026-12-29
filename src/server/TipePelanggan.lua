--[[
TipePelanggan: siapa yang datang, dari mana, kapan, dan suka apa.
Murni data + pemilihan acak; tidak menyentuh Workspace.
Bobot = peluang relatif per jam game; Cuaca = pengali bobot (bawaan 1).
Asal dicoba berurutan acak; yang titiknya tidak ada di place dilewati.
]]
local Tipe = {}

Tipe.DAFTAR = {
	Kantoran = {
		Nama = "Pekerja kantoran", Asal = {"Jalan", "Parkir"},
		Bobot = {{7, 9, 2}, {11, 14, 7}, {17, 19, 3}},
		Cuaca = {Hujan = 0.5}, Sabar = 0.9, Laju = 5.4, Jumlah = {2, 3},
		Suka = {"NasiPutih", "AyamGoreng", "Rendang", "IkanKembung"}, BatalAntre = 0.35, Bungkus = 0.3,
	},
	Mahasiswa = {
		Nama = "Mahasiswa", Asal = {"Gang", "Jalan"},
		Bobot = {{9, 11, 2}, {11, 15, 4}, {18, 23, 4}},
		Cuaca = {Hujan = 0.7}, Sabar = 1.1, Laju = 5, Jumlah = {2, 3},
		Suka = {"NasiPutih", "TelurBalado", "TempeGoreng", "TahuGoreng"}, BatalAntre = 0.1, Bungkus = 0.15,
	},
	Ojol = {
		Nama = "Ojek online", Asal = {"Parkir"},
		Bobot = {{6, 11, 2}, {11, 14, 4}, {17, 22, 4}},
		Cuaca = {Hujan = 1.2}, Sabar = 0.85, Laju = 5.6, Jumlah = {2, 4},
		Suka = {"NasiPutih", "AyamGoreng", "Sambal", "SateUsus"}, BatalAntre = 0.3, Bungkus = 0.65,
	},
	IbuBelanja = {
		Nama = "Ibu belanja", Asal = {"Gang", "Jalan"},
		Bobot = {{6, 11, 5}, {15, 18, 3}},
		Cuaca = {Hujan = 0.3, Panas = 0.7}, Sabar = 1, Laju = 4.6, Jumlah = {3, 4},
		Suka = {"SopSayur", "Kangkung", "TempeGoreng", "Perkedel", "IkanKembung"}, BatalAntre = 0.15, Bungkus = 0.35,
	},
	AnakKos = {
		Nama = "Anak kos", Asal = {"Kos"},
		Bobot = {{0, 5, 3}, {7, 10, 2}, {12, 15, 2}, {18, 24, 5}},
		Cuaca = {Hujan = 1.3}, Sabar = 1.15, Laju = 4.8, Jumlah = {2, 3},
		Suka = {"NasiPutih", "TelurDadar", "BakwanJagung", "Sambal", "TerongBalado"}, BatalAntre = 0.05, Bungkus = 0.35,
	},
}
Tipe.URUTAN = {"Kantoran", "Mahasiswa", "Ojol", "IbuBelanja", "AnakKos"}

-- Peluang dasar 0,3 supaya semua tipe masih mungkin muncul di luar jamnya.
function Tipe.BobotSaat(nama, jam, cuaca)
	local info = Tipe.DAFTAR[nama]
	local bobot = 0.3
	for _, rentang in ipairs(info.Bobot) do
		if jam >= rentang[1] and jam < rentang[2] then bobot = math.max(bobot, rentang[3]) end
	end
	return bobot * (info.Cuaca[cuaca] or 1)
end

function Tipe.Pilih(jam, cuaca, acak)
	local total = 0
	for _, nama in ipairs(Tipe.URUTAN) do total += Tipe.BobotSaat(nama, jam, cuaca) end
	local sisa = acak * total
	for _, nama in ipairs(Tipe.URUTAN) do
		sisa -= Tipe.BobotSaat(nama, jam, cuaca)
		if sisa <= 0 then return nama end
	end
	return Tipe.URUTAN[#Tipe.URUTAN]
end

-- Alasan pergi yang tampil di atas kepala. Beberapa pilihan per sebab.
Tipe.ALASAN_PERGI = {
	Habis = {"Kelamaan, saya cari yang lain aja.", "Keburu lapar, pindah deh.", "Nggak jadi, Juragan."},
	Panjang = {"Wah, antreannya panjang.", "Rame bener, nanti aja.", "Nggak keburu kalau antre segini."},
	Tutup = {"Yah, warungnya tutup.", "Oh, sudah nggak melayani ya?", "Besok aja deh ke sini lagi."},
}

return Tipe
