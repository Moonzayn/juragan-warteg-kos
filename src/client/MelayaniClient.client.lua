--[[
PENEMPATAN:
Simpan file ini sebagai StarterPlayer/StarterPlayerScripts/MelayaniClient.client.lua.
GUI, crosshair, highlight, kamera FPS, input mouse, input sentuh, dan panel stok dibuat otomatis.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("MelayaniRemotes", 15)
if not remotes then warn("[MelayaniClient] MelayaniRemotes tidak ditemukan"); return end
local RequestStart = remotes:WaitForChild("RequestStart", 15)
local RequestExit = remotes:WaitForChild("RequestExit", 15)
local PickItem = remotes:WaitForChild("PickItem", 15)
local ServeOrder = remotes:WaitForChild("ServeOrder", 15)
local BuyStock = remotes:WaitForChild("BuyStock", 15)
local Event = remotes:WaitForChild("Event", 15)
local GetInitialState = remotes:WaitForChild("GetInitialState", 15)

local initial
for _ = 1, 10 do
	initial = GetInitialState:InvokeServer()
	if initial then break end
	task.wait(1.2)
end
if not initial then warn("[MelayaniClient] Gagal ambil state awal"); return end
local menu = initial.Menu
local stocks = initial.Stock
local restockAmount = initial.RestockAmount
local active = false
local cameraOrigin = initial.Camera
local yaw, pitch = 0, 0
local hoveredItem = nil
local hoveredPart = nil
local currentOrder = nil
local draggingTouch = false
local touchMoved = false
local lastTouchPosition = nil
local lastZoneRequest = 0
local suppressAutoStart = false
local shopOpen = false
local savedCameraType
local savedCameraSubject
local savedMouseBehavior
local savedMouseIcon

local gui = Instance.new("ScreenGui")
gui.Name = "MelayaniGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(object, radius)
	local value = Instance.new("UICorner")
	value.CornerRadius = UDim.new(0, radius or 12)
	value.Parent = object
end

local function stroke(object, color, thickness)
	local value = Instance.new("UIStroke")
	value.Color = color or Color3.new(1, 1, 1)
	value.Thickness = thickness or 2
	value.Transparency = 0.25
	value.Parent = object
end

local function label(parent, size, position, text, textSize)
	local object = Instance.new("TextLabel")
	object.Size = size
	object.Position = position
	object.BackgroundTransparency = 1
	object.Text = text or ""
	object.TextColor3 = Color3.new(1, 1, 1)
	object.Font = Enum.Font.GothamBold
	object.TextSize = textSize or 18
	object.TextWrapped = true
	object.Parent = parent
	return object
end

local function button(parent, size, position, text, color)
	local object = Instance.new("TextButton")
	object.Size = size
	object.Position = position
	object.BackgroundColor3 = color or Color3.fromRGB(40, 130, 65)
	object.AutoButtonColor = true
	object.Text = text
	object.TextColor3 = Color3.new(1, 1, 1)
	object.Font = Enum.Font.GothamBlack
	object.TextSize = 19
	object.TextWrapped = true
	object.Parent = parent
	corner(object, 14)
	stroke(object)
	return object
end

local startButton = button(gui, UDim2.fromOffset(230, 62), UDim2.new(0.5, -115, 1, -82), "MULAI MELAYANI", Color3.fromRGB(40, 125, 68))
local exitButton = button(gui, UDim2.fromOffset(145, 58), UDim2.new(1, -165, 0, 20), "KELUAR", Color3.fromRGB(165, 48, 42))
exitButton.Visible = false
local serveButton = button(gui, UDim2.fromOffset(220, 72), UDim2.new(0.5, -110, 1, -92), "SAJIKAN", Color3.fromRGB(85, 85, 85))
serveButton.Visible = false
serveButton.Active = false

local shopToggle = button(gui, UDim2.fromOffset(150, 54), UDim2.fromOffset(18, 20), "BELI STOK (B)", Color3.fromRGB(42, 90, 155))
shopToggle.Visible = false
local shopFrame = Instance.new("Frame")
shopFrame.Size = UDim2.new(0, 350, 0.72, 0)
shopFrame.Position = UDim2.fromOffset(18, 84)
shopFrame.BackgroundColor3 = Color3.fromRGB(22, 25, 30)
shopFrame.BackgroundTransparency = 0.08
shopFrame.Visible = false
shopFrame.Parent = gui
corner(shopFrame, 16)
stroke(shopFrame)
label(shopFrame, UDim2.new(1, -60, 0, 50), UDim2.fromOffset(16, 0), "BELANJA STOK", 22).TextXAlignment = Enum.TextXAlignment.Left
local closeShop = button(shopFrame, UDim2.fromOffset(44, 40), UDim2.new(1, -52, 0, 6), "×", Color3.fromRGB(150, 45, 45))
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 1, -58)
scroll.Position = UDim2.fromOffset(8, 52)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 7
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = shopFrame
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.Parent = scroll

local orderFrame = Instance.new("Frame")
orderFrame.Size = UDim2.fromOffset(330, 210)
orderFrame.Position = UDim2.new(1, -350, 0, 92)
orderFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
orderFrame.BackgroundTransparency = 0.12
orderFrame.Visible = false
orderFrame.Parent = gui
corner(orderFrame, 16)
stroke(orderFrame)
local orderTitle = label(orderFrame, UDim2.new(1, -20, 0, 38), UDim2.fromOffset(10, 5), "PESANAN PELANGGAN", 20)
local orderText = label(orderFrame, UDim2.new(1, -24, 1, -60), UDim2.fromOffset(12, 47), "", 17)
orderText.TextXAlignment = Enum.TextXAlignment.Left
orderText.TextYAlignment = Enum.TextYAlignment.Top

local crosshair = Instance.new("Frame")
crosshair.Name = "Crosshair"
crosshair.Size = UDim2.fromOffset(6, 6)
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.BackgroundColor3 = Color3.new(1, 1, 1)
crosshair.BorderSizePixel = 0
crosshair.Visible = false
crosshair.Parent = gui
corner(crosshair, 6)
local crossStroke = Instance.new("UIStroke")
crossStroke.Color = Color3.new(0, 0, 0)
crossStroke.Thickness = 2
crossStroke.Parent = crosshair

local targetName = label(gui, UDim2.fromOffset(270, 40), UDim2.new(0.5, -135, 0.5, 18), "", 19)
targetName.TextColor3 = Color3.fromRGB(255, 235, 120)
targetName.Visible = false

local notification = label(gui, UDim2.fromOffset(500, 58), UDim2.new(0.5, -250, 0, 25), "", 20)
notification.BackgroundTransparency = 0.12
notification.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
notification.Visible = false
corner(notification, 14)
stroke(notification)

local patienceBack = Instance.new("Frame")
patienceBack.Size = UDim2.fromOffset(300, 18)
patienceBack.Position = UDim2.new(1, -335, 0, 310)
patienceBack.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
patienceBack.Visible = false
patienceBack.Parent = gui
corner(patienceBack, 8)
local patienceFill = Instance.new("Frame")
patienceFill.Size = UDim2.fromScale(1, 1)
patienceFill.BackgroundColor3 = Color3.fromRGB(65, 190, 80)
patienceFill.BorderSizePixel = 0
patienceFill.Parent = patienceBack
corner(patienceFill, 8)

local highlight = Instance.new("Highlight")
highlight.Name = "SorotBaki"
highlight.FillColor = Color3.fromRGB(255, 210, 65)
highlight.FillTransparency = 0.55
highlight.OutlineColor = Color3.new(1, 1, 1)
highlight.OutlineTransparency = 0
highlight.Enabled = false
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
highlight.Parent = workspace

local wrongSound = Instance.new("Sound")
wrongSound.SoundId = "rbxasset://sounds/uuhhh.mp3"
wrongSound.Volume = 0.7
wrongSound.Parent = SoundService
local correctSound = Instance.new("Sound")
correctSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
correctSound.Volume = 0.55
correctSound.Parent = SoundService

local stockRows = {}
local sortedNames = {}
for name in pairs(menu) do table.insert(sortedNames, name) end
table.sort(sortedNames, function(a, b)
	if menu[a].Level == menu[b].Level then return a < b end
	return menu[a].Level < menu[b].Level
end)

for _, name in ipairs(sortedNames) do
	local info = menu[name]
	local row = Instance.new("Frame")
	row.Name = name
	row.Size = UDim2.new(1, -10, 0, 68)
	row.BackgroundColor3 = Color3.fromRGB(43, 47, 54)
	row.Parent = scroll
	corner(row, 10)
	local text = label(row, UDim2.new(1, -125, 1, 0), UDim2.fromOffset(10, 0), "", 15)
	text.TextXAlignment = Enum.TextXAlignment.Left
	local buy = button(row, UDim2.fromOffset(112, 48), UDim2.new(1, -120, 0.5, -24), "BELI", Color3.fromRGB(42, 130, 70))
	stockRows[name] = {Text = text, Buy = buy, Info = info}
	buy.Activated:Connect(function()
		BuyStock:FireServer(name)
	end)
end

local function getLevel()
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Level")
	return value and value.Value or initial.Level or 1
end

local function refreshShop()
	local level = getLevel()
	for name, row in pairs(stockRows) do
		local unlocked = level >= row.Info.Level
		row.Text.Text = string.format("%s %s\nStok: %d  •  +%d / Rp%d", row.Info.Ikon, name, stocks[name] or 0, restockAmount, row.Info.HargaBeliStok)
		row.Text.TextColor3 = unlocked and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 160)
		row.Buy.Text = unlocked and "BELI" or ("LEVEL " .. row.Info.Level)
		row.Buy.Active = unlocked
		row.Buy.AutoButtonColor = unlocked
		row.Buy.BackgroundColor3 = unlocked and Color3.fromRGB(42, 130, 70) or Color3.fromRGB(75, 75, 75)
	end
