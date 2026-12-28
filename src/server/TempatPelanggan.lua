--[[
TempatPelanggan: menurunkan titik asal, gerbang, dan lajur antre dari place.
Titik buatan sendiri di Workspace/WartegPoints selalu diutamakan:
AsalJalan, AsalGang, AsalParkir, AsalKos (BasePart, setinggi titik Spawn).
Atribut WartegPoints.SisiMasuk = 1 atau -1 memaksa sisi lajur masuk.
]]
local LEBAR_LAJUR = 2.8
local JARAK_GERBANG = 3
local Tempat = {}

local function datar(v) return Vector3.new(v.X, 0, v.Z) end

-- Cari model motor/kos yang sudah ada di map, titik di sisi yang menghadap warteg.
local function dariModel(polaNama, tujuan, y)
	local terbaik, jarakTerbaik
	for _, objek in ipairs(workspace:GetDescendants()) do
		if not (objek:IsA("Model") or objek:IsA("BasePart")) then continue end
		local nama = objek.Name:lower()
		local cocok = false
		for _, pola in ipairs(polaNama) do
			if nama:match(pola) then cocok = true break end
		end
		if not cocok then continue end
		local cf, ukuran
		if objek:IsA("Model") then cf, ukuran = objek:GetBoundingBox() else cf, ukuran = objek.CFrame, objek.Size end
		local arah = datar(tujuan - cf.Position)
		-- Model raksasa biasanya wadah seluruh map, bukan motor atau kos.
		if arah.Magnitude > 8 and arah.Magnitude < 150 and math.max(ukuran.X, ukuran.Z) < 60 then
			local satuan = arah.Unit
			local lokal = cf:VectorToObjectSpace(satuan)
			local tepi = math.min(
				math.abs(lokal.X) > 1e-3 and ukuran.X / 2 / math.abs(lokal.X) or math.huge,
				math.abs(lokal.Z) > 1e-3 and ukuran.Z / 2 / math.abs(lokal.Z) or math.huge)
			if not jarakTerbaik or arah.Magnitude < jarakTerbaik then
				local p = cf.Position + satuan * math.min(tepi + 1.5, arah.Magnitude - 4)
				terbaik, jarakTerbaik = Vector3.new(p.X, y, p.Z), arah.Magnitude
			end
		end
	end
	return terbaik
end

