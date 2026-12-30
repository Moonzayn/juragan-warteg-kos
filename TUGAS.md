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

## Hasil Play Test kamera dekat dan GUI sebelum skala 1:1

- **Koordinat kursor.** Pada pengukuran awal, `GetMouseLocation()` berada 58 px lebih bawah dari koordinat viewport. Kode lama dengan koreksi inset cocok pada pengukuran itu, sehingga kasus screenshot pemilik belum berhasil direproduksi. Versi akhir memakai koordinat `InputObject.Position` untuk hover dan klik. Proyeksi balik ray tercatat 0 px. Kedua penanda debug (`IgnoreGuiInset` true dan false) bertemu di piksel yang sama setelah origin GUI disesuaikan.
- **Kamera dan mode.** Kamera di place lokal berada di `(-24.2, 8.2, -10)`, mengarah ke `(-24.2, 3.4, -3)`, dengan FOV dasar 66°. Kelima belas lauk masuk frame. Pergantian Tab mempertahankan CFrame yang sama. Di LOCK, kursor tersembunyi dan klik tengah memilih lauk pada crosshair. Di KURSOR, kursor muncul dan 15/15 klik Play Test cocok antara highlight, label, dan item yang dikirim ke server pada viewport 1274 × 528.
- **Tengah, tepi, dan celah.** Pada setiap viewport di tabel, uji ray mencakup 15 tengah lauk, 60 tepi lauk, dan 22 celah per mode. Semua titik lauk mengenai target yang tepat dan semua celah kosong. Hitbox juga diperiksa untuk tumpang tindih fisik.

  | Viewport Studio | KURSOR | LOCK | Celah proyeksi minimum |
  | --- | ---: | ---: | ---: |
  | 1279 × 700 | 97/97 | 97/97 | 6,96 px |
  | 750 × 381 | 97/97 | 97/97 | 3,87 px |
  | 401 × 778 | 97/97 | 97/97 | 3,51 px |

- **Alur melayani.** Penyajian dengan F di LOCK memberi Rp29 dan 34 XP pada pesanan yang diuji. Klik SAJIKAN di KURSOR memberi Rp38 dan 39 XP pada pesanan berikutnya. B membuka stok dengan kursor bebas. Setelah ditutup, mode kembali sesuai mode sebelumnya. Q mengembalikan kamera Custom dan kursor normal, lalu Play Test tetap di luar mode melayani saat diperiksa lagi 4,1 detik kemudian.
- **P0.** HUD normal, HUD FPS, satu struk pesanan, dan kontrol sajikan tampil di Play Test. Struk berada di atas area lauk. Bubble pesanan di atas NPC sudah dihapus.
- **P1.** Grid stok teruji tiga kolom di desktop dan dua di ponsel. Filter Semua/Menipis/Terkunci menampilkan 15/11/0 kartu pada kondisi tes. Pembelian Nasi Putih menambah stok dari 30 ke 40 dan mengurangi saldo dari Rp500 ke Rp475.
- **P2.** Empat tab Juragan terbuka. Upgrade Menu Enak mendebit Rp250. Bonus Harian memberi Rp650 dan menampilkan waktu tunggu setelah diklaim. Gerbang Rebirth level 1 bekerja. Transaksi Rebirth saat memenuhi syarat belum diuji. Gamepass dengan ID 0 tampil sebagai Belum tersedia.
- **Output Studio.** Infinite yield pada `WaitForChild("TemaWarteg")` di awal pemasangan selesai setelah Studio tersambung ulang ke Rojo. Pada Play Test akhir, Output menampilkan peringatan akses aset dari plugin Studio `cloud_76194866207382.ProjectPlugin` (baris 18 dan 25) serta peringatan versi plugin Assistant.
- **Bukti dan place.** Screenshot kamera sebelum/sesudah, HUD, FPS KURSOR, stok, dan Juragan tersedia bersama place lokal yang disimpan. Kamera dan posisi baki adalah data Workspace dalam place lokal. Rojo menyinkronkan script dan modul; perubahan ini belum dipublikasikan ke Roblox.

## Uji ulang setelah d5ca257 dan penyesuaian place

- **Temuan dan perbaikan.** Kamera dari `d5ca257` semula berpusat pada lemari etalase lama di X −28,80, sedangkan baki pesanan berpusat di X −24,20. Perhitungan `SkalaWarteg` sekarang membaca posisi lantai dan arah dari `Workspace.WartegPoints.AcuanEtalase` jika tersedia. Titik itu tersimpan di place ini. Saya juga memindahkan label lauk ke bawah area baki agar baki baris depan tetap terlihat.
- **Ukuran place.** Mata kamera dan titik mata NPC berdiri terukur 5,21 stud (1,46 m) di atas lantai yang sama. Semua 30 rig memakai tinggi visual 5,89 stud (1,65 m). Jarak kamera dari acuan etalase 3,39 stud (0,95 m). Meja baki 3,93 stud (1,10 m). Target tinggi kaca etalase 5,71 stud (1,60 m). Meja makan 2,68 stud (0,75 m). Tapak baki makanan 1,07 × 0,71 stud (30 × 20 cm), piring 0,89 stud (25 cm), dan gelas es 0,54 stud (15 cm). Tiga tingkat baki memisahkan proyeksi hitbox. Model motor, gerobak, kulkas, papan nama, dan dua modul kos juga disesuaikan ukurannya. Tinggi pintu kos dan dudukan kursi belum bisa dikalibrasi secara terpisah karena menjadi bagian mesh gabungan.
- **Input.** Tab mempertahankan CFrame yang identik. Klik kiri dalam LOCK memilih AyamGoreng di crosshair saat klik uji diarahkan jauh dari tengah layar. Di KURSOR, 15/15 klik aktual cocok antara highlight, label, dan nama yang diterima server. Ukuran viewport klik aktual 1274 × 528 dengan selisih proyeksi 0 px. F di LOCK memberi Rp24 dan 29 XP. Klik SAJIKAN di KURSOR memberi Rp17 dan 29 XP. B membuka stok dengan kursor bebas dan menutup kembali ke LOCK. Q mengembalikan kamera Custom dan tidak memulai lagi setelah 4,1 detik.
- **Raycast per mode.** 97/97 pemeriksaan tiap mode di viewport 1279 × 700, 750 × 381, dan 401 × 778. Per viewport, 15 tengah dan 60 tepi mengenai lauk masing-masing, sedangkan 22 celah kosong. Celah proyeksi minimum berturut-turut 6,57 px, 3,66 px, dan 3,31 px.
- **Output akhir.** Tidak ada error dari script game selama uji ulang. Peringatan izin aset `ProjectPlugin` pada baris 18 dan 25 dan peringatan versi plugin Assistant masih muncul. Place lokal sudah disimpan, tanpa publish.

## Preset kamera semi-top-down 30 derajat (Zet, 28 Des 2026)
Pemilik menilai kamera sejajar mata tidak nyaman; ChatGPT merekomendasikan semi-top-down dan pemilik menyetujui. Sudah diterapkan Zet di kode: konstanta satu tempat di src/shared/SkalaWarteg.lua (tinggi 7,4 stud, jarak 3,4 stud dari bibir etalase/AcuanEtalase, sudut turun 30 derajat, FOV vertikal 55, yaw ±45, pitch 22-46 turun, sensitivitas mouse 0,12 dan sentuh 0,15 derajat/pixel, parallax horizontal maks 0,08 stud smoothing 0,15 detik, tanpa head bob/shake/roll). Server menghitung posisi kamera dari konstanta itu. Client memasang FOV saat melayani dan mengembalikannya saat keluar, membatasi yaw/pitch, mobile/sentuh bawaan mode Kursor ketuk langsung, desktop bawaan Lock, posisi dasar Lock dan Kursor sama. GUI: kartu pesanan berakhir maks 38% tinggi layar, SAJIKAN mulai >=82% tinggi layar. Acuan etalase di SkalaWarteg: lebar 10,70, dalam 4,40, meja bawah 3,00, tingkat kedua 3,55, baki 7 bawah 8 atas geser 0,65, lebar baki 1,15, jarak pusat 1,30, NPC 1,40 stud dari sisi luar meja.
Instruksi Codex: pull, Rojo sync, tes Play, screenshot mode Lock dan Kursor, sesuaikan ukuran etalase/baki di place ke acuan di atas (pastikan AcuanEtalase tepat di bibir etalase sisi pemain), tes klik 15 lauk kedua mode, laporkan hasil dan error runtime apa adanya di bawah file ini.

## Hasil uji preset semi-top-down dan skala etalase — Play Test lokal 28 Des 2026

- **Pull/repo.** `git pull` di main: sudah up to date. Repo yang dipakai: `/Users/antzyn/Documents/Codex/2026-12-28/bu/juragan-warteg-kos`. Sebelum sesi ini sudah ada perubahan lokal Zet pada `src/client/MelayaniClient.client.lua` dan `src/server/SiapkanBaki.lua`; keduanya dipertahankan tanpa edit.
- **Rojo/Studio.** Rojo serve berjalan di `127.0.0.1:34872`; Studio lokal `Juragan Warteg Kos.rbxl` tersambung dan Play berjalan. Kode tersinkron. Play Test berakhir normal.
- **Ukuran dan acuan place.** Permukaan baki terukur 10,70 × 4,40 stud, tinggi meja sekitar 3,00 stud. Susunan 15 hitbox memakai tapak 1,15 stud, pusat mendatar berjarak 1,30 stud; baris depan di Z −4,86, baris belakang di Z −2,60. `AcuanEtalase` berada di (−24,20, 0, −5,85), orientasi +Z, sehingga tepat sekitar 1,01 stud pada sisi pemain dari pusat baki depan. Tingkat kedua berada di tinggi 3,275 stud dengan kedalaman 2,23 stud; posisi hitbox atas Y 3,60 stud. Baki/etalase sudah sesuai ukuran referensi SkalaWarteg; tidak dilakukan resize atau geser karena akan mengubah ukuran yang sudah cocok. Model dekoratif `EtalaseWarteg` berada terpisah di X −33,075 dan tidak disentuh.
- **Kamera/FOV.** Selama melayani, kamera runtime terukur di (−24,20, 7,40, −9,25), FOV 55, MouseBehavior `LockCenter`, kursor tersembunyi. Screenshot LOCK memperlihatkan 15 lauk dalam pandangan dan crosshair menyorot TahuGoreng; label runtime juga TahuGoreng. Struk terlihat di kanan atas dan tidak menutup lauk. Screenshot HUD dasar dan LOCK diambil.
- **Mode Kursor, panel stok, sajikan, keluar.** Belum lulus. `user_keyboard_input` mengirim sukses tetapi Tab tetap `LockCenter` dan B tidak membuka panel; GUI runtime tetap menampilkan LOCK dan `PanelStok.Visible=false`. Karena itu klik 15 lauk presisi di Kursor, tombol SAJIKAN F, tes celah/tepi, dan Q keluar kamera standar tidak dapat diverifikasi pada sesi ini. Play dihentikan dari Studio.
- **Hitbox/presisi.** 15 hitbox ada, masing-masing hanya memiliki atribut `ServingItem` pada Hitbox. Tapak hitbox 1,15 stud dengan pitch 1,30 stud menyisakan celah 0,15 stud antar hitbox pada tiap baris. Bukti visual LOCK: crosshair/highlight/label pada sampel TahuGoreng cocok. Pengujian seluruh 15 lauk dan tepi/celah belum dilakukan; tidak mengklaim hasil nol selisih.
- **Ukuran jendela dan screenshot.** Play hanya tersedia pada satu viewport sesi ini; ukuran kedua dan ukuran kecil tidak diuji. Screenshot HUD dasar, LOCK, serta panel stok (panel tertutup karena input B tidak diterima) tersedia pada capture Studio sesi ini.
- **Runtime/Output.** Tidak teramati error script game. Output berisi peringatan plugin Studio `cloud_76194866207382.ProjectPlugin` (ManageScript/izin aset tidak tersedia) dan versi plugin Assistant berubah.
- **Commit/push.** Laporan ini belum di-commit/push karena sebagian tes wajib gagal/tidak dapat dijalankan, dan terdapat perubahan lokal Zet yang tidak termasuk tugas sesi. Memerlukan review/keputusan pemilik untuk mengatasi input Play Test Studio sebelum menyatakan tugas selesai.

