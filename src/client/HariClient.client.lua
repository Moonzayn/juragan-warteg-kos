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

-- ===== Kartu standby =====
local standby, skalaStandby = wadah("Standby", 340, 278, IVORY)
garis(standby, HIJAU_TUA, 3)
local kepala = kotak(standby, 0, 0, 340, 46, HIJAU_TUA, 16)
local judulStandby = teks(kepala, 0, 0, 340, 46, "07.00 STANDBY", 21, IVORY, Enum.TextXAlignment.Center, true)
teks(standby, 16, 52, 308, 22, "Target Hari Ini", 17, HIJAU_TUA, nil, true)
local barisTarget = {}
for i = 1, 3 do barisTarget[i] = teks(standby, 16, 54 + i * 22, 308, 22, "", 16) end
local reviewKemarin = teks(standby, 16, 148, 308, 22, "", 14, HIJAU)
local tombolCek = tombol(standby, 16, 174, 308, 36, "📱 HP: stok, Pasok W, review", IVORY_GELAP, TINTA, 15)
local tombolBuka = tombol(standby, 16, 218, 308, 48, "BUKA WARUNG 09.00", ABU, TINTA, 20)
tombolCek.Activated:Connect(function()
	local buka = ReplicatedStorage:FindFirstChild("BukaHPPasok")
	if buka then buka:Fire() end
end)
tombolBuka.Activated:Connect(function() if tombolBuka.Active then RequestBuka:FireServer() end end)

-- ===== Progres target (warung buka) =====
local progres, skalaProgres = wadah("Progres", 214, 76, HIJAU_TUA)
progres.BackgroundTransparency = .12
progres.AnchorPoint = Vector2.new(0, 0)
local barisProgres = {}
for i = 1, 3 do barisProgres[i] = teks(progres, 12, 5 + (i - 1) * 22, 198, 22, "", 14, IVORY, nil, true) end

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
	-- Kartu di kanan atas (sesuai mockup), di bawah jam dan tombol Juragan.
	standby.Visible = fase == "Standby" and t ~= nil and not panelBuka
	local atasKartu = ukuran.X < 900 and 112 or 120
	skalaStandby.Scale = math.min(1, (ukuran.Y - atasKartu - 8) / 278, (ukuran.X - 24) / 340)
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
	progres.Position = UDim2.new(0, 10, melayani and .38 or .52, 0)
	-- Layar pendek saat melayani: satu baris di bawah uang, supaya baki tidak tertutup.
	local satuBaris = melayani and ukuran.Y < 450
	progres.Size = satuBaris and UDim2.fromOffset(330, 24) or UDim2.fromOffset(214, 76)
	if satuBaris then
		skalaProgres.Scale = 1
		progres.Position = UDim2.fromOffset(10, 58)
	end
	for i, l in barisProgres do
		l.Position = satuBaris and UDim2.fromOffset(({8, 104, 244})[i], 1) or UDim2.fromOffset(12, 5 + (i - 1) * 22)
		l.Size = satuBaris and UDim2.fromOffset(i == 2 and 122 or 92, 22) or UDim2.fromOffset(198, 22)
		l.TextSize = satuBaris and 13 or 14
	end

	if standby.Visible then
		local bisa = Lighting.ClockTime >= 9
		judulStandby.Text = jamTeks() .. " STANDBY"
		barisTarget[1].Text = "👥 Layani " .. t.Pelanggan .. " pelanggan"
		barisTarget[2].Text = "💰 Pendapatan " .. Tema.Rupiah(t.Pendapatan)
		barisTarget[3].Text = "🚶 Pergi/salah saji maksimal " .. t.Pergi
		local k = t.Kemarin
		reviewKemarin.Text = k and ("Review kemarin: " .. bintang(k.Review, k.JumlahUlasan)) or "Hari pertama, santai dulu."
		tombolBuka.Active = bisa
		tombolBuka.BackgroundColor3 = bisa and TERANG or ABU
		tombolBuka.TextColor3 = bisa and IVORY or TINTA
		tombolBuka.Text = bisa and "BUKA WARUNG" or "BUKA WARUNG 09.00"
	end
	if progres.Visible then
		barisProgres[1].Text = (satuBaris and "👥 " or "Pelanggan ") .. t.Dilayani .. "/" .. t.Pelanggan
		barisProgres[1].TextColor3 = t.Dilayani >= t.Pelanggan and KUNING or IVORY
		barisProgres[2].Text = (satuBaris and "💰 " or "Pendapatan ") .. Tema.Rupiah(t.Uang) .. "/" .. (Tema.Rupiah(t.Pendapatan):gsub("^Rp%s*", ""))
		barisProgres[2].TextColor3 = t.Uang >= t.Pendapatan and KUNING or IVORY
		barisProgres[3].Text = (satuBaris and "🚶 " or "Pergi ") .. t.PergiAda .. "/" .. t.Pergi
		barisProgres[3].TextColor3 = t.PergiAda > t.Pergi and hex("FF8A75") or IVORY
	end
end

local sejak = 0
RunService.Heartbeat:Connect(function(dt)
	sejak += dt
	if sejak < .2 then return end
	sejak = 0
	perbarui()
end)