end
refreshShop()

local leaderstats = player:WaitForChild("leaderstats", 15)
local levelValue = leaderstats and leaderstats:WaitForChild("Level", 15)
if levelValue then levelValue.Changed:Connect(refreshShop) end

local notificationToken = 0
local function showNotification(text, kind)
	notificationToken += 1
	local token = notificationToken
	notification.Text = text
	notification.TextColor3 = Color3.new(1, 1, 1)
	notification.BackgroundColor3 = kind == "Error" and Color3.fromRGB(145, 42, 42)
		or kind == "Success" and Color3.fromRGB(35, 125, 63)
		or Color3.fromRGB(40, 65, 110)
	notification.Visible = true
	notification.Position = UDim2.new(0.5, -250, 0, -70)
	TweenService:Create(notification, TweenInfo.new(0.25), {Position = UDim2.new(0.5, -250, 0, 25)}):Play()
	task.delay(2.6, function()
		if token == notificationToken then notification.Visible = false end
	end)
end

local function updateOrder(data)
	currentOrder = data
	if not data then
		orderFrame.Visible = false
		patienceBack.Visible = false
		serveButton.Active = false
		serveButton.BackgroundColor3 = Color3.fromRGB(85, 85, 85)
		serveButton.Text = "MENUNGGU PELANGGAN..."
		return
	end
	orderFrame.Visible = active
	patienceBack.Visible = active
	local lines = {}
	for _, name in ipairs(data.Items) do
		local checked = data.Taken[name] == true
		table.insert(lines, string.format("%s  %s %s", checked and "✓" or "○", menu[name].Ikon, name))
	end
	orderText.Text = table.concat(lines, "\n")
	serveButton.Active = data.Complete == true
	serveButton.AutoButtonColor = data.Complete == true
	serveButton.BackgroundColor3 = data.Complete and Color3.fromRGB(35, 165, 72) or Color3.fromRGB(85, 85, 85)
	serveButton.Text = data.Complete and "SAJIKAN!" or "LENGKAPI PESANAN"
