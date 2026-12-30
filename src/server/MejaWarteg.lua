-- MejaWarteg: SATU state server per meja (piring, minuman, bersih/kotor).
-- Model di workspace.SajianMeja hanya turunan dari state ini dan dibuat ulang
-- saat tahap berubah. Client tidak punya jalur apa pun untuk mengubahnya.
local M = {}
M.__index = M

-- Pusat kotak batas tiap mesh relatif titik alas (stud), dari manifest pemanggangan.
local PUSAT = {
	M_EsJeruk_Habis = Vector3.new(0.0057, 0.4938, -0),
	M_EsJeruk_Habis_T = Vector3.new(0, 0.2582, -0),
	M_EsJeruk_Penuh = Vector3.new(0.0057, 0.4938, -0),
	M_EsJeruk_Penuh_T = Vector3.new(0, 0.2623, -0),
	M_EsTeh_HabisEsMencair = Vector3.new(0.0057, 0.4938, -0),
	M_EsTeh_HabisEsMencair_T = Vector3.new(0, 0.2582, -0),
	M_EsTeh_Penuh = Vector3.new(0.0057, 0.4938, -0),
	M_EsTeh_Penuh_T = Vector3.new(0, 0.2623, -0),
	M_EsTeh_Setengah = Vector3.new(0.0057, 0.4938, -0),
	M_EsTeh_Setengah_T = Vector3.new(0, 0.2582, -0),
	M_GelasKotorBerembun = Vector3.new(0.0057, 0.4938, -0),
	M_GelasKotorBerembun_T = Vector3.new(0, 0.2582, -0),
	M_Kopi_Habis = Vector3.new(0, 0.0777, -0),
	M_Kopi_Habis_T = Vector3.new(0, 0.2582, -0),
	M_Kopi_Penuh = Vector3.new(0, 0.2634, -0),
	M_Kopi_Penuh_T = Vector3.new(0, 0.2582, -0),
	M_TehHangat_Ampas = Vector3.new(0, 0.0827, -0),
	M_TehHangat_Ampas_T = Vector3.new(0, 0.2582, -0),
	M_TehHangat_Penuh = Vector3.new(0, 0.2634, -0),
	M_TehHangat_Penuh_T = Vector3.new(0, 0.4988, -0),
	M_TumpahanMinuman_T = Vector3.new(0.0254, 0.0232, 0.0445),
	Sisa_DuriIkanKembung = Vector3.new(0.1719, 0.1214, -0),
	Sisa_NasiKuahLodeh = Vector3.new(0.1719, 0.1161, -0),
	Sisa_NasiKuahLodeh_T = Vector3.new(0, 0.1214, -0),
	Sisa_RemahKerupuk = Vector3.new(0.1719, 0.0857, -0),
	Sisa_RendangBerminyak = Vector3.new(0.1719, 0.1054, -0),
	Sisa_RendangBerminyak_T = Vector3.new(0.0221, 0.1179, 0.0385),
	Sisa_SambalMerah = Vector3.new(0.1719, 0.0857, -0),
	Sisa_TulangAyam = Vector3.new(0.1719, 0.1125, -0),
	Sisa_TulangAyam_T = Vector3.new(0.017, 0.1179, 0.0296),
	S01_Penuh = Vector3.new(0.1719, 0.1911, -0),
	S02_Setengah = Vector3.new(0.1719, 0.1435, -0),
	S03_HampirHabis = Vector3.new(0.1719, 0.1036, -0),
	S05_TumpukanKotor = Vector3.new(0.1505, 0.225, -0),
	S06_MejaKotor = Vector3.new(0.1123, 0.4635, -0.0336),
	S06_MejaKotor_T = Vector3.new(0.8521, 0.2582, -0.2708),
}

local SAMBAL_KUAT = {Sambal = true, TelurBalado = true, TerongBalado = true}
local GELAS = {
	EsTeh = {penuh = "M_EsTeh_Penuh", setengah = "M_EsTeh_Setengah", habis = "M_EsTeh_HabisEsMencair"},
	EsJeruk = {penuh = "M_EsJeruk_Penuh", setengah = "M_EsJeruk_Penuh", habis = "M_EsJeruk_Habis"},
	TehHangat = {penuh = "M_TehHangat_Penuh", setengah = "M_TehHangat_Penuh", habis = "M_TehHangat_Ampas"},
	Kopi = {penuh = "M_Kopi_Penuh", setengah = "M_Kopi_Penuh", habis = "M_Kopi_Habis"},
}
M.TUMPUK_DETIK, M.PARAH_DETIK, M.BERSIH_DETIK = 10, 20, 2.75

function M.variasi(menu, acak)
	local ada = {}
	for _, n in menu do ada[n] = true end
	if ada.IkanKembung then return "DuriIkanKembung" end
	if ada.AyamGoreng then return "TulangAyam" end
	if ada.Rendang then return "RendangBerminyak" end
	if ada.SopSayur then return "NasiKuahLodeh" end
	for n in SAMBAL_KUAT do if ada[n] then return "SambalMerah" end end
	return (acak or math.random)() < 0.5 and "RemahKerupuk" or "SambalMerah"
