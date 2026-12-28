-- Alat uji sementara (Play di Studio saja). Jangan dipasang di game yang dirilis.
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera
local R = RS:WaitForChild("MelayaniRemotes")
local gui = Instance.new("ScreenGui") gui.Name = "_Uji" gui.DisplayOrder = 99 gui.ResetOnSpawn = false gui.Parent = player.PlayerGui
local label = Instance.new("TextLabel")
label.Size = UDim2.fromOffset(520, 190) label.Position = UDim2.new(0, 4, 0.5, 0)
label.BackgroundColor3 = Color3.new(0, 0, 0) label.BackgroundTransparency = 0.25 label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 13 label.Font = Enum.Font.Code label.TextXAlignment = Enum.TextXAlignment.Left label.TextYAlignment = Enum.TextYAlignment.Top
label.TextWrapped = true label.Active = false label.Parent = gui

local errs, contoh = 0, ""
game:GetService("LogService").MessageOut:Connect(function(m, t)
	if t == Enum.MessageType.MessageError then errs += 1 contoh = m:sub(1, 120) end
end)

local order, served, picks, aktif, auto = nil, 0, {}, false, true
local bayar = ""
R.Event.OnClientEvent:Connect(function(kind, data)
	if kind == "Service" then aktif = data.Active end
	if kind == "Order" then order = data end
	if kind == "Correct" or kind == "Wrong" then if data and data.Name then table.insert(picks, data.Name) end end
	if kind == "Served" then served += 1 bayar = ("bayar=%s tip=%s pot=%s"):format(data.Payment, data.Tip, data.Potongan) end
end)
UIS.InputBegan:Connect(function(i) if i.KeyCode == Enum.KeyCode.P then auto = not auto picks = {} end end)

