--[[
Petunjuk hari pertama: satu langkah singkat di atas layar dan panah ke tujuannya.
Langkah: buka warung, layani, bersihkan meja, pesan stok, masak. Bisa dilewati.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local Tema = require(ReplicatedStorage:WaitForChild("TemaWarteg"))
local Remotes = ReplicatedStorage:WaitForChild("MelayaniRemotes")
local Status = Remotes:WaitForChild("Tutorial")
local Event = Remotes:WaitForChild("Event")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local sudah
for _ = 1, 30 do
	local ok, jawab = pcall(function() return Status:InvokeServer() end)
	if ok then sudah = jawab end
	if sudah ~= nil then break end
	task.wait(1)
end
if sudah ~= false then return end

local TINTA, GADING, KUNING = Color3.fromHex("17231C"), Color3.fromHex("FFF7E6"), Color3.fromHex("FFC928")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "TutorialGui", false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = Tema.Lapisan.Toast
gui.Parent = playerGui

local function sudut(o) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 12) c.Parent = o end
local kartu = Instance.new("Frame")
kartu.Name = "Petunjuk"
kartu.AnchorPoint, kartu.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.14, 0)
kartu.Size = UDim2.fromOffset(330, 84)
kartu.BackgroundColor3, kartu.BorderSizePixel = GADING, 0
kartu.Parent = gui
sudut(kartu)
local isi = Instance.new("TextLabel")
isi.BackgroundTransparency, isi.Position, isi.Size = 1, UDim2.fromOffset(12, 4), UDim2.new(1, -108, 1, -8)
isi.FontFace, isi.TextSize, isi.TextColor3 = Tema.Font.Tebal, 16, TINTA
isi.TextWrapped, isi.TextXAlignment = true, Enum.TextXAlignment.Left
isi.Parent = kartu
local lewati = Instance.new("TextButton")
lewati.AnchorPoint, lewati.Position = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0)
lewati.Size = UDim2.fromOffset(84, 44)
lewati.BackgroundColor3, lewati.BorderSizePixel = KUNING, 0
lewati.FontFace, lewati.TextSize, lewati.TextColor3 = Tema.Font.EkstraTebal, 16, TINTA
lewati.Text = "Lewati"
lewati.Parent = kartu
sudut(lewati)

-- Panah di layar (untuk tombol) dan di dunia (untuk tempat).
local panahLayar = Instance.new("TextLabel")
panahLayar.BackgroundTransparency, panahLayar.Size = 1, UDim2.fromOffset(60, 56)
panahLayar.AnchorPoint = Vector2.new(0.5, 1)
panahLayar.Text, panahLayar.TextSize, panahLayar.TextColor3 = "▼", 48, KUNING
panahLayar.TextStrokeTransparency, panahLayar.Visible = 0, false
panahLayar.Parent = gui
local papan = Instance.new("BillboardGui")
papan.Name, papan.Size = "PanahTutorial", UDim2.fromOffset(60, 60)
papan.AlwaysOnTop, papan.LightInfluence = true, 0
papan.Parent = gui
local panahDunia = panahLayar:Clone()
panahDunia.AnchorPoint, panahDunia.Position = Vector2.zero, UDim2.new()
panahDunia.Size, panahDunia.Visible = UDim2.fromScale(1, 1), true
panahDunia.Parent = papan

local dilayani, meja = false, false
Event.OnClientEvent:Connect(function(aksi) if aksi == "Served" then dilayani = true end end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.ActionText == "Bersihkan Meja" then meja = true end
end)

local pesan, masak = false, false
local Pasok = ReplicatedStorage:WaitForChild("PasokRemotes"):WaitForChild("Aksi")

local function prompt(aksi)
	for _, o in workspace:GetDescendants() do
		if o:IsA("ProximityPrompt") and o.ActionText == aksi and o.Enabled then return o.Parent end
	end