end

-- sisa: porsi/minuman tersisa 0..1
function M.tahapPiring(sisa)
	return sisa <= 0.15 and "S03_HampirHabis" or (sisa <= 0.5 and "S02_Setengah" or "S01_Penuh")
end
function M.tahapMinum(sisa)
	return sisa <= 0.25 and "habis" or (sisa <= 0.7 and "setengah" or "penuh")
end

local function papanMeja(mejaKursi)
	local hasil = {}
	for _, d in mejaKursi:GetDescendants() do
		if d.Name == "JW_MejaMakan" then table.insert(hasil, d) end
	end
	return hasil
end

-- opsi: Titik (titik makan), MejaKursi, Aset (folder mesh, boleh nil), Induk,
-- Karyawan() -> level, PadaBersih(oleh)
function M.baru(opsi)
	local self = setmetatable({meja = {}, kursi = {}, opsi = opsi}, M)
	local wadah = Instance.new("Folder")
	wadah.Name, wadah.Parent = "SajianMeja", opsi.Induk
	self.wadah = wadah

	self.perPapan = {}
	for index, titik in opsi.Titik do self:_daftar(index, titik) end
	for _, meja in self.meja do self:_prompt(meja) end
	return self
end

-- Letak piring di depan kursi, menghadap tengah meja.
local function hitungAlas(titik, papan)
	local p = titik.CFrame.Position
	if papan then
		local lokal = papan.CFrame:PointToObjectSpace(p)
		local x = math.clamp(lokal.X, -(papan.Size.X / 2 - 1.2), papan.Size.X / 2 - 1.2)
		local arah = lokal.Z >= 0 and 1 or -1
		local alas = papan.CFrame * Vector3.new(x, papan.Size.Y / 2, arah * (papan.Size.Z / 2 - 0.65))
		return CFrame.lookAt(alas, papan.CFrame * Vector3.new(x, papan.Size.Y / 2, 0))
	end
	local alas = p + titik.CFrame.LookVector * 1.6 + Vector3.new(0, 2.7, 0)
	return CFrame.lookAt(alas, alas + titik.CFrame.LookVector)
end

local function posisiPrompt(meja)
	return meja.papan and CFrame.new(meja.papan.CFrame.Position + Vector3.new(0, meja.papan.Size.Y / 2 + 0.6, 0))
		or meja.kursi[1].alas
end

