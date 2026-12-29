-- Semua koordinat relatif terhadap area aman CoreUISafeInsets (piksel).
-- Dipakai bersama oleh HUD normal, cuaca, dan melayani.
local HUD = {}

function HUD.atas(w, h, s, desktop, normal)
	local sempit = w < 560
	local pendek = not normal and not desktop and w >= 480 and h < 480
	local jam = desktop and math.floor(132*s) or math.min(210, math.floor(w*.46))
	local tinggi = desktop and math.max(36, math.floor(43*s)) or 38
	local lebarBon = desktop and math.floor(307*s)
		or (sempit and not pendek and math.min(w-16, 360) or math.clamp(math.floor(w*.49),248,300))
	-- Di landscape pendek, sisakan pojok kanan untuk seluruh bon.
	local kananJam = pendek and 20 + lebarBon or 12
	local yJam = 8
	if pendek and w - kananJam - jam < 220 then
		kananJam, yJam = w - jam - 10, 62
	end
	return {
		jam = jam, kananJam = kananJam, yJam = yJam, tinggiJam = tinggi,
		uang = sempit and math.min(196, w - jam - 32) or 196,
		lebarBon = lebarBon, yBon = pendek and 8 or math.max(8 + tinggi + 10, desktop and math.floor(h*.099) or 62),
		yMenu = yJam + tinggi + 12, sempit = sempit,
	}
end

function HUD.bar(w, desktop, s)
	local tepi = desktop and 16 or 8
	local sajikan = desktop and math.floor(264*s) or math.floor((w-32)*.50)
	-- Luangkan tempat untuk pembesaran SAJIKAN tanpa menimpa Stok.
	local jarak = math.max(desktop and 14 or 8, math.ceil(sajikan*.045) + 5)
	local ruang = w - 2*(tepi+jarak)
	local keluar = desktop and math.floor(127*s) or math.floor(ruang*.22)
	local stok = desktop and math.floor(196*s) or math.floor(ruang*.28)
	if not desktop then sajikan = ruang - keluar - stok end
	local xSajikan = w - tepi - sajikan
	local xStok = xSajikan - jarak - stok
	local awal, akhir = tepi + keluar + 12, xStok - 12
	return {
		tepi=tepi, keluar=keluar, stok=stok, sajikan=sajikan, xStok=xStok, xSajikan=xSajikan,
		hintX=math.floor((awal+akhir)/2), hintW=math.max(0, math.min(513, akhir-awal)),
	}
end

-- Gunakan ruang di atas hitbox yang diproyeksikan. Bon padat menyatukan
-- timer dan hitungan di kepala. Daftar yang panjang tetap dapat digulir.
function HUD.bon(atas, h, desktop, s, jumlah, salah, batas, barH)
	local n = math.max(1, jumlah + salah)
	local dasar = (jumlah <= 2 and 180 or (jumlah == 3 and 222 or 232)) + 34*salah
	local y, w = atas.yBon, atas.lebarBon
	local maks = math.min(math.floor(h*.36), math.floor((batas or h) - y - 6))
	-- Jika pitch turun sampai area bon habis, manfaatkan ruang hint
	-- di bar desktop. Jangan menutupi permukaan baki belakang.
	local diBar = desktop and barH and maks < 54
	if diBar then
		maks, y = barH-10, h-barH+5
		w = math.max(300,w)
	end
	local tinggi = math.max(54, math.min(maks, math.floor(dasar*s)))
	local kepala, kaki = math.floor(44*s), math.floor(40*s)
	local ringkas = diBar or not desktop or tinggi < kepala + kaki + 8 + 20*n + (n-1)*2
	local kolom = 1
	if ringkas then
		kepala, kaki = maks < 80 and 22 or 26, 0
		kolom = w >= 248 and 2 or 1
		if maks < 90 and w >= 270 and n >= 5 then kolom = 3 end
		if maks < 66 and w >= 270 and n >= 3 then kolom = 3 end
		tinggi = math.min(math.max(54, maks), kepala + 8 + math.ceil(n/kolom)*24)
	end
	local baris = math.ceil(n/kolom)
	-- HP layar pendek: dua baris harus muat tanpa digulir, jadi kepala dan sela dirapatkan.
	local sela, minimal = 8, ringkas and 17 or 20
	if ringkas and maks < 66 and baris >= 2 then
		kepala, sela, minimal = 20, 4, 14
		tinggi = math.max(54, maks)
	end
	local ruang = tinggi - kepala - kaki - sela
	local tinggiBaris = math.max(minimal, math.floor((ruang - (baris-1)*2)/baris))
	local kanvas = baris * (tinggiBaris+2) - 2
	return {
		y=y, w=w, h=tinggi, diBar=diBar, kepala=kepala, kaki=kaki, ringkas=ringkas,
		kolom=kolom, baris=tinggiBaris, ruang=ruang, kanvas=kanvas,
	}
end

-- Tempatkan label di luar bidang klik. Coba sisi lain bila terhalang
-- oleh baki tetangga, bon, atau bar bawah. Posisi badge menjauhi lauk.
function HUD.label(r, ruang, lebar, bawah, w, h, fokus)
	if w+8 > lebar then return end
	local x = math.clamp((r.x1+r.x2)*.5, w*.5+4, lebar-w*.5-4)
	local kiri, kanan = x-w*.5, x+w*.5
	local function kosong(y)
		if y < 4 or y+h+4 > bawah then return false end
		for _, lain in ipairs(ruang) do
			if kiri < lain.x2+2 and kanan > lain.x1-2 and y < lain.y2+2 and y+h > lain.y1-2 then
				return false
			end
		end
		return true
	end
	for _, y in ipairs({r.y2+4, r.y1-h-4}) do
		if kosong(y) then
			table.insert(ruang,{x1=kiri,x2=kanan,y1=y,y2=y+h})
			return x,y
		end
	end
	-- Pada HP hanya label aktif yang tampil. Cari celah terdekat di
	-- atas/bawah kedua baris saat layar terlalu pendek untuk sela baki.
	if fokus then
		local terbaik, jarak = nil, math.huge
		for _, lain in ipairs(ruang) do
			for _, y in ipairs({lain.y1-h-4, lain.y2+4}) do
				local d = math.abs(y+h*.5 - (r.y1+r.y2)*.5)
				if d < jarak and kosong(y) then terbaik, jarak = y, d end
			end
		end
		if terbaik then return x,terbaik end
	end
end

return HUD
