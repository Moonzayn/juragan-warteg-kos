# GUI Warteg Modern Bersih — Spesifikasi

Arah: kertas struk krem, hijau daun pisang, kuning kunyit tombol utama, merah sambal hanya darurat, cokelat kayu border. 70% krem/hijau, 20% kayu/gelap, 10% kuning/merah. Mockup di chat pemilik, arah saja bukan salin 1:1.

## Palet
BananaDark #173F2C, Banana #1F6B45, BananaLight #8FD14F, Cream #FFF7E6, CreamSoft #F7EBCB, Turmeric #FFC928, TurmericDark #D99400, Sambal #D93A2B, Wood #6B3F25, Ink #17231C, Muted #68746C, Locked #8B8F8A, White #FFFFFF. Gradien hanya vertikal sekeluarga warna.

## Font & bentuk
BuilderSans Bold judul/angka/tombol, BuilderSans Medium isi; fallback GothamBold/GothamMedium. Judul panel 24-28, tombol utama 20-24, judul kartu 17-20, isi 14-16, caption 12-13, angka HUD 20-24. Jangan TextScaled di mana-mana.
Radius panel 14, kartu 12, tombol 10, badge 999. Border panel UIStroke 2px Wood, kartu 1px #E8D9B5, tombol 2px lebih gelap dari isi. Shadow Frame offset (0,4) hitam transparansi 0,82; tombol offset 3, ditekan 1. Motif tenda hanya strip 10-12px bawah header panel. Zigzag struk hanya bawah kartu pesanan. Ikon flat custom, bukan emoji produksi.

## Layout
HUD normal: kiri atas pill uang + pasif/detik kecil, bawahnya level + bar XP; tengah atas pill reputasi + rebirth; kanan atas tombol Juragan/Harian/Setting 48x48 mobile. Bawah tengah tombol aksi kontekstual.
FPS melayani: hanya uang kecil kiri atas, kartu pesanan kanan atas (desktop 300, mobile 42% maks 300 min 220), crosshair tengah, label lauk di bawah crosshair, tombol bawah KELUAR kiri, BELI STOK tengah-kanan, SAJIKAN kanan terbesar kuning. Sembunyikan reputasi/rebirth/pasif/Juragan/harian/gamepass/setting/detail XP. Kartu pesanan: header, item ikon+nama+lingkaran centang, bar kesabaran + detik; hijau >50%, kuning 25-50%, merah <25% berdenyut. Crosshair titik + 4 garis, membesar di lauk valid, kuning bila lauk dibutuhkan, merah X bila stok habis. SAJIKAN nonaktif sampai lengkap, dengan alasan teks.
Panel stok: tengah, desktop maks 760x560, mobile 94% x 86%; latar gelap transparansi 0,45; header hijau judul+uang+tutup 44x44; tab Semua/Menipis/Terkunci; grid desktop 3 kolom, mobile 2 (1 bila <360). Kartu: ikon, nama, stok, harga, tombol Beli; terkunci gembok + level, pudar. Buka panel bebaskan kursor, tutup kembalikan lock FPS. Esc/B tutup.
Panel Juragan: tab Upgrade/Rebirth/Bonus Harian/Gamepass. Upgrade baris: ikon 56x56, nama, Lv, efek, tombol harga kanan; maks = MAKS nonaktif; tidak mampu harga merah tapi tetap bisa diketuk untuk toast. Rebirth: bonus sekarang/berikutnya, syarat, tombol konfirmasi besar + dialog. Harian grid 7 hari. Gamepass kartu manfaat + harga Robux + status Dimiliki.

## Komponen & gerak
Tombol utama kuning teks gelap border TurmericDark; sekunder hijau teks krem; bahaya merah; ghost krem teks hijau. Hover +4% terang skala 1,02 desktop; ditekan skala 0,97 shadow 1px 0,08dtk; nonaktif abu #C9C9C2 teks #777 tanpa shadow, tetap jelaskan alasan saat diketuk. Bar progres track #E9DDBE tinggi 10-14 radius 999. Toast bawah tengah maks 2, geser+fade 0,18dtk, hilang 2,5dtk. Panel buka skala 0,96->1 fade 0,16dtk. Centang item pop 1,15->1. Uang melayang +Rp naik fade 0,8dtk. Semua tween <=0,25dtk, batalkan tween lama objek sama.

## Keterbacaan
Kontras isi >=4,5:1, teks besar >=3:1. Target sentuh min 48x48, jarak >=8px. Margin aman 16px mobile, 24 desktop, hormati GuiInset. Tes 1280x720, 1920x1080, HP potret/lanskap, tablet kecil. AnchorPoint+scale panel, offset kontrol tetap, UISizeConstraint panel.

## Prioritas
P0 modul tema + komponen tombol/kartu/bar/toast + HUD + mode melayani. P1 panel stok grid + kartu pesanan. P2 panel Juragan + polish tween. P3 ikon custom + detail tenda/struk + suara.
Jebakan: TextScaled di mana-mana, satu UIScale mengecilkan semua GUI mobile, bangun ulang semua kartu tiap saldo berubah, tween baru tiap RenderStepped, kursor terkunci saat panel stok terbuka, klik beli ikut memilih lauk, emoji ikon produksi, harga/transaksi diproses penuh di client.
