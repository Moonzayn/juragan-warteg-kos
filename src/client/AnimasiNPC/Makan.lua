--[[
Makan: pose pelanggan yang sedang makan, disusun dari potongan klip "Makan".
Urutan satu suapan: menyendok, mengangkat ke mulut, menurunkan sambil mengunyah.
Sesekali minum (tangan kiri, gerak cermin) selama gelasnya belum habis.
Murni hitungan pose; tidak menyentuh piring, gelas server, atau posisi duduk.
]]
local Makan = {}

local PUNCAK = 0.5 -- detik klip saat tangan di mulut
local MENUNDUK = 0.41667 -- detik klip saat kepala paling menunduk

local function halus(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

-- Cermin kiri-kanan (sumbu X rig) untuk memakai gerak lengan kanan di lengan kiri.
local function cermin(cf)
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end

local function lamaSuap(sisa)
	return sisa > 0.5 and 2.6 or (sisa > 0.15 and 3 or 3.6)
end

-- ambil(detik) -> {NamaTulang = CFrame} dari klip Makan.
-- sisa: porsi tersisa 1..0; adaMinum: gelas masih berisi.
-- Hasil: pose, sendok (bool), minum (bool)
function Makan.pose(ambil, waktu, sisa, adaMinum)
	local diam = ambil(0)
	local tunduk = ambil(MENUNDUK).Head
	local pose = {}
	for nama, delta in diam do pose[nama] = delta end
	pose.ArmR = diam.ArmR

	local lama = lamaSuap(sisa)
	local putaran = math.floor(waktu / lama)
	local u = (waktu % lama) / lama
	-- Tiap suapan ketiga diganti seteguk minum.
	if adaMinum and putaran % 3 == 2 then
		local angkat = u < 0.3 and halus(u / 0.3) or (u < 0.7 and 1 or halus((1 - u) / 0.3))
		pose.ArmL = cermin(ambil(PUNCAK * angkat).ArmR)
		pose.ArmR = diam.ArmR
		local tengadah = u > 0.3 and u < 0.7 and math.sin((u - 0.3) / 0.4 * math.pi) or 0
		pose.Head = CFrame.identity:Lerp(tunduk:Inverse(), 0.5 * tengadah)
		return pose, false, true
	end

	if u < 0.3 then
		-- Menyendok: tangan bergerak kecil di atas piring. Piring hampir habis = mengorek.
		local kerap = sisa > 0.15 and 2 or 3
		local goyang = math.abs(math.sin(u / 0.3 * math.pi * kerap))
		pose.ArmR = diam.ArmR:Lerp(ambil(0.08333).ArmR, goyang)
		pose.Head = CFrame.identity:Lerp(tunduk, 0.55)
	elseif u < 0.5 then
		local a = halus((u - 0.3) / 0.2)
		pose.ArmR = ambil(PUNCAK * a).ArmR
		pose.Head = CFrame.identity:Lerp(tunduk, 0.55 + 0.3 * a)
	else
		-- Turunkan tangan lalu mengunyah.
		pose.ArmR = ambil(PUNCAK * (1 - halus((u - 0.55) / 0.2))).ArmR
		local kunyah = u > 0.55 and (0.5 + 0.5 * math.sin(waktu * 17)) or 1
		-- Angguk kecil yang cukup terlihat dari jarak bermain.
		local gigit = u > 0.55 and kunyah or 0
		pose.Head = CFrame.new(0, -0.08 * gigit, 0) * CFrame.identity:Lerp(tunduk, 0.1 + 1.4 * gigit)
	end
	return pose, true, false
end

return Makan
