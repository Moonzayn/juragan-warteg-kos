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

-- Kamera melayani: berdiri di belakang etalase seperti orang asli.
Skala.KAMERA_JARAK_KE_ETALASE = m(0.95) -- ~3,4 stud dari tengah etalase
Skala.KAMERA_TURUN_PANDANG = m(0.17) -- pandang sedikit ke bawah ke baki
Skala.KAMERA_FOV = 66

return Skala
