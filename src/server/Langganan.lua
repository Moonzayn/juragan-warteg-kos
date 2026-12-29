--[[
Langganan: pelanggan tetap dengan nama, wajah, dan menu favorit yang sama.
Aturan murni; data per pemain disimpan DataService di d.Langganan[id] =
{Kunjungan = n, Absen = waktu os.time sampai kapan tidak datang,
TerakhirDatang = os.time terakhir masuk antrean}.
]]
local L = {
	PELUANG = 0.3, -- peluang pelanggan baru adalah langganan
	PELUANG_FAVORIT = 0.8,
	JEDA_DETIK = 90, -- paling cepat datang lagi setelah pulang
	ABSEN_DETIK = 30 * 60, -- kecewa: tidak datang (sekitar 3 hari game)
	TIP_PER_KUNJUNGAN = 0.1,
	TIP_MAKS_KUNJUNGAN = 10,
	-- Hadiah sekali, saat kunjungan tepat mencapai angka ini.
	HADIAH = {[5] = {Uang = 100, XP = 40}, [10] = {Uang = 250, XP = 100}},
}

-- Wajah = nomor template di ServerStorage.NPCVariants; dipakai khusus langganan.
-- Favorit pertama menentukan level minimal orang itu mulai datang.
L.DAFTAR = {
	{Id = "sari", Nama = "Bu Sari", Wajah = 3, Tipe = "IbuBelanja", Favorit = {"TempeGoreng", "NasiPutih"}},
	{Id = "joko", Nama = "Pak Joko", Wajah = 8, Tipe = "Ojol", Favorit = {"TelurBalado", "NasiPutih"}},
	{Id = "dimas", Nama = "Dimas", Wajah = 12, Tipe = "Mahasiswa", Favorit = {"TahuGoreng", "TempeGoreng"}},
	{Id = "rina", Nama = "Rina", Wajah = 17, Tipe = "AnakKos", Favorit = {"TelurDadar", "Sambal"}},
	{Id = "harto", Nama = "Pak Harto", Wajah = 21, Tipe = "Kantoran", Favorit = {"AyamGoreng", "NasiPutih"}},
	{Id = "lilis", Nama = "Mbak Lilis", Wajah = 26, Tipe = "IbuBelanja", Favorit = {"SopSayur", "Perkedel"}},
}

local wajah = {}
for _, o in L.DAFTAR do wajah[o.Wajah] = true end
function L.WajahDipakai(nomor) return wajah[nomor] == true end

local function catatan(data, id)
	data.Langganan = data.Langganan or {}
	data.Langganan[id] = data.Langganan[id] or {Kunjungan = 0, Absen = 0}
	return data.Langganan[id]
end

function L.Kunjungan(data, id)
	local c = data.Langganan and data.Langganan[id]
	return c and c.Kunjungan or 0
end

function L.Absen(data, id, sekarang)
	local c = data.Langganan and data.Langganan[id]
	return c ~= nil and (c.Absen or 0) > sekarang
end

-- tersedia: {kunci = true} menu yang sudah terbuka. hadir: {id = true} sedang di warung.
-- terakhir: {id = os.time pulang} dalam sesi ini.
function L.Pilih(data, tersedia, hadir, terakhir, sekarang, acak)
	local calon = {}
	for _, o in L.DAFTAR do
		if tersedia[o.Favorit[1]] and not hadir[o.Id] and not L.Absen(data, o.Id, sekarang)
			and sekarang - (terakhir[o.Id] or 0) >= L.JEDA_DETIK then
			table.insert(calon, o)
		end
	end
	if #calon == 0 then return nil end
	return calon[(acak or math.random)(1, #calon)]
end

-- Pengali tip dari kunjungan SEBELUM yang sekarang.
function L.PengaliTip(kunjungan)
	return 1 + L.TIP_PER_KUNJUNGAN * math.min(kunjungan, L.TIP_MAKS_KUNJUNGAN)
end

function L.CatatDilayani(data, id)
	local c = catatan(data, id)
	c.Kunjungan += 1
	return c.Kunjungan
end

-- Isi buku langganan untuk ditampilkan. menu = CONFIG.MENU.
function L.Buku(data, menu, level, sekarang)
	local daftar = {}
	for _, o in L.DAFTAR do
		local n = L.Kunjungan(data, o.Id)
		local favorit = {}
		for _, kunci in o.Favorit do table.insert(favorit, menu[kunci] and menu[kunci].Nama or kunci) end
		local berikut = n < 5 and 5 or (n < 10 and 10 or nil)
		table.insert(daftar, {Id = o.Id, Nama = o.Nama, Favorit = favorit, Kunjungan = n,
			Berikut = berikut, Hadiah = berikut and L.HADIAH[berikut].Uang or nil,
			Kecewa = L.Absen(data, o.Id, sekarang),
			TerakhirDatang = data.Langganan and data.Langganan[o.Id] and data.Langganan[o.Id].TerakhirDatang or 0,
			Level = menu[o.Favorit[1]] and menu[o.Favorit[1]].Level or 1,
			Terbuka = level >= (menu[o.Favorit[1]] and menu[o.Favorit[1]].Level or 1),
			Tip = math.floor((L.PengaliTip(n) - 1) * 100 + 0.5)})
	end
	return daftar
end

function L.CatatDatang(data, id, sekarang)
	catatan(data, id).TerakhirDatang = sekarang
end

function L.CatatKecewa(data, id, sekarang)
	catatan(data, id).Absen = sekarang + L.ABSEN_DETIK
end

return L
