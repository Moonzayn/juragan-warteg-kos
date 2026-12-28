JURAGAN WARTEG & KOS - paket v2 (perbaikan review Zex)
Satu sistem ekonomi, mekanik FPS melayani jalur utama. Tidak ada serve manual.

PENEMPATAN FILE (urutan penting):
1. ServerScriptService/DataService        <- DataService.lua (ModuleScript)
2. ServerScriptService/JuraganServer      <- JuraganServer.server.lua (Script)
3. ServerScriptService/MelayaniServer     <- MelayaniServer.server.lua (Script)
4. StarterPlayer/StarterPlayerScripts/JuraganClient  <- JuraganClient.client.lua (LocalScript)
5. StarterPlayer/StarterPlayerScripts/MelayaniClient <- MelayaniClient.client.lua (LocalScript)

CATATAN RBXLX: JuraganWartegKos.rbxlx dari v1 masih berisi script v1 tertanam.
Hapus/ganti script lama di dalamnya dengan 5 file v2 di atas sesuai penempatan.
Jangan jalankan script v1 dan v2 bersamaan (leaderstats/DataStore ganda).

ASET (sama seperti v1):
6. File > Import 3D: import FBX asset (etalase, meja, kasir, kos, gerobak, motor)
   lalu ganti part placeholder bernama sama di Workspace.
7. Import FBX lauk ke Workspace/BakiLauk, nama persis: NasiPutih Rendang AyamGoreng
   TelurBalado TempeOrek TahuGoreng Kangkung Sambal Kerupuk IkanGoreng Perkedel
   SayurLodeh EsTeh Kopi EsJeruk. PiringSaji di Workspace.
8. Import NPC01-NPC30 ke ServerStorage/NPCVariants. Upload animasi
   Jalan/AntreIdle/Makan lewat Animation Editor, isi ID di CONFIG.ANIMATIONS
   MelayaniServer.
9. Isi ID gamepass di DataService.GAMEPASS_IDS setelah membuat gamepass
   (DoubleMoney, DoubleXP, VIP) di Creator Dashboard. 0 = belum aktif.
10. Aktifkan Studio Access to API Services (Game Settings > Security) supaya
    DataStore jalan saat play test di Studio.

DATA:
- Data pemain: DataStore JuraganWartegV2 (baru, data v1 tidak dimigrasi).
- Stok warteg: GLOBAL satu warteg, DataStore JuraganWartegStokV2, tersimpan
  antar restart. Dibeli satu pemain, dipakai bersama.
- Stok darurat: bila stok item pesanan habis dan uang kurang, beli stok memberi
  +5 stok sebagai hutang, dilunasi otomatis dari penghasilan berikutnya.

CARA MAIN:
Masuk area belakang etalase / prompt Mulai Melayani, kamera FPS, klik baki
sesuai pesanan pelanggan terdepan, SAJIKAN (atau tombol F). Tombol B buka/tutup
panel beli stok. Q/Escape/KELUAR untuk berhenti melayani.
Upgrade, passive income karyawan/kos, rebirth, dan bonus harian di panel Juragan.

BELUM TERUJI di Roblox Studio asli. Play test dulu, kirim screenshot error bila ada.