end

local function setShopOpen(open)
	shopOpen = open and active
	shopFrame.Visible = shopOpen
	if active then
		-- Panel toko butuh kursor bebas di desktop.
		UserInputService.MouseBehavior = shopOpen and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = shopOpen
	end
end

local function setActive(value, suppliedCamera)
	if active == value then
		if suppliedCamera then cameraOrigin = suppliedCamera end
		return
	end
	active = value
	if suppliedCamera then cameraOrigin = suppliedCamera end
	startButton.Visible = not value
	exitButton.Visible = value
	serveButton.Visible = value
	shopToggle.Visible = value
	crosshair.Visible = value
	targetName.Visible = value
	orderFrame.Visible = value and currentOrder ~= nil
	patienceBack.Visible = value and currentOrder ~= nil
	if value then
		savedCameraType = camera.CameraType
		savedCameraSubject = camera.CameraSubject
		savedMouseBehavior = UserInputService.MouseBehavior
		savedMouseIcon = UserInputService.MouseIconEnabled
		camera.CameraType = Enum.CameraType.Scriptable
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		yaw, pitch = 0, 0
	else
		setShopOpen(false)
		highlight.Enabled = false
		hoveredItem = nil
		camera.CameraType = savedCameraType or Enum.CameraType.Custom
		camera.CameraSubject = savedCameraSubject or (player.Character and player.Character:FindFirstChildOfClass("Humanoid"))
		UserInputService.MouseBehavior = savedMouseBehavior or Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = savedMouseIcon ~= false
	end