## Tindak lanjut input fisik Studio Play — 28 Des 2026

Pemilik menekan Tab, B, dan Q secara fisik di jendela Studio Play setelah karakter uji berada di zona melayani. Snapshot MCP sesudah ketiga tombol menunjukkan `ModeMelayani=LOCK`, `MouseBehavior=LockCenter`, ikon mouse mati, `PanelStok.Visible=false`, `CameraType=Scriptable`, FOV 55. Dengan snapshot gabungan ini tidak bisa dipastikan tombol mana yang gagal secara individual; yang pasti tidak terlihat perpindahan ke KURSOR, panel stok terbuka, atau kamera standar setelah rangkaian tersebut. Ini **belum membuktikan batas input MCP** karena penekanan fisik tetap tidak tercermin. Binding kode belum diubah. Uji terpisah Tab → baca state, B → baca state, Q → baca state perlu dilanjutkan oleh Zet/pemilik di Studio.

### Perubahan lokal yang disertakan untuk review

- `src/client/MelayaniClient.client.lua`: binding referensi bar kesabaran agar layout responsif bisa memosisikannya; tata letak bon pesanan untuk viewport landscape pendek (posisi, tinggi, ukuran teks, dan bar); pembaruan layout saat isi pesanan berubah; FOV tambahan pada viewport portrait agar tray sisi luar tetap terjangkau.
- `src/server/SiapkanBaki.lua`: bila atribut numerik positif `TraySelectionHeight` ada pada Hitbox, batas atas hitbox dipotong ke tinggi tray agar visual lauk tinggi tidak menutup celah target baris sebelah. Perubahan tersebut tetap dipakai; tidak dibuang.

### Status checklist tambahan

- Screenshot HUD dasar dan screenshot LOCK tersedia dari Play Test. Screenshot panel stok yang diambil sebelumnya merekam kondisi panel tertutup. Screenshot visual LOCK menunjukkan highlight/crosshair dan label cocok pada sampel lauk TahuGoreng.
- Tab/B/Q setelah input fisik: tidak ada perubahan yang terlihat pada snapshot gabungan; tes per tombol masih perlu diulang satu per satu.
- Klik presisi 15 lauk, tepi/celah dalam LOCK dan Kursor, SAJIKAN di Lock/Kursor, serta viewport kedua: belum dilakukan; tandai sebagai tes manual pemilik/Zet setelah binding diverifikasi.
- Tidak ada perubahan kode binding input karena penyebab belum terbukti. Output runtime game tanpa error script; peringatan plugin Studio dicatat pada laporan sebelumnya.

## Tugas isolasi input Tab/B/Q (Zet review 28 Des 16:46 WIB)
Binding di kode terlihat benar: Tab di InputBegan sebelum cek processed, B dan Q lewat ContextActionService. Snapshot sesudah Tab+B+Q berurutan tidak membuktikan apa-apa: Q keluar zona, lalu auto-start bisa masuk lagi ke LOCK, hasil akhir tetap LOCK walau semua tombol bekerja.
Tes terisolasi, satu tombol satu snapshot, pemilik menekan fisik:
1. Baseline LOCK. Tekan Tab saja. Snapshot: harus KURSOR, kursor terlihat. Tekan Tab lagi: balik LOCK.
2. Tekan B saja. Snapshot: panel stok terbuka, kursor bebas. B lagi: tertutup, mode kembali sebelumnya.
3. Tekan Q saja. Snapshot: keluar zona, kamera standar. Jangan masuk zona lagi sebelum snapshot diambil.
Kalau ada yang gagal terisolasi, tambahkan print debug sementara di handler tombol itu (KeyCode, active, shopOpen, preferLock), baca Output, perbaiki penyebabnya, hapus print, tes ulang. Laporkan per tombol, commit, push.

## Hasil tes isolasi input Tab/B/Q — Play Test Studio 28 Des 2026

Tes dijalankan terpisah dengan input keyboard Play Test satu tombol per snapshot; sebelum tiap pengujian dipastikan sesi melayani aktif di zona.

1. **Tab saja:** baseline `LOCK`, `LockCenter`, ikon mouse false, panel tertutup, kamera Scriptable. Satu keypress Tab menghasilkan `KURSOR`, `MouseBehavior=Default`, ikon mouse true, panel tertutup, kamera tetap Scriptable. **Lulus.** Tab kedua mengembalikan LOCK dan LockCenter.
2. **B saja:** baseline LOCK. Satu keypress B menghasilkan indikator KURSOR, mouse Default/terlihat, dan `PanelStok.Visible=true`. **Lulus.** B kedua menutup panel dan mengembalikan LOCK/LockCenter (mode sebelum panel).
3. **Q saja:** baseline dipastikan LOCK aktif di zona sebelum keypress; tidak ada perpindahan karakter keluar zona pada pengujian ini. Satu keypress Q menghasilkan indikator KURSOR/non-serving, `MouseBehavior=Default`, ikon mouse true, panel tertutup, `CameraType=Custom`, dan FOV kembali 70. **Lulus.**

Ketiga binding bekerja pada tes terisolasi. Snapshot gabungan sebelumnya memang tidak cukup untuk menilai Q karena karakter sudah dipindah keluar zona dan sesi dapat berubah/auto-start. Tidak perlu menambah print debug atau mengubah kode binding. Tidak ada perubahan kode pada tindak lanjut ini. Tes presisi klik 15 lauk/tepi/celah dan viewport kedua tetap belum dilakukan; lanjutkan sebagai tes manual pemilik/Zet.

## Tugas tes klik presisi dan alur sajikan (28 Des 17:12 WIB)
Input Tab/B/Q terbukti beres terisolasi. Lanjut tes yang tertunda:
1. Mode KURSOR: klik tengah tiap 15 lauk, tepi tiap baki, celah antar baki. Tengah/tepi kena lauk itu, celah tidak kena. Laporkan per lauk, terutama baris atas vs bawah.
2. Mode LOCK: crosshair ke tiap lauk, klik, label dan hasil klik harus sama.
3. Alur penuh: terima pesanan, klik lauk benar sampai lengkap, SAJIKAN F di LOCK dan klik di KURSOR, uang dan XP bertambah, pelanggan makan lalu pergi, antrean maju.
4. Salah-saji (baru 28 Des 19:00 WIB): klik lauk yang tidak dipesan, item masuk piring, stok berkurang, kartu pesanan menandai ✗ (salah), SAJIKAN aktif walau pesanan belum lengkap. Sajikan: pembayaran = nilai item sesuai dikurangi (harga item salah + denda Rp5 per item salah + Rp3 per item kurang), minimum Rp0, tanpa tip, reputasi -1, notifikasi menyebut potongan. Sajikan piring kosong tidak bisa. Pesanan sempurna tetap dapat tip + reputasi +1.
5. Screenshot HUD normal, LOCK, KURSOR, panel stok, panel Juragan. Kirim ke pemilik lewat laporan.
6. Viewport kedua ukuran kecil: GUI tidak menutupi baki, kartu pesanan maks 38% tinggi, SAJIKAN mulai >=82%.
Perbaiki yang gagal, tes ulang, laporkan per poin, commit, push.

## Perbaikan nama tampilan lauk (Zet, 28 Des 18:59 WIB)
Label GUI tidak lagi menampilkan ID mentah seperti TahuGoreng/NasiPutih. CONFIG.MENU kini punya field Nama ("Tahu Goreng", "Nasi Putih", dst), dikirim ke client lewat GetInitialState, dipakai di label crosshair, kartu pesanan, panel stok, dan notifikasi stok. ID internal ServingItem/stok tidak berubah. Codex: pull sebelum tes klik, pastikan screenshot label terbaca "Tahu Goreng" bukan "TahuGoreng".

## Cuaca + jam (Zet, 28 Des 19:00 WIB)
Server baru CuacaServer: 1 hari game 12 menit nyata mulai 07.00, cuaca Cerah/Panas/Berawan/Hujan/Berangin berganti tiap 90-150 detik, Lighting ditween, lampu etalase/kasir menyala malam/hujan. Client baru CuacaClient: widget jam pill tengah atas (HH:MM + fase + cuaca) di HUD normal dan melayani, efek partikel hujan/angin/panas mengikuti kamera. Efek gameplay ringan: hujan pelanggan lebih jarang tapi sabar +30%, panas pesanan menyertakan minuman. Tes Codex: screenshot jam pagi/siang/malam, hujan (partikel + langit gelap + lampu), berangin, panas; pastikan widget tidak menutupi kartu pesanan/saldo dan emitter berhenti saat cuaca berganti.

## GUI profesional anti-flat (Zet, 28 Des 19:00 WIB)
Keluhan pemilik: tulisan kecil, button terlalu besar, flat. Perbaikan: TemaWarteg kini gradien vertikal pengali di kartu/tombol/bar/header, kilau tepi atas kartu, bibir bawah tombol yang menyusut saat ditekan, hover/press tetap tween <=0,25 dtk. Teks naik: isi 15-17 -> 17-19, label stok 13-16 -> 15-18, kartu pesanan 15 -> 17, HUD uang 22 -> 24, judul panel 23 -> 25, toast 14 -> 16. Button ramping: sekunder 48 -> 44 tinggi (Keluar/Beli stok/tab/Harian/Setting/Beli stok kartu), utama tetap >=48 (SAJIKAN 50-54, Mulai 50, Klaim/Rebirth 48). Kartu pesanan maks 38% dan SAJIKAN >=82% dipertahankan. Tes Codex: screenshot HUD normal, LOCK, KURSOR, panel stok, panel Juragan, viewport kecil; cek teks terbaca, button tidak kegedean, gradien/bibir tombol terlihat, tidak ada yang tumpang tindih (termasuk widget jam tengah atas).

## GUI mockup pemilik (Zet, 28 Des 20:42 WIB)
GUI dirombak meniru mockup pemilik, spesifikasi di docs/GUI-MOCKUP.md: pill uang + LOCK, logo tenda tengah, pill Hari + jam kanan atas (atribut Hari baru di CuacaServer, mulai 1 naik lewat tengah malam), Bon Pesanan kertas checkbox/progress/timer, label 15 baki nama+harga asli Rp4-18 mengikuti hitbox (Active=false, badge stok saat hover, HABIS abu-merah), bar bawah kayu Keluar/hint/Beli Stok/SAJIKAN, tombol 5 lapis gradien+bibir+bayangan, mobile logo/LOCK/hint sembunyi dan tombol 22/28/50%.
Tes Codex: pull, Rojo sync, screenshot bandingkan mockup pemilik: HUD normal, LOCK, KURSOR, bon 2/3/4 item (termasuk item salah dan timer <50%/<20%), label baki baris depan-belakang + hover badge + stok habis, bar bawah, mobile landscape + portrait. Pastikan label baki tidak menghalangi klik presisi 15 lauk dan tidak menutupi hitbox, bon tidak menutupi baki, pill Hari/jam tidak tumpang tindih bon/tombol menu, SAJIKAN pulse saat pesanan lengkap. Laporkan per poin, commit, push.

