-- ModuleScript TemaWarteg | gunakan dari LocalScript
-- Tidak memasang event, mengubah kamera atau mengirim RemoteEvent saat di-require.
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local T = {}
local function color(hex) return Color3.fromHex(hex) end

T.Warna = {
    Tinta=color("17231C"), DaunGelap=color("173F2C"), Daun=color("1F6B45"), DaunMuda=color("8FD14F"),
    Kertas=color("FFF7E6"), KertasLembut=color("F7EBCB"), Putih=color("FFFFFF"),
    Kayu=color("6B3F25"), Garis=color("E8D9B5"), Sekunder=color("4B5C51"),
    Kunyit=color("FFC928"), Sorot=color("FFDB68"), Tekan=color("EEAC22"), KunyitGelap=color("D99400"),
    Sukses=color("1F6B45"), Waspada=color("9A5700"), Sambal=color("B32D25"),
    Mati=color("C9C9C2"), TeksMati=color("46554C"), Rel=color("E9DDBE"),
    Bayang=color("000000"),
    -- Palet mockup pemilik (docs/GUI-MOCKUP.md)
    PilHijau=color("1A3C1E"), PilHijauGelap=color("122B15"), Emas=color("FFE090"),
    TeksTerang=color("F8FBF4"), Koin=color("F8C11F"), PlusHijau=color("47BB29"), PlusHijauGelap=color("37AD1C"),
    KremLock=color("FDECD8"), TeksLock=color("1C1806"),
    BonKertas=color("FBECD8"), BonHeader=color("F8DAA9"), BonOutline=color("694121"), BonJudul=color("301200"),
    BonSelesai=color("DCE1B7"), CentangHijau=color("2C6E10"),
    Progres=color("4ABB45"), ProgresGelap=color("1A9D18"), ProgresRel=color("C1A88A"),
    TimerKuning=color("FCD076"), TimerTeks=color("5F2B00"),
    SajikanAtas=color("FECA45"), SajikanBawah=color("FE9E16"), SajikanOutline=color("FFF9E3"),
    SajikanTeks=color("471100"), SajikanBibir=color("853100"),
    StokAtas=color("196A2C"), StokBawah=color("10541D"), StokBibir=color("143213"),
    KeluarAtas=color("FBEAD2"), KeluarBawah=color("FAE3C4"), KeluarBibir=color("6F3217"),
    KayuAtas=color("59301D"), KayuBawah=color("562D1C"), HintLatar=color("381F14"),
    LabelBakiAtas=color("FBE4C9"), LabelBakiBawah=color("F7D8AA"), LabelBakiTeks=color("160E00"),
    LabelAktif=color("FDEC8E"), GlowEmas=color("FAD645"),
    TendaMerah=color("E44330"), TendaMerahGelap=color("A92916"),
    TendaKrem=color("FFF0D6"), TendaKremGelap=color("F6D99E"),
    PapanLogo=color("164E29"), TulisanLogo=color("F6D159"),
}
local C = T.Warna
-- Font per peran ada di FontWarteg: isi dan angka kecil (Isi/Tebal), judul dan
-- tombol (EkstraTebal), logo/banner (Logo), bon tulisan tangan (Bon).
local F = require(game:GetService("ReplicatedStorage"):WaitForChild("FontWarteg"))
T.Font = {
    Isi = F.Sedang,
    Tebal = F.Tebal,
    EkstraTebal = F.Judul,
    Logo = F.Logo,
    Bon = F.Bon,
}
T.BON_MINIMAL = F.BON_MINIMAL
T.Radius = { Panel=16, Kartu=12, Tombol=18, TombolKecil=10, Pil=999, Sajikan=24, LabelBaki=10 }
T.Jarak = { 4, 8, 12, 16, 24, 32 }
T.Lapisan = { Bidik=10, HUD=20, Tirai=30, Dialog=40, Toast=50 }
T.Pintasan = { Stok=Enum.KeyCode.B, Sajikan=Enum.KeyCode.F, Keluar=Enum.KeyCode.Q }
T.Upgrade = { "Menu Enak", "Dapur Cepat", "Karyawan", "Kamar Kos", "Parkiran", "Dekorasi", "Cabang" }
T.Durasi = { Sorot=0.09, Tekan=0.06, Pulih=0.10, Panel=0.16, Tutup=0.12, Bar=0.15, Toast=2.2 }
T.Tombol = {
    Normal={Latar=C.Kunyit, Teks=C.Tinta, GeserY=0, Bayangan=3},
    Sorot={Latar=C.Sorot, Teks=C.Tinta, GeserY=0, Bayangan=3},
    Tekan={Latar=C.Tekan, Teks=C.Tinta, GeserY=2, Bayangan=1},
    Mati={Latar=C.Mati, Teks=C.TeksMati, GeserY=0, Bayangan=0},
    Menunggu={Latar=C.Mati, Teks=C.TeksMati, GeserY=0, Bayangan=0},
}
T.Layar = {
    Jelajah={HUD=true, Bon=false, Bidik=false, Aksi=false, Stok=false, Juragan=false},
    Layani={HUD=false, Bon=true, Bidik=true, Aksi=true, Stok=false, Juragan=false},
    Stok={HUD=false, Bon=false, Bidik=false, Aksi=false, Stok=true, Juragan=false},
    Juragan={HUD=false, Bon=false, Bidik=false, Aksi=false, Stok=false, Juragan=true},
}
-- Ukur Frame root Size=UDim2.fromScale(1,1) pada ScreenGui CoreUISafeInsets.
-- Hitung ulang saat AbsoluteSize atau PreferredInput berubah.
function T.Ukuran(size)
    local w, h = size.X, size.Y
    local kompak = w < 900 or h < 540 or h > w
    local tegak = h > w
    local tepi = kompak and 12 or 24
    local ruangW, ruangH = math.max(w-2*tepi,0), math.max(h-2*tepi,0)
    local bon = math.clamp(math.floor(w*0.22+0.5), 264, 316)
    if kompak then bon = math.clamp(math.floor(w*0.26+0.5), 188, 232) end
    if tegak then bon = math.min(ruangW,490) end
    local function panel(maxW,maxH)
        return UDim2.fromOffset(math.min(ruangW,maxW), math.min(ruangH,maxH))
    end
    local skalaTeks = math.clamp(math.min(w/1280, h/720), 0.6, 1.1)
    return {
        Kompak=kompak, Tegak=tegak, Tepi=tepi, Jarak=kompak and 8 or 12,
        SkalaTeks=skalaTeks, Desktop=w>=1000 and h>=600 and not tegak,
        Mobile=(w<1000 or h<600) and not tegak,
        TeksKecil=15, Isi=kompak and 17 or 19, Judul=kompak and 22 or 26,
        Uang=kompak and 22 or 28, TinggiAksi=kompak and 50 or 54,
        TargetMin=48, TinggiBaris=kompak and 64 or 72,
        LebarBon=math.min(bon,ruangW), BonRingkas=tegak or h<360,
        DiameterBidik=kompak and 16 or 20, PosisiLabel=kompak and 26 or 32,
        PanelStok=panel(760,620), PanelJuragan=panel(920,640),
        KolomUpgrade=(not kompak and ruangW>=844) and 2 or 1,
    }
