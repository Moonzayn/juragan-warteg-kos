--[[
TataLetak: daftar barang yang bisa dipindah, tempat yang boleh dipakai, dan
aturan sah/tidaknya sebuah posisi. Dipakai client untuk pratinjau dan server
untuk memutuskan (server yang berlaku).
Posisi = {x, z, r}; r = putaran kelipatan 90 derajat (0..3). Untuk barang
dinding, r menentukan arah muka dindingnya.
]]
local T = {}
T.PETAK = 0.5

-- W = lebar sepanjang X, D = sepanjang Z pada r = 0.
T.OBJEK = {
	Meja1 = {Nama = "Meja Makan 1", W = 5.4, D = 5.9, Asal = {x = -8, z = 3, r = 0}, Meja = true, Dudukan = 2.68},
	Meja2 = {Nama = "Meja Makan 2", W = 5.4, D = 5.9, Asal = {x = -6.25, z = -9.3, r = 0}, Meja = true, Dudukan = 2.68},
	Kompor = {Nama = "Kompor & Meja Dapur", W = 10, D = 5.4, Asal = {x = -14, z = -10.6, r = 0}, Dudukan = 3.5},
	Gerobak = {Nama = "Gerobak", W = 8, D = 4.4, Asal = {x = -27.6, z = 17, r = 0}},
	Kulkas = {Nama = "Kulkas Minuman", W = 4.1, D = 2.9, Asal = {x = -31, z = -5.9, r = 0}},
	PapanMenu = {Nama = "Papan Menu", W = 5.7, D = 1, Asal = {x = -27, z = 11, r = 0}},
	PotBesar = {Nama = "Pot Tanaman Besar", W = 3.6, D = 2.5, Asal = {x = -34, z = 7.2, r = 0}},
	PapanWarung = {Nama = "Papan Nama Warung", W = 9.3, D = 0.4, Asal = {x = -21, z = 11, r = 0}, Dinding = true, Tinggi = 8.4},
	-- Barang belian (id sama dengan KatalogPerabot).
	MejaTeras = {Nama = "Set Meja Teras", W = 5.4, D = 5.9, Asal = {x = 0.5, z = -3, r = 0}, Meja = true, Dudukan = 2.68, Beli = true},
	Kipas = {Nama = "Kipas Angin", W = 1.8, D = 1.8, Asal = {x = -30.5, z = 9, r = 0}, Beli = true},
	TV = {Nama = "TV Dinding", W = 4.5, D = 0.4, Asal = {x = -25, z = -13.5, r = 0}, Dinding = true, Tinggi = 7.5, Beli = true},
	Dispenser = {Nama = "Dispenser Air", W = 1.4, D = 1.4, Asal = {x = -35, z = -12, r = 0}, Beli = true},
	RiceCooker = {Nama = "Rice Cooker", W = 1.3, D = 1.3, Asal = {x = -10, z = -10.5, r = 0}, Atas = true, Beli = true},
	Toples = {Nama = "Toples Kerupuk", W = 1.2, D = 1.2, Asal = {x = -13.5, z = -1, r = 0}, Atas = true, Beli = true},
	Wastafel = {Nama = "Wastafel", W = 2, D = 1.8, Asal = {x = -36.5, z = -6, r = 0}, Beli = true},
	Tanaman = {Nama = "Tanaman Hias", W = 1.6, D = 1.6, Asal = {x = -36.5, z = 3.5, r = 0}, Beli = true},
}
T.URUT = {"Meja1", "Meja2", "MejaTeras", "Kompor", "Gerobak", "Kulkas", "PapanWarung", "PapanMenu", "PotBesar",
	"Kipas", "TV", "Dispenser", "RiceCooker", "Toples", "Wastafel", "Tanaman"}

-- Lantai yang boleh dipakai.
T.AREA = {
	{-37.8, 5.6, -14, 19.4}, -- warung, teras samping, dan halaman depan sampai tepi jalan
}
-- Tempat yang harus tetap kosong.
T.LARANGAN = {
	{-28.8, -19, -13.7, -5.9, "tempatmu melayani"},
	{-28.9, -18.8, -5.9, -1.4, "etalase"},
	{-36.5, -28.2, -2.6, 0.8, "meja kasir"},
	{-25, -10.9, -1.4, 8.6, "jalur antrean dan kasir"},
	{-35, -30, 11, 14.6, "tempat kurir menunggu"},
}
-- Dinding/lis tempat barang gantung. Sumbu = arah panjang dinding.
T.DINDING = {
	{Nama = "lis depan", Sumbu = "x", Di = 11, Dari = -34, Sampai = -8, r = 0},
	{Nama = "dinding belakang", Sumbu = "x", Di = -13.5, Dari = -37, Sampai = -5, r = 0},
	{Nama = "dinding samping", Sumbu = "z", Di = -37.5, Dari = -13, Sampai = 8, r = 1},
}
-- Permukaan tetap untuk barang kecil (selain meja yang bisa dipindah).
T.PERMUKAAN = {
	{-17.5, -12.5, -2.3, 0.3, 3.8}, -- meja kasir
}

function T.bulat(n) return math.floor(n / T.PETAK + 0.5) * T.PETAK end