## QA GUI mockup pemilik — 28 Des 2026, 22.00 WIB

**Status: perbaikan kode dan uji Luau selesai. Play Test, sinkronisasi Rojo dan screenshot Studio masih terbuka.** Jangan jadikan tabel ini sebagai persetujuan visual untuk rilis.

Acuan kerja adalah `docs/GUI-MOCKUP.md` dan gambar pemilik 1600 × 900. Salinan sumber diambil lewat GitHub dari `main` pada `bbbf1ff89e9666c4366d7e78ecb032460b8b73a4`. Seluruh 19 berkas dan tree Git cocok dengan commit tersebut. Tidak ada perubahan server, harga, transaksi, map, ukuran hitbox, atau konstanta kamera.

### Hasil per poin

| Poin | Temuan dan perbaikan | Hasil uji ulang di luar Studio |
|---|---|---|
| 1. HUD normal | `CuacaClient` memakai variabel `gui` yang belum dibuat. Simulasi awal berhenti saat memanggil `GetPropertyChangedSignal`. Tambah `CuacaGui`, samakan area aman dan perhitungan posisi. Pada 390 × 844, saldo semula menimpa Harian dan Setting. Warna permukaan gradien kini memakai dasar putih agar tidak mengalikan warna dua kali. | Ketiga skrip klien berhasil diinisialisasi dengan pengganti API Roblox. Kotak saldo, tombol menu, Hari/jam dan bon pada mode masing-masing tidak bertabrakan dalam 17 konfigurasi. Bentuk font dan warna di layar masih perlu dibandingkan. |
| 2. LOCK dan KURSOR | Pertahankan koordinat viewport untuk ray. Hitung label dalam koordinat GUI. Saat kamera menunduk dan ruang atas habis, bon desktop memakai slot hint. | Tab dua arah, B buka/tutup dan pemulihan mode lolos di simulasi. Dalam 7 konfigurasi desktop, pusat 15/15 lauk cocok per konfigurasi di LOCK. Label target terlihat dan bon tidak memotong proyeksi hitbox saat membidik masing-masing pusat. Input fisik dan prioritas CoreGui belum teruji. |
| 3. Bon 2/3/4 item | Sebelumnya baris terpotong. Contoh pada skala 1, bon dua item menyediakan 64 px untuk 86 px isi. Hitung tinggi baris setelah header dan footer. Bon pendek memakai kolom ringkas, daftar panjang bisa digulir. ✓ dan ✗ terpisah dari perhitungan progress. | Uji 2/3/4 item dengan 0 atau 1 salah di 17 konfigurasi, 102 kasus tanpa baris terakhir terpotong. Rasio 51/50% tetap kuning, 49/21/20% oranye, 19/0% merah dengan variasi transparansi. Teks salah pada mode ringkas ditandai ✗ merah. |
| 4. Label 15 baki | Klasifikasi depan/belakang berdasarkan kedalaman. Proyeksi 8 sudut menjaga label di luar bidang klik. Badge berada di samping harga. Label diperbarui jika hitbox ditambah atau dilepas. Saat ruang habis, label fokus sementara menggantikan nominal saldo dan tombol + tetap tersedia. Empat celah model uji awal mengenai sisi kotak. Untuk hitbox bertanda `TraySelectionHeight` positif, hanya sisi atas yang diterima. | Di pose awal desktop, 15 label tampil tanpa irisan dengan proyeksi kotak uji. Seluruh ID lolos uji pusat, empat tepi dalam, badge dan HABIS per konfigurasi. 13 celah horizontal per konfigurasi tidak mengirim PickItem. Belum ada pengukuran celah lintas baris atau verifikasi ID berdasarkan posisi asli di place. |
| 5. Bar bawah | Anchor kanan Stok membuatnya bertumpuk dengan Keluar di HP. Hint desktop terpusat pada layar sehingga masuk ke area Stok. Bagi ruang antar tombol, sisakan jarak untuk denyut dan kembalikan skala setelah pesanan berubah. | Tidak ada irisan tombol atau hint pada sampel. Q memicu RequestExit. F di LOCK dan tombol di KURSOR memicu ServeOrder. Piring kosong tidak bisa disajikan, satu lauk salah tetap mengaktifkan tombol. Pada pesanan lengkap, 133 sampel selama 2,2 detik memberi rentang 1,0000–1,0450 dan kembali 1 saat belum lengkap. |
| 6. Mobile | Pada tinggi area aman kurang dari 367 px, batas atas clamp bon lama bisa lebih kecil dari batas bawah 132 px. Error direproduksi antara lain di 640 × 360. Perbaiki batas, gabungkan jam, sembunyikan logo/LOCK/hint, berikan label aktif sesudah ketuk selama 1,5 detik. | Simulasi landscape dan portrait termasuk 844 × 390, 640 × 360, 390 × 844 dan 320 × 568 selesai tanpa error tersebut. Semua 15 target memunculkan badge saat stok tersedia dan HABIS ketika stok nol. Notch, kontrol sentuh bawaan dan rotasi fisik perlu diuji di emulator Studio. |

### Cakupan dan bukti

- Kompilasi Luau seluruh skrip sumber dan tes. Tes yang disertakan dapat dijalankan dari root dengan `luau tests/HudLayout.luau`. Sebanyak 153 kombinasi ukuran, jumlah item dan item salah lolos, ditambah pemeriksaan bon saat menunduk dan posisi label dua baris. Modul baru `src/client/TataLetakHUD.lua` mengikuti pemetaan direktori klien yang sudah ada di `default.project.json`.
- Uji tambahan memakai skrip klien dari repo dalam VM Luau dengan simulasi layanan, event, waktu, GUI, kamera dan ray–kotak. Angka dalam tabel berasal dari simulasi terpisah ini. Model memakai 7 + 8 baki, pusat berjarak 1,30 stud, lebar 1,15 stud, kamera dan Z baris dari catatan Play lama, tinggi hitbox asumsi 0,10 stud serta 15 ID dan harga Rp4–18 dari konfigurasi server. Urutan menu pada model uji tidak menyatakan urutan di place asli.
- Per ukuran, 7 konfigurasi desktop memberi 103/103 pemeriksaan KURSOR dan 10 konfigurasi ringkas memberi 118/118 pemeriksaan input sentuh. Hitungan dasar terdiri dari 15 pusat, 60 tepi dalam, 13 celah horizontal dan 15 stok habis. Mode sentuh menambah 15 ketukan untuk memunculkan badge. Input disuntikkan ke handler klien. Simulasi tidak menguji apakah engine menyerap klik, rendering Roblox, perhitungan server atau penyimpanan data.

### Sisa pengujian Studio dan screenshot

Sesi Linux ini tidak memiliki akses ke instance Studio lokal. Alamat yang diberikan, `localhost:58741`, menolak koneksi dari sini. Repo hanya menyimpan skrip. Map dan rig ada di place lokal. Belum ada screenshot baru untuk keenam poin.

1. Dengan place `Juragan Warteg Kos.rbxl` terbuka, sinkronkan revisi ini melalui Rojo sesuai README (`localhost:34872` secara default). Verifikasi modul `TataLetakHUD` ikut masuk ke StarterPlayerScripts dan mulai Play baru.
2. Ambil HUD normal, LOCK, KURSOR, panel stok, bon 2/3/4 termasuk ✗ dan sisa waktu 49%/19%, label depan/belakang, hover, HABIS, bar bawah, landscape dan portrait. Rekam dua fase denyut SAJIKAN. Catat resolusi, inset, dan Output tiap kegagalan.
3. Cocokkan klik aktual 15 lauk dengan highlight, label dan ID yang diterima server, termasuk tepi dan celah antardua baris. Pastikan sisi atas Hitbox bertanda TraySelectionHeight benar-benar menghadap ke atas. Ulangi setelah rotasi dan setelah menutup panel stok.

### 28 Desember 2026 — Kasir saat data belum siap

- Bukti pemilik menunjukkan pesan merah sebelum masuk FPS. Kode sebelumnya mengirim permintaan tiap 3 detik saat masih memuat. Setelah tiga kegagalan baca, sesi tidak punya jalur pemulihan. Alasan pembacaan gagal pada sesi pemilik serta hilangnya HUD uang/jam belum terkonfirmasi.
- Klien menampilkan “Memuat data…” dan menunda mulai otomatis sampai DataLoaded. Jika tiga percobaan gagal, gunakan “Coba muat ulang” atau E di zona kasir. Server membatasi percobaan ulang selama 10 detik, mencegah dua proses baca bersamaan dan tetap memblokir penyimpanan selama gagal.
- Uji Luau dengan layanan tiruan lulus. Tiga kegagalan menghasilkan nol penulisan. Percobaan ulang memulihkan Rp17.625 level 3. Studio simulasi PlaceId 0 tetap memakai Rp500 tanpa simpan. Tombol dan mulai otomatis diuji di zona tiruan. Kompilasi dan 153 kombinasi tata letak lulus.
- Belum diuji lewat Rojo atau Studio. Endpoint lokal 58741 tidak terjangkau dari cloud. Saat tes lokal, cocokkan Output [DataService] dengan PlaceId, periksa DataLoaded dan DataLoadFailed, lalu pastikan HUD uang dan jam muncul serta kasir masuk FPS. Belum ada screenshot ulang.

## Pelanggan hidup, tahap 1: datang dengan masuk akal (28 Des 2026)

Status: lulus simulasi dan sudah diuji di Roblox Studio untuk alur utama. Beberapa hal belum terverifikasi (daftar di bawah). Tahap 2-4 belum dimulai.

### Perubahan
- **Asal dan tujuan.** Lima tipe pelanggan: pekerja kantoran, mahasiswa, ojek online, ibu belanja, anak kos (`src/server/TipePelanggan.lua`). Mereka datang dari jalan, gang, motor parkir, atau kos, lalu pulang ke arah yang sama. Titik diambil dari `WartegPoints/AsalJalan`, `AsalGang`, `AsalParkir`, `AsalKos` bila ada. Bila tidak ada: jalan = `Spawn`, gang = `Exit`, parkir/kos = model di map yang namanya berawalan Motor/Kos. Asal yang tidak ketemu dilewati, dan bila tidak ada satu pun, pelanggan datang dari jalan.
- **Jam dan cuaca.** Tipe dan kepadatan mengikuti jam game. Jam 22-06 kini lebih sepi. Aturan lama hujan (+30% sabar, jeda 1,5x) dan panas (minuman) tetap dipakai.
- **Antrean.** Pelanggan masuk lewat lajur samping, menempati slot setelah kosong, dan maju satu per satu. Yang pergi lewat lajur sisi lain. Tiap perjalanan dicek terhadap jalur NPC lain, lalu ditunda atau digeser bila akan menembus.
- **Batal.** Alasan tampil di atas kepala: sabar habis, antrean panjang, atau warung berhenti melayani. Batal karena antrean panjang tidak mengurangi reputasi.
- **Kaki meluncur.** Laju lama 10 stud/detik, sedangkan klip Jalan hanya cocok untuk sekitar 3,2 stud/detik pada kecepatan putar lama. Sekarang lajunya 4,4-5,9 stud/detik dan kecepatan klip mengikuti laju.
- **Beban.** Server menulis satu atribut per perjalanan; client menggambar posisi tiap frame. Tidak ada lagi CFrame yang dikirim per frame.
- **Pemulihan.** NPC yang hilang atau macet dibersihkan otomatis (di jalan 120 detik, menuju depan 30 detik).