end
T.GerakAktif = true
function T.InfoTween(detik)
    return TweenInfo.new((not T.GerakAktif or GuiService.ReducedMotionEnabled) and 0 or detik,
        Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end
-- Panggil sekali per perubahan data. Jangan memulai tween baru setiap frame.
local aktif = setmetatable({}, {__mode="k"})
function T.Animasikan(obj, durasi, tujuan)
    if aktif[obj] then aktif[obj]:Cancel() end
    local tween = TweenService:Create(obj, T.InfoTween(durasi), tujuan)
    aktif[obj] = tween
    tween.Completed:Once(function()
        if aktif[obj] == tween then aktif[obj] = nil end
    end)
    tween:Play()
    return tween
end
function T.Kesabaran(sisa, total)
    local rasio = total > 0 and math.clamp(sisa/total, 0, 1) or 0
    local warna = rasio < 0.2 and C.Sambal or (rasio < 0.5 and color("E8862E") or C.Progres)
    return UDim2.fromScale(rasio,1), warna, tostring(math.max(0, math.ceil(sisa))).." detik"
end
-- Angka (mis. saldo) mengecil bila tidak muat, tidak dipotong jadi "Rp154.0...".
-- TextSize yang diset pemanggil menjadi batas atasnya.
function T.Muat(label)
    local batas = Instance.new("UITextSizeConstraint")
    batas.MinTextSize, batas.MaxTextSize = 12, label.TextSize
    batas.Parent = label
    label:GetPropertyChangedSignal("TextSize"):Connect(function() batas.MaxTextSize = label.TextSize end)
    label.TextTruncate = Enum.TextTruncate.None
    label.TextScaled = true
end
function T.Rupiah(jumlah)
    local digit = tostring(math.floor(math.abs(jumlah)))
    local hasil = digit:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return (jumlah < 0 and "-Rp" or "Rp") .. hasil
end
-- Parent crosshair ke ScreenGui terpisah. Frame tidak boleh menyerap klik.
function T.SiapkanBidik(gui, reticle)
    gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
    gui.DisplayOrder = T.Lapisan.Bidik
    reticle.AnchorPoint = Vector2.new(0.5,0.5)
    reticle.Position = UDim2.fromScale(0.5,0.5)
    reticle.Active = false
end
function T.SinarTengah()
    local kamera = workspace.CurrentCamera
    if not kamera then return nil end
    local tengah = kamera.ViewportSize * 0.5
    return kamera:ViewportPointToRay(tengah.X, tengah.Y, 0)
end
function T.Sudut(obj, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = obj
end

-- Gradien vertikal pengali: terang di atas, teduh di bawah.
-- Karena mengalikan BackgroundColor3, perubahan warna state tetap bekerja.
function T.Gradien(obj, teduh)
    local gradien = Instance.new("UIGradient")
    gradien.Rotation = 90
    gradien.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, teduh or Color3.fromRGB(214, 204, 184)),
    })
    gradien.Parent = obj
    return gradien