-- Daftarkan satu titik makan ke meja terdekat (dibuat bila belum ada).
function M:_daftar(index, titik)
	local papan, perPapan = papanMeja(self.opsi.MejaKursi), self.perPapan
	local p = titik.CFrame.Position
	local dekat, jarak
	for _, b in papan do
		local d = b.CFrame.Position - p
		local j = d.X * d.X + d.Z * d.Z
		if not jarak or j < jarak then dekat, jarak = b, j end
	end
	if jarak and jarak > 36 then dekat = nil end -- titik makan tanpa meja di dekatnya
	local meja = dekat and perPapan[dekat]
	if not meja then
		meja = {nomor = #self.meja + 1, papan = dekat, kursi = {}}
		table.insert(self.meja, meja)
		if dekat then perPapan[dekat] = meja end
	end
	local kursi = {meja = meja, titik = titik, alas = hitungAlas(titik, dekat), model = {}}
	self.kursi[index] = kursi
	table.insert(meja.kursi, kursi)
	return kursi.meja
end

-- Meja dipindah pemain: letak piring dan tombol bersihkan ikut pindah.
function M:Perbarui()
	for _, kursi in self.kursi do
		kursi.alas = hitungAlas(kursi.titik, kursi.meja.papan)
		for slot in table.clone(kursi.model) do self:_pasang(kursi, slot, nil) end
		self:_gambar(kursi)
	end
	for _, meja in self.meja do
		if meja.prompt then meja.prompt.Parent.CFrame = posisiPrompt(meja) end
	end
end

-- Meja baru yang dibeli saat permainan berjalan.
function M:Tambah(index, titik)
	if self.kursi[index] then return end
	local meja = self:_daftar(index, titik)
	if not meja.prompt then self:_prompt(meja) end
end

function M:_prompt(meja)
	local titik = Instance.new("Part")
	titik.Name = "TitikBersih" .. meja.nomor
	titik.Size, titik.Transparency, titik.Anchored = Vector3.new(0.4, 0.4, 0.4), 1, true
	titik.CanCollide, titik.CanQuery, titik.CanTouch = false, false, false
	titik.CFrame = posisiPrompt(meja)
	titik.Parent = self.wadah
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Meja Kotor", "Bersihkan Meja"
	prompt.HoldDuration, prompt.MaxActivationDistance = M.BERSIH_DETIK, 7
	prompt.RequiresLineOfSight, prompt.Enabled = false, false
	prompt.Parent = titik
	prompt.Triggered:Connect(function(pemain) self:Bersihkan(meja.nomor, pemain) end)
	meja.prompt = prompt
end

function M:_pasang(kursi, slot, nama, geser)
	local lama = kursi.model[slot]
	if lama and lama.nama == nama then return end
	if lama then for _, p in lama.bagian do p:Destroy() end end
	kursi.model[slot] = nil
	if not nama then return end
	local rekam = {nama = nama, bagian = {}}
	for _, n in {nama, nama .. "_T"} do
		local sumber = self.opsi.Aset and self.opsi.Aset:FindFirstChild(n)
		if sumber and PUSAT[n] then
			local p = sumber:Clone()
			p.CFrame = kursi.alas * CFrame.new((geser or Vector3.zero) + PUSAT[n])
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Parent = self.wadah
			table.insert(rekam.bagian, p)
		end
	end
	kursi.model[slot] = rekam
end

local GESER_GELAS = Vector3.new(0.85, 0, -0.3)
local GESER_TUMPAH = Vector3.new(0.75, 0, 0.1)

-- Turunkan tampilan dari state kursi.
function M:_gambar(kursi)
	local piring, gelas, tumpah
	if kursi.keadaan == "makan" then
		piring = M.tahapPiring(kursi.sisa)
		gelas = kursi.minum and GELAS[kursi.minum][M.tahapMinum(kursi.sisa)]
	elseif kursi.keadaan == "kotor" then
		local lama = os.clock() - kursi.sejak
		if lama >= M.PARAH_DETIK then
			piring = "S06_MejaKotor" -- sudah termasuk gelas, tisu, remah
		else
			piring = lama >= M.TUMPUK_DETIK and "S05_TumpukanKotor" or ("Sisa_" .. kursi.variasi)
			gelas = kursi.minum and GELAS[kursi.minum].habis
			tumpah = kursi.tumpah and "M_TumpahanMinuman" or nil
		end
	end
	self:_pasang(kursi, "piring", piring)
	self:_pasang(kursi, "gelas", gelas, GESER_GELAS)
	-- Tumpahan hanya punya bagian transparan (M_TumpahanMinuman_T).
	self:_pasang(kursi, "tumpah", tumpah, GESER_TUMPAH)
end

function M:MejaKotor(nomor)
	for _, k in self.meja[nomor].kursi do
		if k.keadaan == "kotor" then return true end
	end
	return false
end

-- Kursi kosong dan bersih untuk pelanggan yang makan di tempat. Kalau tidak ada,
-- nil, dan nilai kedua true bila ada meja kotor yang ikut menyebabkannya.
function M:Pilih()
	local bersih, adaKotor = {}, false
	for index, k in self.kursi do
		if self:MejaKotor(k.meja.nomor) then
			adaKotor = true
		elseif not k.pemesan and k.keadaan ~= "makan" then
			table.insert(bersih, index)
		end
	end
	if #bersih > 0 then return bersih[math.random(1, #bersih)], false end
	return nil, adaKotor
end

function M:Pesan(index, pemilik)
	self.kursi[index].pemesan = pemilik
end

function M:Terhalang(index)
	return self:MejaKotor(self.kursi[index].meja.nomor)
end

function M:Mulai(index, menu, minum)
	local k = self.kursi[index]
	if not k or not k.pemesan or k.keadaan or self:Terhalang(index) then return false end
	k.keadaan, k.sisa, k.menu, k.minum = "makan", 1, menu, GELAS[minum] and minum or nil
	self:_gambar(k)
	return true
end

function M:Progres(index, bagian)
	local k = self.kursi[index]
	if not k or k.keadaan ~= "makan" then return end
	k.sisa = math.clamp(1 - bagian, 0, 1)
	self:_gambar(k)
end

-- Pelanggan bangkit: kalau sempat makan, piring kotor tertinggal.
function M:Selesai(index)
	local k = self.kursi[index]
	if not k then return end
	k.pemesan = nil
	if k.keadaan ~= "makan" then return end
	k.keadaan, k.sisa = "kotor", 0
	k.variasi, k.sejak, k.tumpah = M.variasi(k.menu), os.clock(), k.minum ~= nil and math.random() < 0.3
	self:_gambar(k)
	local meja = k.meja
	meja.prompt.Enabled = true
	if meja.dijaga then return end
	meja.dijaga = true
	task.spawn(function()
		while self:MejaKotor(meja.nomor) do
			task.wait(1)
			local level = self.opsi.Karyawan and self.opsi.Karyawan() or 0
			for _, kursi in meja.kursi do
				if kursi.keadaan == "kotor" then
					self:_gambar(kursi)
					if level > 0 and os.clock() - kursi.sejak >= math.max(8, 30 - 2 * level) then
						self:Bersihkan(meja.nomor, nil)
					end
				end
			end
		end
		meja.dijaga = false
	end)
end

function M:Bersihkan(nomor, pemain)
	local meja = self.meja[nomor]
	if not meja or not self:MejaKotor(nomor) then return false end
	for _, k in meja.kursi do
		if k.keadaan == "kotor" then
			k.keadaan, k.variasi, k.sejak, k.minum, k.menu = nil, nil, nil, nil, nil
			self:_gambar(k)
		end
	end
	meja.prompt.Enabled = false
	if self.opsi.PadaBersih then self.opsi.PadaBersih(pemain) end
	return true
end

return M