### Perubahan perilaku yang perlu diketahui
- Bon Pesanan dan hitungan sabar mulai saat pelanggan sampai di etalase, bukan saat muncul. Pelanggan pertama butuh waktu jalan: 11-16 detik di simulasi, tergantung jarak di map.
- Kesabaran dasar 85 detik kini dikali 0,85-1,15 menurut tipe. Rumus bayaran, tip, potongan, XP, stok, dan reputasi tidak diubah.
- Bug lama diperbaiki: pesanan selalu diambil dari beberapa lauk berstok pertama menurut abjad. Sekarang dari semua lauk berstok, dengan kecenderungan menu kesukaan tipe. Rata-rata nilai pesanan bisa berubah.

### Hasil simulasi
`python3 tests/jalankan.py /path/ke/luau` menjalankan skrip server asli di atas Roblox API tiruan: 15 skenario ditambah buka-tutup acak, hapus paksa, dan ukur beban. Semua lulus.
- Jarak terdekat di area antrean 1,82 stud, tanpa lompatan posisi atau putaran mendadak.
- 60 kali buka-tutup tidak menyisakan NPC. 53 NPC dihapus paksa, antrean tetap jalan.
- Siang selama 30 menit nyata: cerah 323 pelanggan, hujan 227, dini hari 99.
- Paling banyak 10 NPC tampil bersamaan.
- Di luar area antrean, NPC masih bisa bersenggolan: 0,41 stud saat antrean sejajar etalase dengan meja tepat di jalur keluar, 1,28 stud pada slot rapat, minimal 1,65 stud di skenario lain.

### Uji di Roblox Studio (28 Des 2026, malam)
Skrip dipasang lewat MCP, **bukan lewat Rojo**; isi 17 skrip dicocokkan dengan repo (hash sama). Place tes sebelumnya memakai skrip yang lebih lama dari commit `bbbf1ff`; cadangannya ada di `ServerStorage/_CadanganSkripLama`.

Cara uji: skrip sementara memulai sesi dan menyajikan pesanan lewat RemoteEvent, dengan data pemain lokal sementara karena data dari DataStore tidak termuat di Studio. Keduanya sudah dihapus/dikembalikan sesudah uji.

Terlihat/tercatat:
- Pelanggan datang berjalan dari luar, masuk, antre 5 orang, maju, dibayar, lalu yang berikutnya dilayani (jam game 07-12, cuaca Cerah).
- Tipe yang muncul antara lain ibu belanja, ojek online, anak kos, pekerja kantoran.
- Klip Makan aktif pada pelanggan di titik meja (dari log).
- Alasan pergi tampil di atas kepala saat sabar habis dan saat warung tutup.
- Pencatatan per frame di client pada run pertama: tidak ada lompatan posisi lebih dari 2 stud; jarak terdekat antar pelanggan 1,52 stud.

Tangkapan layar: `docs/uji-tahap1/`.

### Bug GUI yang terlihat saat uji
Di `bbbf1ff`, `MelayaniGui` tanpa `ZIndexBehavior` (Bon, saldo, tombol Sajikan/Keluar tertutup) dan `CuacaClient` memakai `gui` yang belum dibuat. Keduanya sudah diperbaiki di commit `e112afc`, jadi commit ini tidak mengubah kode GUI.

**Uji Studio di atas dijalankan dengan skrip `bbbf1ff` + tahap 1, sebelum digabung dengan `e112afc` dan `801fe4d`. Gabungannya baru diuji lewat simulasi.** Masalah tampilan di bawah mungkin sudah berubah oleh kedua commit itu.

### Masalah yang masih ada
- Di ukuran jendela uji, baris ketiga Bon Pesanan terpotong oleh bar progres.
- Saat tutup warung, beberapa ucapan saling menimpa dan sebagian tertutup logo.
- Studio menampilkan `Requester does not have permission for Asset` dan gagal memuat `rbxassetid://203785492`. Asetnya belum ditelusuri.

### Belum terverifikasi
1. Tes lewat Rojo (mulai ulang `rojo serve`, karena ada modul baru `JalurNPC`).
2. Klik manual 15 lauk dengan mouse, dan ucapan yang lewat di depan baki.
3. Hujan, panas, jam sepi malam, dan jam makan malam di Studio.
4. Peringatan rute pathfinding dan daftar asal di Output server (tidak terbaca lewat MCP), jadi belum pasti titik Kos dan Parkir ditemukan.
5. Tembus meja/dinding dan gerak kaki belum diperiksa dari dekat; tidak ada rekaman video; pelanggan makan belum tertangkap di layar.
6. Semua NPC terhapus sesudah tutup warung (baru terbukti di simulasi).
7. Beban server di Studio dengan banyak pelanggan.

### Uji ulang tahap 1 sesudah digabung (28 Des 2026, 22.45-22.52 WIB)
Skrip di Studio sama dengan `ebe40b7`, dipasang lewat MCP (bukan Rojo). Pesanan disajikan skrip uji lewat RemoteEvent.

- **DataStore gagal dimuat di place ini** ("Data gagal dimuat", tombol "Coba muat ulang" muncul). Penyebabnya belum dicek; kemungkinan akses API dari Studio belum aktif. Alur sesudahnya diuji dengan data lokal sementara, lalu dikembalikan.
- Enam Bon muncul. Sajian benar dibayar dengan tip, sajian kurang satu lauk dipotong Rp3, satu pelanggan yang dibiarkan pergi (reputasi -2).
- Bon 4 baris tampil utuh di jendela uji.
- Paling banyak 7 pelanggan sekaligus, jarak terdekat 1,52 stud, tanpa lompatan posisi, sisa 0 NPC sesudah tutup.
- Jam game 07-14, hari pertama. Hujan, malam, dan klik mouse manual belum diuji.

## Pemasangan asset 3D warteg v1.0 (28–29 Des 2026)

Sumber: `Juragan-Warteg-3D.zip` (37 FBX, spesifikasi, CSV). Pemasang: `tools/pasang_aset.luau` (bisa diulang; butuh templat di `ServerStorage/AsetWarteg3D`). Tahap 1 (dulu `a9113a4`, setelah rebase `4383708`) sudah ada di repo dan place sebelum pemasangan.

### Yang dipasang
- 37 mesh diimpor ke akun pemilik. Importer membaca meter sebagai stud (diskalakan 1/0,28) dan membalik arah depan (diputar 180°).
- 15 baki sesuai susunan PDF, hitbox 1,15 × 0,42 × 1,15, jarak pusat 1,30. Etalase, undak, rangka kaca, kaca, piring saji, nasi bungkus.
- Gerobak (bagian terpisah, atribut Tier), 2 meja dengan 8 bangku, es teh, es jeruk, teh hangat di meja.
- Asset lama dipindah ke `ServerStorage/_ArsipAsetLama`; skrip lama ke `ServerStorage/_CadanganSkripLama`.

### Perubahan kode
- Menu 15 baki (harga / stok awal / level): Tumis Kangkung 8/20/L2, Perkedel 8/20/L3, Tempe Goreng 7/24/L1, Ayam Goreng 14/18/L3, Rendang 18/14/L6, Telur Balado 9/20/L1, Nasi Putih 6/30/L1, Sop Sayur 9/18/L4, Tahu Goreng 7/24/L1, Ikan Kembung 15/16/L5, Sambal Terasi 4/30/L2, Telur Dadar 8/22/L2, Sate Usus 7/22/L3, Terong Balado 8/20/L4, Bakwan Jagung 5/30/L2. Harga dan level menu baru perlu disetujui pemilik.
- Es teh, es jeruk, dan kerupuk tidak bisa dipesan lagi (tidak ada bakinya). Aturan "cuaca panas menambah minuman" dihapus.
- Pelanggan makan: datang lewat titik `Dekati` di luar bangku, duduk (pose di client), pulang memutari meja lewat pathfinding.

### Hasil tes di Studio (skrip dipasang lewat MCP)
| Tes | Hasil |
|---|---|
| Tes luring `tests/jalankan.py` | lulus |
| Etalase dari kamera 30°, KURSOR dan LOCK | susunan cocok dengan pratinjau |
| Titik presisi (tengah + 4 tepi × 15 baki) | 75/75 |
| Klik mouse 15 lauk, mode KURSOR | 15/15 cocok |
| Mode LOCK | crosshair, highlight, label cocok (dicoba pada Ayam Goreng saja) |
| Alur pelanggan, sajian benar dan salah | bayar, tip, protes, potongan jalan |
| Uji akhir duduk (skrip otomatis) | 27 dilayani, 26 duduk, maks 3 bersamaan, tembus meja 0, loncatan 0 |
| Data pemain dengan DataStore asli | termuat (`IsLoaded=true`) |
| Performa di Studio | 210–240 FPS, heartbeat server 4,4–4,6 ms |

Diperbaiki selama tes: mesh terbalik, 10 mesh tidak ikut terimpor, teks pelat nama menimpa label, pelanggan Eat1 pulang memotong sudut Meja 1.

Pesan yang masih muncul: `Requester does not have permission for Asset` (sudah ada sebelum pemasangan), `rbxassetid://203785492` salah jenis (ID tidak ditemukan di objek atau skrip place), dan satu pesan plugin Studio.

Tangkapan layar: `docs/uji-aset/` (05 diambil sebelum perbaikan sudut meja).

### Belum diverifikasi atau belum dibuat
- Resolusi 1280×720 dan 1920×1080 (diuji hanya pada satu ukuran jendela).
- Rojo sync (pemasangan lewat MCP); rekaman video.
- Efek uap dan objek `Seat` (NPC duduk dengan pose; pemain tidak bisa duduk).
- NPC memakai 5 dari 8 bangku.
- Silau pada etalase saat hujan (lampu dan Bloom lama, sistem cuaca tidak diubah).
- Jalur datang ke bangku belum punya pengaman tambahan bila digeser menghindari NPC lain; tidak tembus pada uji akhir.
- Uji di server Roblox terbit dan dengan lebih dari satu pemain.

## Komputer kasir (paket 1 dari 3 asset baru, 29 Des 2026)

### Yang dipasang
- `KomputerKasirJW` di meja sambung sisi kanan etalase, monitor menoleh 15° ke kamera melayani. Mesh: `ServerStorage/AsetWarteg3D2` (impor `JW3_Kasir.fbx`, warna di vertex). Pemasang: `tools/pasang_kasir.luau`.
- Layar bon `SurfaceGui` 1024×600 (`KasirLayar.client.lua`). Data hanya dari `ReplicatedStorage.BonKasir`, dibuat server, sama dengan Bon Pesanan pemain.
- Lemari kaca lama `EtalaseWarteg` dan mesin kasir lama `Kasir` dipindah ke `ServerStorage/_ArsipAsetLama`; tersisa jangkar tak terlihat supaya skrip lama tetap jalan.
- Saat melayani (desktop ≥1100 px): Bon pemain pindah ke samping saldo, pill hari/jam pindah ke kiri, layar kasir digambar di atas rel kaca.
- Paket ini juga mengimpor mesh HP dan piring (belum dipasang).

