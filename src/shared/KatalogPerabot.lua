--[[
ReplicatedStorage/KatalogPerabot: barang di aplikasi "Lapak Perabot".
Server memakai tabel ini untuk harga, tempat pasang, dan efek; client hanya menampilkan.
Model 3D: taruh di ServerStorage/AsetProperti dengan nama di "Aset" (lihat docs/ASET-PROPERTI-3D.md).
Selama belum ada, server memakai bentuk sementara.
Posisi = titik tengah alas di dunia (barang dinding: titik tengah barang). Ukuran dalam stud.
]]
local P = {}
P.DETIK_ANTAR = 45

P.DAFTAR = {
	{Id = "MejaTeras", Nama = "Set Meja Teras", Harga = 750, Efek = "Meja tambahan di teras, 4 kursi", Ikon = "🪑",
		Aset = "PR_MejaMakan", Posisi = Vector3.new(0.8, 0, -3), Ukuran = Vector3.new(5.4, 2.68, 2.8), Meja = true},
	{Id = "Kipas", Nama = "Kipas Angin", Harga = 350, Efek = "Pelanggan lebih sabar 3 detik", Ikon = "🌀",
		Aset = "PR_KipasAngin", Posisi = Vector3.new(-30.5, 0, 9), Ukuran = Vector3.new(1.8, 5, 1.8), Sabar = 3},
	{Id = "TV", Nama = "TV Dinding", Harga = 900, Efek = "Tip +25%", Ikon = "📺", Dinding = true,
		Aset = "PR_TV", Posisi = Vector3.new(-25, 7.5, -13.45), Ukuran = Vector3.new(4.5, 2.8, 0.5), Tip = 0.25},
	{Id = "Dispenser", Nama = "Dispenser Air", Harga = 500, Efek = "Tip +5%", Ikon = "🚰",
		Aset = "PR_Dispenser", Posisi = Vector3.new(-28, 0, -13), Ukuran = Vector3.new(1.4, 4.5, 1.4), Tip = 0.05},
	{Id = "RiceCooker", Nama = "Rice Cooker Jumbo", Harga = 450, Efek = "Nasi matang 2x lebih cepat", Ikon = "🍚",
		Aset = "PR_RiceCooker", Posisi = Vector3.new(-9.7, 3.55, -10.6), Ukuran = Vector3.new(1.3, 1.4, 1.3), Nasi = 0.5},
	{Id = "Toples", Nama = "Toples Kerupuk", Harga = 250, Efek = "+Rp1 tiap pelanggan dilayani sempurna", Ikon = "🫙",
		Aset = "PR_ToplesKerupuk", Posisi = Vector3.new(-13.6, 3.8, -1), Ukuran = Vector3.new(1.2, 1.6, 1.2), Kerupuk = 1},
	{Id = "Wastafel", Nama = "Wastafel Cuci Tangan", Harga = 600, Efek = "Reputasi +2 tiap hari buka", Ikon = "🧼",
		Aset = "PR_Wastafel", Posisi = Vector3.new(-36.7, 0, -6), Ukuran = Vector3.new(2, 4, 1.8), Reputasi = 2},
	{Id = "Tanaman", Nama = "Tanaman Hias", Harga = 200, Efek = "Reputasi +1 tiap hari buka", Ikon = "🪴",
		Aset = "PR_TanamanHias", Posisi = Vector3.new(-36.6, 0, 3.5), Ukuran = Vector3.new(1.6, 3.2, 1.6), Reputasi = 1},
}
P.PerId = {}
for _, b in P.DAFTAR do P.PerId[b.Id] = b end

-- milik = {[id] = waktu tiba (os.time)}. Efek berlaku setelah barang sampai.
function P.sudahSampai(milik, id, sekarang)
	local tiba = milik and milik[id]
	return tiba ~= nil and tiba <= (sekarang or os.time())
end

function P.efek(milik, sekarang)
	local e = {Sabar = 0, Tip = 0, Nasi = 1, Kerupuk = 0, Reputasi = 0}
	sekarang = sekarang or os.time()
	for _, b in P.DAFTAR do
		if P.sudahSampai(milik, b.Id, sekarang) then
			e.Sabar += b.Sabar or 0
			e.Tip += b.Tip or 0
			e.Nasi *= b.Nasi or 1
			e.Kerupuk += b.Kerupuk or 0
			e.Reputasi += b.Reputasi or 0
		end
	end
	return e
end

return P