end

-- Garis kilau tipis di tepi atas kartu/panel, kesan permukaan terangkat.
function T.KilauAtas(obj)
    local kilau = Instance.new("Frame")
    kilau.Name = "KilauAtas"
    kilau.Size = UDim2.new(1, -16, 0, 2)
    kilau.Position = UDim2.fromOffset(8, 2)
    kilau.BackgroundColor3 = C.Putih
    kilau.BackgroundTransparency = 0.45
    kilau.BorderSizePixel = 0
    kilau.Active = false
    kilau.Parent = obj
    T.Sudut(kilau, T.Radius.Pil)
    return kilau
end

function T.Bingkai(obj, warna, tebal)
    local garis = Instance.new("UIStroke")
    garis.Name = "Bingkai"
    garis.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    garis.Thickness = tebal
    garis.Color = warna
    garis.Parent = obj
    return garis
end

function T.Kartu(parent, nama, size, pos, panel)
    local frame = Instance.new("Frame")
    frame.Name, frame.Size, frame.Position = nama, size, pos
    frame.BorderSizePixel = 0
    frame.BackgroundColor3 = C.Kertas
    frame.Parent = parent
    T.Sudut(frame, panel and T.Radius.Panel or T.Radius.Kartu)
    T.Bingkai(frame, panel and C.Kayu or C.Garis, panel and 2 or 1)
    T.Gradien(frame)
    T.KilauAtas(frame)
    return frame
