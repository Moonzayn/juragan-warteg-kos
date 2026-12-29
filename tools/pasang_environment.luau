-- Command Bar Studio (mode Edit). Impor dulu 9 FBX yang sudah dibetulkan (tools/perbaiki_fbx.py).
-- LampuLingkungan (src/server) menyalakan lampunya saat malam atau hujan.
-- Zebra cross place ini di (0,0,29), jalan sepanjang X, permukaan Y=0, pulau X±73 Z±52.
local ss = game:GetService("ServerStorage")
local aset = ss:FindFirstChild("EnvironmentAset") or Instance.new("Folder")
aset.Name = "EnvironmentAset" aset.Parent = ss
local pusat = {BangunanLatarA = Vector3.new(0,15.2,1.07), BangunanLatarB = Vector3.new(0,13.7,1.07),
	BangunanLatarC = Vector3.new(0,16.7,1.07), JalanPanjang = Vector3.new(0,0.45,0), KabelListrik = Vector3.new(30,19.38,0),
	LampuJalan = Vector3.new(0,9,2.5), Pohon = Vector3.new(0.24,10,0), PotTanaman = Vector3.new(0.12,3.05,0), TiangListrik = Vector3.new(0,11,0)}
for nama in pusat do
	local m = workspace:FindFirstChild(nama)
	if m then m.Parent = aset end
end
local lama = workspace:FindFirstChild("EnvironmentTerpasang")
if lama then lama:Destroy() end
local folder = Instance.new("Folder") folder.Name = "EnvironmentTerpasang" folder.Parent = workspace
local lewat = 0
local function bebas(x, z, lebar)
	if math.abs(x) > 73 or math.abs(z) > 52 then return true end
	if x > -50 and x < 25 and z > -12 and z < 27 then return false end -- depan warung
	local p = OverlapParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = {folder, workspace.Terrain}
	for _, b in workspace:GetPartBoundsInBox(CFrame.new(x, 10, z), Vector3.new(lebar, 18, lebar), p) do
		if b.Position.Y + b.Size.Y / 2 > 0.6 and b.Transparency < 1 then return false end
	end
	return true
end
local function pasang(nama, x, z, yaw, cek)
	if cek and not bebas(x, z, cek) then lewat += 1 return nil end
	local m = aset[nama]:Clone()
	local cf = m:GetBoundingBox()
	local asal = cf.Position - pusat[nama] * Vector3.new(-1, 1, -1) -- importer Studio memutar aset 180
	local y = (math.abs(x) > 73 or math.abs(z) > 52) and -0.35 or 0
	if nama == "JalanPanjang" then y = 0 end
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw + 180), 0) * CFrame.new(-asal) * m:GetPivot())
	for _, b in m:GetDescendants() do
		if b:IsA("BasePart") then b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch = true, false, false, false end
	end
	m.Parent = folder
	return m
end
local jalan = pasang("JalanPanjang", 0, 29, 0)
local atas = {Rumput = -0.35, JalanAspal = -0.03, Marka = -0.02, Trotoar = -0.04, Kerb = -0.02, Sambungan = -0.03}
for _, b in jalan:GetDescendants() do
	if b:IsA("BasePart") then
		if b.Name:match("^Zebra") then b:Destroy() continue end
		for awal, t in atas do
			if b.Name:sub(1, #awal) == awal then b.CFrame = b.CFrame + Vector3.new(0, t - b.Size.Y / 2 - b.Position.Y, 0) end
		end
	end
end
local function lampu(x, z, yaw)
	local m = pasang("LampuJalan", x, z, yaw, 3)
	local bohlam = m and m:FindFirstChild("BohlamWarm", true)
	if bohlam then
		local c = Instance.new("PointLight")
		c.Color, c.Brightness, c.Range, c.Shadows, c.Parent = Color3.fromRGB(255,178,102), 1, 28, false, bohlam
	end
end
for x = -150, 150, 50 do
	if math.abs(x) > 73 then lampu(x, 10.5, 0) end
	lampu(x + 25, 47.5, 180)
end
for _, b in {{"A",-95,-73,0},{"B",-48,-73,0},{"C",55,-73,0},{"A",105,-73,0},{"B",-80,93,180},{"C",-25,95,180},{"A",82,93,180},{"B",130,95,180}} do
	pasang("BangunanLatar" .. b[1], b[2], b[3], b[4])
end
for _, t in {{-70,5},{-28,5},{34,5},{72,5},{-55,55},{18,55},{62,55},{112,55}} do pasang("Pohon", t[1], t[2], 0, 12) end
for _, x in {-18,-12,12,18} do pasang("PotTanaman", x, 48, 0, 3) end
for x = -150, 150, 60 do pasang("TiangListrik", x, 57, 0) end
for x = -150, 90, 60 do pasang("KabelListrik", x, 57, 0) end
-- Warna tidak ikut terimpor; diambil dari material FBX.
local c = Color3.new
local gelap, beton, tiang, daun, terang, batang = c(.08,.12,.16), c(.5,.5,.5), c(.12,.13,.14), c(.12,.35,.14), c(.2,.45,.18), c(.3,.19,.11)
local function B(d, atap, menyala)
	local t = {Badan = d, Atap = atap, Kanopi = atap, Lisplang = atap, Jendela = gelap, Pintu = gelap, Kusen = beton, TorenAir = beton}
	for _, n in menyala do t[n] = c(1,.75,.4) end
	return t
end
local warna = {
	BangunanLatarA = B(c(.72,.63,.5), c(.25,.16,.13), {"Jendela0_2","Jendela0_3","Jendela1_0","Jendela1_1","Jendela1_3"}),
	BangunanLatarB = B(c(.42,.55,.62), c(.1,.3,.22), {"Jendela0_1","Jendela0_2","Jendela1_0","Jendela1_2"}),
	BangunanLatarC = B(c(.55,.4,.32), c(.25,.16,.13), {"Jendela0_3","Jendela1_1","Jendela1_2"}),
	JalanPanjang = {RumputUtara = c(.16,.32,.13), RumputSelatan = c(.11,.24,.1), JalanAspal = c(.08,.09,.11), Trotoar = c(.42,.42,.44),
		Kerb = c(.55,.55,.55), MarkaTengah = c(.85,.85,.8), Zebra = c(.85,.85,.8), Sambungan = beton},
	KabelListrik = {Kabel = c(.03,.03,.03)},
	LampuJalan = {BaseLampu = beton, LenganLampu = tiang, RumahLampu = tiang, TiangLampu = tiang, BohlamWarm = c(1,.72,.35)},
	Pohon = {Batang = batang, Tajuk1 = daun, Tajuk2 = terang, Tajuk3 = daun},
	PotTanaman = {Pot = c(.55,.28,.18), Tanah = batang, Semak = terang, SemakKecil = daun},
	TiangListrik = {Isolator = beton, TiangListrik = beton, PalangAtas = tiang, PalangBawah = tiang},
}
for _, wadah in {folder, aset} do
	for _, m in wadah:GetChildren() do
		local t = warna[m.Name]
		for _, p in m:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			local w, panjang = t[p.Name], 0
			if not w then
				for k, v in t do if #k > panjang and p.Name:sub(1, #k) == k then w, panjang = v, #k end end
			end
			if w then
				p.Color, p.Material = w, Enum.Material.SmoothPlastic
				if p:IsA("MeshPart") then p.TextureID = "" end
			end
		end
	end
end
local a = folder.BangunanLatarA
print("PASANG", #folder:GetChildren(), "lewat", lewat, "pintu", a.Pintu.Position - a.Badan.Position)