function T.ukuran(kunci, r)
	local o = T.OBJEK[kunci]
	if r % 2 == 1 then return o.D, o.W end
	return o.W, o.D
end

function T.kotak(kunci, p)
	local w, d = T.ukuran(kunci, p.r)
	return p.x - w / 2, p.x + w / 2, p.z - d / 2, p.z + d / 2
end

-- Kotak 1 = x a0..a1, z b0..b1; kotak 2 = x c0..c1, z d0..d1.
local function tumpang(a0, a1, b0, b1, c0, c1, d0, d1)
	return a0 < c1 - 0.05 and a1 > c0 + 0.05 and b0 < d1 - 0.05 and b1 > d0 + 0.05
end

-- Tinggi permukaan di titik (x, z), atau nil bila tidak ada meja di situ.
function T.permukaan(x, z, semua)
	for _, s in T.PERMUKAAN do
		if x >= s[1] and x <= s[2] and z >= s[3] and z <= s[4] then return s[5] end
	end
	for kunci, p in semua do
		local o = T.OBJEK[kunci]
		if o and o.Dudukan then
			local x0, x1, z0, z1 = T.kotak(kunci, p)
			-- Meja makan: daun mejanya hanya di tengah (kursi ada di sisi).
			if o.Meja then
				if p.r % 2 == 0 then z0, z1 = p.z - 1.4, p.z + 1.4 else x0, x1 = p.x - 1.4, p.x + 1.4 end
			end
			if x >= x0 and x <= x1 and z >= z0 and z <= z1 then return o.Dudukan end
		end
	end
	return nil
end

-- Untuk barang dinding: posisi di dinding yang paling dekat dengan titik (x, z).
function T.tempelDinding(kunci, x, z)
	local setengah = T.OBJEK[kunci].W / 2
	local hasil, jarak
	for _, d in T.DINDING do
		local u = d.Sumbu == "x" and x or z
		u = math.clamp(T.bulat(u), d.Dari + setengah, d.Sampai - setengah)
		local px, pz = d.Sumbu == "x" and u or d.Di, d.Sumbu == "x" and d.Di or u
		local j = (px - x) ^ 2 + (pz - z) ^ 2
		if not jarak or j < jarak then hasil, jarak = {x = px, z = pz, r = d.r}, j end
	end
	return hasil
end

-- semua = {[kunci] = {x, z, r}} barang yang sedang terpasang.
-- Kembali true, atau false + alasan.
function T.sah(kunci, p, semua)
	local o = T.OBJEK[kunci]
	if not o then return false, "Barang tidak dikenal." end
	if type(p) ~= "table" or type(p.x) ~= "number" or type(p.z) ~= "number" or type(p.r) ~= "number"
		or p.x ~= p.x or p.z ~= p.z or p.r ~= math.floor(p.r) or p.r < 0 or p.r > 3 then
		return false, "Posisi tidak sah."
	end
	local x0, x1, z0, z1 = T.kotak(kunci, p)
	if o.Dinding then
		local cocok = false
		for _, d in T.DINDING do
			local u, v = d.Sumbu == "x" and p.x or p.z, d.Sumbu == "x" and p.z or p.x
			if p.r == d.r and math.abs(v - d.Di) < 0.3 and u - o.W / 2 >= d.Dari - 0.05 and u + o.W / 2 <= d.Sampai + 0.05 then cocok = true end
		end
		if not cocok then return false, "Barang ini harus menempel di dinding atau lis depan." end
		for lain, q in semua do
			local ol = T.OBJEK[lain]
			if lain ~= kunci and ol and ol.Dinding and q.r == p.r then
				local a0, a1, b0, b1 = T.kotak(lain, q)
				if tumpang(x0, x1, z0, z1, a0, a1, b0, b1) then return false, "Menimpa " .. ol.Nama .. "." end
			end
		end
		return true
	end
	if o.Atas then
		if not T.permukaan(p.x, p.z, semua) then return false, "Taruh di atas meja atau meja dapur." end
		for lain, q in semua do
			local ol = T.OBJEK[lain]
			if lain ~= kunci and ol and ol.Atas then
				local a0, a1, b0, b1 = T.kotak(lain, q)
				if tumpang(x0, x1, z0, z1, a0, a1, b0, b1) then return false, "Menimpa " .. ol.Nama .. "." end
			end
		end
		return true
	end
	local didalam = false
	for _, a in T.AREA do
		if x0 >= a[1] and x1 <= a[2] and z0 >= a[3] and z1 <= a[4] then didalam = true end
	end
	if not didalam then return false, "Di luar lahan warungmu." end
	for _, l in T.LARANGAN do
		if tumpang(x0, x1, z0, z1, l[1], l[2], l[3], l[4]) then return false, "Menghalangi " .. l[5] .. "." end
	end
	for lain, q in semua do
		local ol = T.OBJEK[lain]
		if lain ~= kunci and ol and not ol.Dinding and not ol.Atas then
			local a0, a1, b0, b1 = T.kotak(lain, q)
			if tumpang(x0, x1, z0, z1, a0, a1, b0, b1) then return false, "Menimpa " .. ol.Nama .. "." end
		end
	end
	return true
end

return T
