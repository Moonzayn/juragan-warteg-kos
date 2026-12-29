--[[
CuacaClient: pill Hari + jam HUD mockup + efek cuaca client-side.
Membaca state otoritatif server dari ReplicatedStorage/CuacaState
(atribut Jam, Hari, Cuaca, Fase). Efek dibuat dari kode, tanpa aset baru:
hujan = partikel jatuh di sekitar kamera, angin = partikel daun/debu
melintas menyamping, panas = partikel hangat naik perlahan.
Tiga emitter dipakai ulang dan hanya di-Enabled sesuai cuaca,
jadi tidak ada emitter bocor saat cuaca berganti.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local C = Tema.Warna
local HUD = require(script.Parent:WaitForChild("TataLetakHUD"))
local state = ReplicatedStorage:WaitForChild("CuacaState", 15)
if not state then warn("[CuacaClient] CuacaState tidak ditemukan"); return end

-- Pill Hari + pill jam gaya mockup di kanan atas, terlihat di HUD normal
-- dan mode melayani. Mobile: digabung jadi satu pill ringkas.
local gui = Instance.new("ScreenGui")
gui.Name = "CuacaGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD - 2
gui.Parent = player:WaitForChild("PlayerGui")

local pillHari = Tema.Pill(gui, "PillHari", UDim2.fromOffset(136, 42), UDim2.new(1, -292, 0, 8))
local teksHari = Tema.Label(pillHari, "Hari", "☀ Hari 1", UDim2.fromScale(1, 1), UDim2.new(), 20, true)
teksHari.FontFace = Tema.Font.EkstraTebal
teksHari.TextColor3 = C.TeksTerang
local pillJam = Tema.Pill(gui, "PillJam", UDim2.fromOffset(132, 43), UDim2.new(1, -144, 0, 8))
local teksJam = Tema.Label(pillJam, "Jam", "🕒 07:00", UDim2.fromScale(1, 1), UDim2.new(), 23, true)
teksJam.FontFace = Tema.Font.EkstraTebal
teksJam.TextColor3 = C.TeksTerang

local IKON = {Cerah = "☀️", Panas = "☀️", Berawan = "☁️", Hujan = "🌧️", Berangin = "💨"}
local ringkas = false

local function perbaruiWidget()
	local jam = state:GetAttribute("Jam") or 7
	local hari = state:GetAttribute("Hari") or 1
	local cuaca = state:GetAttribute("Cuaca") or "Cerah"
	local fase = state:GetAttribute("Fase") or "Pagi"
	local jamBulat = math.floor(jam)
	local menit = math.floor((jam - jamBulat) * 60)
	local ikon = fase == "Malam" and "🌙" or (IKON[cuaca] or "☀️")
	if ringkas then
		teksJam.Text = string.format("%s Hari %d • %02d:%02d", ikon, hari, jamBulat, menit)
	else
		teksHari.Text = string.format("%s Hari %d", ikon, hari)
		teksJam.Text = string.format("🕒 %02d:%02d", jamBulat, menit)
	end
end

local function sesuaikanUkuran()
	local ukuran = gui.AbsoluteSize
	local layout = Tema.Ukuran(ukuran)
	local skala = layout.SkalaTeks
	local atas = HUD.atas(ukuran.X, ukuran.Y, skala, layout.Desktop, not player:GetAttribute("SedangMelayani"))
	ringkas = not layout.Desktop
	pillHari.Visible = not ringkas
	local lebarHari = math.floor(136*skala)
	pillJam.Size = UDim2.fromOffset(atas.jam, atas.tinggiJam)
	pillJam.Position = UDim2.new(1, -atas.jam-atas.kananJam, 0, atas.yJam)
	pillHari.Size = UDim2.fromOffset(lebarHari, atas.tinggiJam)
	pillHari.Position = UDim2.new(1, -atas.jam-lebarHari-24, 0, atas.yJam)
	-- Monitor kasir ada di kanan atas saat melayani: pill pindah ke kiri, di bawah saldo.
	if player:GetAttribute("SedangMelayani") and layout.Desktop and ukuran.X >= 1100
		and workspace:FindFirstChild("KomputerKasirJW") then
		pillJam.Size = UDim2.fromOffset(lebarHari, atas.tinggiJam)
		-- Tepat di bawah tombol LOCK (posisi dan tingginya ikut skala layar).
		local y = math.floor(ukuran.Y*.108) + math.floor(54*skala) + 8 + math.max(26, math.floor(31*skala)) + 8
		pillHari.Position = UDim2.fromOffset(8, y)
		pillJam.Position = UDim2.fromOffset(8, y + atas.tinggiJam + 6)
	end
	teksHari.TextSize = math.max(14, math.floor(20*skala))
	teksJam.TextSize = math.max(15, math.floor((ringkas and 17 or 23)*skala))
	perbaruiWidget()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikanUkuran)
player:GetAttributeChangedSignal("SedangMelayani"):Connect(sesuaikanUkuran)
sesuaikanUkuran()

-- Emitter efek mengikuti kamera.
local function buatEmitter(nama, atur)
	local part = Instance.new("Part")
	part.Name = nama
	part.Size = Vector3.new(36, 1, 36)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Parent = workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Parent = part
	atur(emitter)
	return part, emitter
end

local partHujan, hujan = buatEmitter("EfekHujan", function(e)
	e.Rate = 420
	e.Lifetime = NumberRange.new(0.55, 0.8)
	e.Speed = NumberRange.new(38, 48)
	e.Acceleration = Vector3.new(0, -30, 0)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(4, 4)
	e.Color = ColorSequence.new(Color3.fromRGB(170, 205, 240))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.09),
		NumberSequenceKeypoint.new(1, 0.09),
	})
	e.LightEmission = 0.15