### Perbaikan yang ditemukan saat tes
- Mode KURSOR memilih baki 58 px di atas penunjuk (`input.Position` tidak menghitung inset bar atas). Sudah diperbaiki. Catatan "15/15" pada pemasangan sebelumnya tidak menangkap ini.

### Hasil tes di Studio (dipasang lewat MCP, bukan Rojo sync)
| Tes | Hasil |
|---|---|
| Tes luring `tests/jalankan.py` | lulus |
| Klik mouse 15 baki, mode KURSOR | 15/15 cocok (Nasi Putih diuji dengan panel Explorer terbuka) |
| Mode LOCK | layar terbaca, label dan crosshair tampil; klik ambil lauk tidak diuji ulang |
| Bon: menunggu, pesanan masuk, item dicentang, lengkap, lunas + struk, salah saji, kesal | tampil benar |
| Total monitor dan Bon pemain | sama |
| Error Output | hanya 2× `Requester does not have permission for Asset` (sudah ada sebelumnya) |

Tangkapan layar: `docs/uji-kasir/` (01 diambil sebelum pill hari/jam digeser ke bawah tombol LOCK).

### Belum diverifikasi atau berbeda dari spesifikasi
- Keadaan "stok habis" di layar kasir belum dipicu di Studio.
- Jarak monitor ke label baki baris belakang jauh di bawah 64 px yang diminta spesifikasi (tidak menutupi).
- Posisi monitor lebih tinggi dan lebih ke dalam daripada spesifikasi, agar masuk layar tanpa mengubah kamera.
- Ukuran jendela lain, layar ponsel, suara kasir, performa, server terbit dengan banyak pemain.

## Smartphone Pasok W (paket 2 dari 3 asset baru, 29 Des 2026)

### Yang dipasang
- Aplikasi HP (`PasokHP.client.lua`, panel 480×820 yang diskalakan) lewat tombol Stok atau B: tab Stok (18 bahan, keranjang), Pesanan, Review, Akun. Prop `HPPasok` di tangan saat dibuka.
- Server (`PasokServer.server.lua`, `Ulasan.lua`, `KatalogPasok.lua`): semua harga, saldo, stok, waktu kirim, dan review dihitung server. Pesanan tersimpan lewat DataService.
- Beli stok instan lama dihapus. Stok hanya bertambah lewat "Terima Barang" dari kurir.
- Kurir di `WartegPoints.PintuKurir` (-33.5, 0, -10.5), di luar zona melayani. Tombol **R** (tahan 1 detik).

### Diperbaiki saat tes
- Panel digambar ulang tiap detik sehingga tap bisa hilang. Sekarang hanya saat isinya berubah.
- Titik kurir lama masuk zona melayani dan tombol E bentrok dengan "Mulai Melayani".
- Keranjang kosong tidak punya tombol kembali.

### Hasil tes di Studio (skrip disalin lewat MCP, bukan Rojo sync)
| Tes | Hasil |
|---|---|
| Tes luring `tests/jalankan.py` | lulus |
| Pesan dari Pasar Pagi, Grosir Hemat, Kilat Dapur | ketiganya sampai |
| Stok sebelum Terima Barang | tidak bertambah |
| Stok sesudah diterima | tempe 20→36, ayam 18→30, kangkung 18→30, perkedel 20→40 |
| Batal dalam 15 detik / sesudahnya | refund penuh / ditolak |
| Jumlah negatif, bahan palsu, pemasok palsu, ID transaksi ganda, pesanan ke-4 | semua ditolak server |
| Saldo sesudah semua transaksi | cocok (Rp903) |
| Pesanan dan review setelah play test diulang | tetap ada |
| Stok menipis, Pesan Ulang | pengingat tampil; keranjang terisi, tidak membayar |
| Tab Review | dua review ★1 "lama antre" dari pelanggan yang benar-benar menunggu |
| HP saat melayani | tidak menutupi baki, Bon, monitor |
| Error Output | hanya `Requester does not have permission for Asset` (sudah ada sebelumnya) dan keluaran skrip uji |

Tangkapan layar: `docs/uji-pasok/`.

Catatan data: pembelian uji tersimpan di data pemain Studio. Stok kangkung masih 3 karena sengaja diturunkan untuk tes pengingat.

### Berbeda dari spesifikasi
- Harga dibagi 1000 agar sesuai skala uang game. Bahan mentah langsung menjadi stok lauk, tanpa masak atau basi.
- Bumbu, teh, jeruk, gula masuk "gudang bahan" dan belum dipakai.
- Jarak tombol kurir 6 stud (spesifikasi 2,5). Terima Barang tanpa dialog konfirmasi, satu paket per tekan.
- Sebab review "harga tidak sesuai bon" tidak ada (sumber data satu). Selera rasa dan "pelanggan langganan" tidak dibuat.
- Perkiraan stok habis dari laju jual tidak dibuat; pengingat hanya saat sisa ≤5.
- UI toko lama masih ada di kode tetapi tersembunyi.

### Belum diverifikasi
- Review dari salah ambil, item kurang, stok habis, dan kasir lambat (hanya tes luring).
- Efek rating pada jumlah pelanggan dan tip saat bermain.
- Pesanan darurat (hutang) di Studio, pengiriman gagal dan refund.
- Di jendela tes yang kecil, panel menutupi sebagian tombol Keluar saat melayani (Q tetap jalan) dan teksnya kecil. Layar ponsel dan ukuran lain belum dicoba.
- Performa dan server terbit dengan banyak pemain.

## Piring dan minuman di meja (paket 3 dari 3 asset baru, 29 Des 2026)

### Yang dipasang
- `src/server/MejaWarteg.lua`: satu state server per meja (tahap piring, minuman, bersih/kotor).
- Piring penuh → setengah (sisa ≤50%) → hampir habis (≤15%) mengikuti waktu makan. Sesudah pelanggan pergi: sisa sesuai menu → tumpukan kotor (10 detik) → meja kotor lengkap (20 detik).
- Variasi sisa: duri (ikan), tulang (ayam), rendang, kuah lodeh, sambal, remah kerupuk.
- Minuman: 55% pelanggan memesan bila bahannya ada, masuk bon, dipakai dari gudang bahan saat disajikan.
- Meja kotor tidak bisa diduduki. Bersihkan dengan tahan **E** 2,75 detik. Pelanggan menunggu di samping meja sampai 15 detik; bila pergi: reputasi -2 dan review meja kotor.
- Upgrade Karyawan membersihkan meja otomatis.
- Gelas hiasan lama dipindah ke `ServerStorage/_ArsipAsetLama` (`tools/pasang_meja.luau`).
- `DataService`: stok bahan gudang sekarang ikut tersimpan (sebelumnya hilang saat masuk ulang).

### Diperbaiki saat tes
- Penalti meja kotor dan bersih-bersih Karyawan mati bila pemain sudah keluar dari mode melayani.
- Pelanggan yang menunggu meja berdiri di lajur antrean dan mengganggu jarak antar pelanggan.

### Hasil tes di Studio (skrip disalin lewat MCP, bukan Rojo sync)
Digerakkan skrip uji sementara di client, sudah dihapus dari place.

| Tes | Hasil |
|---|---|
| Tes luring `tests/jalankan.py` | lulus |
| Tahap piring satu pelanggan | penuh → setengah → hampir habis → sisa sambal → tumpukan → meja kotor |
| Minuman kopi | penuh → habis |
| Bersihkan meja | tombol aktif, piring hilang, tombol mati |
| Dua meja kotor, datang pelanggan baru | menunggu di samping meja lalu pergi |
| Sesudah pergi (pemain tidak sedang melayani) | reputasi 85 → 83, review ★2 meja kotor |
| Performa | 240 fps di client dengan 7 model sajian |
| Error Output | hanya `Requester does not have permission for Asset` (sudah ada sebelumnya) dan keluaran skrip uji |

Tangkapan layar: `docs/uji-meja/`.

### Berbeda dari spesifikasi
- Tahap berganti langsung, tanpa animasi makan atau lap meja baru.
- Kopi, es jeruk, dan teh hangat tidak punya mesh setengah: tetap penuh sampai habis. `GelasKotorBerembun` tidak dipakai.
- Status kotor berlaku untuk seluruh meja (semua kursinya terblokir).
- "Karyawan" adalah upgrade, tanpa model karyawan yang berjalan.
- Bumbu di gudang bahan belum dipakai.
- Tes luring disesuaikan: pemain tiruan membersihkan meja, tunggu buka-tutup 400→600 langkah, cek "alasan pergi" dilewati bila pelayanan ≤2 detik.

### Belum diverifikasi
- Di Studio: pelanggan duduk di meja yang baru dibersihkan (hanya tes luring).
- Sisa ayam, ikan, rendang, lodeh, dan kerupuk (pemilihannya hanya tes luring, tampilannya belum dilihat).
- Minuman setengah (es teh) dan tumpahan.
- Pembersihan otomatis Karyawan, baris minuman di layar kasir.
- Posisi piring di semua kursi terhadap pelanggan sebelah; hanya dicek dari tangkapan layar.
- Performa dengan etalase penuh dan antrean penuh tidak diukur khusus, ponsel, dan server terbit dengan banyak pemain.

## Pelanggan hidup, tahap 2: ngobrol dan komplain (29 Des 2026)

Status: lulus tes luring dan sebagian sudah diuji di Roblox Studio (29 Des, 09:16). Masih di branch `obrolan-pelanggan`, menunggu persetujuan pemilik untuk digabung ke `main`.

### Perubahan
- `src/server/Obrolan.lua`: kalimat pelanggan menurut kejadian. Gelembung muncul saat menyapa, menunggu (50% dan 80% kesabaran), antre, lauk salah atau habis, sesudah bayar, saat makan, dan meja kotor. Uang, stok, dan reputasi tidak diubah.
- Saat warung tutup hanya dua pelanggan terdepan yang pamit, agar gelembung tidak menumpuk.
- Klik salah (laporan pemilik): klik baki yang stoknya habis sekarang dijawab "Stok habis", dan klik beruntun yang cepat ditahan sebentar lalu dikirim, tidak dibuang.
- Cahaya silau (laporan pemilik): kecerahan per cuaca, pantulan, bloom, dan lampu malam diturunkan (`CuacaServer`).

### Hasil tes di Studio
Skrip di place dicocokkan dengan repo (hash sama). Dimainkan lewat klik di layar.

| Tes | Hasil |
|---|---|
| Gelembung antre, menunggu, lauk salah, pergi | tampil; tidak menutupi baki |
| Klik lauk yang tidak dipesan (mode LOCK) | tercatat di bon, pelanggan komplain |
| Dua klik cepat (mode KURSOR) | keduanya diproses |
| Klik baki berstok habis | muncul "Stok habis!" |
| Cahaya siang cerah, jam 08-10 | tidak ada pantulan menyilaukan di tangkapan layar |
| Error Output | hanya error izin aset dan `ProjectPlugin` yang sudah ada sebelumnya |

Tangkapan layar: `docs/uji-tahap2/`.

