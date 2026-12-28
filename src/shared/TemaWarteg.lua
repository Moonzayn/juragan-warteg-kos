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
}
local C = T.Warna
local family = Font.fromEnum(Enum.Font.BuilderSans).Family
T.Font = {
    Isi = Font.new(family, Enum.FontWeight.Medium),
    Tebal = Font.new(family, Enum.FontWeight.Bold),
}
T.Radius = { Panel=14, Kartu=12, Tombol=10, TombolKecil=10, Pil=999 }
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
    return {
        Kompak=kompak, Tegak=tegak, Tepi=tepi, Jarak=kompak and 8 or 12,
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
    local warna = rasio < 0.25 and C.Sambal or (rasio <= 0.5 and C.Kunyit or C.Sukses)
    return UDim2.fromScale(rasio,1), warna, tostring(math.max(0, math.ceil(sisa))).." dtk"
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

local gaya = {
    Utama = {C.Kunyit, C.Tinta, C.KunyitGelap, C.Sorot},
    Sekunder = {C.Daun, C.Kertas, C.DaunGelap, C.Sukses},
    Hantu = {C.Kertas, C.DaunGelap, C.Garis, C.KertasLembut},
    Bahaya = {C.Sambal, C.Putih, C.Kayu, C.Waspada},
    Mati = {C.Mati, C.TeksMati, C.Garis, C.Mati},
}

function T.GayaTombol(button, nama)
    local g = gaya[nama]
    button:SetAttribute("Gaya", nama)
    button.BackgroundColor3 = g[1]
    button.TextColor3 = g[2]
    button.Bingkai.Color = g[3]
    local bibir = button:FindFirstChild("BibirBawah")
    if bibir then bibir.BackgroundColor3 = g[3] end
end

function T.BuatTombol(parent, nama, isi, size, pos, jenis)
    local button = Instance.new("TextButton")
    button.Name, button.Size, button.Position = nama, size, pos
    button.Text, button.TextSize, button.FontFace = isi, 17, T.Font.Tebal
    button.TextWrapped = true
    button.AutoButtonColor = false
    button.BorderSizePixel = 0
    button.Parent = parent
    T.Sudut(button, T.Radius.Tombol)
    T.Bingkai(button, C.Kayu, 2)
    T.Gradien(button, Color3.fromRGB(196, 188, 172))
    -- Bibir bawah gelap: tombol terasa tebal, menyusut saat ditekan.
    local bibir = Instance.new("Frame")
    bibir.Name = "BibirBawah"
    bibir.AnchorPoint = Vector2.new(0.5, 1)
    bibir.Size = UDim2.new(1, -12, 0, 4)
    bibir.Position = UDim2.new(0.5, 0, 1, -2)
    bibir.BackgroundColor3 = C.Kayu
    bibir.BackgroundTransparency = 0.25
    bibir.BorderSizePixel = 0
    bibir.Active = false
    bibir.Parent = button
    T.Sudut(bibir, T.Radius.Pil)
    T.GayaTombol(button, jenis or "Sekunder")
    local scale = Instance.new("UIScale")
    scale.Parent = button
    button.MouseEnter:Connect(function()
        local g = gaya[button:GetAttribute("Gaya")]
        T.Animasikan(button, T.Durasi.Sorot, {BackgroundColor3=g[4]})
        if button:GetAttribute("Gaya") ~= "Mati" then T.Animasikan(scale, T.Durasi.Sorot, {Scale=1.02}) end
    end)
    button.MouseLeave:Connect(function()
        T.Animasikan(button, T.Durasi.Sorot, {BackgroundColor3=gaya[button:GetAttribute("Gaya")][1]})
        T.Animasikan(scale, T.Durasi.Pulih, {Scale=1})
    end)
    button.MouseButton1Down:Connect(function()
        if button:GetAttribute("Gaya") ~= "Mati" then
            T.Animasikan(scale, T.Durasi.Tekan, {Scale=.97})
            T.Animasikan(bibir, T.Durasi.Tekan, {Size=UDim2.new(1,-12,0,1)})
        end
    end)
    button.MouseButton1Up:Connect(function()
        T.Animasikan(scale, T.Durasi.Pulih, {Scale=1})
        T.Animasikan(bibir, T.Durasi.Pulih, {Size=UDim2.new(1,-12,0,4)})
    end)
    return button
end

function T.Bar(parent, nama, size, pos)
    local track = Instance.new("Frame")
    track.Name, track.Size, track.Position = nama, size, pos
    track.BorderSizePixel = 0
    track.BackgroundColor3 = C.Rel
    track.Parent = parent
    track.ClipsDescendants = true
    T.Sudut(track, T.Radius.Pil)
    T.Bingkai(track, C.Garis, 1)
    local isi = Instance.new("Frame")
    isi.Size = UDim2.fromScale(0, 1)
    isi.BorderSizePixel = 0
    isi.BackgroundColor3 = C.Sukses
    isi.Parent = track
    T.Sudut(isi, T.Radius.Pil)
    T.Gradien(isi, Color3.fromRGB(190, 190, 190))
    return track, isi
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
