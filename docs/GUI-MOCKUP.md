# GUI Mockup Juragan Warteg — Spesifikasi Terpasang

Acuan mockup pemilik, diskusi Zet-ChatGPT 28 Des 2026, kanvas 1280x720.
Skala teks = min(vw/1280, vh/720) dibatasi 0,6-1,1, minimum terbaca.
Harga label baki = harga menu asli Rp4-18, bukan harga ribuan mockup.

## Layout desktop (>=1000x600)
- Pill uang kiri atas x0,9% y10,8% 246x54: koin, saldo BuilderSansExtraBold 28, tombol + hijau (membuka panel stok).
- LOCK/KURSOR krem 145x31 di bawah pill uang, teks 16.
- Logo tengah atas lebar 27,9%: tenda 17 strip merah #E44330 / krem #FFF0D6, papan hijau #164E29, tulisan Juragan/Warteg FredokaOne #F6D159, mangkuk emoji.
- Pill Hari 136x42 dan pill jam 132x43 kanan atas: hijau #1A3C1E, outline emas #FFE090 2,5, teks #F8FBF4. Hari dari atribut Hari CuacaState (mulai 1, naik lewat tengah malam), ikon cuaca/fase di pill Hari.
- Bon Pesanan kanan x99,2% (anchor kanan) y9,9%, lebar 307: kertas #FBECD8, header #F8DAA9 judul FredokaOne 30 #301200, outline #694121 radius 16. Tinggi dasar 2 item 180, 3 item 222, 4 item 232 (+34 per item salah), dibatasi 36% tinggi layar agar tidak menutupi baki.
- Baris bon: checkbox lingkaran 21, selesai hijau #2C6E10 centang putih + bg #DCE1B7 + animasi pop, item 22 BuilderSansBold, item salah ✗ merah "(salah)".
- Footer bon: progress pesanan #4ABB45 di rel #C1A88A + counter selesai/total, pill timer #FCD076 teks #5F2B00; <50% oranye, <20% merah berkedip lembut.
- Bar bawah kayu #59301D-#562D1C tinggi 13,6%: Keluar krem 127x62 kiri, hint kontrol tengah bg #381F14 teks 12, Beli Stok hijau 196x64, SAJIKAN kuning 264x75 paling dominan.
- Label tiap baki mengikuti hitbox (WorldToScreenPoint): nama + harga dua baris 14/13, depan 123x37, belakang 99x32, bg #FBE4C9-#F7D8AA teks #160E00 radius 10. Active=false, tidak menghalangi klik, sembunyi di belakang kamera/di bawah bar. Badge stok hanya saat hover; stok 0 label abu + HABIS merah; label aktif kuning #FDEC8E glow #FAD645 berdenyut; lauk diinginkan outline hijau. Label crosshair lama dimatikan (diganti label baki + badge).
- Highlight 3D baki dipertahankan, glow emas berdenyut.

## Tombol anti-flat
5 lapis: bayangan offset Y+6 transparansi 0,65, bibir bawah 5px, muka UIGradient asli, outline, konten ikon+teks. Hover skala 1,035 0,12 dtk, tekan skala 0,97 bibir menyusut. SAJIKAN gradien #FECA45-#FE9E16 outline #FFF9E3 teks #471100 bibir #853100 radius 24, pulse 1-1,045 saat pesanan lengkap. Beli Stok #196A2C-#10541D bibir #143213. Keluar #FBEAD2-#FAE3C4 bibir #6F3217. Radius Beli/Keluar 18, pill 999, label baki 10.

## Mobile
Landscape <1000 atau tinggi <600: logo, LOCK, hint disembunyikan; Hari+jam satu pill gabungan; bon ringkas kanan atas tanpa ikon makanan; label baki hanya yang aktif/hover; bar bawah 68px, tombol Keluar 22% / Stok 28% / SAJIKAN 50% tinggi 52. Portrait sama, bon di atas. Target sentuh >=48.

## HUD normal
Pill uang, pasif, level/XP, reputasi kiri; logo tengah (desktop); pill Hari/jam kanan atas; tombol Juragan/Harian/Setting di bawah pill Hari/jam. Panel stok/Juragan memakai palet dan font yang sama (header hijau pill, judul FredokaOne emas).
