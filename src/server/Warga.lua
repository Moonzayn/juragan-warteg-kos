--[[
Warga: orang lalu-lalang di depan warteg, ada atau tidak ada yang melayani.
Mereka menyapa atau menegur pemain yang dekat, dan yang jalan berdua mengobrol.
Hanya suasana: tidak memesan, tidak membayar, tidak mengubah reputasi.
Model memakai tag PelangganWarteg supaya digambar dan dianimasikan client.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Gerak = require(ServerScriptService:WaitForChild("GerakPelanggan", 10))
local Obrolan = require(ServerScriptService:WaitForChild("Obrolan", 10))

local Warga = {
	MAKS = 5, MAKS_MALAM = 2,
	JEDA = {5, 11}, -- detik antar kemunculan
	JARAK_SAPA = 30, -- stud dari pemain
	JEDA_SAPA = 9, -- detik antar sapaan ke pemain, supaya tidak berisik
	PELUANG_BERDUA = 0.35,
}

local jumlah, sapaTerakhir = 0, 0

local function ucap(model, teks)
	if teks and model.Parent then
		model:SetAttribute("Ucapan", teks)
		model:SetAttribute("UcapanSejak", workspace:GetServerTimeNow())
	end
end

local function pemainDekat(posisi)
	local dekat, jarak
	for _, p in Players:GetPlayers() do
		local akar = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if akar then
			local j = (akar.Position - posisi).Magnitude
			if j <= Warga.JARAK_SAPA and (not jarak or j < jarak) then dekat, jarak = akar.Position, j end
		end
	end
	return dekat
end

-- Kalimat untuk pemain menurut keadaan warung.
local function sapaan(keadaan)
	local k = {Jam = keadaan.Jam, Cuaca = keadaan.Cuaca, Lauk = {}}
	local sebab = "Sapaan"
	if not keadaan.Buka then sebab = "TegurTutup"
	elseif keadaan.MejaKotor and math.random() < 0.6 then sebab = "TegurKotor"
	elseif keadaan.RatingJelek and math.random() < 0.4 then sebab = "TegurRating"
	elseif not keadaan.Melayani and math.random() < 0.6 then sebab = "TegurBelumBuka" end
	return Obrolan.Pilih(sebab, k)
end

local function yawKe(dari, ke)
	return math.atan2(-(ke.X - dari.X), -(ke.Z - dari.Z))
end

local function jalanKe(model, titik, laju, yaw)
	return Gerak.Jalan(model, titik, laju, yaw, {Tunda = 3, Tetap = 1})
end

local function hapus(model)
	Gerak.Lupakan(model)
	if model.Parent then model:Destroy() end
	jumlah -= 1
end

-- opsi: Tempat, Buat() -> model siap (belum di workspace), Animasi(model, nama),
-- Keadaan() -> {Buka, Melayani, MejaKotor, RatingJelek, Jam, Cuaca}
function Warga.Munculkan(opsi, berdua)
	local tempat = opsi.Tempat
	local nama = {}
	for n in tempat.Asal do table.insert(nama, n) end
	table.sort(nama)
	if #nama < 2 then return end
	local a = table.remove(nama, math.random(1, #nama))
	local b = nama[math.random(1, #nama)]
	local asal, tujuan = tempat.Asal[a], tempat.Asal[b]
	-- Lewat depan warteg: sedikit di luar ekor antrean.
	local luar = tempat.Gerbang - tempat.Slot[1]
	luar = Vector3.new(luar.X, 0, luar.Z).Unit
	local tengah = tempat.Gerbang + luar * (3 + math.random() * 3)
	local laju = 3.6 + math.random() * 1.4

	local rombongan = {}
	for i = 1, berdua and 2 or 1 do
		local model = opsi.Buat()
		if not model then break end
		local samping = luar * (i - 1) * 2.2
		model.Name = "Warga_" .. a .. b .. "_" .. tostring(math.random(100000, 999999))
		local arah = tengah - asal
		Gerak.Siapkan(model, asal + samping, math.atan2(-arah.X, -arah.Z))
		opsi.Animasi(model, "AntreIdle")
		model.Parent = workspace
		task.defer(function() CollectionService:AddTag(model, "PelangganWarteg") end)
		jumlah += 1
		table.insert(rombongan, {Model = model, Samping = samping})
	end

	local tiba = 0
	for i, orang in rombongan do
		task.spawn(function()
			local model = orang.Model
			local titik = table.clone(Gerak.Rute("WargaDatang" .. a, asal, tengah))
			titik[#titik] += orang.Samping
			if not jalanKe(model, titik, laju) then hapus(model) return end

			local posisi = model:GetPivot().Position
			local pemain = pemainDekat(posisi)
			if i == 1 and pemain and os.clock() - sapaTerakhir >= Warga.JEDA_SAPA then
				sapaTerakhir = os.clock()
				jalanKe(model, {posisi}, laju, yawKe(posisi, pemain))
				opsi.Animasi(model, "AntreIdle")
				ucap(model, sapaan(opsi.Keadaan()))
				task.wait(3)
			end
			if #rombongan == 2 then
				-- Berhenti sebentar dan mengobrol bergantian.
				tiba += 1
				local batas = os.clock() + 6
				while tiba < 2 and os.clock() < batas do task.wait(0.25) end
				opsi.Animasi(model, "AntreIdle")
				local keadaan = opsi.Keadaan()
				local k = {Jam = keadaan.Jam, Cuaca = keadaan.Cuaca, Lauk = {}}
				if i == 2 then task.wait(3) end
				rombongan.Percakapan = rombongan.Percakapan or Obrolan.Percakapan(k)
				for giliran = i, 4, 2 do
					ucap(model, rombongan.Percakapan[giliran])
					task.wait(6)
				end
			end

			model:SetAttribute("Pulang", true) -- client memudarkan di ujung rute
			jalanKe(model, Gerak.Rute("WargaPergi" .. b, tengah, tujuan), laju)
			hapus(model)
		end)
	end
end

function Warga.Mulai(opsi)
	task.spawn(function()
		while true do
			task.wait(math.random(Warga.JEDA[1], Warga.JEDA[2]))
			local jam = opsi.Keadaan().Jam
			local maks = (jam >= 22 or jam < 5) and Warga.MAKS_MALAM or Warga.MAKS
			local berdua = math.random() < Warga.PELUANG_BERDUA
			if jumlah + (berdua and 2 or 1) <= maks and #Players:GetPlayers() > 0 then
				Warga.Munculkan(opsi, berdua)
			end
		end
	end)
end

return Warga