end)

local partAngin, angin = buatEmitter("EfekAngin", function(e)
	e.Rate = 55
	e.Lifetime = NumberRange.new(1.6, 2.6)
	e.Speed = NumberRange.new(16, 26)
	e.Acceleration = Vector3.new(6, -1.5, 0)
	e.EmissionDirection = Enum.NormalId.Right
	e.SpreadAngle = Vector2.new(18, 10)
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(143, 209, 79)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(247, 235, 203)),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0.9),
	})
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(1, 0.34),
	})
	e.RotSpeed = NumberRange.new(-220, 220)
end)

local partPanas, panas = buatEmitter("EfekPanas", function(e)
	e.Rate = 26
	e.Lifetime = NumberRange.new(1.8, 3)
	e.Speed = NumberRange.new(1.2, 2.4)
	e.Acceleration = Vector3.new(0, 0.8, 0)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(24, 24)
	e.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.82),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1.4),
	})
	e.LightEmission = 0.6
end)

local function terapkanCuaca()
	local cuaca = state:GetAttribute("Cuaca") or "Cerah"
	hujan.Enabled = cuaca == "Hujan"
	angin.Enabled = cuaca == "Berangin"
	panas.Enabled = cuaca == "Panas"
	perbaruiWidget()
end

state:GetAttributeChangedSignal("Jam"):Connect(perbaruiWidget)
state:GetAttributeChangedSignal("Hari"):Connect(perbaruiWidget)
state:GetAttributeChangedSignal("Fase"):Connect(perbaruiWidget)
state:GetAttributeChangedSignal("Cuaca"):Connect(terapkanCuaca)
terapkanCuaca()

-- Partikel selalu di sekitar kamera pemain, termasuk mode melayani FPS.
RunService.RenderStepped:Connect(function()
	if not (hujan.Enabled or angin.Enabled or panas.Enabled) then return end
	local kamera = workspace.CurrentCamera
	if not kamera then return end
	local cf = kamera.CFrame
	if hujan.Enabled then
		partHujan.Position = cf.Position + cf.LookVector * 12 + Vector3.new(0, 16, 0)
	end
	if angin.Enabled then
		partAngin.Position = cf.Position + cf.LookVector * 10 - cf.RightVector * 16 + Vector3.new(0, 3, 0)
	end
	if panas.Enabled then
		partPanas.Position = cf.Position + cf.LookVector * 9 + Vector3.new(0, -2, 0)
	end
end)
