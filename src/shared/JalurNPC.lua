--[[
JalurNPC (ReplicatedStorage): rumus jalan NPC yang dipakai server dan client.
Server menulis satu atribut teks "JalurNPC" per perjalanan; client menghitung
posisi tiap frame dari jam server. Jadi tidak ada CFrame yang dikirim per frame,
dan server maupun client selalu sepakat NPC sedang di mana.
Urutan perjalanan: putar badan di tempat -> jalan -> putar ke arah akhir.
]]
local Jalur = {}

Jalur.ATRIBUT = "JalurNPC"
-- Satu putaran klip Jalan menempuh ~2,44 stud (kaki 1,30 stud, ayun 28 derajat)
-- dalam 0,958 detik. Kecepatan klip = laju / angka ini supaya kaki tidak meluncur.
Jalur.LAJU_ALAMI_KLIP = 2.55
local PUTAR_PER_DETIK = math.rad(400)
local RADIUS_TIKUNGAN = 1.2

local function selisihSudut(dari, ke)
	return (ke - dari + math.pi) % (2 * math.pi) - math.pi
end

function Jalur.YawKeArah(x, z)
	return math.atan2(-x, -z)
end

local function titikPada(jalur, jarak)
	local titik, daftar = jalur.Titik, jalur.Jarak
	if jarak <= 0 or #titik == 1 then return titik[1] end
	for index = 2, #titik do
		if jarak <= daftar[index] then
			local alpha = (jarak - daftar[index - 1]) / (daftar[index] - daftar[index - 1])
			return titik[index - 1]:Lerp(titik[index], alpha)
		end
	end
	return titik[#titik]
end

-- Arah hadap = dari sedikit di belakang ke sedikit di depan, jadi menoleh halus.
local function yawPada(jalur, jarak, bawaan)
	local arah = titikPada(jalur, jarak + RADIUS_TIKUNGAN) - titikPada(jalur, jarak - RADIUS_TIKUNGAN)
	if arah.X * arah.X + arah.Z * arah.Z < 1e-4 then return bawaan end
	return Jalur.YawKeArah(arah.X, arah.Z)
end

-- Menyiapkan jalur dari daftar titik; titik yang berimpit dibuang.
function Jalur.Buat(mulai, laju, yawAwal, yawAkhir, titik)
	local bersih, jarak = {titik[1]}, {0}
	for index = 2, #titik do
		local panjang = (titik[index] - bersih[#bersih]).Magnitude
		if panjang > (index == #titik and 0.05 or 0.6) then
			table.insert(bersih, titik[index])
			table.insert(jarak, jarak[#jarak] + panjang)
		end
	end
	local jalur = {
		Mulai = mulai, Laju = laju, YawAwal = yawAwal, YawAkhir = yawAkhir,
		Titik = bersih, Jarak = jarak, Panjang = jarak[#jarak],
		YawBerangkat = yawAwal, YawTiba = yawAwal,
	}
	if #bersih > 1 then
		jalur.YawBerangkat = yawPada(jalur, 0, yawAwal)
		jalur.YawTiba = yawPada(jalur, jalur.Panjang, jalur.YawBerangkat)
	end
	jalur.YawAkhir = yawAkhir or jalur.YawTiba -- tanpa arah akhir: tetap menghadap arah jalan
	yawAkhir = jalur.YawAkhir
	jalur.PutarAwal = math.abs(selisihSudut(yawAwal, jalur.YawBerangkat)) / PUTAR_PER_DETIK
	jalur.PutarAkhir = math.abs(selisihSudut(jalur.YawTiba, yawAkhir)) / PUTAR_PER_DETIK
	jalur.Durasi = jalur.PutarAwal + jalur.Panjang / laju + jalur.PutarAkhir
	return jalur
end

-- Mengembalikan posisi, yaw, selesai.
function Jalur.Contoh(jalur, sekarang)
	local waktu = sekarang - jalur.Mulai
	if waktu >= jalur.Durasi then return jalur.Titik[#jalur.Titik], jalur.YawAkhir, true end
	-- Mulai boleh di masa depan: NPC berdiri diam menunggu giliran jalan.
	if waktu < 0 then return jalur.Titik[1], jalur.YawAwal, false end
	if waktu < jalur.PutarAwal then
		local alpha = waktu / jalur.PutarAwal
		return jalur.Titik[1], jalur.YawAwal + selisihSudut(jalur.YawAwal, jalur.YawBerangkat) * alpha, false
	end
	local jarak = (waktu - jalur.PutarAwal) * jalur.Laju
	if jarak >= jalur.Panjang then
		local alpha = jalur.PutarAkhir > 0 and (jarak - jalur.Panjang) / jalur.Laju / jalur.PutarAkhir or 1
		return jalur.Titik[#jalur.Titik],
			jalur.YawTiba + selisihSudut(jalur.YawTiba, jalur.YawAkhir) * math.min(alpha, 1), false
	end
	-- Tikungan dibulatkan: rata-rata titik di belakang, sekarang, dan di depan.
	local radius = math.min(RADIUS_TIKUNGAN, jarak, jalur.Panjang - jarak)
	local belakang, depan = titikPada(jalur, jarak - radius), titikPada(jalur, jarak + radius)
	local posisi = titikPada(jalur, jarak) * 0.5 + (belakang + depan) * 0.25
	return posisi, yawPada(jalur, jarak, jarak < jalur.Panjang * 0.5 and jalur.YawBerangkat or jalur.YawTiba), false
end

function Jalur.Tulis(jalur)
	local bagian = {string.format("%.3f|%.3f|%.4f|%.4f", jalur.Mulai, jalur.Laju, jalur.YawAwal, jalur.YawAkhir)}
	for _, titik in ipairs(jalur.Titik) do
		table.insert(bagian, string.format("%.3f,%.3f,%.3f", titik.X, titik.Y, titik.Z))
	end
	return table.concat(bagian, "|")
end

function Jalur.Baca(teks)
	if type(teks) ~= "string" then return nil end
	local bagian = string.split(teks, "|")
	local titik = {}
	for index = 5, #bagian do
		local angka = string.split(bagian[index], ",")
		table.insert(titik, Vector3.new(tonumber(angka[1]), tonumber(angka[2]), tonumber(angka[3])))
	end
	if #titik == 0 then return nil end
	return Jalur.Buat(tonumber(bagian[1]), tonumber(bagian[2]), tonumber(bagian[3]), tonumber(bagian[4]), titik)
end

return Jalur
