--[[
HariClient: kartu Target Hari Ini + tombol BUKA WARUNG (standby), progres target
selama warung buka, dan layar RINGKASAN HARI. Hanya tampilan; fase, target,
dan bonus diputuskan server (MelayaniServer + HariWarteg).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("MelayaniRemotes")
local RequestBuka = Remotes:WaitForChild("RequestBuka")
local HariBerikutnya = Remotes:WaitForChild("HariBerikutnya")

local hex = Color3.fromHex
local HIJAU_TUA, HIJAU, TERANG = hex("173F2C"), hex("1F6B45"), hex("47BB29")
local IVORY, IVORY_GELAP, TINTA = hex("FFF7E6"), hex("F1E2BE"), hex("2B1B10")
local KUNING, MERAH, ABU = hex("FFC93C"), hex("D83A2C"), hex("B9B2A0")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "HariGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD + 4
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function sudut(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = o end
local function garis(o, warna, tebal) local s = Instance.new("UIStroke"); s.Color, s.Thickness = warna, tebal; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o end
local function kotak(induk, x, y, w, h, warna, r)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BorderSizePixel = warna, 0
	f.Parent = induk
	sudut(f, r)
	return f
end
local function teks(induk, x, y, w, h, isi, ukuran, warna, rata, tebal)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Text, l.TextSize, l.TextColor3 = isi, ukuran, warna or TINTA
	l.FontFace = tebal and Tema.Font.EkstraTebal or Tema.Font.Tebal
	l.TextXAlignment = rata or Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = induk
	return l
end
local function tombol(induk, x, y, w, h, isi, warna, warnaTeks, ukuran)
	local t = Instance.new("TextButton")
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	t.BackgroundColor3, t.BorderSizePixel, t.AutoButtonColor = warna, 0, true
	t.Text, t.TextSize, t.TextColor3 = isi, ukuran or 18, warnaTeks or TINTA
	t.FontFace = Tema.Font.EkstraTebal
	t.Parent = induk
	sudut(t, 12)
	return t
end
local function wadah(nama, w, h, warna)
	local f = kotak(gui, 0, 0, w, h, warna, 16)
	f.Name, f.Visible = nama, false
	f.AnchorPoint = Vector2.new(.5, 0)
	local skala = Instance.new("UIScale"); skala.Parent = f
	return f, skala
end
local function baca(nama)
	local isi = player:GetAttribute(nama)
	if type(isi) ~= "string" then return nil end
	local ok, hasil = pcall(HttpService.JSONDecode, HttpService, isi)
	return ok and hasil or nil
end
local function jamTeks()
	local jam = Lighting.ClockTime
	return string.format("%02d.%02d", math.floor(jam), math.floor((jam % 1) * 60))
end
local function bintang(nilai, jumlah)
	if not nilai then return "Belum ada" end
	return (string.format("%.1f", nilai):gsub("%.", ",")) .. " ★ (" .. (jumlah or 0) .. " ulasan)"
end

-- ===== Kartu standby: misi hari ini =====
local TINGGI_STANDBY = 344
local standby, skalaStandby = wadah("Standby", 340, TINGGI_STANDBY, IVORY)
garis(standby, HIJAU_TUA, 3)
local kepala = kotak(standby, 0, 0, 340, 48, HIJAU_TUA, 16)
local judulStandby = teks(kepala, 16, 0, 190, 48, "Misi Hari 1", 21, IVORY, nil, true)
judulStandby.FontFace = Tema.Font.EkstraTebal
local pilJam = kotak(kepala, 232, 10, 94, 28, IVORY, 14)
local jamStandby = teks(pilJam, 0, 0, 94, 28, "07.00", 15, HIJAU_TUA, Enum.TextXAlignment.Center, true)
local hadiahStandby = teks(standby, 16, 54, 308, 20, "", 13, HIJAU, Enum.TextXAlignment.Center, true)
local misi = {}
for i, ikon in {"🍛", "💰", "😊"} do
	local b = kotak(standby, 10, 78 + (i - 1) * 52, 320, 47, hex("FFFFFF"), 12)
	garis(b, IVORY_GELAP, 1.5)
	teks(kotak(b, 7, 7, 33, 33, IVORY_GELAP, 10), 0, 0, 33, 33, ikon, 18, TINTA, Enum.TextXAlignment.Center)
	local judul = teks(b, 49, 5, 264, 20, "", 15, TINTA, nil, true)
	local jelas = teks(b, 49, 25, 264, 17, "", 12, hex("75654E"))
	misi[i] = {Judul = judul, Jelas = jelas}
end
local reviewKemarin = teks(standby, 16, 235, 308, 17, "", 12, HIJAU, Enum.TextXAlignment.Center)
local tombolCek = tombol(standby, 10, 256, 320, 32, "📱 Cek HP: stok, belanja, harga", IVORY_GELAP, TINTA, 14)
local tombolBuka = tombol(standby, 10, 294, 320, 42, "BUKA WARUNG", ABU, TINTA, 19)
tombolBuka.FontFace = Tema.Font.EkstraTebal
tombolCek.Activated:Connect(function()
	local buka = ReplicatedStorage:FindFirstChild("BukaHPPasok")
	if buka then buka:Fire() end
end)
tombolBuka.Activated:Connect(function() if tombolBuka.Active then RequestBuka:FireServer() end end)

-- ===== Progres misi (warung buka) =====
local progres, skalaProgres = wadah("Progres", 240, 142, IVORY)
progres.AnchorPoint = Vector2.new(0, 0)
garis(progres, HIJAU_TUA, 2)
local kepalaProgres = kotak(progres, 0, 0, 240, 30, HIJAU_TUA, 14)
local judulProgres = teks(kepalaProgres, 10, 0, 220, 30, "Misi Hari 1", 15, IVORY, nil, true)
local barisProgres = {}
for i = 1, 3 do
	local b = kotak(progres, 8, 34 + (i - 1) * 35, 224, 32, IVORY, 6)
	local label = teks(b, 2, 0, 130, 20, "", 13, TINTA, nil, true)
	local nilai = teks(b, 96, 0, 126, 20, "", 13, HIJAU_TUA, Enum.TextXAlignment.Right, true)
	local jalur = kotak(b, 2, 23, 220, 6, IVORY_GELAP, 3)
	local isi = kotak(jalur, 0, 0, 0, 6, TERANG, 3)
	barisProgres[i] = {Kotak = b, Label = label, Nilai = nilai, Jalur = jalur, Isi = isi}
end

-- ===== Ringkasan hari =====
local gelap = Instance.new("TextButton") -- menahan klik ke dunia di belakangnya
gelap.Size, gelap.BackgroundColor3, gelap.BackgroundTransparency = UDim2.fromScale(1, 1), hex("000000"), .45
gelap.Text, gelap.AutoButtonColor, gelap.Modal, gelap.Visible = "", false, true, false
gelap.Parent = gui
local ringkasan, skalaRingkasan = wadah("Ringkasan", 460, 676, IVORY)
ringkasan.ZIndex = 2
ringkasan.AnchorPoint = Vector2.new(.5, .5)
ringkasan.Position = UDim2.fromScale(.5, .5)

-- Tegak (desktop/tablet) atau mendatar (HP landscape, layar pendek).
local function ukuranKartuRingkasan(mendatar)
	if mendatar then return 660, 356 end
	return 460, 708
end

local function gambarRingkasan(r, mendatar)
	for _, o in ringkasan:GetChildren() do if o:IsA("GuiObject") then o:Destroy() end end
	local W, H = ukuranKartuRingkasan(mendatar)
	ringkasan.Size = UDim2.fromOffset(W, H)
	garis(kotak(ringkasan, 0, 0, W, H, IVORY, 16), HIJAU_TUA, 3)
	local tinggiKepala = mendatar and 40 or 52
	local atas = kotak(ringkasan, 0, 0, W, tinggiKepala, HIJAU_TUA, 16)
	teks(atas, 0, 0, W, tinggiKepala, "RINGKASAN HARI " .. (r.Nomor or 1), mendatar and 22 or 28, IVORY, Enum.TextXAlignment.Center, true).FontFace = Tema.Font.Logo
	local y = tinggiKepala + 6
	local lebarBaris = mendatar and 372 or 432
	local tinggiBaris = mendatar and 26 or 30
	local function baris(label, nilai, sorot)
		local latar = kotak(ringkasan, 14, y, lebarBaris, tinggiBaris, sorot and KUNING or IVORY, 8)
		if not sorot then kotak(ringkasan, 22, y + tinggiBaris, lebarBaris - 16, 1, IVORY_GELAP, 0) end
		teks(latar, 10, 0, 230, tinggiBaris, label, 16, TINTA, nil, sorot)
		teks(latar, 150, 0, lebarBaris - 160, tinggiBaris, nilai, 16, TINTA, Enum.TextXAlignment.Right).FontFace = Tema.Font.Tebal
		y += tinggiBaris + 2
	end
	-- Kolom target: di bawah daftar (tegak) atau di sebelah kanan (mendatar).
	local xTarget = mendatar and 400 or 24
	local lebarTarget = mendatar and 244 or 412
	if r.TidakBuka then
		baris("Warung", "tidak dibuka hari ini")
	else
		baris("Pendapatan", Tema.Rupiah(r.Pendapatan))
		baris("Tip", Tema.Rupiah(r.Tip))
		baris("Pengeluaran Pasok", Tema.Rupiah(r.Belanja))
		baris("Sewa, Gas & Listrik", Tema.Rupiah(r.Biaya or 0))
		baris((r.Utang or 0) > 0 and ("Laba Bersih (utang " .. Tema.Rupiah(r.Utang) .. ")") or "Laba Bersih", Tema.Rupiah(r.Laba), true)
		baris("Pelanggan Dilayani", tostring(r.Dilayani))
		baris("Pergi (antre / meja penuh)", r.PergiAntre .. " / " .. (r.PergiMeja or 0))
		local ubah = r.ReputasiUbah or 0
		baris("Reputasi", r.Reputasi .. (ubah > 0 and "  ▲ naik " .. ubah or (ubah < 0 and "  ▼ turun " .. -ubah or "  tetap")))
		baris("Menu Terlaris", r.Terlaris)
		baris("Jam Tersibuk", r.Tersibuk)
		baris("Review Hari Ini", bintang(r.Review, r.JumlahUlasan))
		local yT = mendatar and tinggiKepala + 8 or y + 6
		teks(ringkasan, xTarget, yT, lebarTarget, 24, "Target Harian", 17, HIJAU_TUA, nil, true)
		yT += 26
		local t, h = r.Target, r.Hasil
		local tinggiSasaran = mendatar and 40 or 25
		local function sasaran(tercapai, isi)
			teks(ringkasan, xTarget, yT, lebarTarget, tinggiSasaran, (tercapai and "✔ " or "✘ ") .. isi .. (tercapai and "  tercapai" or "  gagal"),
				15, tercapai and HIJAU or MERAH, nil, true)
			yT += tinggiSasaran
		end
		sasaran(h.Pelanggan, "Layani " .. t.Pelanggan .. " pelanggan (" .. r.Dilayani .. ")")
		sasaran(h.Pendapatan, "Pendapatan " .. Tema.Rupiah(t.Pendapatan))
		sasaran(h.Pergi, "Pergi/salah maks " .. t.Pergi .. " (" .. (r.PergiAntre + (r.PergiMeja or 0) + r.SalahSaji) .. ")")
		local b = r.Bonus
		teks(ringkasan, xTarget, yT + 2, lebarTarget, mendatar and 56 or 36, b and ("🎉 Bonus: " .. Tema.Rupiah(b.Uang) .. ", " .. b.XP .. " XP, reputasi +" .. b.Reputasi)
			or "Belum dapat bonus. Target besok sedikit diringankan.", 15, b and HIJAU or TINTA, Enum.TextXAlignment.Center, true)
	end
	local lanjut = mendatar and tombol(ringkasan, xTarget, H - 72, lebarTarget, 58, "HARI BERIKUTNYA", KUNING, TINTA, 20)
		or tombol(ringkasan, 60, 642, 340, 54, "HARI BERIKUTNYA", KUNING, TINTA, 22)
	lanjut.Activated:Connect(function() HariBerikutnya:FireServer() end)
end

local ringkasanTerpasang
local function perbarui()
	local ukuran = gui.AbsoluteSize
	if ukuran.X <= 0 then return end
	local fase = Lighting:GetAttribute("FaseWarung")
	local t = baca("TargetHari")
	local isiRingkasan = player:GetAttribute("RingkasanHari")
	local tampilRingkasan = fase == "Ringkasan" and isiRingkasan ~= nil
	local mendatar = ukuran.Y < 520 and ukuran.X > ukuran.Y
	local kunci = tampilRingkasan and (isiRingkasan .. tostring(mendatar))
	if tampilRingkasan and ringkasanTerpasang ~= kunci then
		local r = baca("RingkasanHari")
		if r then ringkasanTerpasang = kunci; gambarRingkasan(r, mendatar) end
	end
	gelap.Visible, ringkasan.Visible = tampilRingkasan, tampilRingkasan
	if tampilRingkasan then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
	local lebarKartu, tinggiKartu = ukuranKartuRingkasan(mendatar)
	skalaRingkasan.Scale = math.min(1, (ukuran.Y - 8) / tinggiKartu, (ukuran.X - 16) / lebarKartu)

	local melayani = player:GetAttribute("SedangMelayani") == true
	local panelBuka = player.PlayerGui:GetAttribute("PanelJuraganTerbuka")
	-- Kartu di kanan atas, di bawah jam dan tombol Juragan.
	standby.Visible = fase == "Standby" and t ~= nil and not panelBuka
	local atasKartu = ukuran.X < 900 and 112 or 120
	skalaStandby.Scale = math.min(1, (ukuran.Y - atasKartu - 8) / TINGGI_STANDBY, (ukuran.X - 24) / 340)
	standby.AnchorPoint = Vector2.new(1, 0)
	-- Di layar sentuh, sisakan pojok kanan bawah untuk tombol lompat.
	local sentuh = UserInputService.TouchEnabled
	standby.Position = UDim2.new(1, sentuh and -130 or -12, 0, atasKartu)
	-- Progres di sisi kiri: tidak menutupi pelanggan maupun baki lauk.
	local layarHP = player.PlayerGui:FindFirstChild("PasokGui")
	local panelHP = layarHP and layarHP:FindFirstChild("PanelHP", true)
	progres.Visible = (fase == "Buka" or fase == "Tutup") and t ~= nil and not panelBuka
		and not (panelHP and panelHP.Visible) -- jangan tergambar di atas HP
	skalaProgres.Scale = math.min(1, ukuran.X / 900 + .25)
	-- Layar pendek: naikkan sedikit supaya tidak tertimpa tombol HP di kiri bawah.
	progres.Position = UDim2.new(0, 10, melayani and .36 or (ukuran.Y < 520 and .3 or .5), 0)
	-- Saat melayani di layar lebar, pill hari dan jam pindah ke kiri: kartu di bawahnya.
	local cuaca = player.PlayerGui:FindFirstChild("CuacaGui")
	local pill = melayani and cuaca and cuaca:FindFirstChild("PillJam")
	if pill and pill.Position.X.Scale == 0 then
		local bawahPill = pill.AbsolutePosition.Y + pill.AbsoluteSize.Y + 10 - progres.Parent.AbsolutePosition.Y
		progres.Position = UDim2.fromOffset(10, math.max(ukuran.Y * .36, bawahPill))
	end
	-- Layar pendek saat melayani: satu baris di bawah uang, supaya baki tidak tertutup.
	local satuBaris = melayani and ukuran.Y < 450
	progres.Size = satuBaris and UDim2.fromOffset(340, 28) or UDim2.fromOffset(240, 142)
	kepalaProgres.Visible = not satuBaris
	if satuBaris then
		skalaProgres.Scale = 1
		progres.Position = UDim2.fromOffset(10, 58)
	end
	for i, b in barisProgres do
		b.Kotak.Position = satuBaris and UDim2.fromOffset(6 + (i - 1) * 112, 3) or UDim2.fromOffset(8, 34 + (i - 1) * 35)
		b.Kotak.Size = satuBaris and UDim2.fromOffset(106, 22) or UDim2.fromOffset(224, 32)
		b.Label.Size = satuBaris and UDim2.fromOffset(22, 22) or UDim2.fromOffset(130, 20)
		b.Nilai.Position = satuBaris and UDim2.fromOffset(22, 0) or UDim2.fromOffset(96, 0)
		b.Nilai.Size = satuBaris and UDim2.fromOffset(84, 22) or UDim2.fromOffset(126, 20)
		b.Nilai.TextXAlignment = satuBaris and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		b.Jalur.Visible = not satuBaris
	end

	if standby.Visible then
		local bisa = Lighting.ClockTime >= 9
		judulStandby.Text = "Misi Hari " .. (t.Nomor or 1)
		jamStandby.Text = "🕘 " .. jamTeks()
		hadiahStandby.Text = t.Bonus and ("Selesaikan ketiganya: bonus " .. Tema.Rupiah(t.Bonus) .. " 🎁") or "Selesaikan ketiganya untuk bonus 🎁"
		misi[1].Judul.Text = "Layani " .. t.Pelanggan .. " pelanggan"
		misi[1].Jelas.Text = "Antar pesanan sampai dibayar"
		misi[2].Judul.Text = "Jualan " .. Tema.Rupiah(t.Pendapatan)
		misi[2].Jelas.Text = "Uang masuk dari pelanggan hari ini"
		misi[3].Judul.Text = "Maksimal " .. t.Pergi .. " pelanggan kecewa"
		misi[3].Jelas.Text = "Pergi karena lama, atau salah saji"
		local k = t.Kemarin
		reviewKemarin.Text = k and ("Review kemarin: " .. bintang(k.Review, k.JumlahUlasan)) or "Hari pertama, santai dulu."
		tombolBuka.Active = bisa
		tombolBuka.BackgroundColor3 = bisa and TERANG or ABU
		tombolBuka.TextColor3 = bisa and IVORY or TINTA
		tombolBuka.Text = bisa and "🍛 BUKA WARUNG SEKARANG" or "⏳ BUKA WARUNG jam 09.00"
	end
	if progres.Visible then
		judulProgres.Text = "Misi Hari " .. (t.Nomor or 1)
		local function isiBaris(i, label, ikon, nilai, bagian, warna)
			local b = barisProgres[i]
			b.Label.Text = satuBaris and ikon or (ikon .. " " .. label)
			b.Nilai.Text = nilai
			b.Nilai.TextColor3 = warna == MERAH and MERAH or HIJAU_TUA
			b.Isi.Size = UDim2.fromOffset(math.floor(220 * math.clamp(bagian, 0, 1)), 6)
			b.Isi.BackgroundColor3 = warna
		end
		local sisa = t.Pergi - t.PergiAda
		isiBaris(1, "Dilayani", "🍛", t.Dilayani .. " / " .. t.Pelanggan .. (t.Dilayani >= t.Pelanggan and " ✔" or ""),
			t.Dilayani / math.max(1, t.Pelanggan), t.Dilayani >= t.Pelanggan and KUNING or TERANG)
		isiBaris(2, "Jualan", "💰", Tema.Rupiah(t.Uang) .. " / " .. (Tema.Rupiah(t.Pendapatan):gsub("^Rp%s*", "")),
			t.Uang / math.max(1, t.Pendapatan), t.Uang >= t.Pendapatan and KUNING or TERANG)
		isiBaris(3, "Boleh kecewa", "😊", sisa >= 0 and (sisa .. " lagi") or "lewat batas",
			sisa / math.max(1, t.Pergi), sisa <= 0 and MERAH or TERANG)
	end
end

local sejak = 0
RunService.Heartbeat:Connect(function(dt)
	sejak += dt
	if sejak < .2 then return end
	sejak = 0
	perbarui()
end)
