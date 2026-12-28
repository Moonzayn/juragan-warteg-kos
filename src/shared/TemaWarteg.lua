-- ModuleScript TemaWarteg | gunakan dari LocalScript
-- Tidak memasang event, mengubah kamera atau mengirim RemoteEvent saat di-require.
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local T = {}
local function color(hex) return Color3.fromHex(hex) end

T.Warna = {
    Tinta=color("163D30"), Daun=color("10513B"), Kertas=color("FFFAEB"),
    Kayu=color("724531"), Garis=color("DDCEB6"), Sekunder=color("4B5C51"),
    Kunyit=color("FFCA38"), Sorot=color("FFDB68"), Tekan=color("EEAC22"),
    Sukses=color("26794F"), Waspada=color("9A5700"), Sambal=color("B32D25"),
    Mati=color("DDE2D9"), TeksMati=color("46554C"), Rel=color("E9DECA"),
}
local C = T.Warna
local family = Font.fromEnum(Enum.Font.Nunito).Family
T.Font = {
    Isi = Font.new(family, Enum.FontWeight.Regular),
    Tebal = Font.new(family, Enum.FontWeight.Bold),
}
T.Radius = { Panel=20, Kartu=16, Tombol=12, TombolKecil=10, TombolPapanKetik=6 }
T.Jarak = { 4, 8, 12, 16, 24, 32 }
T.Lapisan = { Bidik=10, HUD=20, Tirai=30, Dialog=40, Toast=50 }
T.Pintasan = { Stok=Enum.KeyCode.B, Sajikan=Enum.KeyCode.E, Keluar=Enum.KeyCode.Q }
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
        TeksKecil=14, Isi=kompak and 16 or 18, Judul=kompak and 20 or 24,
        Uang=kompak and 20 or 26, TinggiAksi=kompak and 52 or 56,
        TargetMin=48, TinggiBaris=kompak and 68 or 76,
        LebarBon=math.min(bon,ruangW), BonRingkas=tegak or h<360,
        DiameterBidik=kompak and 16 or 20, PosisiLabel=kompak and 26 or 32,
        PanelStok=panel(760,620), PanelJuragan=panel(920,640),
        KolomUpgrade=(not kompak and ruangW>=844) and 2 or 1,
    }
end
function T.InfoTween(detik)
    return TweenInfo.new(GuiService.ReducedMotionEnabled and 0 or detik,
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
    local warna = rasio <= 0.2 and C.Sambal or (rasio <= 0.5 and C.Waspada or C.Sukses)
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
