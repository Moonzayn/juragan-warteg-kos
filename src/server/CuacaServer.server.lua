--[[
CuacaServer: siklus siang-malam + cuaca otoritatif server.
1 hari game = 12 menit nyata, mulai jam 07.00 pagi.
State dibagikan ke client lewat atribut folder ReplicatedStorage/CuacaState:
Jam (0-24), Hari (mulai 1, naik tiap lewat tengah malam),
Cuaca (Cerah/Panas/Berawan/Hujan/Berangin), Fase (Pagi/Siang/Sore/Malam).
Client (CuacaClient) menggambar efek partikel + widget jam dari state ini.
Lighting diubah server supaya semua pemain melihat langit yang sama.
Efek gameplay ringan dibaca MelayaniServer dari atribut Cuaca:
hujan = pelanggan datang lebih jarang tapi lebih sabar,
panas = pesanan hampir selalu menyertakan minuman.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DETIK_PER_HARI = math.floor(12 * 60 / 1.3) -- jam game 30% lebih cepat (permintaan pemilik)
local JAM_MULAI = 7
local CUACA_MIN_DETIK, CUACA_MAKS_DETIK = 90, 150

local state = ReplicatedStorage:FindFirstChild("CuacaState") or Instance.new("Folder")
state.Name = "CuacaState"
state.Parent = ReplicatedStorage

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
local koreksi = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
koreksi.Parent = Lighting

-- Pemilik: cahaya terlalu silau. Redam pantulan di meja/etalase dan pendar.
Lighting.ExposureCompensation = -0.2
Lighting.EnvironmentSpecularScale = 0.2
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
if bloom then bloom.Intensity, bloom.Threshold = 0.3, 2.2 end

local function faseDariJam(jam)
	if jam >= 5 and jam < 10 then return "Pagi" end
	if jam >= 10 and jam < 15 then return "Siang" end
	if jam >= 15 and jam < 18 then return "Sore" end
	return "Malam"
end

-- Preset pencahayaan per cuaca; malam meredupkan semua preset.
local PRESET = {
	Cerah = {Brightness = 1.6, Ambient = Color3.fromRGB(120, 130, 140), FogEnd = 900, FogColor = Color3.fromRGB(190, 215, 235), Density = 0.25, Haze = 0.5, Saturation = 0.08},
	Panas = {Brightness = 1.9, Ambient = Color3.fromRGB(150, 140, 120), FogEnd = 650, FogColor = Color3.fromRGB(245, 225, 185), Density = 0.32, Haze = 1.6, Saturation = 0.16},
	Berawan = {Brightness = 1.3, Ambient = Color3.fromRGB(105, 112, 120), FogEnd = 600, FogColor = Color3.fromRGB(175, 185, 195), Density = 0.38, Haze = 1.2, Saturation = -0.05},
	Hujan = {Brightness = 1.05, Ambient = Color3.fromRGB(80, 92, 108), FogEnd = 320, FogColor = Color3.fromRGB(130, 148, 165), Density = 0.5, Haze = 2.4, Saturation = -0.14},
	Berangin = {Brightness = 1.45, Ambient = Color3.fromRGB(115, 128, 130), FogEnd = 750, FogColor = Color3.fromRGB(185, 210, 220), Density = 0.3, Haze = 0.9, Saturation = 0.02},
}

local jam = JAM_MULAI
local hari = 1
local cuaca = "Cerah"
local tweenAktif

local function terapkanLighting(halus)
	local preset = PRESET[cuaca]
	local malam = faseDariJam(jam) == "Malam"
	local faktor = malam and 0.32 or 1
	local tujuan = {
		Brightness = preset.Brightness * faktor,
		Ambient = preset.Ambient:Lerp(Color3.fromRGB(28, 34, 52), malam and 0.72 or 0),
		OutdoorAmbient = preset.Ambient:Lerp(Color3.fromRGB(20, 26, 44), malam and 0.72 or 0),
		FogEnd = malam and math.min(preset.FogEnd, 420) or preset.FogEnd,
		FogColor = preset.FogColor:Lerp(Color3.fromRGB(16, 22, 38), malam and 0.8 or 0),
	}
	if tweenAktif then tweenAktif:Cancel() end
	if halus then
		tweenAktif = TweenService:Create(Lighting, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), tujuan)
		tweenAktif:Play()
		TweenService:Create(atmosphere, TweenInfo.new(3), {Density = preset.Density, Haze = preset.Haze}):Play()
		TweenService:Create(koreksi, TweenInfo.new(3), {Saturation = preset.Saturation}):Play()
	else
		for kunci, nilai in pairs(tujuan) do Lighting[kunci] = nilai end
		atmosphere.Density, atmosphere.Haze = preset.Density, preset.Haze
		koreksi.Saturation = preset.Saturation
	end
end

-- Lampu etalase + kasir menyala saat malam / hujan gelap.
local lampu = {}
local function pasangLampu(namaObjek)
	local objek = workspace:WaitForChild(namaObjek, 15)
	if not objek then return end
	local part = objek:IsA("BasePart") and objek or objek:FindFirstChildWhichIsA("BasePart", true)
	if not part then return end
	local bohlam = Instance.new("Part")
	bohlam.Name = "LampuMalamCuaca"
	bohlam.Shape = Enum.PartType.Ball
	bohlam.Size = Vector3.new(0.55, 0.55, 0.55)
	bohlam.Material = Enum.Material.Neon
	bohlam.Color = Color3.fromRGB(255, 196, 92)
	bohlam.Anchored = true
	bohlam.CanCollide, bohlam.CanQuery, bohlam.CanTouch = false, false, false
	local posisi = objek:IsA("Model") and objek:GetPivot().Position or part.Position
	local tinggi = objek:IsA("Model") and select(2, objek:GetBoundingBox()).Y or part.Size.Y
	bohlam.Position = posisi + Vector3.new(0, tinggi / 2 + 1.2, 0)
	bohlam.Parent = workspace
	local cahaya = Instance.new("PointLight")
	cahaya.Color = Color3.fromRGB(255, 190, 96)
	cahaya.Brightness = 1.4
	cahaya.Range = 26
	cahaya.Parent = bohlam
	table.insert(lampu, {Bohlam = bohlam, Cahaya = cahaya})
end
task.spawn(pasangLampu, "EtalaseWarteg")
task.spawn(pasangLampu, "Kasir")

local function perbaruiLampu()
	local nyala = faseDariJam(jam) == "Malam" or cuaca == "Hujan"
	for _, item in ipairs(lampu) do
		item.Cahaya.Enabled = nyala
		item.Bohlam.Transparency = nyala and 0 or 0.85
	end
end

local function publikasikan()
	state:SetAttribute("Jam", jam)
	state:SetAttribute("Hari", hari)
	state:SetAttribute("Cuaca", cuaca)
	state:SetAttribute("Fase", faseDariJam(jam))
end

local BOBOT = {{"Cerah", 34}, {"Panas", 16}, {"Berawan", 22}, {"Hujan", 16}, {"Berangin", 12}}
local function pilihCuaca()
	for _ = 1, 8 do
		local total = 0
		for _, item in ipairs(BOBOT) do total += item[2] end
		local acak = math.random(1, total)
		for _, item in ipairs(BOBOT) do
			acak -= item[2]
			if acak <= 0 then
				local pilihan = item[1]
				-- Panas hanya masuk akal siang hari.
				if pilihan == "Panas" and (jam < 9 or jam > 16) then pilihan = "Cerah" end
				if pilihan ~= cuaca then return pilihan end
				break
			end
		end
	end
	return cuaca
end

Lighting.ClockTime = jam
publikasikan()
terapkanLighting(false)
perbaruiLampu()

-- Jam berjalan terus; fase berganti memicu penyesuaian lighting + lampu.
task.spawn(function()
	local faseTerakhir = faseDariJam(jam)
	while true do
		task.wait(0.25)
		-- Siklus hari warung (MelayaniServer) bisa melompat ke pagi atau menahan jam.
		local paksa = Lighting:GetAttribute("JamPaksa")
		if paksa then
			Lighting:SetAttribute("JamPaksa", nil)
			jam = paksa
			hari += 1
			state:SetAttribute("Hari", hari)
		end
		local jamBaru = jam + (Lighting:GetAttribute("JamJeda") and 0 or 24 * 0.25 / DETIK_PER_HARI)
		if jamBaru >= 24 then
			hari += 1
			state:SetAttribute("Hari", hari)
		end
		jam = jamBaru % 24
		Lighting.ClockTime = jam
		state:SetAttribute("Jam", jam)
		local fase = faseDariJam(jam)
		if fase ~= faseTerakhir then
			faseTerakhir = fase
			state:SetAttribute("Fase", fase)
			terapkanLighting(true)
			perbaruiLampu()
		end
	end
end)

-- Cuaca berganti berkala.
task.spawn(function()
	while true do
		task.wait(math.random(CUACA_MIN_DETIK, CUACA_MAKS_DETIK))
		cuaca = pilihCuaca()
		state:SetAttribute("Cuaca", cuaca)
		terapkanLighting(true)
		perbaruiLampu()
	end
end)