end

function T.Label(parent, nama, isi, size, pos, teks, tebal)
    local label = Instance.new("TextLabel")
    label.Name, label.Size, label.Position = nama, size, pos
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Text, label.TextSize, label.TextColor3 = isi, teks, C.Tinta
    label.FontFace = tebal and T.Font.Tebal or T.Font.Isi
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Parent = parent
    return label
end

-- Gaya tombol mockup: gradien asli atas->bawah, outline, bibir bawah.
local gaya = {
    Utama = {Atas=C.SajikanAtas, Bawah=C.SajikanBawah, Teks=C.SajikanTeks, Outline=C.SajikanOutline, Bibir=C.SajikanBibir},
    Sekunder = {Atas=C.StokAtas, Bawah=C.StokBawah, Teks=C.TeksTerang, Outline=C.Emas, Bibir=C.StokBibir},
    Hantu = {Atas=C.KeluarAtas, Bawah=C.KeluarBawah, Teks=C.SajikanTeks, Outline=C.BonOutline, Bibir=C.KeluarBibir},
    Krem = {Atas=C.KremLock, Bawah=C.KeluarBawah, Teks=C.TeksLock, Outline=C.BonOutline, Bibir=C.KeluarBibir},
    Bahaya = {Atas=color("E44330"), Bawah=color("A92916"), Teks=C.TeksTerang, Outline=C.SajikanOutline, Bibir=color("6E1A0E")},
    Mati = {Atas=color("D8D8D0"), Bawah=color("B9B9B0"), Teks=C.TeksMati, Outline=C.Garis, Bibir=color("8B8F8A")},
}

local function gradienAsli(obj, atas, bawah)
    -- UIGradient mengalikan warna permukaan. Gunakan putih untuk warna HEX absolut.
    obj.BackgroundColor3 = C.Putih
    local g = obj:FindFirstChild("GradienAsli")
    if not g then
        g = Instance.new("UIGradient")
        g.Name = "GradienAsli"
        g.Rotation = 90
        g.Parent = obj
    end
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, atas),
        ColorSequenceKeypoint.new(1, bawah),
    })
    return g
end
T.GradienAsli = gradienAsli

function T.GayaTombol(button, nama)
    local g = gaya[nama] or gaya.Sekunder
    button:SetAttribute("Gaya", nama)
    button.BackgroundColor3 = g.Atas
    button.TextColor3 = g.Teks
    local muka = button:FindFirstChild("Muka")
    if muka then
        muka.BackgroundColor3 = g.Atas
        gradienAsli(muka, g.Atas, g.Bawah)
        local bingkai = muka:FindFirstChild("Bingkai")
        if bingkai then bingkai.Color = g.Outline end
    end
    local bibir = button:FindFirstChild("BibirBawah")
    if bibir then bibir.BackgroundColor3 = g.Bibir end
    local label = button:FindFirstChild("TeksTombol")
    if label then label.TextColor3 = g.Teks end
end

-- Ubah radius tombol berlapis (muka + bayangan) sekaligus.
function T.RadiusTombol(button, radius)
    for _, nama in {"Muka", "Bayangan"} do
        local bagian = button:FindFirstChild(nama)
        local sudut = bagian and bagian:FindFirstChildOfClass("UICorner")
        if sudut then sudut.CornerRadius = UDim.new(0, radius) end
    end
end

