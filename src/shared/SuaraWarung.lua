--[[
Daftar bunyi warung. Id kosong = tidak dibunyikan. Id audio harus dicoba dulu di
Studio (TimeLength > 0) sebelum ditulis di sini.
]]
return {
	Kasir = {Id = "", Volume = 0.6}, -- pembayaran masuk
	Piring = {Id = "", Volume = 0.5}, -- lauk ditaruh di piring
	Sendok = {Id = "", Volume = 0.25}, -- pelanggan sedang makan (di meja)
	Lap = {Id = "", Volume = 0.45}, -- selama mengelap meja
	Sambutan = {Id = "", Volume = 0.5}, -- pelanggan baru sampai di etalase
	Musik = {Id = "", Volume = 0.12}, -- diputar berulang, pelan, dari arah warung
}
