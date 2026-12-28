-- ModuleScript SkalaWarteg | skala realistis 1:1, 1 stud = 0,28 meter
-- Sumber tunggal ukuran dunia nyata untuk kamera, etalase, NPC, dan lauk.
local Skala = {}

Skala.STUD_PER_METER = 1 / 0.28
local function m(meter) return meter * Skala.STUD_PER_METER end
Skala.Meter = m

Skala.NPC_TINGGI = m(1.65) -- ~5,9 stud
Skala.MATA = m(1.46) -- ~5,2 stud dari lantai, sejajar mata pelanggan
Skala.ETALASE_MEJA = m(1.1) -- ~3,9 stud
Skala.ETALASE_KACA_ATAS = m(1.6) -- ~5,7 stud
Skala.MEJA_MAKAN = m(0.75)
Skala.KURSI_DUDUK = m(0.45)
Skala.PINTU = m(2.1)
Skala.PLAFON = m(3)
Skala.BAKI = Vector3.new(m(0.3), m(0.04), m(0.2))
Skala.PIRING_DIAMETER = m(0.25)
Skala.GELAS_TINGGI = m(0.15)

-- Kamera melayani preset semi-top-down 30 derajat (ChatGPT, 28 Des 2026):
-- sedikit di atas mata manusia supaya permukaan lauk terlihat jelas.
-- Satu-satunya tempat konstanta kamera; server dan client membaca dari sini.
Skala.KAMERA_TINGGI = 7.4 -- stud dari lantai (~2,07 m)
Skala.KAMERA_JARAK_KE_ETALASE = 3.4 -- stud dari bibir etalase sisi pemain
Skala.KAMERA_SUDUT_TURUN = 30 -- derajat
Skala.KAMERA_FOV = 55 -- FOV vertikal
Skala.KAMERA_YAW_MAKS = 45 -- derajat ke tiap sisi
Skala.KAMERA_PITCH_MIN_TURUN = 22 -- derajat turun paling landai
Skala.KAMERA_PITCH_MAKS_TURUN = 46 -- derajat turun paling curam
Skala.KAMERA_SENS_MOUSE = 0.12 -- derajat per pixel
Skala.KAMERA_SENS_SENTUH = 0.15 -- derajat per pixel
Skala.KAMERA_PARALLAX_MAKS = 0.08 -- stud horizontal, tanpa head bob/shake
Skala.KAMERA_PARALLAX_HALUS = 0.15 -- detik smoothing parallax

-- Acuan ukuran etalase untuk preset kamera di atas (stud).
Skala.ETALASE_LEBAR = 10.70
Skala.ETALASE_DALAM = 4.40
Skala.ETALASE_MEJA_BAWAH = 3.00
Skala.ETALASE_TINGKAT_DUA = 3.55
Skala.BAKI_LEBAR = 1.15
Skala.BAKI_DALAM_BAWAH = 1.70
Skala.BAKI_DALAM_ATAS = 2.10
Skala.BAKI_JARAK_PUSAT = 1.30
Skala.BAKI_GESER_BARIS_ATAS = 0.65 -- 7 baki bawah, 8 atas
Skala.NPC_JARAK_ETALASE = 1.40 -- dari sisi luar meja

return Skala
