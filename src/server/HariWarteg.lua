--[[
HariWarteg: aturan siklus hari, target, dan ringkasan. Fungsi murni supaya bisa
diuji luring; keadaan dan pembayaran tetap dipegang MelayaniServer.
Fase: Standby (07.00, tombol buka mulai 09.00) -> Buka -> Tutup (17.00, antrean
ditutup, sisa antrean dilayani) -> Ringkasan -> Standby hari berikutnya.
]]
local H = {
	JAM_STANDBY = 7,
	JAM_BUKA = 9,
	JAM_TUTUP = 17,
	JAM_TAHAN = 21, -- jam berhenti di sini selama sisa antrean masih dilayani
	AUTO_LANJUT_DETIK = 120, -- ringkasan yang ditinggal lanjut sendiri
}

function H.statBaru()
	return {Pendapatan = 0, Tip = 0, Dilayani = 0, PergiAntre = 0, PergiMeja = 0, SalahSaji = 0, Menu = {}, Jam = {}}
end

-- p: {Level, Reputasi, MenuEnak, Pengali, Tingkat, Kemarin = {Dilayani, Berhasil}}
function H.target(p)
	local tingkat = p.Tingkat or 0
	local kemarin = p.Kemarin
	local pelanggan = 6 + tingkat + math.floor(((p.Level or 1) - 1) / 2)
		+ math.floor(math.max(0, (p.Reputasi or 50) - 50) / 40)
	local gagal = kemarin ~= nil and not kemarin.Berhasil
	if kemarin and kemarin.Berhasil then pelanggan = math.max(pelanggan, kemarin.Dilayani or 0) end
	if gagal then pelanggan -= 1 end
	pelanggan = math.clamp(pelanggan, 5, 20) -- hari 09.00-17.00 hanya cukup untuk sekitar 20 orang
	local perOrang = ((p.Level or 1) >= 4 and 24 or 18) * (1 + (p.MenuEnak or 0) * 0.15) * (p.Pengali or 1)
	local pendapatan = math.floor(pelanggan * perOrang / 10 + 0.5) * 10
	local pergi = math.max(2, 4 - math.floor(tingkat / 3)) + (gagal and 1 or 0)
	return {Pelanggan = pelanggan, Pendapatan = pendapatan, Pergi = pergi}
end

function H.nilai(target, stat)
	local hasil = {
		Pelanggan = stat.Dilayani >= target.Pelanggan,
		Pendapatan = stat.Pendapatan >= target.Pendapatan,
		Pergi = stat.PergiAntre + (stat.PergiMeja or 0) + stat.SalahSaji <= target.Pergi,
	}
	-- Warung yang tidak melayani siapa pun tidak "mencapai" batas pergi.
	if stat.Dilayani == 0 then hasil.Pergi = false end
	hasil.Semua = hasil.Pelanggan and hasil.Pendapatan and hasil.Pergi
	return hasil
end

-- Sewa lapak, gas, dan listrik: ditagih sekali tiap tutup buku bila warung sempat dibuka.
function H.biaya(level)
	return 40 + 10 * math.max(1, level or 1)
end

function H.bonus(target)
	return {Uang = math.floor(target.Pendapatan * 0.1 + 0.5), XP = 20 + target.Pelanggan * 4, Reputasi = 3}
end

function H.tingkatBaru(tingkat, semua)
	return math.clamp((tingkat or 0) + (semua and 1 or -1), 0, 14)
end

function H.terlaris(stat)
	local nama, banyak = "-", 0
	local urut = {}
	for k in pairs(stat.Menu) do table.insert(urut, k) end
	table.sort(urut)
	for _, k in ipairs(urut) do
		if stat.Menu[k] > banyak then nama, banyak = k, stat.Menu[k] end
	end
	return nama
end

function H.tersibuk(stat)
	local jam, banyak = nil, 0
	for j = 0, 23 do
		if (stat.Jam[j] or 0) > banyak then jam, banyak = j, stat.Jam[j] end
	end
	return jam and string.format("%02d.00-%02d.00", jam, jam + 1) or "-"
end

-- Rata-rata bintang ulasan yang ditulis sejak waktu tertentu.
function H.reviewSejak(daftar, sejak)
	local total, n = 0, 0
	for _, u in ipairs(daftar or {}) do
		if (u.Waktu or 0) >= sejak then total += u.Bintang; n += 1 end
	end
	return n > 0 and total / n or nil, n
end

return H