end
local function tombolGui(namaGui, awalan)
	local layar = playerGui:FindFirstChild(namaGui)
	for _, o in layar and layar:GetDescendants() or {} do
		if o:IsA("TextButton") and string.find(o.Text, awalan, 1, true) then
			local a = o
			while a and a ~= layar do
				if a:IsA("GuiObject") and not a.Visible then return nil end
				a = a.Parent
			end
			return o
		end
	end
end

local LANGKAH = {
	{
		Teks = function() return Lighting.ClockTime < 9 and "Warung buka mulai jam 09.00. Tunggu sebentar."
			or "Tekan BUKA WARUNG." end,
		Selesai = function() return Lighting:GetAttribute("FaseWarung") == "Buka" end,
		Tombol = function() return tombolGui("HariGui", "BUKA WARUNG") end,
	},
	{
		Teks = function() return "Ke etalase, tekan E (Mulai Melayani). Klik lauk sesuai bon, lalu SAJIKAN." end,
		Selesai = function() return dilayani end,
		Tempat = function() return not player:GetAttribute("SedangMelayani") and prompt("Mulai Melayani") or nil end,
	},
	{
		Teks = function() return "Selesai pelanggan makan, datangi meja kotor dan tahan E untuk membersihkan." end,
		Selesai = function() return meja end,
		Tempat = function() return prompt("Bersihkan Meja") end,
	},
	{
		Teks = function() return "Lauk habis? Tekan 📱 Stok (B), pilih bahan, lalu bayar." end,
		Selesai = function() return pesan end,
		Tombol = function() return tombolGui("PasokGui", "Stok") end,
	},
	{
		Teks = function() return "Terima bahan dari kurir (R), masak di kompor (G), angkat sebelum gosong." end,
		Selesai = function() return masak end,
		Tempat = function() return prompt("Terima Barang") or prompt("Masak") end,
	},
}

local nomor, tujuan, berjalan = 1, nil, true
local function tutup()
	berjalan = false
	gui:Destroy()
	pcall(function() Status:InvokeServer("selesai") end)
end
lewati.Activated:Connect(tutup)

RunService.RenderStepped:Connect(function()
	if not berjalan then return end
	local lompat = math.abs(math.sin(os.clock() * 4)) * 10
	panahLayar.Visible = false
	local langkah = LANGKAH[nomor]
	local b = langkah.Tombol and langkah.Tombol()
	if b then
		-- Posisi dihitung relatif terhadap bingkai gui ini.
		local pos = b.AbsolutePosition - gui.AbsolutePosition
		panahLayar.Visible = true
		panahLayar.Position = UDim2.fromOffset(pos.X + b.AbsoluteSize.X / 2, pos.Y - lompat)
	end
	papan.Enabled = tujuan ~= nil and tujuan.Parent ~= nil
	papan.Adornee = tujuan
	papan.StudsOffsetWorldSpace = Vector3.new(0, 2.6 + lompat / 20, 0)
end)

local detik = 0
while berjalan do
	local langkah = LANGKAH[nomor]
	if nomor >= 4 and detik % 3 == 0 and not pesan then
		local oke, keadaan = pcall(function() return Pasok:InvokeServer("keadaan") end)
		if oke and keadaan and #keadaan.Pesanan > 0 then pesan = true end
	end
	local oke, tungku = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("Dapur") or "[]")
	if oke and #tungku > 0 then masak = true end
	if not berjalan then break end
	if langkah.Selesai() then
		nomor += 1
		if not LANGKAH[nomor] then
			isi.Text = "Sip, kamu sudah siap jadi juragan warteg!"
			lewati.Visible, tujuan = false, nil
			task.wait(4)
			tutup()
			break
		end
	else
		isi.Text = nomor .. "/" .. #LANGKAH .. "  " .. langkah.Teks()
		tujuan = langkah.Tempat and langkah.Tempat() or nil
		if tujuan and not (tujuan:IsA("BasePart") or tujuan:IsA("Attachment")) then tujuan = nil end
	end
	detik += 1
	task.wait(1)
end
