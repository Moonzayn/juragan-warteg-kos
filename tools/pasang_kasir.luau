--[[
Pemasang komputer kasir (mode Edit, bukan skrip game). Aman dijalankan ulang.
Syarat: JW3_Kasir.fbx (warna dipanggang ke vertex) sudah diimpor dan MeshPart-nya
ada di ServerStorage/AsetWarteg3D2 dengan nama K_*. Posisi mesh = pusat kotak batas
dalam stud (lihat manifest saat memanggang).
Lemari kaca lama (EtalaseWarteg) menempati tempat ini: bagian visualnya dipindah ke
ServerStorage/_ArsipAsetLama, diganti satu jangkar tak terlihat (skrip lama tetap jalan).
]]
local SS = game:GetService("ServerStorage")
local aset = SS:WaitForChild("AsetWarteg3D2")
local arsip = SS:FindFirstChild("_ArsipAsetLama") or Instance.new("Folder")
arsip.Name, arsip.Parent = "_ArsipAsetLama", SS
assert(workspace.WartegPoints:FindFirstChild("AcuanEtalase"), "AcuanEtalase tidak ada")

local ETALASE = CFrame.new(-24.2, 0, -3.65) * CFrame.Angles(0, math.pi, 0)
-- Geser dari koordinat file sumber ke koordinat lokal etalase.
local MEJA = Vector3.new(6.45, 2.81, -3.0)
local DUDUKAN = Vector3.new(4.95, 2.81, -2.8)
local MONITOR = Vector3.new(4.45, 3.11, -2.8)
local MESH = {
	{"K_Meja", Vector3.new(1.35, 0.6325, 0.01), MEJA},
	{"K_Dudukan", Vector3.new(1.9931, 1.6277, -0.1984), DUDUKAN},
	{"K_Monitor", Vector3.new(1.0638, 2.5058, -0.5113), MONITOR},
	{"K_Keyboard", Vector3.new(0.9625, 1.372, 0.91), MEJA},
	{"K_Printer", Vector3.new(2.94, 1.5875, 0.8398), MEJA},
	{"K_Laci", Vector3.new(2.68, 0.89, 0.64), MEJA},
}

-- Bagian visual objek lama dipindah ke arsip; yang tersisa jangkar tak terlihat di
-- tempat yang sama, supaya server dan lampu cuaca tetap menemukan objeknya.
local function jadikanJangkar(nama)
	local lama = workspace:FindFirstChild(nama)
	if not lama or lama:GetAttribute("JangkarJW") then return end
	local cf, ukuran = lama:GetBoundingBox()
	local pivot = lama:GetPivot()
	local simpan = Instance.new("Model")
	simpan.Name = nama .. "_lama"
	simpan:SetAttribute("AsalArsip", "Workspace." .. nama)
	for _, anak in lama:GetChildren() do anak.Parent = simpan end
	simpan.Parent = arsip
	local jangkar = Instance.new("Part")
	jangkar.Name, jangkar.Size, jangkar.CFrame = "Jangkar", ukuran, cf
	jangkar.Anchored, jangkar.Transparency = true, 1
	jangkar.CanCollide, jangkar.CanQuery, jangkar.CanTouch = false, false, false
	jangkar.Parent = lama
	lama.PrimaryPart = nil
	lama.WorldPivot = pivot
	lama:SetAttribute("JangkarJW", true)
end
jadikanJangkar("EtalaseWarteg") -- lemari kaca lama di tempat meja komputer
jadikanJangkar("Kasir") -- mesin kasir lama, diganti komputer ini

local lamaKasir = workspace:FindFirstChild("KomputerKasirJW")
if lamaKasir then lamaKasir:Destroy() end
local model = Instance.new("Model")
model.Name = "KomputerKasirJW"

local function diam(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
end
for _, d in MESH do
	local p = aset:FindFirstChild(d[1]):Clone()
	p.CFrame = ETALASE * CFrame.new(d[2] + d[3])
	diam(p)
	p.Parent = model
end
local function balok(nama, ukuran, cf, warna, induk)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = nama, ukuran, cf, warna
	p.Material = Enum.Material.SmoothPlastic
	diam(p)
	p.Parent = induk
	return p
end
-- Meja sumber setinggi meja pratinjau; kaki diperpanjang sampai lantai.
for _, x in {-0.63, 3.32} do
	for _, z in {-1.04, 1.04} do
		balok("Kaki", Vector3.new(0.17, MEJA.Y, 0.18), ETALASE * CFrame.new(x + MEJA.X, MEJA.Y / 2, z + MEJA.Z),
			Color3.fromHex("145643"), model)
	end
end
-- Bidang SurfaceGui: muka depan sejajar layar monitor, menoleh 15 derajat ke kamera.
local pos = ETALASE * (Vector3.new(1.0271, 2.5799, -0.3745) + MONITOR)
local normal = ETALASE:VectorToWorldSpace(Vector3.new(-0.25, 0.2588, 0.933))
local atas = ETALASE:VectorToWorldSpace(Vector3.new(0.067, 0.9659, -0.25))
local layar = balok("LayarGUI", Vector3.new(2.83, 1.64, 0.02), CFrame.lookAt(pos, pos + normal, atas),
	Color3.fromHex("0E3D2E"), model)
layar.CFrame += layar.CFrame.LookVector * -0.01
model.Parent = workspace
return "kasir terpasang"
