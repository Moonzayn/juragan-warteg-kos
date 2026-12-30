--[[
ReplicatedStorage/KatalogPasok: tabel bahan dan pemasok Pasok W.
Client memakainya untuk pratinjau; server selalu menghitung ulang dengan fungsi yang sama.
Harga disetel agar modal sekitar 40-70% dari harga jual, supaya pemain harus mengatur uang.
Pesanan datang sebagai BAHAN MENTAH (keputusan pemilik): satu "masakan" per lauk di
"Hasil" (telur satu tray = dua masakan), lalu dimasak di dapur menjadi porsi.
"Bahan" masuk gudang (minuman dan bumbu).
]]
local K = {}
K.BAHAN = {
	{Id="Beras", Nama="Beras", Satuan="karung 5 kg", Harga=130, Ikon="🌾", Hasil={NasiPutih=50}},
	{Id="Kangkung", Nama="Kangkung", Satuan="ikat 1 kg", Harga=40, Ikon="🥬", Hasil={Kangkung=12}},
	{Id="Kentang", Nama="Kentang", Satuan="kantong 2 kg", Harga=70, Ikon="🥔", Hasil={Perkedel=20}},
	{Id="Tempe", Nama="Tempe", Satuan="papan 1 kg", Harga=48, Ikon="🟫", Hasil={TempeGoreng=16}},
	{Id="Ayam", Nama="Ayam", Satuan="paket 2 kg", Harga=104, Ikon="🍗", Hasil={AyamGoreng=12}},
	{Id="Daging", Nama="Daging sapi", Satuan="paket 1 kg", Harga=96, Ikon="🥩", Hasil={Rendang=8}},
	{Id="Telur", Nama="Telur", Satuan="tray 30 butir", Harga=110, Ikon="🥚", Hasil={TelurDadar=15, TelurBalado=15}},
	{Id="SayurSop", Nama="Sayur sop", Satuan="paket 2 kg", Harga=80, Ikon="🥕", Hasil={SopSayur=20}},
	{Id="Tahu", Nama="Tahu", Satuan="kotak 20", Harga=60, Ikon="⬜", Hasil={TahuGoreng=20}},
	{Id="Ikan", Nama="Ikan kembung", Satuan="paket 2 kg", Harga=100, Ikon="🐟", Hasil={IkanKembung=12}},
	{Id="Cabai", Nama="Cabai & bumbu balado", Satuan="paket 1 kg", Harga=48, Ikon="🌶", Hasil={Sambal=25}},
	{Id="Usus", Nama="Usus ayam", Satuan="paket 1 kg", Harga=64, Ikon="🍢", Hasil={SateUsus=20}},
	{Id="Terong", Nama="Terong", Satuan="keranjang 2 kg", Harga=68, Ikon="🍆", Hasil={TerongBalado=20}},
	{Id="Jagung", Nama="Jagung", Satuan="keranjang 2 kg", Harga=44, Ikon="🌽", Hasil={BakwanJagung=20}},
	{Id="Bumbu", Nama="Bumbu & minyak", Satuan="dus kecil", Harga=48, Ikon="🛢", Bahan={Bumbu=60}},
	{Id="Teh", Nama="Teh", Satuan="dus 40 kantong", Harga=35, Ikon="🍵", Bahan={Teh=40}},
	{Id="Jeruk", Nama="Jeruk", Satuan="keranjang 3 kg", Harga=60, Ikon="🍊", Bahan={Jeruk=24}},
	{Id="Gula", Nama="Gula & es", Satuan="dus", Harga=55, Ikon="🧊", Bahan={Gula=50}},
}
K.PEMASOK = {
	{Id="Grosir", Nama="Grosir Hemat", Faktor=0.9, Ongkir=10, Gratis=400, Detik=180},
	{Id="Pasar", Nama="Pasar Pagi", Faktor=1.0, Ongkir=15, Gratis=500, Detik=120},
	{Id="Kilat", Nama="Kilat Dapur", Faktor=1.2, Ongkir=30, Detik=75},
}
K.BAHAN_AWAL = {Bumbu=60, Teh=40, Jeruk=24, Gula=50}
K.MAKS_JUMLAH, K.MAKS_JENIS, K.MAKS_AKTIF = 20, 12, 3
K.BATAL_DETIK, K.MENIPIS = 15, 5

K.PerId, K.PemasokId = {}, {}
for _, b in K.BAHAN do K.PerId[b.Id] = b end
for _, p in K.PEMASOK do K.PemasokId[p.Id] = p end

