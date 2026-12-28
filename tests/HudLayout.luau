-- Jalankan dari root dengan luau tests/HudLayout.luau. Tanpa DataModel.
local HUD = require("../src/client/TataLetakHUD")

local ukuran = {
	{1280,720}, {1600,900}, {1920,1080}, {1000,600}, {1279,700}, {1024,768},
	{1274,528}, {844,390}, {750,381}, {640,360}, {568,320}, {480,300},
	{320,568}, {390,844}, {401,778}, {768,1024}, {1024,1366},
}
local total = 0
for _, dim in ipairs(ukuran) do
	local w,h = dim[1],dim[2]
	local desktop = w >= 1000 and h >= 600 and h <= w
	local s = math.clamp(math.min(w/1280,h/720),.6,1.1)
	local atas = HUD.atas(w,h,s,desktop)
	local jamX = w - atas.kananJam - atas.jam
	local saldoKanan = desktop and (w*.009+246*s) or (12+atas.uang)
	assert(jamX >= saldoKanan+4 or atas.yJam >= 60, "Saldo/jam")
	assert(atas.yMenu >= atas.yJam+atas.tinggiJam+8, "Menu/jam")
	local bar = HUD.bar(w,desktop,s)
	assert(bar.keluar >= 48 and bar.stok >= 48 and bar.sajikan >= 48)
	assert(bar.tepi + bar.keluar + 8 <= bar.xStok, "Keluar/Stok")
	assert(bar.xStok + bar.stok < bar.xSajikan - .045*bar.sajikan, "Stok/denyut")
	assert(bar.xSajikan + bar.sajikan == w-bar.tepi)
	if desktop then
		assert(bar.hintX - bar.hintW/2 > bar.tepi + bar.keluar)
		assert(bar.hintX + bar.hintW/2 < bar.xStok)
	end
	for jumlah=2,4 do
		for _, salah in ipairs({0,1,15-jumlah}) do
			local tepiBaki = math.floor(h*.43)
			local b = HUD.bon(atas,h,desktop,s,jumlah,salah,tepiBaki)
			assert(b.h <= h*.36 and b.y+b.h < tepiBaki, "Bon/baki")
			assert(b.y >= atas.yJam+atas.tinggiJam+4 or w-8-b.w >= jamX+atas.jam+4, "Bon/jam")
			assert(b.ruang >= 20 and b.baris >= 17)
			assert(b.kepala + b.ruang + b.kaki + 8 == b.h)
			assert(b.kanvas == math.ceil((jumlah+salah)/b.kolom)*(b.baris+2)-2)
			if salah <= 1 then assert(b.kanvas <= b.ruang, "Baris terpotong "..w.."x"..h) end
			if w==1280 and h==720 and salah==0 then
				assert(b.h == ({[2]=180,[3]=222,[4]=232})[jumlah])
			end
			total += 1
		end
	end
end
print("OK",total,"kombinasi layout")

-- Area atas habis karena pitch. Bon harus muat di ruang hint desktop.
local acuan = HUD.atas(1280,720,1,true)
local bar = HUD.bar(1280,true,1)
local rapat = HUD.bon(acuan,720,true,1,4,1,80,98)
assert(rapat.diBar and rapat.w <= bar.hintW)
assert(rapat.y >= 720-98 and rapat.y + rapat.h <= 720)
assert(rapat.kanvas <= rapat.ruang)

-- Label harus menjauhi hitbox dan penggunaannya tidak boleh mengubah
-- batas hitbox yang dipakai oleh raycast.
local baki = {x1=20,x2=140,y1=403,y2=500}
local belakang = {x1=18,x2=145,y1=260,y2=340}
local ruang = {baki,belakang}
local x,y = HUD.label(baki,ruang,1280,510,123,37,false)
assert(x==80 and y>belakang.y2 and y+37<baki.y1)
local _,yb = HUD.label(belakang,ruang,1280,510,99,32,false)
assert(yb and yb+32<belakang.y1)
assert(baki.y1==403 and baki.y2==500)
print("OK bon di bar dan label dua baris")
