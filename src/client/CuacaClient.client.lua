--[[
CuacaClient: widget jam HUD + efek cuaca client-side.
Membaca state otoritatif server dari ReplicatedStorage/CuacaState
(atribut Jam, Cuaca, Fase). Efek dibuat dari kode, tanpa aset baru:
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
local state = ReplicatedStorage:WaitForChild("CuacaState", 15)
if not state then warn("[CuacaClient] CuacaState tidak ditemukan"); return end

-- Widget jam: pill tengah atas, terlihat di HUD normal dan mode melayani,
-- tidak menutupi kartu pesanan (kanan atas) atau saldo (kiri atas).
local gui = Instance.new("ScreenGui")
gui.Name = "CuacaGui"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD
gui.Parent = player:WaitForChild("PlayerGui")

-- Di bawah pill reputasi HUD normal; di mode melayani area tengah atas kosong.
local pill = Tema.Kartu(gui, "JamCuaca", UDim2.fromOffset(196, 46), UDim2.new(0.5, 0, 0, 76), false)
pill.AnchorPoint = Vector2.new(0.5, 0)
Tema.Sudut(pill, Tema.Radius.Pil)
local teksJam = Tema.Label(pill, "Jam", "--:--", UDim2.new(0, 86, 1, 0), UDim2.fromOffset(14, 0), 22, true)
teksJam.TextXAlignment = Enum.TextXAlignment.Left
local teksCuaca = Tema.Label(pill, "Cuaca", "", UDim2.new(1, -104, 1, 0), UDim2.fromOffset(96, 0), 15, true)
teksCuaca.TextXAlignment = Enum.TextXAlignment.Left
teksCuaca.TextColor3 = C.Sekunder

local IKON = {Cerah = "☀", Panas = "🌡", Berawan = "☁", Hujan = "🌧", Berangin = "💨"}

local function perbaruiWidget()
	local jam = state:GetAttribute("Jam") or 7
	local cuaca = state:GetAttribute("Cuaca") or "Cerah"
	local fase = state:GetAttribute("Fase") or "Pagi"
	local jamBulat = math.floor(jam)
	local menit = math.floor((jam - jamBulat) * 60)
	teksJam.Text = string.format("%02d:%02d", jamBulat, menit)
	local ikon = fase == "Malam" and "🌙" or (IKON[cuaca] or "☀")
	teksCuaca.Text = string.format("%s %s • %s", ikon, fase, cuaca)
end

local function sesuaikanUkuran()
	local lebar = gui.AbsoluteSize.X
	local kompak = lebar > 0 and lebar < 700
	pill.Size = UDim2.fromOffset(kompak and 168 or 196, kompak and 40 or 46)
	pill.Position = UDim2.new(0.5, 0, 0, kompak and 64 or 76)
	teksJam.TextSize = kompak and 19 or 22
	teksCuaca.TextSize = kompak and 13 or 15
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikanUkuran)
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