-- ===== Harga pasar =====
-- Tiap hari beberapa bahan naik atau turun. Ditentukan dari nomor hari saja,
-- supaya server dan pratinjau client menghitung angka yang sama. Hari 1 normal.
local NAIK = {1.2, 1.3, 1.45}
local TURUN = {0.85, 0.9}
function K.pasar(hari)
	local faktor = {}
	hari = math.floor(tonumber(hari) or 1)
	if hari <= 1 then return faktor end
	local urut = {}
	for i, b in K.BAHAN do
		local v = (hari * 1009 + i * 7919) % 2147483647
		for _ = 1, 3 do v = (v * 48271) % 2147483647 end
		urut[i] = {Id = b.Id, Acak = v}
	end
	table.sort(urut, function(a, b) return a.Acak < b.Acak end)
	local naik, turun = 2 + urut[1].Acak % 2, 1 + urut[2].Acak % 2
	for i = 1, naik do faktor[urut[i].Id] = NAIK[1 + urut[i].Acak % #NAIK] end
	for i = naik + 1, naik + turun do faktor[urut[i].Id] = TURUN[1 + urut[i].Acak % #TURUN] end
	return faktor
end

function K.hargaSatuan(idBahan, hari)
	local b = K.PerId[idBahan]
	return math.floor(b.Harga * (K.pasar(hari)[idBahan] or 1) + 0.5)
end

-- keranjang = {[idBahan] = jumlah}. Kembali nil, alasan bila tidak sah.
function K.hitung(keranjang, idPemasok, hari)
	local pemasok = type(idPemasok) == "string" and K.PemasokId[idPemasok]
	if not pemasok or type(keranjang) ~= "table" then return nil, "Pesanan tidak sah." end
	local jenis = 0
	for id, n in pairs(keranjang) do
		if not K.PerId[id] or type(n) ~= "number" or n ~= math.floor(n) or n < 1 or n > K.MAKS_JUMLAH then
			return nil, "Jumlah harus 1–" .. K.MAKS_JUMLAH .. " per bahan."
		end
		jenis += 1
	end
	if jenis == 0 then return nil, "Keranjang kosong." end
	if jenis > K.MAKS_JENIS then return nil, "Maksimal " .. K.MAKS_JENIS .. " jenis bahan." end
	local baris, subtotal, diskon = {}, 0, 0
	for _, b in K.BAHAN do
		local n = keranjang[b.Id]
		if n then
			local penuh = K.hargaSatuan(b.Id, hari) * pemasok.Faktor * n
			local potong = n >= 10 and 0.10 or (n >= 5 and 0.05 or 0)
			local harga = math.floor(penuh * (1 - potong) + 0.5)
			table.insert(baris, {Id = b.Id, Nama = b.Nama, Jumlah = n, Harga = harga})
			subtotal += harga
			diskon += math.floor(penuh + 0.5) - harga
		end
	end
	local ongkir = (pemasok.Gratis and subtotal >= pemasok.Gratis) and 0 or pemasok.Ongkir
	return {Baris = baris, Subtotal = subtotal, Diskon = diskon, Ongkir = ongkir,
		Total = subtotal + ongkir, Detik = pemasok.Detik}
end

-- ===== Dapur =====
K.TUNGKU = 2
K.MATANG_DETIK = 30 -- batas mengangkat setelah matang; lewat itu gosong
local DETIK_MASAK = {NasiPutih = 30, Kangkung = 15, Perkedel = 25, TempeGoreng = 20, AyamGoreng = 35,
	Rendang = 50, TelurDadar = 15, TelurBalado = 25, SopSayur = 30, TahuGoreng = 20, IkanKembung = 30,
	Sambal = 15, SateUsus = 25, TerongBalado = 25, BakwanJagung = 20}
-- K.RESEP[namaLauk] = {Bahan = idBahan, Porsi, Detik}; K.URUT_RESEP urut katalog.
K.RESEP, K.URUT_RESEP = {}, {}
for _, b in K.BAHAN do
	local nama = {}
	for lauk in pairs(b.Hasil or {}) do table.insert(nama, lauk) end
	table.sort(nama)
	for _, lauk in nama do
		K.RESEP[lauk] = {Bahan = b.Id, Porsi = b.Hasil[lauk], Detik = DETIK_MASAK[lauk] or 20}
		table.insert(K.URUT_RESEP, lauk)
	end
end

-- Jumlah masakan dari satu unit bahan.
function K.masakanPerUnit(idBahan)
	local n = 0
	for _ in pairs(K.PerId[idBahan] and K.PerId[idBahan].Hasil or {}) do n += 1 end
	return n
end

-- Bahan mentah dari satu pesanan: {[idBahan] = jumlah masakan}.
function K.mentah(keranjang)
	local mentah = {}
	for id, n in pairs(keranjang) do
		local per = K.masakanPerUnit(id)
		if per > 0 then mentah[id] = (mentah[id] or 0) + per * n end
	end
	return mentah
end

-- Isi satu pesanan: porsi lauk yang BISA dimasak darinya, dan bahan gudang.
function K.isi(keranjang)
	local lauk, bahan = {}, {}
	for id, n in pairs(keranjang) do
		local b = K.PerId[id]
		if b then
			for nama, porsi in pairs(b.Hasil or {}) do lauk[nama] = (lauk[nama] or 0) + porsi * n end
			for nama, porsi in pairs(b.Bahan or {}) do bahan[nama] = (bahan[nama] or 0) + porsi * n end
		end
	end
	return lauk, bahan
end

-- Bahan pertama yang menghasilkan lauk tertentu (untuk "Pesan Ulang").
function K.bahanUntuk(namaLauk)
	for _, b in K.BAHAN do
		if b.Hasil and b.Hasil[namaLauk] then return b.Id end
	end
	return nil
end
return K