### Belum diverifikasi
- Di Studio: ucapan sapaan, sesudah bayar, saat makan, dan meja kotor (hanya tes luring).
- Gelembung pelanggan antrean belakang kadang terpotong tepi atas layar.
- Cahaya menurut pemilik, serta malam, panas, dan hujan.
- Tes jarak antrean (min 1,8 stud) gagal pada sebagian benih acak: 4 dari 12 di kode sebelum tahap ini, 6 dari 12 sesudahnya. Benih bawaan lulus.

## Kota hidup (branch `kota-hidup`, 29 Des 2026)

Permintaan pemilik:

- **500 kalimat** pemilik ada di `src/server/KataWarga.lua`. `Obrolan.lua` hanya memakai kalimat
  yang menyebut lauk, jam, atau cuaca bila cocok dengan keadaan. Karena saringan itu, sebagian
  kalimat jarang atau tidak pernah keluar (mis. menyebut makanan yang tidak ada di menu).
- **Warga lalu-lalang** (`src/server/Warga.lua`): lewat walau tidak ada yang melayani, paling banyak
  5 orang (2 di malam hari), menyapa atau menegur pemain yang dekat, sebagian jalan berdua dan mengobrol.
- **Jam warung** 06.00-22.00. Di luar jam itu tidak bisa mulai melayani; pukul 22.00 sesi diakhiri.
  Jam tutup berjalan 3x lebih cepat.
- **Upgrade**: Karyawan dan penghasilan pasif dihapus (termasuk bersih-bersih meja otomatis).
  Menu Enak (Rp600) dan Dapur Cepat (Rp900) berlaku, pertumbuhan harga 1,75x per level.
  KamarKos, Parkiran, Dekorasi, Cabang "Segera hadir" dan tidak berefek. Level lama tetap tersimpan.

Tes luring lulus semua.

**Teruji di Roblox Studio** (29 Des, dipasang dari commit 14689b9, hash 9 skrip cocok, HTTP dimatikan lagi):
warga lewat dan mengobrol saat warung tidak melayani; sapaan "Lapar nih, buka dong"; label pasif hilang;
panel upgrade (Menu Enak, Dapur Cepat, "Segera hadir"); melayani mulai; lewat 22.00 sesi berhenti dan
tombol jadi "Tutup · buka 06.00–22.00"; pagi berikutnya tombol "Mulai melayani" kembali.

**Belum diverifikasi**: notifikasi "Sejam lagi", kalimat salah saji/meja kotor/pujian yang baru,
warga menembus benda di seluruh rute, lebih dari satu pemain.

Catatan kecil: kartu Kamar Kos yang "Segera hadir" masih bertuliskan sewa pasif.

## Environment (29 Des 2026)

Paket jalan panjang, bangunan latar, pohon, pot, lampu, tiang, dan kabel terpasang di
`Workspace/EnvironmentTerpasang` (aset asli di `ServerStorage/EnvironmentAset`). Yang diubah dari paket:

- FBX asli 100x terlalu besar dan posisi bagiannya tertukar sumbu: `tools/perbaiki_fbx.py`.
- Warna tidak ikut terimpor, dipasang ulang oleh `tools/pasang_environment.luau`.
- Jalan lama tetap dipakai; jalan baru diratakan di bawahnya. Tidak ada bagian lama yang dihapus.
- Bangunan sisi warung digeser ke belakang pulau; pohon dan pot di depan warung tidak dipasang.
- Lampu jalan hanya menyala malam/hujan (`LampuLingkungan`). Kabut dan Lighting tidak diubah.

Teruji: tampilan dari spawn dan posisi melayani, tidak ada error skrip baru.
Belum: tampilan malam/hujan di dalam game, performa di HP.

## Siklus hari, target harian, kesabaran NPC (29 Des 2026)

Commit: `3daf808` (server), `2ba59bc` (client), `c311588` dan `4764970` (perbaikan hasil tes). Gerobak, warung, meja, kos, dan environment tidak diubah.

### Cara kerja
- Jam 30% lebih cepat: 1 jam game sekitar 23 detik (sebelumnya 30).
- 07.00 standby. 09.00 tombol BUKA WARUNG aktif. 17.00 antrean ditutup, sisa antrean tetap dilayani (jam berhenti di 21.00 kalau belum habis), lalu RINGKASAN HARI. HARI BERIKUTNYA kembali ke 07.00; kalau didiamkan 120 detik lanjut sendiri.
- Kalau sampai 17.00 warung tidak dibuka, tetap muncul ringkasan "tidak dibuka".
- Target (pelanggan, pendapatan, batas pergi+salah saji) dari level, reputasi, Menu Enak, dan hasil kemarin. Bonus: 25% target pendapatan, XP, reputasi +3. Gagal: tanpa bonus, target diringankan. Rumus di `src/server/HariWarteg.lua`.
- Bar ANTRE 60 dtk x sifat pelanggan (lebih panjang saat hujan), bar DILAYANI maksimal 30 dtk. Keluar kasir tidak membubarkan atau menghentikan antrean.
- Nama pelanggan tanpa Pak/Bu/Bang/Mbak/Mas.
- Logo saat melayani dikecilkan (12% lebar) dan memudar setelah 2,5 detik.

### Sudah dites
- Tes luring lulus: standby tanpa pelanggan, buka 09.00, progres target, keluar kasir, dua bar, pelanggan pergi, tutup 17.00, ringkasan, hari berikutnya, bonus.
- Studio (play test satu pemain): standby tanpa pelanggan dan tidak bisa melayani; tombol aktif jam 09.00 dan bisa diklik; kartu target dan progres HUD jalan; bar ANTRE/DILAYANI berubah warna; dialog keluar muncul dan tombol Y bekerja; antrean tetap berjalan; pelanggan protes dan pergi, reputasi turun; antrean tertutup setelah jam 17.00 (jam dilompatkan dengan atribut `JamPaksa`); ringkasan muncul setelah antrean habis; lanjut otomatis ke standby dengan target lebih ringan.

### Belum terverifikasi
- Sudah diuji ulang di Studio Mac (29 Des, klik simulasi lewat MCP): BUKA WARUNG, "Ya, keluar" pada dialog keluar, dan HARI BERIKUTNYA merespons klik. HARI BERIKUTNYA dicoba tanpa masuk mode melayani lebih dulu. Mouse fisik belum dicoba.
- Logo kecil yang memudar: jendela tes memakai tata letak ringkas, logo tidak tampil di situ.
- Layar ringkasan di HP, hujan, multiplayer, hari dengan semua target tercapai di Studio.
- Bar pelanggan paling belakang bisa terpotong tepi atas layar saat melayani.

### Catatan data tes
Play test menurunkan reputasi akun pemilik (45 menjadi 16) dan menyimpan ulasan bintang 1.

## Laporan 29 Des 2026: tes lanjutan di Mac dan obrolan per situasi

Perubahan:
- Bar kesabaran tanpa tulisan ANTRE/DILAYANI.
- Perbaikan: HUD tertinggal setelah perubahan beruntun; tata letak HP (tombol Stok, kartu standby,
  progres, ringkasan, bon); pill Hari tertimpa tombol LOCK di layar 1080.
- Obrolan menurut situasi: antre sabar dan antre kelamaan dipisah; kalimat memesan disusun dari bon;
  saat makan hanya mengomentari makanan sendiri; orang lewat hanya menyapa dan mengobrol
  tanya-jawab bergantian. Kalimat pemilik yang tidak pas situasinya tidak lagi dipakai
  (tetap ada di KataWarga.lua).

Diuji di Studio (Mac):
- Malam, hujan, semua target tercapai, logo memudar, klik mouse asli, emulator iPhone 17 Pro.
- 2 pemain (klien uji): uang terpisah; BUKA WARUNG dari pemain 1 membuka warung untuk keduanya.
- Obrolan baru terdengar di playtest; kalimat pesanan cocok dengan bon.

Belum diverifikasi / masih terbuka:
- Melayani bergantian oleh 2 pemain belum diuji.
- Performa dan sentuhan di HP asli belum diuji.
- Tes luring: 1 cek gagal, "tidak menembus di area antrean" (min 0,50 stud). Kode sebelum
  perubahan obrolan juga gagal dengan benih acak lain (min 1,0 stud), jadi ini kelemahan gerak antrean.
- Gelembung/bar pelanggan bisa terpotong di tepi atas layar pendek.
- Reputasi turun bila pelanggan yang sudah dilayani tidak mendapat meja bersih (aturan lama).

## Laporan 29 Des 2026: animasi, langganan, meja penuh

Gerobak, warung, meja, kos, dan environment tidak diubah. Model karyawan berjalan tidak dikerjakan.

### Animasi makan dan lap meja (tampilan di client saja)
- Pelanggan duduk: menyendok, mengangkat ke mulut, mengunyah; tiap suapan ketiga minum selama gelas
  belum habis. Tempo melambat saat piring tinggal sedikit. Sendok dan gelas di tangan hanya ada di
  layar pemain; tahap piring, gelas server, posisi duduk, dan bon tidak diubah.
- Pemain: selama tombol "Bersihkan Meja" ditahan, badan membungkuk ke meja, lengan mengelap, ada kain lap.

### Pelanggan langganan (`src/server/Langganan.lua`)
- 6 orang: Bu Sari, Pak Joko, Dimas, Rina, Pak Harto, Mbak Lilis. Wajah NPC khusus, menu favorit
  tetap (dipesan sekitar 80% kunjungan bila stoknya ada), label nama di atas kepala, sapaan memakai
  kalimat Langganan dari KataWarga.lua.
- Tip +10% per kunjungan sebelumnya, paling banyak +100% (tip hanya ada bila pesanan sempurna).
- Dilayani tidak sempurna atau pergi karena antre/sabar habis: tidak datang 30 menit nyata.
- Data per pemain: `Langganan` di DataService. Sekalian diperbaiki: `Hari` (target harian) ternyata
  belum pernah ikut tersimpan.
- Nama acak Rina, Sari, Harto, Dimas, Lilis diganti supaya tidak tertukar dengan langganan.

### Meja penuh dan bungkus
- Sebagian pelanggan sekarang bungkus (Ojol 65%, Kantoran 30%, Ibu belanja/Anak kos 35%,
  Mahasiswa 15%); bon dan layar kasir menandainya.
- Makan di tempat: kursi bersih dipesan saat sampai di depan. Tidak ada kursi: tidak jadi beli, pergi.
- Ringkasan punya baris "Pergi Karena Meja Penuh", dan angkanya masuk hitungan target "pergi".
- Reputasi -2 dan ulasan hanya bila ada meja kotor. Bila semua kursi sedang dipakai makan, tidak ada
  hukuman reputasi.

### Diuji di Studio
- Gerak sendok/lengan saat makan, gelas berpindah ke tangan saat minum, lap meja (meja jadi bersih).
- Enam langganan datang dengan menu favorit; kunjungan naik sampai ke-4 dan data terbaca setelah
  playtest diulang, termasuk status "lama tidak datang".
- Meja penuh: pelanggan pergi dengan gelembung alasan; ringkasan menampilkan 9; bungkus tetap dilayani.

### Belum diverifikasi / perlu diputuskan
- Kenaikan tip karena jumlah kunjungan hanya diuji luring; di Studio tip juga dipengaruhi kecepatan.
- Gerak minum dan kunyah hanya dicek lewat data tulang/gelas, belum dilihat dekat sebagai gambar
  bergerak. Belum dicek di HP asli.
