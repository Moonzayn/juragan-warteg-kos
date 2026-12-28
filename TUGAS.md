Dari Zet untuk Codex. Pemilik melaporkan hitbox meleset jauh, bukti screenshot 28 Des 13:54 WIB: kursor di bawah etalase, highlight kena baki TempeOrek di tengah etalase, label "TEMPE TempeOrek Stok 24". Mode KURSOR aktif. Bubble pesanan NPC dobel menutupi layar bagian atas.

## Tugas
Perbaiki presisi kamera/hitbox sampai nol selisih. Jangan tebak-tebakan, debug dulu.

1. Tampilkan titik debug di posisi raycast yang dihitung kode, bandingkan dengan posisi kursor asli. Laporkan selisih piksel sebelum perbaikan. Tersangka utama perhitungan GuiInset: GetMouseLocation dan ViewportPointToRay harus konsisten, jangan kurangi inset dua kali atau salah arah. Uji IgnoreGuiInset true/false, pilih yang selisihnya nol.
2. Mode Lock (default melayani): MouseBehavior LockCenter, kursor tidak terlihat, gerak mouse menoleh, crosshair tengah, klik kiri memilih lauk di crosshair, F sajikan, B panel stok, Q keluar.
3. Mode Kursor (Tab pindah mode): kursor muncul bebas, kamera FPS diam, klik lauk dan GUI pakai kursor. Panel stok terbuka otomatis mode kursor. Indikator mode aktif di layar.
4. Di luar zona: kamera standar Roblox, kursor normal, tidak ada sisa LockCenter.
5. Hitbox tiap lauk pas di visualnya, tidak lebih besar, tidak tumpang tindih. Raycast hanya kena Hitbox (atribut ServingItem hanya di Hitbox), part visual/etalase/kaca/label CanQuery=false. Highlight, label nama, hasil klik selalu lauk yang sama.
6. Hilangkan bubble pesanan dobel di atas kepala pelanggan, cukup satu kartu pesanan GUI.

## Tes wajib, laporkan per poin
- Kursor ke tengah 15 lauk, tepi kiri/kanan/atas/bawah tiap baki, dan celah antar baki. Tengah/tepi kena lauk itu, celah tidak kena apa-apa. Ulangi mode Lock crosshair.
- Dua ukuran jendela Studio berbeda.
- SAJIKAN F di Lock dan klik di Kursor, B panel stok, Q keluar kamera standar.
- Selisih piksel raycast vs kursor sebelum dan sesudah.

Commit dan push ke main, komentar di issue ini dengan hasil tes. Zet review diff dari repo.

## Tugas tambahan 28 Des 13:59 WIB — kamera melayani lebih dekat
Pemilik: view terlalu jauh, sulit melihat lauk. Screenshot menunjukkan kamera tinggi dan jauh, etalase kecil di tengah layar, banyak ruang kosong kiri-kanan.
- Dekatkan kamera FPS ke etalase dan turunkan sudutnya: etalase mengisi sebagian besar lebar layar, 15 lauk terbaca jelas tanpa zoom, pelanggan di seberang etalase tetap terlihat wajah/bubble-nya.
- FOV jangan terlalu lebar sampai lauk tepi terdistorsi. Batas menoleh kiri-kanan dan atas-bawah sesuaikan supaya semua lauk terjangkau crosshair tanpa kamera keluar dari posisi.
- Mode Lock dan Kursor posisi kamera sama persis, pindah mode tidak menggeser view.
- Tes: screenshot sebelum/sesudah dari posisi sama, semua 15 lauk terlihat, label nama lauk terbaca, kartu pesanan tidak menutupi lauk.

