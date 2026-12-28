# Juragan Warteg & Kos

Game tycoon Roblox: warteg + kos Indonesia, mekanik FPS melayani pelanggan.

## Struktur
- `src/shared/DataService.lua` — ModuleScript, satu-satunya sumber uang/XP/Level/Reputasi/Rebirth/upgrade
- `src/server/` — Script server (MelayaniServer, JuraganServer)
- `src/client/` — LocalScript (MelayaniClient, JuraganClient)
- `README.txt` — penempatan file di Studio

## Aturan
- Satu DataService, satu leaderstats, satu DataStore `JuraganWartegV2`. Jangan buat leaderstats/DataStore kedua.
- Pelanggan hanya NPC Melayani. Tidak ada serve manual.
- Script v1 jangan dijalankan bersamaan dengan v2.
- Aset besar (FBX, .blend, .rbxlx) tidak masuk Git.
- Fallback data sementara Play Test hanya di Studio/PlaceId 0, save dimatikan saat fallback.