- Tombol lap di layar sentuh, avatar R6, dan ringkasan baru di HP belum diuji.
- **Keseimbangan:** place hanya punya 2 meja; satu piring kotor memblokir semua kursi di meja itu.
  Tanpa membersihkan, reputasi tes turun dari 43 ke 0 dalam sehari. Angka hukuman mungkin perlu turun.
- Tes luring: "tidak menembus di area antrean" masih gagal (sudah begitu sebelumnya); "tidak berputar
  mendadak" gagal di tata letak uji sejajar (pelanggan bungkus kini pulang dari depan; kode lama juga
  gagal bila pelanggan pergi tanpa makan, 78 derajat); "pesanan kurang dikomplain" kadang gagal
  tergantung benih acak.

### Catatan data tes
Uang, XP, level, reputasi (43), pasok, dan ulasan akun sudah dikembalikan; 30 ulasan tes dibuang.
Data langganan dan hari di akun direset. Stok warung yang terpakai saat tes tidak dikembalikan.

## Laporan 29 Des 2026: masak, buku langganan, suara, tutorial

Status: sudah dipasang di Studio dan sebagian diuji (Windows, 30 Des 2026).

Diuji di Studio:
- Enam bunyi termuat; musik menempel di etalase. Belum didengar dengan telinga.
- Dapur: panel 2 tungku tampil; masak nasi, angkat terlalu cepat ditolak, angkat saat matang menambah stok.
- Buku langganan tampil dengan kunjungan dan progres. Hadiah hanya diuji luring.
- Panduan: pembuka, langkah 1 sampai 3, garis kuning ke belakang etalase, kartu tidak menutupi etalase.

Belum diverifikasi:
- Panduan langkah 4, 5, dan kartu penutup.
- Alur kurir membawa bahan mentah sampai diterima (hanya luring).
- Tampilan HP (sentuh) dan mode menyusut di layar sentuh.

- Masak di dapur: kurir membawa bahan mentah; dimasak lewat tombol G di kompor (2 tungku); gosong bila tidak diangkat 30 detik setelah matang. Keluar di tengah memasak mengembalikan bahan.
- Buku langganan: tombol "Langganan" atau L. Hadiah otomatis di kunjungan ke-5 (Rp100, 40 XP) dan ke-10 (Rp250, 100 XP).
- Suara: enam Id dari katalog audio Roblox sudah bisa dimuat di Studio; tombol bisu (M).
- Tutorial: 5 langkah dengan panah, bisa dilewati, sekali per pemain (pemain lama juga melihatnya sekali).

Tes luring: aturan dapur dan buku langganan (termasuk hadiah ke-5) lulus. 3 cek antrean/putaran NPC gagal, sama seperti sebelum perubahan ini. Layar client (panel dapur, buku, suara, tutorial) tidak tercakup tes luring, hanya dikompilasi.

## Laporan 30 Des 2026: HUD handphone, drawer langganan, font

Sudah dipasang di place Studio **"Antzyns's Place: 12282026_1"**, diuji di playtest termasuk dengan gambar asset, dan disimpan ke Roblox (versi 74). **Belum dipublish.**

### Sudah dikerjakan

| Bagian | Isi |
| --- | --- |
| Server | Aksi `terima` lewat HP (server cek kurir, jarak, id, status, tidak bisa dua kali), daftar langganan dan `TerakhirDatang`, waktu pesanan `Bayar`/`Tiba`. |
| HUD handphone | `HudHandphone` mengikuti mockup 480×820: header, kartu saldo, button Daftar Langganan baris sendiri, cari bahan, kartu stok, badge STOK RENDAH (Frame + TextLabel), 4 tab, drawer langganan dengan overlay dan Tutup Daftar. |
| Pengendali | `PasokHP` menyambung HUD ke `PasokRemotes`. Panel buku langganan lama dipindah (dinonaktifkan) ke `ServerStorage.Arsip`. |
| Font | `FontWarteg`: isi Gotham, judul/tombol/bubble FredokaOne, logo dan gerobak LuckiestGuy, bon Caveat (min. 18px). |
| Gerobak | `NASI • LAUK` diganti Decal `papan-nasi-lauk-hijau` pada part tulisan yang sudah ada (teks lama dinonaktifkan sebagai cadangan). `JURAGAN WARTEG` tetap teks LuckiestGuy. Bentuk gerobak dan environment tidak diubah. |
| Demo | `PasokW-Demo` tidak ada di place. |

Penyesuaian dari mockup: kartu stok menampilkan **bahan** (yang memang dibeli), beserta sisa lauk yang dihasilkannya. Di layar pendek header dan navigasi dipadatkan.

### Diperbaiki saat tes Studio

| Masalah | Perbaikan |
| --- | --- |
| Notifikasi menimpa judul HP | Pesan server tampil di baris judul HP selama 5 detik |
| Ikon koin 🪙 jadi kotak | Diganti 💰 |
| "Bakwan Jagung" dan judul bon "+Teh Hangat" terpotong | Teks mengecil agar muat |
| `NASI • LAUK` melayang di atas roda, lalu terpotong tepi plang | Posisi tulisan digeser, sekarang terbaca utuh dari kamera melayani |
| Gambar tidak pernah menggantikan bentuk Frame (sinyal `IsLoaded` tidak andal) | Status muat ditengok berkala |
| Pegangan bawaan gambar drawer menabrak judul, bingkai dobel | Gambar diskalakan 0,6 dan bingkai Frame disembunyikan |

### Hasil tes Studio

Desktop 1891×804 (asli). HP portrait 390×750 dan landscape 750×360 **disimulasikan** dengan mengubah ukuran area HUD, bukan emulator perangkat.

| Tes | Hasil |
| --- | --- |
| Buka HP saat melayani (tombol dan tombol B) | Lulus |
| Buka dan tutup daftar langganan | Lulus |
| Tab Stok, Pesanan, Review, Akun | Lulus |
| Tambah bahan ke keranjang dan checkout | Lulus, saldo terpotong sesuai total |
| Batal dalam 15 detik | Lulus, uang kembali |
| Terima Barang | Lulus: ditolak saat jauh, diterima saat dekat kurir |
| Tutup HP, bon tetap terbaca | Lulus |
| Portrait dan landscape | Lulus di simulasi; di landscape area daftar pesanan sempit, perlu digulir |

Tes luring: GUI HP dan layout (153 kombinasi) lulus. Tes server lulus kecuali 3 kegagalan lama (antrean pelanggan menembus/berputar).

Dengan gambar asset (desktop, portrait 390×750, landscape 750×360 disimulasikan): header, kartu saldo, button Daftar Langganan, cari, kartu stok, button keranjang, 4 tab, drawer, tombol tutup, dan Decal `NASI • LAUK` dari kamera melayani tampil benar.

### Font

Roblox tidak menerima upload TTF, jadi Plus Jakarta Sans, Fredoka, dan Baloo 2 memakai cadangan dari `SPESIFIKASI-FONT.md`. Caveat dari Creator Store: `rbxassetid://12187369802`.

### ID asset gambar

Diupload ke akun 8640052735 sebagai `Image`, semua lolos moderasi. Enam ID sudah dicek termuat di playtest.

| Berkas | ID | Dipakai |
| --- | --- | --- |
| header-480x132 | 83766280339663 | kepala HP |
| kartu-stok-416x104 | 89027820005315 | kartu bahan |
| kartu-langganan-416x104 | 104159723628480 | kartu drawer |
| panel-drawer-langganan-440x560 | 135786649030659 | drawer |
| tab-aktif-112x84 | 134268427381108 | tab terpilih |
| button-utama-hijau-400x94 | 77615888219746 | Lihat keranjang, Tutup Daftar, dll. |
| button-merah-400x94 | 89478207625560 | Daftar Langganan |
| ikon-tutup | 75929938868970 | tombol tutup |
| ikon-stok / -krem | 87899791605817 / 113788514965544 | tab Stok |
| ikon-pesanan / -krem | 116670335385376 / 87271167627884 | tab Pesanan |
| ikon-review / -krem | 118008367326219 / 93644755993530 | tab Review |
| ikon-akun / -krem | 110962713318245 / 107298139110200 | tab Akun |
| ikon-uang | 82642806838886 | kartu saldo |
| ikon-langganan | 71945513960633 | button langganan |
| ikon-cari | 100108589757024 | kotak cari |
| ikon-notifikasi | 117455377254847 | tidak dipakai: titik merah bawaannya terlihat seperti selalu ada kabar |
| papan-nasi-lauk-hijau-2560x640 | 80969603321993 | Decal gerobak |

Badge STOK RENDAH tetap Frame + TextLabel. `panel-handphone` tidak diupload ulang karena bingkai dari Frame sudah sama.

### Belum terverifikasi

1. HP asli atau emulator perangkat: sentuhan, safe area, keyboard HP.
2. Kemiripan akhir dengan mockup dinilai dari tangkapan layar, belum disandingkan piksel per piksel.
3. Baris pesan di judul HP pada landscape pendek belum dilihat.
4. Batas 15 detik diperiksa server di kode (`KatalogPasok.BATAL_DETIK`), tetapi penolakannya baru diuji di tes luring untuk keadaan kurir sudah berangkat, belum di Studio.

Catatan kecil: kartu langganan yang hanya terlihat separuh di tepi bawah daftar tampil tanpa latar putih sampai digulir.

Catatan data: playtest menurunkan reputasi akun tes dan menambah beberapa review bintang 1.

## Laporan 30 Des 2026: tampilan HP dibuat seperti smartphone asli

Pemilik menilai tampilan HP sebelumnya jelek dan minta tampilan HP sungguhan. Yang berubah hanya tampilan (`src/client/HudHandphone.lua`); callback, RemoteEvent, dan validasi server tidak diubah.

- Bodi HP hitam dengan tombol samping, lubang kamera, bar status (jam permainan, sinyal, wifi, baterai), dan garis beranda.
- Judul aplikasi, kartu saldo hijau, baris Daftar Langganan, kotak cari, kartu bahan bergambar emoji, navigasi bawah dengan ikon garis, daftar langganan berupa lembar bawah, kabar berupa notifikasi.
- Di dalam HP seluruh huruf memakai Gotham (termasuk judul dan tombol, yang sebelumnya FredokaOne sesuai SPESIFIKASI-FONT.md) supaya terasa seperti aplikasi sungguhan.
- Gambar lama (header, kartu, tombol) tidak dipakai lagi; asetnya tetap ada di repo dan di Roblox.

ID ikon baru (Lucide, lisensi ISC, berkas di `aset/hud-hp/hp2`): stok 110835320467762, pesanan 78833959637882, review 119921437098234, akun 138837377083865, lonceng 81030098938532, tutup 120525555565039, cari 125289434640428, uang 103102750351900, langganan 122971420878695, panah 125776594265279, wifi 103091492344567, keranjang 125568491360844.

Hasil tes (place versi 76):
- Studio desktop: buka HP saat melayani, Stok, tambah ke keranjang, Keranjang, Bayar dan konfirmasi, Batalkan dalam 15 detik (uang kembali), Terima Barang di dekat kurir, Review, Akun, buka dan tutup Daftar Langganan, tutup HP: berjalan.
- Ukuran 390x750 dan 750x360 (disimulasikan dengan mengecilkan area HUD di Studio): tidak ada tulisan tertimpa tombol.
- `tests/hp.py` lulus di 5 ukuran layar.

