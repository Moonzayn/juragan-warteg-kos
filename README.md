# Juragan Warteg & Kos

Game tycoon Roblox: warteg + kos Indonesia, mekanik FPS melayani pelanggan.

## Struktur
- `src/shared/DataService.lua` — ModuleScript, satu-satunya sumber uang/XP/Level/Reputasi/Rebirth/upgrade
- `src/server/` — Script server (MelayaniServer, JuraganServer)
- `src/client/` — LocalScript (MelayaniClient, JuraganClient)
- `src/client/AnimasiNPC/` — pemutar klip NPC dan data klip Jalan, AntreIdle, dan Makan dari FBX
- `README.txt` — penempatan file di Studio

## Sinkronisasi Studio

1. Jalankan `rojo serve` dari root repo.
2. Buka place yang sudah berisi map Juragan di Studio. Di plugin Rojo, hubungkan ke `localhost:34872`.
3. Edit skrip di repo. Commit dan push setiap perubahan kode agar bisa direview dari GitHub.

`default.project.json` menyinkronkan skrip. Gunakan place lokal yang berisi aset map, titik melayani, dan 30 rig di `ServerStorage/NPCVariants` untuk playtest. Data klip tersimpan di repo, sedangkan mesh, tulang, dan penempatan rig tersimpan di place.

## Aturan
- Satu DataService, satu leaderstats, satu DataStore `JuraganWartegV2`. Jangan buat leaderstats/DataStore kedua.
- Pelanggan hanya NPC Melayani. Tidak ada serve manual.
- Script v1 jangan dijalankan bersamaan dengan v2.
- Aset besar (FBX, .blend, .rbxlx) tidak masuk Git.
- Fallback data sementara Play Test hanya di Studio/PlaceId 0, save dimatikan saat fallback.
