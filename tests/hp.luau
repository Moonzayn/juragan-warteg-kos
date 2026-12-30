-- Uji asap HUD handphone: HudHandphone + PasokHP di atas GUI tiruan.
-- Jalankan lewat tests/hp.py. Menangkap galat skrip, bukan tampilan.
local antrean = {}
local warn = print
local task = {
	defer = function(f, ...) table.insert(antrean, table.pack(f, ...)) end,
	spawn = function(f, ...)
		local co = coroutine.create(f)
		local ok, e = coroutine.resume(co, ...)
		if not ok then error(e) end
	end,
	delay = function() end,
	wait = function() coroutine.yield() end,
}
local function alirkan()
	while #antrean > 0 do
		local t = table.remove(antrean, 1)
		local co = coroutine.create(t[1])
		local ok, e = coroutine.resume(co, table.unpack(t, 2, t.n))
		if not ok then error(e .. "\n" .. debug.traceback(co)) end
	end
end
local function sinyal()
	local s = {pendengar = {}}
	function s:Connect(f) table.insert(self.pendengar, f) return {Disconnect = function() end} end
	function s:Fire(...)
		for _, f in table.clone(self.pendengar) do
			local ok, e = coroutine.resume(coroutine.create(f), ...)
			if not ok then error(e) end
		end
	end
	function s:Wait() end
	return s
end
local Vector2 = {new = function(x, y) return {X = x or 0, Y = y or 0} end}
Vector2.zero = Vector2.new()
local Vector3 = {new = function(x, y, z) return {X = x or 0, Y = y or 0, Z = z or 0} end}
local UDim = {new = function(s, o) return {Scale = s, Offset = o} end}
local UDim2 = {}
function UDim2.new(a, b, c, d) return {X = UDim.new(a or 0, b or 0), Y = UDim.new(c or 0, d or 0)} end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end
local Color3 = {fromHex = function(h) return {hex = h} end, fromRGB = function() return {} end}
local Rect = {new = function(...) return {...} end}
local Font = {new = function(...) return {...} end, fromEnum = function() return {Family = "x"} end}
local ColorSequence, ColorSequenceKeypoint = {new = function() return {} end}, {new = function() return {} end}
local TweenInfo = {new = function() return {} end}
local function enum(nama)
	return setmetatable({nama = nama}, {__index = function(t, k)
		local v = enum(nama .. "." .. k)
		rawset(t, k, v)
		return v
	end})
end
local Enum = enum("Enum")

local GUI = {Frame=true, TextLabel=true, TextButton=true, TextBox=true, ScrollingFrame=true, ImageLabel=true}
local PERISTIWA = {Activated=true, FocusLost=true, Event=true, OnClientEvent=true, InputBegan=true, CharacterRemoving=true, Heartbeat=true}
local BAWAAN = {Visible=true, Active=true, Text="", IsLoaded=false, AbsoluteSize=Vector2.new(), CanvasPosition=Vector2.new(),
	AbsoluteCanvasSize=Vector2.new(), AbsoluteWindowSize=Vector2.new(), ZIndex=1}
local Instance = {}
function Instance.new(kelas)
	local p = {ClassName = kelas, Name = kelas}
	local anak, sinyalProp, atribut = {}, {}, {}
	local o = {}
	local metode = {
		IsA = function(_, k) return k == kelas or (k == "GuiObject" and GUI[kelas] == true) end,
		GetChildren = function() return table.clone(anak) end,
		GetDescendants = function()
			local h = {}
			for _, a in anak do
				table.insert(h, a)
				for _, c in a:GetDescendants() do table.insert(h, c) end
			end
			return h
		end,
		FindFirstChild = function(_, n, dalam)
			for _, a in anak do if a.Name == n then return a end end
			if dalam then for _, a in anak do local c = a:FindFirstChild(n, true) if c then return c end end end
			return nil
		end,
		FindFirstChildOfClass = function(_, k) for _, a in anak do if a.ClassName == k then return a end end return nil end,
		Destroy = function() o.Parent = nil for _, a in table.clone(anak) do a:Destroy() end end,
		GetPropertyChangedSignal = function(_, n) sinyalProp[n] = sinyalProp[n] or sinyal() return sinyalProp[n] end,
		GetAttribute = function(_, n) return atribut[n] end,
		Fire = kelas == "BindableEvent" and function(_, ...) o.Event:Fire(...) end or nil,
		SetAttribute = function(_, n, v)
			atribut[n] = v
			if sinyalProp["@" .. n] then sinyalProp["@" .. n]:Fire() end
		end,
		GetAttributeChangedSignal = function(_, n) sinyalProp["@" .. n] = sinyalProp["@" .. n] or sinyal() return sinyalProp["@" .. n] end,
		IsFocused = function() return false end,
		ReleaseFocus = function() end,
		Play = function() end,
		InvokeServer = function(_, ...) return p.OnInvoke(...) end,
		GenerateGUID = function() return "tx-uji" end,
		_anak = anak,
	}
	setmetatable(o, {
		__index = function(_, k)
			if metode[k] then return metode[k] end
			if p[k] ~= nil then return p[k] end
			if PERISTIWA[k] then p[k] = sinyal() return p[k] end
			local a = metode.FindFirstChild(o, k)
			if a then return a end
			return BAWAAN[k]
		end,
		__newindex = function(_, k, v)
			if k == "Parent" then
				if p.Parent then
					local daftar = p.Parent._anak
					local i = table.find(daftar, o)
					if i then table.remove(daftar, i) end
				end
				p.Parent = v
				if v then table.insert(v._anak, o) end
				return
			end
			p[k] = v
			if sinyalProp[k] then sinyalProp[k]:Fire() end
		end,
	})
	return o
end

local Layanan = {}
local function layanan(n)
	if not Layanan[n] then
		Layanan[n] = Instance.new(n)
		Layanan[n].Name = n
	end
	return Layanan[n]
end
local game = {GetService = function(_, n) return layanan(n) end}
local workspace = {GetServerTimeNow = function() return 1.8e9 end}
local RS = layanan("ReplicatedStorage")
rawset(RS, "WaitForChild", nil)
local function anakBaru(induk, kelas, nama) local o = Instance.new(kelas) o.Name = nama o.Parent = induk return o end
local pemain = anakBaru(layanan("Players"), "Player", "Juragan")
layanan("Players").LocalPlayer = pemain
local playerGui = anakBaru(pemain, "PlayerGui", "PlayerGui")
local stats = anakBaru(pemain, "Folder", "leaderstats")
anakBaru(stats, "IntValue", "Level").Value = 4
anakBaru(stats, "IntValue", "Reputasi").Value = 38
layanan("UserInputService").TouchEnabled = false
layanan("UserInputService").GetFocusedTextBox = nil
rawset(layanan("HttpService"), "JSONDecode", nil)
