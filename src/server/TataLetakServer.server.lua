--[[
PENEMPATAN: ServerScriptService/TataLetakServer (Script)
Papan nama warung (dekorasi yang menempel di bangunan, bukan tulisan di layar).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local F = require(ReplicatedStorage:WaitForChild("FontWarteg"))

local hex = Color3.fromHex

local function bagian(induk, nama, ukuran, cf, warna, bahan)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = nama, ukuran, cf, warna
	p.Material = bahan or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = induk
	return p
end

-- Titik (0,0,0) = tengah papan; muka papan menghadap +Z.
local function buatPapan()
	local m = Instance.new("Model")
	m.Name = "PapanWarung"
	local papan = bagian(m, "Papan", Vector3.new(9, 2.4, 0.3), CFrame.new(), hex("1F5B3A"), Enum.Material.Wood)
	bagian(m, "Bingkai", Vector3.new(9.3, 2.7, 0.2), CFrame.new(0, 0, -0.06), hex("E3B341"))
	for i = 1, 11 do
		local merah = i % 2 == 1
		bagian(m, "Tenda", Vector3.new(0.88, 0.22, 1.2), CFrame.new(-4.4 + (i - 1) * 0.88, 1.6, 0.35) * CFrame.Angles(math.rad(24), 0, 0),
			merah and hex("D6402F") or hex("FFF1CF"), Enum.Material.Fabric)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face = "Tulisan", Enum.NormalId.Back -- muka +Z
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	gui.LightInfluence, gui.Brightness = 0.35, 1.2
	gui.Parent = papan
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size, l.Position = 1, UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.03, 0.07)
	l.Text, l.FontFace, l.TextColor3, l.TextScaled = "🍜 JURAGAN WARTEG", F.Logo, hex("FFD75A"), true
	l.TextStrokeColor3, l.TextStrokeTransparency = hex("2B1B10"), 0.3
	l.Parent = gui
	m.WorldPivot = CFrame.new()
	return m
end

local papan = buatPapan()
papan:PivotTo(CFrame.new(-21, 8.4, 11))
papan.Parent = workspace