function Tempat.Baca(points, titikAntre, titikSpawn, titikKeluar)
	local slot = {}
	for index, bagian in ipairs(titikAntre) do slot[index] = bagian.Position end
	local ekor = slot[#slot]
	local hadap = datar(titikAntre[1].CFrame.LookVector)
	hadap = hadap.Magnitude > 0.01 and hadap.Unit or Vector3.new(0, 0, -1)
	local luar = datar(ekor - slot[1])
	luar = luar.Magnitude > 1 and luar.Unit or -hadap
	local kanan = luar:Cross(Vector3.yAxis).Unit

	-- Lajur masuk di sisi yang lebih kosong, lajur keluar di sisi satunya.
	local function hambatan(sisi)
		local jumlah = 0
		for _, tinggi in ipairs({1.2, 3}) do
			local awal = slot[1] + kanan * sisi * LEBAR_LAJUR + Vector3.new(0, tinggi, 0)
			if workspace:Raycast(awal, ekor - slot[1] + luar * JARAK_GERBANG) then jumlah += 1 end
		end
		return jumlah
	end
	local paksa = points:GetAttribute("SisiMasuk")
	local sisiMasuk = (paksa == 1 or paksa == -1) and paksa
		or (hambatan(1) <= hambatan(-1) and 1 or -1)
	local sisiKeluar = -sisiMasuk
	-- Antrean sejajar etalase: satu sisi lajur jatuh di dalam etalase.
	-- Kedua lajur dipindah ke sisi pelanggan.
	local lebarKeluar = LEBAR_LAJUR
	local kananKeEtalase = kanan:Dot(hadap)
	if math.abs(kananKeEtalase) > 0.7 then
		sisiMasuk = kananKeEtalase > 0 and -1 or 1
		sisiKeluar, lebarKeluar = sisiMasuk, LEBAR_LAJUR * 2
	end

	local geserMasuk = kanan * sisiMasuk * LEBAR_LAJUR
	local geserKeluar = kanan * sisiKeluar * lebarKeluar
	local gerbang = ekor + luar * JARAK_GERBANG + geserMasuk
	-- Lebih ke belakang dari gerbang masuk supaya yang pulang lewat di belakangnya.
	local gerbangKeluar = ekor + luar * (JARAK_GERBANG + 3.5) + geserKeluar
	local y = titikSpawn.Position.Y

	local asal = {}
	local function titikSendiri(nama)
		local bagian = points:FindFirstChild("Asal" .. nama)
		return bagian and bagian:IsA("BasePart") and bagian.Position or nil
	end
	asal.Jalan = titikSendiri("Jalan") or titikSpawn.Position
	asal.Gang = titikSendiri("Gang") or titikKeluar.Position
	asal.Parkir = titikSendiri("Parkir") or dariModel({"^motor", "matic"}, gerbang, y)
	asal.Kos = titikSendiri("Kos") or dariModel({"^kos", "^kamarkos", "^modulkos", "^modul_kos"}, gerbang, y)

	local hasil = {
		JarakSlot = math.min(2, (slot[2] - slot[1]).Magnitude * 0.9),
		Slot = slot, Asal = asal, Gerbang = gerbang, GerbangKeluar = gerbangKeluar,
		YawAntre = math.atan2(-hadap.X, -hadap.Z),
		-- Pulang ke asal yang sama, digeser ke sisi gerbang keluar
		-- supaya jalur datang dan pulang tidak bersilangan.
		Pulang = {},
	}
	for nama, posisi in pairs(asal) do
		local samping = datar(gerbang - posisi)
		samping = samping.Magnitude > 0.1 and samping.Unit:Cross(Vector3.yAxis) or kanan
		if samping:Dot(gerbangKeluar - gerbang) < 0 then samping = -samping end
		hasil.Pulang[nama] = posisi + samping * 4
	end

	-- Masih di lajur masuk? Kembalikan titik lajur di samping slot; nil bila
	-- sudah berada di barisan atau sudah tepat di samping slotnya.
	function hasil.LajurKeSlot(posisi, index)
		local samping = slot[index] + geserMasuk
		if math.abs((posisi - slot[index]):Dot(kanan)) < LEBAR_LAJUR * 0.8 then return nil end
		return (posisi - samping).Magnitude > 0.3 and samping or nil
	end
	-- Garis a ke b memotong barisan antre atau kedua lajurnya?
	local panjangAntre = (ekor - slot[1]):Dot(luar)
	function hasil.Memotong(a, b, tambahan)
		for index = 0, 24 do
			local p = a:Lerp(b, index / 24) - slot[1]
			local maju = p:Dot(luar)
			if maju > -2 and maju < panjangAntre + JARAK_GERBANG + (tambahan or -0.8)
				and math.abs(p:Dot(kanan)) < LEBAR_LAJUR + 1.5 then return true end
		end
		return false
	end
	-- Titik bantu supaya rute a ke b memutar di belakang ekor antrean,
	-- bukan memotong barisan. Kosong bila garisnya tidak lewat antrean.
	function hasil.Memutar(a, b)
		if not hasil.Memotong(a, b, 1.5) then return {} end
		local belakang = ekor + luar * (JARAK_GERBANG + 4)
		local function sisi(titik)
			return kanan * ((titik - slot[1]):Dot(kanan) >= 0 and 1 or -1) * (LEBAR_LAJUR + 1.5)
		end
		if sisi(a):Dot(sisi(b)) > 0 then return {belakang + sisi(a)} end
		return {belakang + sisi(a), belakang + sisi(b)}
	end
	function hasil.DiSisiKeluar(titik)
		return (titik - slot[1]):Dot(kanan) * sisiKeluar > 0
	end
	-- Titik awal pergi: menepi ke lajur keluar dulu, bukan menembus antrean.
	function hasil.KeluarAntrean(posisi)
		local sejajar = slot[1] + luar * (posisi - slot[1]):Dot(luar)
		return {sejajar + geserKeluar}
	end
	return hasil
end

return Tempat
