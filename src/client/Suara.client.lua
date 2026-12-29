--[[
Suara warung: kasir, piring, sendok, lap, sambutan pelanggan, dan musik pelan.
Hanya di layar pemain; tombol pengeras suara (atau M) mematikan semuanya.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Daftar = require(ReplicatedStorage:WaitForChild("SuaraWarung"))
local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Event = ReplicatedStorage:WaitForChild("MelayaniRemotes"):WaitForChild("Event")
local player = Players.LocalPlayer

local grup = Instance.new("SoundGroup")
grup.Name, grup.Parent = "SuaraWarung", SoundService

local bunyi = {}
for nama, d in Daftar do
	if d.Id ~= "" then
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Volume, s.SoundGroup = nama, d.Id, d.Volume, grup
		s.Parent = SoundService
		bunyi[nama] = s
	end
end
local function main(nama)
	if bunyi[nama] then SoundService:PlayLocalSound(bunyi[nama]) end
end

local bonTerakhir
Event.OnClientEvent:Connect(function(aksi, data)
	if aksi == "Served" then main("Kasir")
	elseif aksi == "Correct" then main("Piring")
	elseif aksi == "Order" and data and data.Id ~= bonTerakhir then
		bonTerakhir = data.Id
		main("Sambutan")
	end
end)

-- Lap: berulang selama tombol "Bersihkan Meja" ditahan.
if bunyi.Lap then bunyi.Lap.Looped = true end
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if prompt.ActionText == "Bersihkan Meja" and bunyi.Lap then bunyi.Lap:Play() end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if prompt.ActionText == "Bersihkan Meja" and bunyi.Lap then bunyi.Lap:Stop() end
end)

-- Sendok: denting sesekali dari posisi pelanggan yang sedang makan.
local function denting()
	for _, model in game:GetService("CollectionService"):GetTagged("PelangganWarteg") do
		if model:IsA("Model") and model:GetAttribute("KlipNPC") == "Makan" and bunyi.Sendok and math.random() < 0.5 then
			local akar = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
			if akar then
				local s = bunyi.Sendok:Clone()
				s.PlaybackSpeed = 0.9 + math.random() * 0.2
				s.RollOffMaxDistance = 35
				s.Parent = akar
				s:Play()
				game:GetService("Debris"):AddItem(s, 3)
			end
		end
	end
end

-- Musik: dari etalase warung, jadi makin jauh makin pelan.
task.spawn(function()
	local musik = bunyi.Musik
	if not musik then return end
	local etalase = workspace:WaitForChild("EtalaseWarteg", 30)
	-- StreamingEnabled: part etalase bisa menyusul setelah modelnya.
	local titik
	for _ = 1, 30 do
		titik = etalase and (etalase:IsA("BasePart") and etalase or etalase:FindFirstChildWhichIsA("BasePart", true))
		if titik then break end
		task.wait(1)
	end
	musik.Looped = true
	musik.RollOffMode = Enum.RollOffMode.Linear
	musik.RollOffMinDistance, musik.RollOffMaxDistance = 12, 70
	musik.Parent = titik or SoundService
	musik:Play()
end)

task.spawn(function()
	while true do
		task.wait(1.6)
		denting()
	end
end)

-- Tombol bisu.
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "SuaraGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.HUD
gui.Parent = player:WaitForChild("PlayerGui")
local tombol = Instance.new("TextButton")
tombol.Name = "TombolSuara"
tombol.AnchorPoint = Vector2.new(0, 1)
tombol.BackgroundColor3, tombol.BorderSizePixel = Color3.fromHex("FFF7E6"), 0
tombol.TextSize, tombol.Text = 22, "🔊"
tombol.Parent = gui
local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 12) c.Parent = tombol
local function letakkan()
	if UserInputService.TouchEnabled then
		local lega = gui.AbsoluteSize.X >= 700
		tombol.Size = UDim2.fromOffset(48, 48)
		tombol.Position = UDim2.new(0, 404, 1, lega and -14 or -138)
	else
		tombol.Size = UDim2.fromOffset(52, 52)
		tombol.Position = UDim2.new(0, 290, 1, -14)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(letakkan)
letakkan()

local bisu = false
local function alih()
	bisu = not bisu
	grup.Volume = bisu and 0 or 1
	tombol.Text = bisu and "🔇" or "🔊"
end
tombol.Activated:Connect(alih)
UserInputService.InputBegan:Connect(function(input, diproses)
	if diproses or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.M then alih() end
end)
player:GetAttributeChangedSignal("SedangMelayani"):Connect(function()
	tombol.Visible = not player:GetAttribute("SedangMelayani")
end)
