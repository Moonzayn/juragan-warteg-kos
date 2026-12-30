--[[
Kendaraan: motor kurir dan mobil bak pengantar, dibuat dari Part, plus gerak
lurus di jalan. Hanya tampilan; kapan barang sampai diputuskan pemanggil.
Arah depan model = -Z lokal, titik (0,0,0) = tengah di aspal.
]]
local K = {}
local hex = Color3.fromHex

K.JALUR_Z = 21.5 -- lajur dekat trotoar warteg
K.AWAL_X, K.AKHIR_X = -75, 45

local function bagian(induk, nama, ukuran, cf, warna, bahan)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = nama, ukuran, cf, warna
	p.Material = bahan or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = induk
	return p
end
K.bagian = bagian

local function roda(m, x, z, d, tebal)
	local r = bagian(m, "Roda", Vector3.new(tebal, d, d), CFrame.new(x, d / 2, z), hex("1B1B1D"))
	r.Shape = Enum.PartType.Cylinder
	local v = bagian(m, "Velg", Vector3.new(tebal + 0.05, d * 0.45, d * 0.45), CFrame.new(x, d / 2, z), hex("B8BEC6"), Enum.Material.Metal)
	v.Shape = Enum.PartType.Cylinder
end

local function tulisan(p, muka, isi, warna)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud = muka, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size = 1, UDim2.fromScale(1, 1)
	l.Text, l.TextColor3, l.TextScaled, l.Font = isi, warna, true, Enum.Font.FredokaOne
	l.Parent = g
end
K.tulisan = tulisan

function K.motor()
	local m = Instance.new("Model")
	m.Name = "MotorKurir"
	roda(m, 0, -1.6, 1.7, 0.4)
	roda(m, 0, 1.6, 1.7, 0.4)
	bagian(m, "Badan", Vector3.new(0.9, 0.9, 2.6), CFrame.new(0, 1.55, 0.1), hex("1F8A4C"))
	bagian(m, "Jok", Vector3.new(0.8, 0.3, 1.6), CFrame.new(0, 2.15, 0.45), hex("26262A"))
	bagian(m, "Depan", Vector3.new(0.9, 1.5, 0.45), CFrame.new(0, 2.0, -1.35), hex("1F8A4C"))
	bagian(m, "Setang", Vector3.new(1.7, 0.18, 0.18), CFrame.new(0, 2.95, -1.25), hex("26262A"))
	bagian(m, "Lampu", Vector3.new(0.45, 0.4, 0.15), CFrame.new(0, 2.45, -1.65), hex("FFE9A8"), Enum.Material.Neon)
	local kotak = bagian(m, "KotakAntar", Vector3.new(1.5, 1.4, 1.4), CFrame.new(0, 3, 1.7), hex("FFC928"))
	tulisan(kotak, Enum.NormalId.Right, "Pasok W", hex("173F2C"))
	tulisan(kotak, Enum.NormalId.Left, "Pasok W", hex("173F2C"))
	m.WorldPivot = CFrame.new()
	return m
end

function K.mobil()
	local m = Instance.new("Model")
	m.Name = "MobilAntar"
	for _, z in {-3, 2.8} do
		roda(m, -2, z, 2, 0.6)
		roda(m, 2, z, 2, 0.6)
	end
	bagian(m, "Sasis", Vector3.new(3.8, 0.6, 9), CFrame.new(0, 1.35, 0), hex("2A2D33"), Enum.Material.Metal)
	bagian(m, "Kabin", Vector3.new(4.2, 2.8, 2.8), CFrame.new(0, 3.05, -3.1), hex("E8682C"))
	local kaca = bagian(m, "Kaca", Vector3.new(3.8, 1.1, 0.1), CFrame.new(0, 3.6, -4.53), hex("9FD3F5"), Enum.Material.Glass)
	kaca.Transparency = 0.25
	for _, x in {-2.12, 2.12} do
		bagian(m, "KacaSamping", Vector3.new(0.08, 1.1, 1.5), CFrame.new(x, 3.6, -3.2), hex("9FD3F5"), Enum.Material.Glass)
	end
	bagian(m, "LantaiBak", Vector3.new(4.2, 0.3, 5.8), CFrame.new(0, 1.8, 1.5), hex("8C5A33"), Enum.Material.Wood)
	for _, x in {-2.05, 2.05} do
		local sisi = bagian(m, "SisiBak", Vector3.new(0.2, 1.3, 5.8), CFrame.new(x, 2.6, 1.5), hex("E8682C"))
		tulisan(sisi, x < 0 and Enum.NormalId.Left or Enum.NormalId.Right, "LAPAK PERABOT", hex("FFFFFF"))
	end
	bagian(m, "Belakang", Vector3.new(4.2, 1.3, 0.2), CFrame.new(0, 2.6, 4.4), hex("E8682C"))
	for _, x in {-1.5, 1.5} do
		bagian(m, "Lampu", Vector3.new(0.6, 0.4, 0.15), CFrame.new(x, 2.1, -4.55), hex("FFE9A8"), Enum.Material.Neon)
	end
	m.WorldPivot = CFrame.new()
	return m
end

local function hadap(p, maju)
	return CFrame.lookAt(p, p + maju)
end

-- Taruh di jalan pada posisi x, menghadap ke arah +X.
function K.taruh(model, x)
	model:PivotTo(hadap(Vector3.new(x, 0, K.JALUR_Z), Vector3.new(1, 0, 0)))
end

-- Jalan lurus dari x ke x; melambat saat berhenti. Menunggu sampai selesai.
function K.jalan(model, dari, ke, detik)
	local langkah = math.max(1, math.ceil(detik * 30))
	for i = 1, langkah do
		if not model.Parent then return false end
		local a = i / langkah
		a = ke > K.AKHIR_X - 1 and a * a or 1 - (1 - a) * (1 - a)
		K.taruh(model, dari + (ke - dari) * a)
		task.wait(detik / langkah)
	end
	return true
end

return K
