--[[
Dapur: aturan memasak. Murni; waktu diberikan pemanggil (os.time) supaya bisa dites.
Data per pemain ada di d.Pasok: Mentah[idBahan] = jumlah masakan,
Tungku["T1".."T2"] = {Menu, Mulai} selama ada yang dimasak.
]]
local K = require(game:GetService("ReplicatedStorage"):WaitForChild("KatalogPasok"))
local D = {}

local function siapkan(p)
	p.Mentah = p.Mentah or {}
	p.Tungku = p.Tungku or {}
	return p
end
D.siapkan = siapkan

local function kunci(nomor)
	if type(nomor) ~= "number" or nomor ~= math.floor(nomor) or nomor < 1 or nomor > K.TUNGKU then return nil end
	return "T" .. nomor
end

-- "Kosong" | "Masak" | "Matang" | "Gosong", dan sisa detik ke tahap berikutnya.
function D.keadaan(isi, sekarang)
	local resep = isi and K.RESEP[isi.Menu]
	if not resep then return "Kosong", 0 end
	local lewat, detik = sekarang - isi.Mulai, isi.Detik or resep.Detik
	if lewat < detik then return "Masak", detik - lewat end
	if lewat < detik + K.MATANG_DETIK then return "Matang", detik + K.MATANG_DETIK - lewat end
	return "Gosong", 0
end

-- Kembali nomor tungku, atau nil, alasan.
-- faktor: pengali lama masak (rice cooker).
function D.masak(p, menu, sekarang, faktor)
	siapkan(p)
	local resep = K.RESEP[menu]
	if not resep then return nil, "Resep tidak dikenal." end
	if (p.Mentah[resep.Bahan] or 0) < 1 then
		return nil, "Bahan " .. K.PerId[resep.Bahan].Nama .. " habis. Pesan di HP."
	end
	for nomor = 1, K.TUNGKU do
		if not p.Tungku["T" .. nomor] then
			p.Mentah[resep.Bahan] -= 1
			p.Tungku["T" .. nomor] = {Menu = menu, Mulai = sekarang,
				Detik = faktor and faktor ~= 1 and math.ceil(resep.Detik * faktor) or nil}
			return nomor
		end
	end
	return nil, "Semua tungku terpakai."
end

-- Matang: kembali menu, porsi. Gosong: menu, 0 (bahan hilang). Selain itu nil, alasan.
function D.angkat(p, nomor, sekarang)
	siapkan(p)
	local k = kunci(nomor)
	local isi = k and p.Tungku[k]
	if not isi then return nil, "Tungku kosong." end
	local tahap = D.keadaan(isi, sekarang)
	if tahap == "Masak" then return nil, "Belum matang." end
	p.Tungku[k] = nil
	return isi.Menu, tahap == "Matang" and K.RESEP[isi.Menu].Porsi or 0
end

-- Keluar di tengah memasak: bahan yang belum diangkat dikembalikan.
function D.kembalikan(p)
	siapkan(p)
	for k, isi in pairs(p.Tungku) do
		local resep = K.RESEP[isi.Menu]
		if resep then p.Mentah[resep.Bahan] = (p.Mentah[resep.Bahan] or 0) + 1 end
		p.Tungku[k] = nil
	end
end

function D.adaBahan(p)
	siapkan(p)
	for _, n in pairs(p.Mentah) do if n > 0 then return true end end
	return next(p.Tungku) ~= nil
end

return D