-- Tombol 5 lapis mockup: bayangan offset Y+6, bibir bawah, muka gradien,
-- outline, konten teks. Button sendiri transparan; teks dicerminkan ke
-- label dalam supaya pemanggil tetap bisa mengatur .Text/.TextSize.
function T.BuatTombol(parent, nama, isi, size, pos, jenis)
    local button = Instance.new("TextButton")
    button.Name, button.Size, button.Position = nama, size, pos
    button.Text, button.TextSize, button.FontFace = isi, 17, T.Font.Tebal
    button.TextWrapped = true
    button.AutoButtonColor = false
    button.BackgroundTransparency = 1
    button.TextTransparency = 1 -- teks digambar label dalam (lapis konten)
    button.BorderSizePixel = 0
    button.ClipsDescendants = false
    button.Parent = parent

    local bayangan = Instance.new("Frame")
    bayangan.Name = "Bayangan"
    bayangan.Size = UDim2.fromScale(1, 1)
    bayangan.Position = UDim2.fromOffset(0, 6)
    bayangan.BackgroundColor3 = C.Bayang
    bayangan.BackgroundTransparency = 0.65
    bayangan.BorderSizePixel = 0
    bayangan.Active = false
    bayangan.ZIndex = 0
    bayangan.Parent = button
    T.Sudut(bayangan, T.Radius.Tombol)

    local muka = Instance.new("Frame")
    muka.Name = "Muka"
    muka.Size = UDim2.fromScale(1, 1)
    muka.BorderSizePixel = 0
    muka.Active = false
    muka.ZIndex = 1
    muka.Parent = button
    T.Sudut(muka, T.Radius.Tombol)
    T.Bingkai(muka, C.BonOutline, 2.5)
    -- Kilau tepi atas muka.
    local kilau = Instance.new("Frame")
    kilau.Name = "KilauAtas"
    kilau.Size = UDim2.new(1, -20, 0, 3)
    kilau.Position = UDim2.fromOffset(10, 3)
    kilau.BackgroundColor3 = C.Putih
    kilau.BackgroundTransparency = 0.55
    kilau.BorderSizePixel = 0
    kilau.Active = false
    kilau.ZIndex = 2
    kilau.Parent = muka
    T.Sudut(kilau, T.Radius.Pil)

    local bibir = Instance.new("Frame")
    bibir.Name = "BibirBawah"
    bibir.AnchorPoint = Vector2.new(0.5, 1)
    bibir.Size = UDim2.new(1, -10, 0, 5)
    bibir.Position = UDim2.new(0.5, 0, 1, -1)
    bibir.BorderSizePixel = 0
    bibir.Active = false
    bibir.ZIndex = 2
    bibir.Parent = button
    T.Sudut(bibir, T.Radius.Pil)

    local label = Instance.new("TextLabel")
    label.Name = "TeksTombol"
    label.Size = UDim2.new(1, -8, 1, -4)
    label.Position = UDim2.fromOffset(4, 0)
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Text, label.TextSize, label.FontFace = isi, 17, T.Font.Tebal
    label.TextWrapped = true
    label.Active = false
    label.ZIndex = 3
    label.Parent = button
    -- Cerminkan perubahan pemanggil ke label dalam.
    button:GetPropertyChangedSignal("Text"):Connect(function() label.Text = button.Text end)
    button:GetPropertyChangedSignal("TextSize"):Connect(function() label.TextSize = button.TextSize end)
    button:GetPropertyChangedSignal("FontFace"):Connect(function() label.FontFace = button.FontFace end)
    button:GetPropertyChangedSignal("TextColor3"):Connect(function() label.TextColor3 = button.TextColor3 end)

    T.GayaTombol(button, jenis or "Sekunder")
    local scale = Instance.new("UIScale")
    scale.Name = "SkalaTombol"
    scale.Parent = button
    button.MouseEnter:Connect(function()
        if button:GetAttribute("Gaya") ~= "Mati" then
            T.Animasikan(scale, 0.12, {Scale=1.035})
        end
    end)
    button.MouseLeave:Connect(function()
        T.Animasikan(scale, T.Durasi.Pulih, {Scale=1})
    end)
    button.MouseButton1Down:Connect(function()
        if button:GetAttribute("Gaya") ~= "Mati" then
            T.Animasikan(scale, T.Durasi.Tekan, {Scale=.97})
            T.Animasikan(bibir, T.Durasi.Tekan, {Size=UDim2.new(1,-10,0,1)})
        end
    end)
    button.MouseButton1Up:Connect(function()
        T.Animasikan(scale, T.Durasi.Pulih, {Scale=1})
        T.Animasikan(bibir, T.Durasi.Pulih, {Size=UDim2.new(1,-10,0,5)})
    end)
    return button
