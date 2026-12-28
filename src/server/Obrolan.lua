--[[
Obrolan: kalimat pelanggan menurut kejadian. Murni data + pemilihan acak.
Kapan diucapkan diputuskan MelayaniServer; di sini tidak ada aturan uang/reputasi.
Kalimat dibuat pendek agar muat dua baris di gelembung.
]]
local Obrolan = {}

Obrolan.KALIMAT = {
	-- Sampai di depan etalase, menurut tipe pelanggan.
	SapaKantoran = {"Juragan, cepat ya, jam istirahat mepet.", "Siang, saya pesan seperti di bon ya."},
	SapaMahasiswa = {"Juragan, yang hemat tapi kenyang ya.", "Laper banget habis kuliah."},
	SapaOjol = {"Makan sini aja, Juragan!", "Sambil nunggu orderan, isi perut dulu."},
	SapaIbuBelanja = {"Habis dari pasar nih, lapar juga.", "Lauknya yang masih anget ya."},
	SapaAnakKos = {"Biasa, Juragan. Tanggal tua nih.", "Juragan, porsi anak kos ya."},
	-- Menunggu di depan.
	Tunggu = {"Masih lama, Juragan?", "Juragan, punya saya ya.", "Halo, saya sudah di sini lho."},
	Mendesak = {"Kok lama banget sih!", "Kalau masih lama, saya pergi nih.", "Keburu lapar ini, Juragan!"},
	-- Menunggu di antrean.
	Antre = {"Panjang juga antreannya.", "Sabar, sabar...", "Wangi masakannya bikin lapar.", "Semoga lauknya masih ada."},
	-- Saat diambilkan lauk.
	Salah = {"Lho, saya nggak pesan {menu}.", "Eh, {menu} buat siapa itu?", "Bukan {menu}, Juragan."},
	StokHabis = {"Yah, {menu} habis?", "Waduh, {menu}-nya kosong ya."},
	-- Sesudah membayar.
	Puas = {"Mantap, cepat banget!", "Pas semua. Makasih, Juragan!", "Gini dong, sat set."},
	Cukup = {"Akhirnya. Makasih ya.", "Pas sih, cuma agak lama."},
	Kurang = {"Lho, {menu}-nya mana?", "Pesanan saya kurang {menu}."},
	SalahBayar = {"Lauknya ketukar, saya potong ya.", "Lain kali dicek dulu, Juragan."},
	-- Sambil makan.
	Makan = {"Enak, {menu}-nya pas.", "Nasi hangat memang juara.", "Besok ke sini lagi ah.", "Kenyang, alhamdulillah."},
	MakanSambal = {"Huah, pedasnya nampol!", "Sambalnya mantap, keringetan."},
	-- Meja kotor.
	MejaKotor = {"Mejanya belum dibersihin, Juragan.", "Aduh, piring bekas masih numpuk."},
	PergiKotor = {"Jorok ah, saya pulang aja.", "Nggak ada meja bersih, batal deh."},
}

local terakhir = {}

-- nil bila sebab tidak dikenal. menu (opsional) menggantikan {menu}.
function Obrolan.Pilih(sebab, menu, acak)
	local daftar = Obrolan.KALIMAT[sebab]
	if not daftar then return nil end
	acak = acak or math.random
	local i = acak(1, #daftar)
	if #daftar > 1 and i == terakhir[sebab] then i = i % #daftar + 1 end -- jangan beruntun sama
	terakhir[sebab] = i
	return (daftar[i]:gsub("{menu}", menu or "lauknya"))
end

return Obrolan