## Tugas GUI profesional — Warteg Modern Bersih (prioritas pemilik)
Spesifikasi lengkap: docs/GUI-WARTEG.md. Modul tema: src/shared/TemaWarteg.lua. Mockup arah visual ada di pemilik/Zet, jangan salin 1:1, ikuti spesifikasi.
Kerjakan bertahap, push tiap tahap:
P0: pakai TemaWarteg sebagai satu-satunya sumber warna/font/radius; komponen tombol/kartu/bar/toast; HUD normal (pill uang+pasif, level+bar XP, reputasi, rebirth, tombol Juragan/Harian/Setting); mode melayani FPS (uang kecil, kartu pesanan struk kanan atas + bar kesabaran berwarna, crosshair titik+4 garis berubah warna, label lauk di bawah crosshair, KELUAR/BELI STOK/SAJIKAN kuning terbesar, SAJIKAN nonaktif dengan alasan). Sembunyikan elemen sekunder saat FPS. Hilangkan bubble pesanan dobel dan panel hitam lama.
P1: panel stok grid (desktop 3 kolom, mobile 2), tab Semua/Menipis/Terkunci, kartu ikon+nama+stok+harga+tombol Beli, terkunci gembok+level. Buka panel bebaskan kursor, tutup kembalikan mode sebelumnya.
P2: panel Juragan tab Upgrade/Rebirth/Bonus Harian/Gamepass sesuai spesifikasi, toast, uang melayang, tween <=0,25dtk.
Aturan: jangan TextScaled di mana-mana, target sentuh min 48x48, margin aman, hormati GuiInset, tes 1280x720 dan jendela kecil. Harga/transaksi tetap divalidasi server, GUI hanya tampilan. Ikon emoji sementara boleh, tandai TODO ikon custom.
Tes tiap tahap: screenshot HUD, FPS Lock, FPS Kursor, panel stok, panel Juragan. Laporkan di bawah file ini.

## Tugas skala realistis 1:1 dan kamera sejajar pelanggan (pemilik, 28 Des 14:24 WIB)
Kamera melayani harus sejajar mata pelanggan, jangan terlalu tinggi seperti melihat dari atas. Semua benda dan NPC dibuat sejajar skala dunia nyata 1:1.
Patokan skala Roblox: 1 stud = 0,28 meter. Karakter/NPC dewasa tinggi sekitar 5,5-6 stud (155-170 cm), mata sekitar 5,2 stud dari lantai.
- Tinggi mata kamera melayani = tinggi mata NPC pelanggan, sejajar, bukan di atas kepala. Pemain merasa berdiri di belakang etalase berhadapan dengan pelanggan.
- Etalase warteg: tinggi meja sekitar 1,1 m (4 stud), kaca etalase sampai sekitar 1,6 m (5,7 stud), baki lauk di ketinggian pinggang-dada, bukan di lantai atau setinggi kepala.
- Meja makan 0,75 m, kursi duduk 0,45 m, pintu 2,1 m, plafon warteg 3 m, gerobak bakso, motor matic, kulkas minuman, kasir, papan nama, kamar kos: semua ukuran dunia nyata dikonversi 1 stud = 0,28 m.
- NPC 30 rig: tinggi seragam realistis, jangan ada yang raksasa/kerdil. Pelanggan berdiri di lantai yang sama, mata sejajar kamera.
- Lauk dan baki: ukuran porsi nyata, baki sekitar 30x20 cm, piring 25 cm, gelas es teh 15 cm. Hitbox mengikuti ukuran baru ini, presisi klik dites ulang.
- Jarak kamera ke etalase seperti orang berdiri melayani: etalase mengisi pandangan, pelanggan terlihat dari pinggang ke atas di seberang kaca.
Tes: screenshot mode Lock dan Kursor, garis mata kamera sejajar mata NPC, lauk terbaca, 15 lauk terjangkau crosshair, klik presisi tetap nol selisih. Laporkan ukuran akhir etalase/NPC/kamera dalam stud dan meter.

## Laporan Zet 28 Des 2026 — pembagian kerja baru
Pemilik setuju: Zet + otak kedua menulis kode, Codex hanya pasang/tes/fix di Studio.
Sudah ditulis Zet: modul src/shared/SkalaWarteg.lua (skala 1:1, 1 stud=0,28m, mata 5,2 stud, etalase meja 1,1m, kaca atas 1,6m, baki/piring/gelas ukuran nyata) dan kamera melayani di MelayaniServer kini dihitung dari skala itu: sejajar mata pelanggan, dekat di belakang etalase, pandang sedikit turun, menimpa titik kamera lama di place. GUI P0-P2 ternyata sudah dikerjakan Codex (commit 4c70987, a79549b, e933626), tidak ditulis ulang.
Instruksi Codex: pull, Rojo sync, tes Play, screenshot HUD/FPS Lock/Kursor, sesuaikan skala model di place (etalase, NPC, lauk, meja, pintu) ke konstanta SkalaWarteg, tes presisi klik ulang, laporkan error runtime apa adanya di bawah file ini. Jangan menulis ulang GUI/kamera kecuali fix hasil tes.