end

function T.Bar(parent, nama, size, pos)
    local track = Instance.new("Frame")
    track.Name, track.Size, track.Position = nama, size, pos
    track.BorderSizePixel = 0
    track.BackgroundColor3 = C.ProgresRel
    track.Parent = parent
    track.ClipsDescendants = true
    T.Sudut(track, T.Radius.Pil)
    T.Bingkai(track, C.BonOutline, 1)
    local isi = Instance.new("Frame")
    isi.Size = UDim2.fromScale(0, 1)
    isi.BorderSizePixel = 0
    isi.BackgroundColor3 = C.Progres
    isi.Parent = track
    T.Sudut(isi, T.Radius.Pil)
    T.Gradien(isi, Color3.fromRGB(190, 190, 190))
    return track, isi
end


-- Pill HUD mockup: hijau gelap, outline emas 2,5, radius penuh.
function T.Pill(parent, nama, size, pos)
    local pill = Instance.new("Frame")
    pill.Name, pill.Size, pill.Position = nama, size, pos
    pill.BorderSizePixel = 0
    pill.BackgroundColor3 = C.PilHijau
    pill.Active = false
    pill.Parent = parent
    T.Sudut(pill, T.Radius.Pil)
    T.Bingkai(pill, C.Emas, 2.5)
    gradienAsli(pill, C.PilHijau, C.PilHijauGelap)
    return pill
end

-- Logo Juragan Warteg: tenda 17 strip merah-krem + papan hijau.
-- Dibangun pada ukuran dasar 357x69; pemanggil mengatur Size + UIScale.
function T.Logo(parent)
    local logo = Instance.new("Frame")
    logo.Name = "LogoJuraganWarteg"
    logo.Size = UDim2.fromOffset(357, 69)
    logo.BackgroundTransparency = 1
    logo.BorderSizePixel = 0
    logo.Active = false
    logo.Parent = parent
    local jumlahStrip = 17
    for i = 1, jumlahStrip do
        local strip = Instance.new("Frame")
        strip.Name = "StripTenda"..i
        strip.Size = UDim2.new(1/jumlahStrip, 1, 0.62, 0)
        strip.Position = UDim2.new((i-1)/jumlahStrip, 0, 0, 0)
        strip.BorderSizePixel = 0
        strip.Active = false
        local merah = i % 2 == 1
        strip.BackgroundColor3 = merah and C.TendaMerah or C.TendaKrem
        strip.Parent = logo
        T.Sudut(strip, 7)
        gradienAsli(strip, merah and C.TendaMerah or C.TendaKrem,
            merah and C.TendaMerahGelap or C.TendaKremGelap)
    end
    local papan = Instance.new("Frame")
    papan.Name = "PapanLogo"
    papan.AnchorPoint = Vector2.new(0.5, 0)
    papan.Size = UDim2.new(0.46, 0, 0.82, 0)
    papan.Position = UDim2.new(0.5, 0, 0.18, 0)
    papan.BorderSizePixel = 0
    papan.BackgroundColor3 = C.PapanLogo
    papan.Active = false
    papan.ZIndex = 2
    papan.Parent = logo
    T.Sudut(papan, 14)
    T.Bingkai(papan, C.Emas, 2.5)
    gradienAsli(papan, C.PapanLogo, C.PilHijauGelap)
    local mangkuk = T.Label(papan, "Mangkuk", "🍜", UDim2.fromOffset(44, 44), UDim2.fromOffset(6, 6), 32, true)
    mangkuk.ZIndex = 3
    local juragan = T.Label(papan, "Juragan", "Juragan", UDim2.new(1, -52, 0, 28), UDim2.fromOffset(50, 1), 25, true)
    juragan.FontFace = T.Font.Logo
    juragan.TextColor3 = C.TulisanLogo
    juragan.TextXAlignment = Enum.TextXAlignment.Left
    juragan.TextStrokeColor3, juragan.TextStrokeTransparency = C.SajikanTeks, 0.35
    juragan.ZIndex = 3
    local warteg = T.Label(papan, "Warteg", "Warteg", UDim2.new(1, -52, 0, 28), UDim2.fromOffset(50, 27), 25, true)
    warteg.FontFace = T.Font.Logo
    warteg.TextColor3 = C.TulisanLogo
    warteg.TextXAlignment = Enum.TextXAlignment.Left
    warteg.TextStrokeColor3, warteg.TextStrokeTransparency = C.SajikanTeks, 0.35
    warteg.ZIndex = 3
    return logo
