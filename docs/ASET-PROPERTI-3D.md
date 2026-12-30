# Aset 3D untuk toko perabot (aplikasi belanja di HP)

Kirim semua file dalam satu ZIP. Satu barang = satu file FBX.

## Daftar barang

Ukuran ditulis lebar x tinggi x dalam. 1 stud = 0,28 m. Karakter pemain tingginya sekitar 5 stud (1,4 m).

| Nama file | Barang | Ukuran (stud) | Ukuran di Blender (m) | Efek di game | Harga |
|---|---|---|---|---|---|
| PR_MejaMakan.fbx | Meja makan kayu warteg | 5,4 x 2,7 x 2,8 | 1,51 x 0,76 x 0,78 | Meja tambahan di teras, 4 kursi | Rp750 |
| PR_Bangku.fbx | Bangku kayu (satu saja, saya gandakan 4) | 1,5 x 1,6 x 1,5 | 0,42 x 0,45 x 0,42 | Satu paket dengan meja | - |
| PR_KipasAngin.fbx | Kipas angin berdiri | 1,8 x 5 x 1,8 | 0,50 x 1,40 x 0,50 | Pelanggan lebih sabar 3 detik | Rp350 |
| PR_TV.fbx | TV dinding | 4,5 x 2,8 x 0,5 | 1,26 x 0,78 x 0,14 | Tip +25% | Rp900 |
| PR_Dispenser.fbx | Dispenser air dengan galon | 1,4 x 4,5 x 1,4 | 0,39 x 1,26 x 0,39 | Tip +5% | Rp500 |
| PR_RiceCooker.fbx | Rice cooker besar warung | 1,3 x 1,4 x 1,3 | 0,36 x 0,39 x 0,36 | Nasi matang 2x lebih cepat | Rp450 |
| PR_ToplesKerupuk.fbx | Toples kerupuk di meja kasir | 1,2 x 1,6 x 1,2 | 0,34 x 0,45 x 0,34 | +Rp1 tiap pelanggan yang dilayani sempurna | Rp250 |
| PR_Wastafel.fbx | Wastafel cuci tangan | 2 x 4 x 1,8 | 0,56 x 1,12 x 0,50 | Reputasi +2 tiap hari buka | Rp600 |
| PR_TanamanHias.fbx | Tanaman hias dalam pot (beda dari pot yang sudah ada) | 1,6 x 3,2 x 1,6 | 0,45 x 0,90 x 0,45 | Reputasi +1 tiap hari buka | Rp200 |

## Aturan ekspor

1. Nama file persis seperti tabel. Huruf besar kecilnya sama.
2. Modelkan dalam meter sesuai kolom Blender, lalu Apply All Transforms (Ctrl+A).
3. Titik asal (origin) di tengah alas, lantai di Z = 0. Khusus TV: origin di tengah sisi belakang.
4. Bagian depan menghadap tampilan Front di Blender (arah -Y).
5. Maksimal 5.000 segitiga per barang (batas Roblox 20.000).
6. Gabungkan jadi satu objek. Warna pakai satu tekstur PNG (maksimal 1024 x 1024) per barang, ikutkan di ZIP.
7. Gaya samakan dengan aset warteg yang sudah ada: low poly, warna hangat, tanpa merek atau logo asli.

## Tidak perlu dibuat

- Gambar thumbnail: aplikasi menampilkan model 3D-nya langsung.
- Ikon aplikasi HP: saya buat sendiri.

Selama file belum ada, game memakai bentuk sementara. Begitu file masuk, bentuk sementara diganti otomatis.