local klik, titikTembus = "klik: -", ""
UIS.InputBegan:Connect(function(i, processed)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local nama = {}
	for _, g in player.PlayerGui:GetGuiObjectsAtPosition(i.Position.X, i.Position.Y) do
		if g:IsA("GuiButton") or g.Active then table.insert(nama, g:GetFullName():gsub("^.-PlayerGui%.", "") .. (g.Visible and "" or "(sembunyi)")) end
	end
	klik = ("klik %d,%d proses=%s %s"):format(i.Position.X, i.Position.Y, tostring(processed), table.concat(nama, " ; "):sub(1, 200))
end)
local lihatMeja = false
UIS.InputBegan:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.O then lihatMeja = not lihatMeja end
end)
game:GetService("RunService"):BindToRenderStep("_UjiKamera", Enum.RenderPriority.Camera.Value + 5, function()
	if not lihatMeja then return end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(Vector3.new(1.5, 11, 6), Vector3.new(-8.5, 2, -1))
end)
-- Setelah 45 detik kamera pindah ke meja makan untuk memeriksa pelanggan duduk.
task.delay(45, function() lihatMeja = true end)
local presisi = "presisi: -"
local function cekPresisi()
	local folder = workspace.BakiLauk
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local daftar = {}
	for _, m in folder:GetChildren() do table.insert(daftar, m.Hitbox) end
	params.FilterDescendantsInstances = daftar
	local ok, total, gagal = 0, 0, {}
	for _, h in daftar do
		local y = h.Size.Y / 2
		for _, o in { {0, 0}, {-0.5, 0}, {0.5, 0}, {0, -0.5}, {0, 0.5} } do
			local titik = h.CFrame * Vector3.new(o[1], y, o[2])
			local v = camera:WorldToViewportPoint(titik)
			local ray = camera:ViewportPointToRay(v.X, v.Y)
			local r = workspace:Raycast(ray.Origin, ray.Direction * 80, params)
			total += 1
			if r and r.Instance == h then ok += 1 else table.insert(gagal, h.Parent.Name .. o[1] .. "," .. o[2] .. ">" .. (r and r.Instance.Parent.Name or "-")) end
		end
	end
	presisi = ("presisi %d/%d hitbox=%d %s"):format(ok, total, #daftar, table.concat(gagal, " "):sub(1, 150))
end

-- Pantau NPC: tembus meja, duduk, loncatan, jarak.
local jejakTembus = false
local lalu, loncat, tembus, duduk, maksNpc, dudukMaks = {}, 0, {}, {}, 0, 0
local jumlahDuduk = 0
game:GetService("RunService").RenderStepped:Connect(function()
	local ada, sekarangDuduk = 0, 0
	for _, m in workspace:GetChildren() do
		if m.Name:sub(1, 10) == "Pelanggan_" then
			ada += 1
			local p = m:GetPivot().Position
			local d = m:GetAttribute("Duduk")
			if d then sekarangDuduk += 1 if not duduk[m] then duduk[m] = true jumlahDuduk += 1 end end
			if lalu[m] and (p - lalu[m]).Magnitude > 2.5 then loncat += 1 end
			lalu[m] = p
			local meja = workspace:FindFirstChild("MejaKursi")
			if meja and not d then
				for _, satu in meja:GetChildren() do
					local q = satu.Penghalang.CFrame:PointToObjectSpace(p)
					if math.abs(q.X) < 2.7 and math.abs(q.Z) < 1.4 and not tembus[m] then
						tembus[m] = true
						titikTembus ..= ("[%s %.1f,%.1f %s] "):format(satu.Name, q.X, q.Z, tostring(m:GetAttribute("Pulang")))
						if not jejakTembus then jejakTembus = true titikTembus ..= "\nJALUR " .. (tostring(m:GetAttribute("JalurNPC")):gsub("%%.(%%d)%%d+", ".%%1")) .. "\n" end
					end
				end
			end
		end
	end
	maksNpc = math.max(maksNpc, ada)
	dudukMaks = math.max(dudukMaks, sekarangDuduk)
end)
local fps, frame, t0 = 0, 0, os.clock()
game:GetService("RunService").RenderStepped:Connect(function()
	frame += 1
	if os.clock() - t0 >= 1 then fps = frame / (os.clock() - t0) frame, t0 = 0, os.clock() end
end)

task.spawn(function()
	while task.wait(0.25) do
		local n = 0 for _ in tembus do n += 1 end
		local sv = RS:FindFirstChild("_UjiServer")
		label.Text = table.concat({
			("auto=%s aktif=%s dilayani=%d %s"):format(tostring(auto), tostring(aktif), served, bayar),
			("npc maks=%d pernahDuduk=%d duduk maks=%d tembusMeja=%d loncat=%d"):format(maksNpc, jumlahDuduk, dudukMaks, n, loncat),
			presisi,
			klik, "tembus: " .. titikTembus,
			"ambil(" .. #picks .. "): " .. table.concat(picks, " "),
			("client err=%d fps=%.0f jam=%.1f %s"):format(errs, fps, game.Lighting.ClockTime, contoh),
			sv and sv.Value or "",
		}, "\n")
	end
end)

local char = player.Character or player.CharacterAdded:Wait()
local zona = workspace:WaitForChild("WartegPoints"):WaitForChild("ZoneMelayani")
task.wait(4)
char:PivotTo(CFrame.new(zona.Position + Vector3.new(0, 1, 0)))
for _ = 1, 20 do
	if aktif then break end
	R.RequestStart:FireServer()
	task.wait(1.5)
end
task.wait(3)
cekPresisi()
while task.wait(0.5) do
	local o = order
	if auto and aktif and o and o.Id and o.Items then
		task.wait(1.5)
		for _, item in o.Items do
			if not auto or order == nil or order.Id ~= o.Id then break end
			R.PickItem:FireServer(item, o.Id)
			task.wait(0.6)
		end
		if auto then R.ServeOrder:FireServer(o.Id) task.wait(1) end
	end
end