end

local function raycastTarget()
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = player.Character and {player.Character} or {}
	params.IgnoreWater = true
	local result = workspace:Raycast(ray.Origin, ray.Direction * 80, params)
	local part = result and result.Instance
	local itemName = part and part:GetAttribute("ServingItem")
	if type(itemName) == "string" and menu[itemName] then
		hoveredItem = itemName
		hoveredPart = part
		highlight.Adornee = part:FindFirstAncestorOfClass("Model") or part
		highlight.FillColor = (stocks[itemName] or 0) > 0 and Color3.fromRGB(255, 210, 65) or Color3.fromRGB(220, 45, 45)
		highlight.Enabled = true
		targetName.Text = string.format("%s %s • Stok %d", menu[itemName].Ikon, itemName, stocks[itemName] or 0)
	else
		hoveredItem = nil
		hoveredPart = nil
		highlight.Enabled = false
		targetName.Text = ""
	end
end

local function pickHovered()
	if active and hoveredItem and (stocks[hoveredItem] or 0) > 0 then
		if currentOrder then PickItem:FireServer(hoveredItem, currentOrder.Id) end
	end
end

local function rotateCamera(delta)
	yaw = math.clamp(yaw - delta.X * 0.0028, math.rad(-55), math.rad(55))
	pitch = math.clamp(pitch - delta.Y * 0.0028, math.rad(-32), math.rad(30))
end

UserInputService.InputChanged:Connect(function(input)
	if not active then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		rotateCamera(input.Delta)
	elseif input.UserInputType == Enum.UserInputType.Touch and draggingTouch and lastTouchPosition then
		local delta = input.Position - lastTouchPosition
		if delta.Magnitude > 3 then touchMoved = true end
		rotateCamera(delta)
		lastTouchPosition = input.Position
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not active or processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if not shopOpen then pickHovered() end
	elseif input.UserInputType == Enum.UserInputType.Touch then
		draggingTouch = true
		touchMoved = false
		lastTouchPosition = input.Position
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if not active or processed or shopOpen then return end
	if input.UserInputType == Enum.UserInputType.Touch then
		if not touchMoved then pickHovered() end
		draggingTouch = false
		lastTouchPosition = nil
	end
end)

ContextActionService:BindAction("SajikanPesanan", function(_, state)
	if state == Enum.UserInputState.Begin and active and currentOrder and currentOrder.Complete then
		ServeOrder:FireServer(currentOrder.Id)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.F)

ContextActionService:BindAction("KeluarMelayani", function(_, state)
	if not active then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then
		suppressAutoStart = true
		RequestExit:FireServer()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.Q, Enum.KeyCode.Escape)

ContextActionService:BindAction("BukaTokoStok", function(_, state)
	if not active then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then setShopOpen(not shopOpen) end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.B)

startButton.Activated:Connect(function() RequestStart:FireServer() end)
exitButton.Activated:Connect(function() suppressAutoStart = true; RequestExit:FireServer() end)
serveButton.Activated:Connect(function()
	if currentOrder and currentOrder.Complete then ServeOrder:FireServer(currentOrder.Id) end
end)
shopToggle.Activated:Connect(function() setShopOpen(not shopOpen) end)
closeShop.Activated:Connect(function() setShopOpen(false) end)

local function findItemObject(name)
	local folder = workspace:FindFirstChild("BakiLauk")
	return folder and folder:FindFirstChild(name, true)
end

