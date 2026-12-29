--[[
ReplicatedStorage/FontWarteg: satu tempat font per peran (paket 03-asset-font).
Roblox tidak menerima upload TTF, jadi Plus Jakarta Sans, Fredoka, dan Baloo 2
memakai cadangan bawaan dari SPESIFIKASI-FONT.md. Caveat ada di Creator Store.
Untuk ganti font, cukup ubah berkas ini.
]]
local function bawaan(enum, berat)
	return Font.new(Font.fromEnum(enum).Family, berat or Enum.FontWeight.Regular)
end

local F = {}
-- UI/HUD dan angka harga (Plus Jakarta Sans -> Gotham)
F.Isi = bawaan(Enum.Font.Gotham)
F.Sedang = bawaan(Enum.Font.Gotham, Enum.FontWeight.Medium)
F.Tebal = bawaan(Enum.Font.Gotham, Enum.FontWeight.Bold)
-- Judul, tombol, bubble NPC (Fredoka -> FredokaOne)
F.Judul = bawaan(Enum.Font.FredokaOne)
-- Logo, banner, papan (Baloo 2 -> LuckiestGuy)
F.Logo = bawaan(Enum.Font.LuckiestGuy)
-- Bon dan catatan tangan, ukuran minimal 18 (Caveat)
F.Bon = Font.new("rbxassetid://12187369802", Enum.FontWeight.Bold)
F.BON_MINIMAL = 18
return F
