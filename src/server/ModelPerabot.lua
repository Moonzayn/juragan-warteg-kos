--[[
ModelPerabot: bentuk barang Lapak Perabot. Memakai model PR_* di
ServerStorage.AsetProperti bila ada, selain itu bentuk sementara dari Part.
Titik (0,0,0) model = tengah alas, muka menghadap +Z.
]]
local ServerStorage = game:GetService("ServerStorage")

local function bagian(induk, nama, ukuran, cf, warna, bahan)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = nama, ukuran, cf, warna
	p.Material = bahan or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide = true, false
	p.Parent = induk
	return p
end

local KAYU, BESI, PUTIH, GELAP, HIJAU, BIRU, MERAH = Color3.fromRGB(150, 98, 52), Color3.fromRGB(120, 125, 132),
	Color3.fromRGB(236, 236, 232), Color3.fromRGB(36, 38, 44), Color3.fromRGB(56, 128, 70),
	Color3.fromRGB(120, 180, 220), Color3.fromRGB(190, 60, 48)

-- Bentuk sementara, titik (0,0,0) = tengah alas.
local BENTUK = {
	MejaTeras = function(m)
		bagian(m, "Daun", Vector3.new(5.4, 0.3, 2.8), CFrame.new(0, 2.53, 0), KAYU, Enum.Material.Wood)
		for _, x in {-2.4, 2.4} do for _, z in {-1.1, 1.1} do
			bagian(m, "Kaki", Vector3.new(0.25, 2.4, 0.25), CFrame.new(x, 1.2, z), BESI, Enum.Material.Metal)
		end end
		for _, x in {-1.35, 1.35} do for _, z in {-2.2, 2.2} do
			bagian(m, "Bangku", Vector3.new(1.5, 0.25, 1.5), CFrame.new(x, 1.45, z), KAYU, Enum.Material.Wood)
			bagian(m, "KakiBangku", Vector3.new(0.9, 1.3, 0.9), CFrame.new(x, 0.65, z), BESI, Enum.Material.Metal)
		end end
	end,
	Kipas = function(m)
		bagian(m, "Alas", Vector3.new(1.6, 0.25, 1.6), CFrame.new(0, 0.12, 0), GELAP)
		bagian(m, "Tiang", Vector3.new(0.2, 3.4, 0.2), CFrame.new(0, 1.95, 0), BESI, Enum.Material.Metal)
		bagian(m, "Kepala", Vector3.new(1.8, 1.8, 0.5), CFrame.new(0, 4.1, 0), BIRU)
		bagian(m, "Poros", Vector3.new(0.45, 0.45, 0.6), CFrame.new(0, 4.1, 0), GELAP)
	end,
	TV = function(m)
		bagian(m, "Badan", Vector3.new(4.5, 2.8, 0.3), CFrame.new(0, 1.4, 0), GELAP)
		bagian(m, "Layar", Vector3.new(4.1, 2.4, 0.1), CFrame.new(0, 1.4, 0.21), Color3.fromRGB(60, 110, 170), Enum.Material.Neon)
	end,
	Dispenser = function(m)
		bagian(m, "Badan", Vector3.new(1.4, 2.8, 1.4), CFrame.new(0, 1.4, 0), PUTIH)
		bagian(m, "Galon", Vector3.new(1.1, 1.6, 1.1), CFrame.new(0, 3.65, 0), BIRU, Enum.Material.Glass)
		bagian(m, "Keran", Vector3.new(0.5, 0.2, 0.15), CFrame.new(0, 2.1, 0.75), MERAH)
	end,
	RiceCooker = function(m)
		bagian(m, "Badan", Vector3.new(1.3, 1.05, 1.3), CFrame.new(0, 0.52, 0), PUTIH)
		bagian(m, "Tutup", Vector3.new(1.15, 0.3, 1.15), CFrame.new(0, 1.2, 0), BESI, Enum.Material.Metal)
		bagian(m, "Lampu", Vector3.new(0.25, 0.25, 0.1), CFrame.new(0, 0.5, 0.68), MERAH, Enum.Material.Neon)
	end,
	Toples = function(m)
		bagian(m, "Kaca", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 0.65, 0), BIRU, Enum.Material.Glass).Transparency = 0.6
		bagian(m, "Kerupuk", Vector3.new(0.9, 0.8, 0.9), CFrame.new(0, 0.45, 0), Color3.fromRGB(232, 190, 110))
		bagian(m, "Tutup", Vector3.new(1.25, 0.25, 1.25), CFrame.new(0, 1.42, 0), MERAH)
	end,
	Wastafel = function(m)
		bagian(m, "Kaki", Vector3.new(0.6, 2.4, 0.6), CFrame.new(0, 1.2, 0), PUTIH)
		bagian(m, "Bak", Vector3.new(1.8, 0.6, 2), CFrame.new(0, 2.7, 0), PUTIH)
		bagian(m, "Keran", Vector3.new(0.2, 0.9, 0.2), CFrame.new(-0.6, 3.45, 0), BESI, Enum.Material.Metal)
	end,
	Tanaman = function(m)
		bagian(m, "Pot", Vector3.new(1.3, 1.2, 1.3), CFrame.new(0, 0.6, 0), Color3.fromRGB(176, 92, 58))
		bagian(m, "Daun", Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 2, 0), HIJAU, Enum.Material.Grass).Shape = Enum.PartType.Ball
		bagian(m, "Pucuk", Vector3.new(1, 1, 1), CFrame.new(0, 2.7, 0), HIJAU, Enum.Material.Grass).Shape = Enum.PartType.Ball
	end,
}

local function aset(nama)
	local f = ServerStorage:FindFirstChild("AsetProperti")
	return f and f:FindFirstChild(nama)
end

-- Tinggi disamakan dengan katalog (hasil impor boleh berskala apa saja), alas di titik 0.
local function dariAset(sumber, tinggi)
	local m = Instance.new("Model")
	local salinan = sumber:Clone()
	salinan.Parent = m
	for _, o in m:GetDescendants() do
		if o:IsA("BasePart") then o.Anchored, o.CanCollide = true, false end
	end
	local cf, ukuran = m:GetBoundingBox()
	if ukuran.Y > 0.01 then
		m:ScaleTo(tinggi / ukuran.Y)
		cf, ukuran = m:GetBoundingBox()
	end
	m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, ukuran.Y / 2, 0))
	m:PivotTo(CFrame.new())
	return m
end

local function buatModel(b)
	local m
	local sumber = aset(b.Aset)
	if sumber then
		m = dariAset(sumber, b.Ukuran.Y)
		local bangku = b.Meja and aset("PR_Bangku")
		if b.Meja and bangku then
			for _, x in {-1.35, 1.35} do for _, z in {-2.2, 2.2} do
				local k = dariAset(bangku, 1.57)
				k:PivotTo(CFrame.new(x, 0, z))
				k.Parent = m
			end end
		end
	else
		m = Instance.new("Model")
		BENTUK[b.Id](m)
		m.WorldPivot = CFrame.new()
	end
	m.Name = b.Id
	return m
end

return buatModel