local function cloneForVisual(source)
	if source:IsA("BasePart") then
		local clone = source:Clone()
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone.CanQuery = false
		for _, child in ipairs(clone:GetChildren()) do
			if child:IsA("BillboardGui") or child:IsA("SurfaceGui") then child:Destroy() end
		end
		return clone
	elseif source:IsA("Model") then
		local clone = source:Clone()
		for _, descendant in ipairs(clone:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
			elseif descendant:IsA("BillboardGui") or descendant:IsA("SurfaceGui") then
				descendant:Destroy()
			end
		end
		return clone
	end
end

local function tweenObject(object, targetPosition, duration)
	local startCFrame = object:IsA("Model") and object:GetPivot() or object.CFrame
	local finish = CFrame.new(targetPosition) * startCFrame.Rotation
	local value = Instance.new("CFrameValue")
	value.Value = startCFrame
	local connection = value:GetPropertyChangedSignal("Value"):Connect(function()
		if not object.Parent then return end
		if object:IsA("Model") then object:PivotTo(value.Value) else object.CFrame = value.Value end
	end)
	local tween = TweenService:Create(value, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = finish})
	tween:Play()
	tween.Completed:Connect(function()
		connection:Disconnect()
		value:Destroy()
		if object.Parent then object:Destroy() end
	end)
end

local function flyFood(name)
	local source = findItemObject(name)
	local plate = workspace:FindFirstChild("PiringSaji")
	if not source or not plate then return end
	local clone = cloneForVisual(source)
	if not clone then return end
	clone.Parent = workspace
	if clone:IsA("Model") then clone:PivotTo(source:IsA("Model") and source:GetPivot() or source.CFrame)
	else clone.CFrame = source:IsA("Model") and source:GetPivot() or source.CFrame end
	local target = plate:IsA("Model") and plate:GetPivot().Position or plate.Position
	tweenObject(clone, target + Vector3.new(0, 1, 0), 0.45)
end

local function servePlateVisual(position)
	local plate = workspace:FindFirstChild("PiringSaji")
	if not plate then return end
	local clone = cloneForVisual(plate)
	if not clone then return end
	clone.Parent = workspace
	if clone:IsA("Model") then clone:PivotTo(plate:IsA("Model") and plate:GetPivot() or plate.CFrame)
	else clone.CFrame = plate:IsA("Model") and plate:GetPivot() or plate.CFrame end
	tweenObject(clone, position + Vector3.new(0, 2.2, 0), 0.6)
end

Event.OnClientEvent:Connect(function(action, data)
	if action == "Service" then
		setActive(data.Active, data.Camera)
	elseif action == "Order" then
		updateOrder(data)
	elseif action == "Stock" then
		stocks[data.Name] = data.Amount
		refreshShop()
	elseif action == "FullStock" then
		stocks = data
		refreshShop()
	elseif action == "Notify" then
		showNotification(data.Text, data.Kind)
	elseif action == "Correct" then
		correctSound:Play()
		flyFood(data.Name)
	elseif action == "Wrong" then
		wrongSound:Play()
		showNotification(data.Text, "Error")
	elseif action == "Served" then
		servePlateVisual(data.CustomerPosition)
		showNotification(string.format("Rp%d + tip Rp%d • +%d XP", data.Subtotal, data.Tip, data.XP), "Success")
	end
end)

RunService:BindToRenderStep("MelayaniCamera", Enum.RenderPriority.Camera.Value + 1, function()
	if active then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cameraOrigin * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		raycastTarget()
		if currentOrder then
			local elapsed = workspace:GetServerTimeNow() - (currentOrder.FrontSinceServerTime or workspace:GetServerTimeNow())
			local ratio = math.clamp(1 - elapsed / currentOrder.Patience, 0, 1)
			patienceFill.Size = UDim2.fromScale(ratio, 1)
			patienceFill.BackgroundColor3 = ratio > 0.55 and Color3.fromRGB(55, 190, 75)
				or ratio > 0.25 and Color3.fromRGB(230, 165, 40)
				or Color3.fromRGB(210, 45, 45)
		end
	else
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and initial.ZonePosition then
			local localPosition = CFrame.new(initial.ZonePosition):PointToObjectSpace(root.Position)
			local half = initial.ZoneSize * 0.5
			local inside = math.abs(localPosition.X) <= half.X and math.abs(localPosition.Y) <= half.Y and math.abs(localPosition.Z) <= half.Z
			if not inside then suppressAutoStart = false end
			if inside and not suppressAutoStart and os.clock() - lastZoneRequest > 3 then
				lastZoneRequest = os.clock()
				RequestStart:FireServer()
			end
		end
	end
end)

player.CharacterAdded:Connect(function()
	if active then RequestExit:FireServer() end
	setActive(false)
end)

if initial.Active then setActive(true, initial.Camera) end