end

function T.Toast(parent, bottom)
    local list = Instance.new("Frame")
    list.Name = "Toast"
    list.AnchorPoint = Vector2.new(.5, 1)
    list.Position = UDim2.new(.5,0,1,-bottom)
    list.Size = UDim2.new(.9,0,0,0)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.BackgroundTransparency = 1
    list.ZIndex = T.Lapisan.Toast
    list.Parent = parent
    local width = Instance.new("UISizeConstraint")
    width.MaxSize = Vector2.new(410, 120)
    width.Parent = list
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = list
    local items = {}
    local function remove(item)
        local index = table.find(items, item)
        if not index then return end
        table.remove(items, index)
        item:Destroy()
    end
    return function(message, success)
        if #items == 2 then remove(items[1]) end
        local line = T.Label(list, "Pesan", tostring(message), UDim2.new(1,0,0,52), UDim2.new(), 16, true)
        line.TextWrapped = true
        line.TextTruncate = Enum.TextTruncate.None
        line.TextColor3 = C.Kertas
        line.BackgroundColor3 = success and C.DaunGelap or C.Sambal
        line.BackgroundTransparency, line.TextTransparency = 1, 1
        line.ZIndex = T.Lapisan.Toast
        T.Sudut(line, T.Radius.Kartu)
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft, padding.PaddingRight = UDim.new(0,12), UDim.new(0,12)
        padding.Parent = line
        table.insert(items, line)
        T.Animasikan(line, .18, {BackgroundTransparency=0, TextTransparency=0})
        task.delay(2.5, function()
            if line.Parent then
                T.Animasikan(line, .18, {BackgroundTransparency=1, TextTransparency=1}).Completed:Once(function()
                    remove(line)
                end)
            end
        end)
    end
end
-- Helper untuk kamera etalase yang dikendalikan oleh game sendiri.
-- Panggil sesudah Visible diatur. "tutup" adalah GuiButton X pada panel stok.
-- Kamera wajib berhenti mengubah MouseBehavior dan membaca look delta saat Stok.
-- Buat satu pengendali per sesi FPS. Panggil pulihkan saat keluar/respawn.
function T.KursorFPS(tutup)
    local semula = Input.MouseBehavior
    local ikon = Input.MouseIconEnabled
    local modal = tutup.Modal
    local function pulihkan()
        tutup.Modal = modal
        Input.MouseBehavior = semula
        Input.MouseIconEnabled = ikon
    end
    local function terapkan(layar)
        if layar ~= "Layani" and layar ~= "Stok" then pulihkan() return end
        local mouse = Input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
        local terbuka = layar == "Stok"
        tutup.Modal = mouse and terbuka
        if mouse then
            Input.MouseBehavior = terbuka and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
            Input.MouseIconEnabled = terbuka
        else
            Input.MouseBehavior = Enum.MouseBehavior.Default
            Input.MouseIconEnabled = ikon
        end
    end
    return terapkan, pulihkan
end
return T
