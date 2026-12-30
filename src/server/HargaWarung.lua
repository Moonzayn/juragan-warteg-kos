--[[
HargaWarung: harga jual tiap menu yang diatur pemain, dan reaksi pelanggan.
"Harga wajar" ikut naik-turun mengikuti harga bahan di pasar. Semua dihitung
server; client hanya mengirim angka yang diusulkan.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local K = require(ReplicatedStorage:WaitForChild("KatalogPasok"))

local M = {DAFTAR = {}, PerId = {}}

-- Diisi MelayaniServer dari tabel menunya, supaya harga dasar hanya ada di satu tempat.
function M.daftar(id, nama, dasar, bahan, level)
	if M.PerId[id] then return end
	local o = {Id = id, Nama = nama, Dasar = dasar, Level = level or 1, Bahan = bahan or {K.bahanUntuk(id)}}
	M.PerId[id] = o
	table.insert(M.DAFTAR, o)
	table.sort(M.DAFTAR, function(a, b)
		if (#a.Bahan > 1) ~= (#b.Bahan > 1) then return #b.Bahan > 1 end -- minuman di bawah
		return a.Nama < b.Nama
	end)
end

function M.batas(id)
	local d = M.PerId[id].Dasar
	return math.max(1, math.floor(d * 0.7)), math.ceil(d * 1.6)
end

function M.harga(data, id)
	local o = M.PerId[id]
	local atur = data and data.HargaJual and data.HargaJual[id]
	if not atur then return o.Dasar end
	local bawah, atas = M.batas(id)
	return math.clamp(atur, bawah, atas)
end

-- Harga yang dianggap pantas hari itu: 70% perubahan harga bahan ikut terasa.
function M.wajar(id, hari)
	local o, pasar = M.PerId[id], K.pasar(hari)
	local total, n = 0, 0
	for _, b in o.Bahan do
		total += pasar[b] or 1
		n += 1
	end
	local faktor = n > 0 and total / n or 1
	return o.Dasar * (1 + 0.7 * (faktor - 1))
end

function M.modalPerPorsi(id, hari)
	local resep = K.RESEP[id]
	if not resep then return nil end
	return K.hargaSatuan(resep.Bahan, hari) / K.masakanPerUnit(resep.Bahan) / resep.Porsi
end

function M.rasio(data, daftarId, hari)
	local harga, wajar = 0, 0
	for _, id in daftarId do
		if M.PerId[id] then
			harga += M.harga(data, id)
			wajar += M.wajar(id, hari)
		end
	end
	return wajar > 0 and harga / wajar or 1
end

-- Tingkat, peluang batal beli, pengali tip.
function M.reaksi(rasio)
	if rasio <= 0.9 then
		return {Tingkat = "Murah", Pergi = 0, Tip = 1.5}
	elseif rasio <= 1.15 then
		return {Tingkat = "Wajar", Pergi = 0, Tip = 1}
	elseif rasio <= 1.35 then
		return {Tingkat = "Mahal", Pergi = (rasio - 1.1) * 1.2, Tip = 0.5}
	end
	return {Tingkat = "Kemahalan", Pergi = math.min(0.85, (rasio - 1.1) * 1.5), Tip = 0}
end

function M.atur(data, id, harga)
	if type(id) ~= "string" or not M.PerId[id] then return false, "Menu tidak dikenal." end
	if type(harga) ~= "number" or harga ~= math.floor(harga) then return false, "Harga tidak sah." end
	local bawah, atas = M.batas(id)
	if harga < bawah or harga > atas then return false, "Harga harus Rp" .. bawah .. " sampai Rp" .. atas .. "." end
	data.HargaJual[id] = harga ~= M.PerId[id].Dasar and harga or nil
	return true
end

return M