Belum terverifikasi:
- HP asli atau emulator perangkat.
- Kartu yang terpotong separuh di ujung daftar kadang tampil tanpa latar putih (juga terjadi pada tampilan lama).

## Laporan 30 Des 2026: uang diperketat dan masak pindah ke dapur belakang

Masak:
- Prompt "Masak" (tombol G) sekarang di kompor dua tungku dapur belakang (KomporPanci di atas Meja Dapur), bukan di gerobak.
- Penyebabnya: server mengambil JW_Kompor pertama yang ditemukan, yaitu kompor hiasan gerobak.
- Bentuk gerobak dan tata letak warung tidak diubah; jalur ke kompor belakang sudah lega.

Uang (lama -> baru):
- Modal awal Rp500 -> Rp200.
- Harga bahan naik kira-kira 2x (modal 40-66% dari harga jual).
- Ongkir: Grosir 5 -> 10 (gratis mulai 400), Pasar 8 -> 15 (gratis mulai 500), Kilat 16 -> 30.
- Tip 35% -> 20%.
- Biaya harian baru "Sewa, Gas & Listrik" = Rp40 + Rp10 x level, ditagih saat tutup buku hanya bila warung dibuka.
  Saldo kurang: sisanya jadi utang yang dipotong dari pendapatan berikutnya.
- Bonus naik level 250 x level -> 20 x level. Hadiah harian 500 + 150 x level -> 20 + 10 x level.
- Hadiah langganan 100 / 250 -> 30 / 60. Bonus target 25% -> 10%.
- Harga jual menu dan harga upgrade tidak diubah.

Hasil tes:
- Luring: 228 lulus, 3 gagal lama (jarak dan putaran antrean NPC, sudah gagal sebelum perubahan ini).
  Uji HP dan 153 kombinasi layout lulus.
- Studio: prompt di kompor belakang membuka panel Dapur; Tumis Kangkung dimasak dan diangkat (stok 0 -> 12);
  pesanan Tempe memotong Rp88; tutup buku menagih Rp80 (level 4) dan tampil di ringkasan.

Belum terverifikasi:
- Rasa "susah cari uang" selama beberapa hari main penuh. Angka baru hanya dihitung dan diuji otomatis.
- Kasus utang hanya diuji luring.
- HP asli / emulator untuk baris ringkasan yang baru.
- Saldo tes lama (sekitar Rp153.900) belum di-reset.

## Laporan 30 Des 2026: layar utama HP dan Lapak Perabot

Yang dibuat:
- HP membuka layar utama: jam, saldo, ikon Pasok W dan Lapak Perabot. Tombol rumah kembali ke sana.
- Lapak Perabot: 8 barang (Set Meja Teras 750, Kipas 350, TV 900, Dispenser 500, Rice Cooker 450,
  Toples Kerupuk 250, Wastafel 600, Tanaman Hias 200) dengan pratinjau 3D, ketuk dua kali untuk bayar,
  diantar 45 detik. Harga, saldo, kepemilikan, dan waktu antar ditentukan server. Berutang tidak bisa belanja.
- Meja teras menambah 4 kursi (Eat6..Eat9) dengan tombol bersihkan sendiri.
- Bentuk barang masih sementara. Daftar model 3D yang dibutuhkan: docs/ASET-PROPERTI-3D.md.
  Model jadi ditaruh di ServerStorage.AsetProperti dengan nama PR_*.

Bug yang ketemu saat uji dan sudah diperbaiki:
- Jam besar di layar utama tidak jalan dan memunculkan galat terus-menerus.
- Perabot yang dibeli tidak ikut tersimpan (saldo terpotong, barang hilang saat masuk lagi).

Hasil tes:
- Luring: 244 lulus, 3 gagal lama (jarak dan putaran antrean NPC). Uji HP (115) dan 153 kombinasi layout lulus.
- Studio (tersimpan versi 80, belum dipublish): layar utama dan toko tampil; meja teras dibeli lewat HP,
  terpasang, dan tetap ada setelah main ulang; rute ke 4 kursi baru ditemukan; satu NPC uji berjalan
  ke Eat6; HP dicek di area 390x750 dan 750x360.
- Saldo simpanan tes terpakai 2 x Rp750 (pembelian pertama hilang karena bug simpan): sekarang Rp152.400.

Belum terverifikasi:
- Pelanggan sungguhan yang dilayani lalu duduk dan makan di meja teras (baru diuji dengan NPC uji).
- 7 barang lain hanya diuji luring dan lewat pratinjau; posisinya di warung belum dilihat di Studio.
- Impor model FBX asli (belum ada filenya).
- HP asli / emulator perangkat.

## Laporan 30 Des 2026: papan nama, kurir motor, kardus perabot, Atur Warung, harga pasar

Yang dibuat (atas permintaan 30 Des, 13.24):
- Logo tidak lagi menutupi layar; jadi papan nama di bawah lis depan warung, bisa dipindah ke dinding lain.
- Kartu "Misi Hari" baru dengan tiga target bergambar, progres saat melayani, dan teks ajakan buka warung.
- Panel Dapur baru: kartu tungku, hitung mundur, tombol ANGKAT, kartu di atas kompor saat matang.
- Kurir Pasok W datang naik motor, menunggu di trotoar depan, tidak masuk dapur.
- Lapak Perabot: diantar mobil bak, diturunkan sebagai kardus bertuliskan nama barang.
- Mode "Atur Warung" (sebelum buka): pasang kardus, pindahkan dan putar meja, kompor, gerobak, kulkas,
  papan, pot, dan perabot belian. Server menolak posisi yang menghalangi etalase, kasir, antrean, atau kurir.
- Harga bahan naik turun tiap hari; harga jual tiap menu diatur di HP (aplikasi Harga Jual).
  Terlalu mahal: pelanggan bisa batal beli. Murah: tip dan reputasi naik.
- Gerobak depan: hanya hiasan bertulisan "NASI • LAUK", tidak punya fungsi main. Sekarang bisa dipindah.

Hasil tes:
- Luring: 281 lulus, 3 gagal lama (jarak dan putaran antrean NPC). Uji HP (116) dan 153 kombinasi layout lulus.
- Studio (21 skrip dipasang dan dicocokkan hash, place tersimpan, belum dipublish):
  - Tiga kardus berlabel muncul di depan warung; Kipas, TV, dan Meja Teras dipasang dari kardus.
  - Kompor (titik masak ikut), gerobak, dan Meja 1 (diputar) dipindah; posisi terlarang ditolak;
    posisi tersimpan setelah Play diulang; tombol Awal mengembalikan.
  - Warung dibuka dan 4 pelanggan dilayani setelah meja dipindah; satu pelanggan berjalan ke kursi Meja Teras.
  - Kurir motor datang, paket diterima, motor pergi.
  - Aplikasi Harga Jual dan kabar pasar tampil; harga di luar batas ditolak.
  - Nasi dimasak, muncul MATANG dan ANGKAT, stok 48 -> 98.

Diperbaiki saat tes: ikon tombol tampil kotak kosong, label barang di Atur Warung tertutup, label kardus
bertumpuk, kamera atur menutupi gerobak, kartu misi menimpa jam saat melayani.

Catatan data tes:
- Perintah tes di Studio sempat memuat salinan kedua DataService, yang menimpa simpanan dengan data awal.
  Itu akibat cara tes, bukan bug game. Simpanan kembali seperti sebelum tes: Rp151.097, tiga barang masih
  dalam kardus, tata letak bawaan. Saat menguji lagi, jangan require DataService dari command bar.

Belum terverifikasi:
- HP asli / emulator sentuh: geser barang dengan jari dan ukuran layar Atur Warung.
- Pelanggan batal beli karena kemahalan dan reaksi harga murah (baru diuji luring).
- Animasi mobil pengantar saat berjalan (yang dilihat hasilnya: kardus sudah turun).
- Tombol "Buka Kardus & Pasang" (T) di kardus; pemasangan diuji lewat tombol di mode Atur Warung.
- Duduk di Meja 1 yang diputar; memindahkan kulkas, papan menu, pot, dan papan nama di Studio.
- Lima barang belian lain (Dispenser, Rice Cooker, Toples, Wastafel, Tanaman) belum dipasang di Studio.

## Laporan 30 Des 2026 (sore): tombol HP, Kabar Pasar, Harga Jual

Yang dibuat (atas permintaan 30 Des, 14.22):
- Tombol "Stok · n" jadi ponsel mini: layar berisi ikon aplikasi, tulisan STOK/PAKET/HP, lencana jumlah.
- "Pasar hari ini" jadi kartu Kabar Pasar: satu kotak per bahan, panah merah (naik) atau hijau (turun),
  dan tombol ke Harga Jual.
- Harga Jual jadi kartu makanan besar berwajah pelanggan. Diketuk: lembar dengan tombol − / + besar,
  meteran empat warna, tombol cepat Murah / Pas / Mahal, dan untung per porsi.

Hasil tes:
- Luring: simulasi server 281 lulus + 3 gagal lama; uji HP 166 lulus (termasuk Harga Jual baru);
  153 kombinasi layout lulus.
- Studio (skrip dipasang dan dicocokkan hash, place tersimpan versi 86, belum dipublish):
  - Tombol ponsel mini tampil dengan lencana 4; diklik membuka HP.
  - Kartu Kabar Pasar tampil; tombol "Atur harga jual" membuka Harga Jual.
  - Harga Jual: kartu menu, lembar harga, tombol +, tombol cepat Mahal, Selesai. Harga 999 ditolak server.
    Harga Ayam Goreng yang diubah saat tes dikembalikan ke Rp18.
  - Diperbaiki saat tes: ikon koin tampil kotak kosong; Kopi masuk kelompok Makanan.

Perabot 3D (9 buah) sudah masuk `ServerStorage.AsetProperti` (PR_*), diunggah ke akun pemilik lewat
Open Cloud, teksturnya diunggah terpisah sebagai Image. Model diputar 180° supaya muka menghadap +Z.
Folder sumber di komputer pemilik: `Downloads\Claude-Aset\Juragan-Perabot` (folder `Claude-Aset`
diizinkan di Local file access).

| Aset | Model | Tekstur |
|---|---|---|
| PR_Bangku | 139411101133373 | 128596986196517 |
| PR_MejaMakan | 109733877333867 | 117149259750112 |
| PR_KipasAngin | 71930627894177 | 101193364425697 |
| PR_TV | 133646373760914 | 138528738911625 |
| PR_Dispenser | 120236298628418 | 95386356130304 |
| PR_RiceCooker | 132096423919036 | 103532178545766 |
| PR_ToplesKerupuk | 77960609159436 | 89672193701814 |
| PR_Wastafel | 97237022808251 | 111141909714768 |
| PR_TanamanHias | 124231901816545 | 108014875214151 |

Dicek di Studio: semua tampil bertekstur di deretan uji; pratinjau di Lapak Perabot memakai model baru;
TV, Kipas, dan Meja Teras yang sudah terpasang tampil dengan model baru di warung.

Belum terverifikasi:
- HP asli / layar sentuh: ukuran tombol ponsel dan lembar harga.
- Dispenser, Rice Cooker, Toples, Wastafel, Tanaman belum dipasang di warung (belum dibeli pemain).
- Log memunculkan "[GerakPelanggan] Rute Warga... tidak ditemukan (NoPath), pakai garis lurus" untuk
  rute Kos/Parkir. Belum diselidiki.
