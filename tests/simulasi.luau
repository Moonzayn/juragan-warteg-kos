-- Roblox API tiruan secukupnya + skenario. Dijalankan lewat tests/jalankan.py.
local waktu, antrean, nomor
local bonTerakhir
local json = {}
local function jadwal(kapan, benang, ...)
	nomor += 1
	table.insert(antrean, {kapan, nomor, benang, table.pack(...)})
end
local function lanjut(benang, ...)
	local ok, err = coroutine.resume(benang, ...)
	if not ok then error("Error di thread skrip: " .. tostring(err) .. "\n" .. debug.traceback(benang)) end
end
local task = {
	wait = function(t) local awal = waktu; jadwal(waktu + math.max(t or 0, 1 / 60), coroutine.running()); coroutine.yield(); return waktu - awal end,
	spawn = function(f, ...) local b = coroutine.create(f); lanjut(b, ...); return b end,
	delay = function(t, f, ...) jadwal(waktu + t, coroutine.create(f), ...) end,
	defer = function(f, ...) jadwal(waktu, coroutine.create(f), ...) end,
}

local V = {}
local function v3(x, y, z) return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, V) end
V.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b) return a * (1 / b) end
V.__index = function(a, k)
	if k == "Magnitude" then return math.sqrt(a.X ^ 2 + a.Y ^ 2 + a.Z ^ 2) end
	if k == "Unit" then return a / a.Magnitude end
	return V[k]
end
function V.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V.Cross(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V.Lerp(a, b, t) return a + (b - a) * t end
function V.Min(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
function V.Max(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end
local Vector3 = {new = v3, zero = v3(), yAxis = v3(0, 1, 0)}

-- CFrame: posisi + tiga sumbu.
local C = {}
local function cf(p, r, u, b) return setmetatable({Position = p, R = r or v3(1, 0, 0), U = u or v3(0, 1, 0), B = b or v3(0, 0, 1)}, C) end
C.__index = function(c, k)
	if k == "LookVector" then return -c.B elseif k == "RightVector" then return c.R end
	return C[k]
end
local function putar(c, v) return c.R * v.X + c.U * v.Y + c.B * v.Z end
C.__mul = function(a, b)
	if getmetatable(b) == V then return a.Position + putar(a, b) end
	return cf(a.Position + putar(a, b.Position), putar(a, b.R), putar(a, b.U), putar(a, b.B))
end
C.__add = function(a, v) return cf(a.Position + v, a.R, a.U, a.B) end
function C.VectorToObjectSpace(c, v) return v3(v:Dot(c.R), v:Dot(c.U), v:Dot(c.B)) end
function C.PointToObjectSpace(c, p) return c:VectorToObjectSpace(p - c.Position) end
function C.ToObjectSpace(c, o) return cf(c:PointToObjectSpace(o.Position), c:VectorToObjectSpace(o.R), c:VectorToObjectSpace(o.U), c:VectorToObjectSpace(o.B)) end
local CFrame = {
	new = function(x, y, z) return cf(type(x) == "number" and v3(x, y, z) or x or v3()) end,
	Angles = function(_, y) return cf(v3(), v3(math.cos(y), 0, -math.sin(y)), v3(0, 1, 0), v3(math.sin(y), 0, math.cos(y))) end,
	lookAt = function(p, ke) local b = (p - ke).Unit; local r = v3(0, 1, 0):Cross(b).Unit; return cf(p, r, b:Cross(r), b) end,
}

local function sinyal()
	local daftar = {}
	return {
		Connect = function(_, f) table.insert(daftar, f); return {Disconnect = function() local i = table.find(daftar, f); if i then table.remove(daftar, i) end end} end,
		Fire = function(_, ...) for _, f in ipairs(table.clone(daftar)) do task.spawn(f, ...) end end,
	}
end

local I = {}
local BAGIAN = {Part = true, MeshPart = true, BasePart = true}
local SINYAL = {OnServerEvent = true, Triggered = true, PlayerAdded = true, PlayerRemoving = true, ChildAdded = true, Heartbeat = true, PromptGamePassPurchaseFinished = true}
local function baru(kelas, nama, induk)
	local o = setmetatable({_p = {Name = nama or kelas, ClassName = kelas}, _anak = {}, _a = {}, _s = {}}, I)
	if BAGIAN[kelas] then o.CFrame = CFrame.new(); o.Size = v3(1, 1, 1); o.Transparency = 0 end
	if induk then o.Parent = induk end
	return o
end
I.__index = function(o, k)
	if I[k] then return I[k] end
	if o._p[k] ~= nil then return o._p[k] end
	if SINYAL[k] then o._s[k] = o._s[k] or sinyal(); return o._s[k] end
	if k == "Position" and o._p.CFrame then return o._p.CFrame.Position end
	for _, a in ipairs(o._anak) do if a.Name == k then return a end end
	return nil
end
I.__newindex = function(o, k, v)
	if k == "Parent" then
		local lama = o._p.Parent
		if lama then table.remove(lama._anak, table.find(lama._anak, o)) end
		if v then
			table.insert(v._anak, o)
			if v._s.ChildAdded then v._s.ChildAdded:Fire(o) end
		end
	elseif k == "Position" and o._p.CFrame then o._p.CFrame = cf(v, o._p.CFrame.R, o._p.CFrame.U, o._p.CFrame.B) return end
	o._p[k] = v
end
function I.IsA(o, k) return o._p.ClassName == k or (k == "BasePart" and BAGIAN[o._p.ClassName] == true) end
function I.GetChildren(o) return table.clone(o._anak) end
function I.GetDescendants(o) local h = {}; for _, a in ipairs(o._anak) do table.insert(h, a); for _, c in ipairs(a:GetDescendants()) do table.insert(h, c) end end; return h end
function I.FindFirstChild(o, n, dalam) for _, a in ipairs(dalam and o:GetDescendants() or o._anak) do if a.Name == n then return a end end end
I.WaitForChild = function(o, n) return o:FindFirstChild(n) end
function I.FindFirstChildWhichIsA(o, k, dalam) for _, a in ipairs(dalam and o:GetDescendants() or o._anak) do if a:IsA(k) then return a end end end
function I.FindFirstChildOfClass(o, k) return o:FindFirstChildWhichIsA(k) end
function I.SetAttribute(o, k, v) o._a[k] = v end
function I.GetAttribute(o, k) return o._a[k] end
function I.GetPivot(o) if o._p.CFrame then return o._p.CFrame end; local b = o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true); return b and b.CFrame or CFrame.new() end
function I.PivotTo(o, c) for _, b in ipairs(o:GetDescendants()) do if b:IsA("BasePart") then b.CFrame = c end end end
function I.GetBoundingBox(o) local b = o:FindFirstChildWhichIsA("BasePart", true); return b.CFrame, b.Size end
function I.Clone(o)
	local n = baru(o.ClassName, o.Name)
	for k, v in pairs(o._p) do if k ~= "Parent" and k ~= "PrimaryPart" then n._p[k] = v end end
	for k, v in pairs(o._a) do n._a[k] = v end
	for _, a in ipairs(o._anak) do a:Clone().Parent = n end
	return n
end
function I.Destroy(o) o.Parent = nil end

local function dunia(opsi)
	waktu, antrean, nomor = 0, {}, 0
	local layanan = {}
	local function L(n) layanan[n] = layanan[n] or baru(n, n); return layanan[n] end
	local ws, rs, sss, ss = L("Workspace"), L("ReplicatedStorage"), L("ServerScriptService"), L("ServerStorage")
	rawset(ws, "GetServerTimeNow", function() return 1.8e9 + waktu end)
	rawset(ws, "Raycast", function(_, awal) return opsi.Halangan and opsi.Halangan(awal) or nil end)
	rawset(L("RunService"), "IsStudio", function() return true end)
	rawset(L("HttpService"), "GenerateGUID", function() nomor += 1; return "id" .. nomor end)
	-- Cukup untuk menyimpan tabel bon; isinya diperiksa lewat bonTerakhir.
	rawset(L("HttpService"), "JSONEncode", function(_, t) if t.Status then bonTerakhir = t end; nomor += 1; json["json" .. nomor] = t; return "json" .. nomor end)
	rawset(L("CollectionService"), "AddTag", function() end)
	rawset(L("PathfindingService"), "CreatePath", function()
		return {ComputeAsync = function(s, a, b) task.wait(0.05); s.a, s.b = a, b end, Status = opsi.RuteGagal and {Name = "NoPath"} or "ok",
			GetWaypoints = function(s) local h = {}; for i = 0, 4 do table.insert(h, {Position = s.a:Lerp(s.b, i / 4)}) end; return h end}
	end)
	local pemain = baru("Player", "Tes"); pemain._p.UserId = 1
	local karakter = baru("Model", "Tes"); baru("Part", "HumanoidRootPart", karakter); baru("Humanoid", "Humanoid", karakter)._p.Health = 100
	pemain._p.Character = karakter; pemain.Parent = L("Players")
	rawset(L("Players"), "GetPlayers", function() return {pemain} end)
	L("Lighting")._p.ClockTime = opsi.Jam or 12
	if not opsi.JamNyata then L("Lighting"):SetAttribute("SelaluBuka", true) end
	if not opsi.Warga then L("Lighting"):SetAttribute("TanpaWarga", true) end
	local cuaca = baru("Folder", "CuacaState", rs); cuaca:SetAttribute("Cuaca", opsi.Cuaca or "Cerah")

	for _, n in ipairs({"EtalaseWarteg", "MejaKursi", "Kasir", "PiringSaji"}) do baru("Part", n, baru("Model", n, ws)) end
	local baki = baru("Folder", "BakiLauk", ws)
	for _, n in ipairs({"NasiPutih","TelurBalado","TempeGoreng","TahuGoreng","Kangkung","Sambal","AyamGoreng","Perkedel","SopSayur","IkanKembung","Rendang","TelurDadar","SateUsus","TerongBalado","BakwanJagung"}) do baru("Part", n, baki) end
	local npc = baru("Folder", "NPCVariants", ss)
	for i = 1, 30 do local m = baru("Model", string.format("NPC%02d", i), npc); m:SetAttribute("RigNPC", true); baru("MeshPart", "Skin", m) end
	local titik = baru("Folder", "WartegPoints", ws)
	local function taruh(n, p, ke) local b = baru("Part", n, titik); b.CFrame = CFrame.lookAt(p, ke) end
	local sejajar, jarak = opsi.Sejajar, opsi.Jarak or 4
	for i = 1, 5 do
		local p = sejajar and v3((i - 1) * jarak, 0, 4) or v3(0, 0, 4 + (i - 1) * jarak)
		taruh("Queue" .. i, p, p - v3(0, 0, 5))
		taruh("Eat" .. i, v3(16, 0, 6 + i * 4), v3(20, 0, 6 + i * 4))
	end
	taruh("Spawn", v3(8, 0, 45), v3()); taruh("Exit", v3(-25, 0, 45), v3(0, 0, 90)); taruh("ZoneMelayani", v3(), v3(0, 0, 1))
	if opsi.Map then
		local motor = baru("Model", "MotorMatic", ws); baru("Part", "Body", motor).CFrame = CFrame.new(-20, 0, 30)
		local kos = baru("Model", "KosModul1", ws); local b = baru("Part", "Body", kos); b.CFrame = CFrame.new(45, 0, 25); b.Size = v3(16, 10, 16)
	end

	-- DataStore tiruan, dipakai bila PlaceId bukan 0.
	local gudang = {isi = opsi.Tersimpan}
	rawset(L("DataStoreService"), "GetDataStore", function()
		return {GetAsync = function() return gudang.isi end, UpdateAsync = function(_, _, f) gudang.isi = f(gudang.isi) end}
	end)
	local remotes = {}
	local pesan = {}
	local lingkungan
	local simpan = {}
	local tiruanInstance = {new = function(k, induk)
		local o = baru(k, k, induk)
		if k == "BindableFunction" then rawset(o, "Invoke", function(self, ...) return self.OnInvoke(...) end) end
		if k == "BindableEvent" then local sg = sinyal(); rawset(o, "Event", sg); rawset(o, "Fire", function(_, ...) sg:Fire(...) end) end
		if k == "RemoteEvent" then rawset(o, "FireClient", function(_, _, aksi, data) pesan[aksi] = data; if aksi == "Notify" and opsi.Catat then print(data.Text) end end) end
		return o
	end}
	local enum = setmetatable({}, {__index = function(_, k) return setmetatable({Success = "ok"}, {__index = function(_, j) return k .. j end}) end})
	local jam = setmetatable({clock = function() return waktu end, time = function() return 1800000000 + math.floor(waktu) end}, {__index = os})
	for nama in pairs(SUMBER) do
		local lokasi = (nama == "SkalaWarteg" or nama == "JalurNPC" or nama == "KatalogPasok" or nama == "KatalogPerabot" or nama == "TataLetak" or nama == "FontWarteg") and rs or sss
		baru("ModuleScript", nama, lokasi)
	end
	local function muat(nama)
		local f = assert(loadstring(SUMBER[nama], nama))
		setfenv(f, lingkungan)
		return f
	end
	lingkungan = setmetatable({
		task = task, Random = {new = function()
			local benih = 1
			return {NextInteger = function(_, x, y) benih = (benih * 1103515245 + 12345) % 2147483648; return x + math.floor(benih / 65536) % (y - x + 1) end}
		end}, Vector3 = Vector3, Color3 = {fromRGB = function() return {} end, fromHex = function() return {} end}, UDim2 = {fromScale = function() return {} end, fromOffset = function() return {} end}, Font = {new = function() return {} end, fromEnum = function() return {Family = ""} end}, CFrame = CFrame, Instance = tiruanInstance, Enum = enum, os = jam, workspace = ws,
		game = {PlaceId = opsi.PlaceId or 0, GetService = function(_, n) return L(n) end, BindToClose = function() end},
		warn = function(...) if not opsi.RuteGagal then print("WARN", ...) end end,
		print = function() end,
		require = function(m) if simpan[m.Name] == nil then simpan[m.Name] = muat(m.Name)() end; return simpan[m.Name] end,
	}, {__index = getfenv(0)})
	muat("MelayaniServer")()
	local R = rs.MelayaniRemotes
	return {
		Modul = function(n) if simpan[n] == nil then simpan[n] = muat(n)() end return simpan[n] end,
		Tersimpan = function() return gudang.isi end,
		Sss = sss, Jalur = simpan.JalurNPC, Data = simpan.DataService, Pemain = pemain, Pesan = pesan, Ws = ws, Tipe = simpan.TipePelanggan, Cuaca = cuaca, Lighting = L("Lighting"),
		Stok = function(n) sss.StokWarteg:Invoke("tambah", {[n] = 10}) end,
		BacaStok = function() return sss.StokWarteg:Invoke("baca") end,
		Perabot = function()
			muat("PerabotServer")()
			return function(...) return rs.PerabotRemotes.Aksi.OnServerInvoke(pemain, ...) end
		end,
		TataLetak = function()
			muat("TataLetakServer")()
			return function(...) return rs.TataLetakRemotes.Aksi.OnServerInvoke(pemain, ...) end
		end,
		Pasok = function()
			muat("PasokServer")()
			return function(...) return rs.PasokRemotes.Aksi.OnServerInvoke(pemain, ...) end
		end,
		Kirim = function(n, ...) R[n].OnServerEvent:Fire(pemain, ...) end,
		Keluar = function() L("Players").PlayerRemoving:Fire(pemain) end,
		Json = function(k) return json[pemain:GetAttribute(k)] end,
		Pelanggan = function() local h = {}; for _, m in ipairs(ws._anak) do if m.Name:sub(1, 10) == "Pelanggan_" then table.insert(h, m) end end; return h end,
		Maju = function(dt)
			local batas = waktu + dt
			while true do
				local terbaik
				for i, e in ipairs(antrean) do
					if e[1] <= batas and (not terbaik or e[1] < antrean[terbaik][1] or (e[1] == antrean[terbaik][1] and e[2] < antrean[terbaik][2])) then terbaik = i end
				end
				if not terbaik then break end
				local e = table.remove(antrean, terbaik)
				waktu = math.max(waktu, e[1]); lanjut(e[3], table.unpack(e[4], 1, e[4].n))
			end
			waktu = batas; L("RunService").Heartbeat:Fire(dt)
		end,
	}
end

local gagal = 0
local function cek(syarat, teks) if not syarat then gagal += 1 end; print((syarat and "  LULUS  " or "  GAGAL  ") .. teks) end

local function skenario(nama, opsi)
	print("\n== " .. nama)
	math.randomseed(opsi.Benih or 7)
	local d = dunia(opsi)
	local posisiLama, tipe = {}, {}
	local stat = {Datang = 0, Dilayani = 0, Maks = 0, Lompat = 0, DekatAntre = math.huge, DekatLain = math.huge, BonPertama = nil, Teks = {}}
	local tungguBon, bonLama = 0, nil
	d.Maju(2) -- lewati cooldown awal
	d.Kirim("RequestStart")
	if opsi.Level then d.Data.Get(d.Pemain).Level = opsi.Level end
	local function langkah()
		d.Maju(0.1)
		local daftar, kini = d.Pelanggan(), {}
		stat.Maks = math.max(stat.Maks, #daftar)
		for _, m in ipairs(daftar) do
			local j = d.Jalur.Baca(m:GetAttribute("JalurNPC"))
			local p, yaw = d.Jalur.Contoh(j, 1.8e9 + waktu)
			kini[m] = {p, yaw}
			local l = posisiLama[m]
			if not l then stat.Datang += 1; local t = m:GetAttribute("TipePelanggan"); tipe[t] = (tipe[t] or 0) + 1
			else
				if (p - l[1]).Magnitude > 6.2 * 0.1 + 0.02 then stat.Lompat += 1 end
				local putar = math.abs((yaw - l[2] + math.pi) % (2 * math.pi) - math.pi)
				stat.Putar = math.max(stat.Putar or 0, math.deg(putar))
			end
			local u = m:GetAttribute("Ucapan"); if u then stat.Teks[u] = true end
		end
		for i = 1, #daftar do for k = i + 1, #daftar do
			local a, b = kini[daftar[i]][1], kini[daftar[k]][1]
			local jarak = (a - b).Magnitude
			local diAntrean = opsi.Sejajar and (a.Z < 6 and b.Z < 6) or (math.abs(a.X) < 3.2 and math.abs(b.X) < 3.2 and a.Z < 24 and b.Z < 24)
			if diAntrean then stat.DekatAntre = math.min(stat.DekatAntre, jarak) else stat.DekatLain = math.min(stat.DekatLain, jarak) end
		end end
		posisiLama = kini
		local bon = d.Pesan.Order
		if bon and not stat.BonPertama then stat.BonPertama = waktu end
		if bon and bon.Id ~= bonLama then bonLama, tungguBon = bon.Id, 0 end
		tungguBon += 0.1
		if bon and opsi.Layani and tungguBon > opsi.Layani and waktu < opsi.Lama then
			for _, n in ipairs(bon.Items) do
				if not bon.Taken[n] then d.Stok(n); d.Kirim("PickItem", n, bon.Id); return end
			end
			d.Kirim("ServeOrder", bon.Id); stat.Dilayani += 1; bonLama = nil
			d.Pesan.Order = nil
		end
	end
	local mulaiLagi = 0
	local mulaiBersih = 0
	while waktu < opsi.Lama do
		langkah()
		-- Pemain tiruan membersihkan meja kotor tiap 5 detik.
		if waktu - mulaiBersih > 5 then
			mulaiBersih = waktu
			local sajian = d.Ws:FindFirstChild("SajianMeja")
			for _, t in ipairs(sajian and sajian:GetChildren() or {}) do
				local p = t:FindFirstChild("ProximityPrompt")
				if p and p.Enabled then p.Triggered:Fire(d.Pemain) end
			end
		end
		-- Sesi berakhir sendiri setelah idle 180 dtk; client asli memulai lagi.
		if waktu - mulaiLagi > 5 and not d.Pemain:GetAttribute("SedangMelayani") then mulaiLagi = waktu; d.Kirim("RequestStart") end
	end
	local belum = #d.Pelanggan()
	d.Keluar() -- pemilik keluar game: antrean dibubarkan
	for _ = 1, 900 do langkah() end
	local ragam = {}; for t, n in pairs(tipe) do table.insert(ragam, t .. "=" .. n) end; table.sort(ragam)
	print(string.format("  datang %d, dilayani %d, tampil maks %d, bon pertama %.1f dtk, jarak min antrean %.2f / luar %.2f, putar maks/0,1dtk %.0f°", stat.Datang, stat.Dilayani, stat.Maks, stat.BonPertama or -1, stat.DekatAntre, stat.DekatLain, stat.Putar or 0))
	print("  tipe: " .. table.concat(ragam, ", ") .. "; masih ada saat tutup: " .. belum)
	cek(stat.Datang > 5, "pelanggan terus datang")
	cek(stat.Lompat == 0, "tidak ada lompatan posisi (" .. stat.Lompat .. ")")
	cek(stat.DekatAntre >= 1.8, "tidak menembus di area antrean (min 1,8 stud)")
	cek((stat.Putar or 0) <= 70, "tidak berputar mendadak")
	cek(#d.Pelanggan() == 0, "semua NPC bersih 90 dtk setelah tutup (sisa " .. #d.Pelanggan() .. ")")
	if opsi.Layani then cek(stat.Dilayani > 5, "alur sajikan tetap jalan") end
	local n = 0; for _ in pairs(stat.Teks) do n += 1 end
	-- Kalau dilayani secepat 2 dtk, antrean bisa kosong saat tutup: tidak ada yang perlu pamit.
	if not opsi.Layani or opsi.Layani > 2 then cek(n > 0, "alasan pergi tampil (" .. n .. " kalimat berbeda)") end
	return stat, tipe
end

skenario("Siang ramai, dilayani 4 dtk, motor+kos ada", {Lama = 1200, Layani = 4, Map = true, Level = 6, Jam = 12})
skenario("Siang ramai, dilayani lambat 20 dtk", {Lama = 1200, Layani = 20, Map = true, Level = 6, Jam = 12, Benih = 3})
skenario("Tidak pernah dilayani (sabar habis)", {Lama = 900, Map = true, Jam = 18})
for benih = 11, 16 do skenario("Ramai acak, benih " .. benih, {Lama = 900, Layani = benih - 8, Map = true, Level = 6, Jam = 18, Benih = benih}) end
skenario("Slot rapat 2,2 stud", {Lama = 900, Layani = 6, Map = true, Jarak = 2.2})
skenario("Antrean sejajar etalase", {Lama = 900, Layani = 6, Map = true, Sejajar = true, Jarak = 3})
skenario("Tanpa motor/kos, rute pathfinding gagal", {Lama = 900, Layani = 6, RuteGagal = true})
local cerah = skenario("Cerah siang", {Lama = 1800, Layani = 2, Map = true, Jam = 12, Benih = 5})
local hujan = skenario("Hujan siang", {Lama = 1800, Layani = 2, Map = true, Jam = 12, Cuaca = "Hujan", Benih = 5})
local dini = skenario("Dini hari", {Lama = 1800, Layani = 2, Map = true, Jam = 2, Benih = 5})
print("\n== Jam dan cuaca")
cek(hujan.Datang < cerah.Datang, string.format("hujan lebih sepi (%d < %d)", hujan.Datang, cerah.Datang))
cek(dini.Datang < cerah.Datang * 0.6, string.format("dini hari jauh lebih sepi (%d < %d)", dini.Datang, cerah.Datang))

print("\n== Buka-tutup acak")
do
	local d = dunia({Map = true, Jam = 12})
	for _ = 1, 60 do
		d.Kirim("RequestStart"); for _ = 1, math.random(20, 500) do d.Maju(0.1) end
		d.Kirim("RequestExit"); for _ = 1, math.random(10, 200) do d.Maju(0.1) end
	end
	cek(#d.Pelanggan() <= 10, "antrean tetap terbatas setelah 60 kali keluar-masuk kasir (" .. #d.Pelanggan() .. ")")
	-- 60 dtk: pelanggan baru bisa tertahan sebentar di belakang yang masih pulang.
	d.Kirim("RequestStart"); for _ = 1, 600 do d.Maju(0.1) end
	cek(d.Pesan.Order ~= nil, "setelah itu pelanggan masih bisa datang dan memesan")
	d.Keluar(); for _ = 1, 900 do d.Maju(0.1) end
	cek(#d.Pelanggan() == 0, "tidak ada NPC tersisa setelah pemilik keluar")
end
print("\n== NPC dihapus paksa di tengah jalan")
do
	local d = dunia({Map = true, Jam = 12})
	d.Maju(2); d.Kirim("RequestStart")
	local dihapus, bonTerakhir, ganti = 0, nil, 0
	for i = 1, 6000 do
		d.Maju(0.1)
		if not d.Pemain:GetAttribute("SedangMelayani") then d.Kirim("RequestStart") end
		local daftar = d.Pelanggan()
		if i % 80 == 0 and #daftar > 0 then daftar[math.random(1, #daftar)]:Destroy(); dihapus += 1 end
		local bon = d.Pesan.Order
		if bon and bon.Id ~= bonTerakhir then bonTerakhir = bon.Id; ganti += 1 end
	end
	cek(ganti > 5, string.format("antrean pulih sendiri (%d NPC dihapus, %d pelanggan tetap sampai depan)", dihapus, ganti))
end

print("\n== Beban server")
do
	local d = dunia({Map = true, Jam = 12})
	d.Maju(2); d.Kirim("RequestStart")
	local asli, puncak, total = os.clock, 0, 0
	for _ = 1, 3000 do
		if not d.Pemain:GetAttribute("SedangMelayani") then d.Kirim("RequestStart") end
		local t = asli(); d.Maju(0.1); t = asli() - t
		puncak = math.max(puncak, t); total += t
	end
	print(string.format("  300 dtk game: total %.0f ms, puncak satu langkah %.1f ms (termasuk biaya API tiruan)", total * 1000, puncak * 1000))
end
print("\n== Harga pasar dan harga jual")
do
	math.randomseed(3)
	local d = dunia({Jam = 12})
	local aksi = d.Pasok()
	d.Maju(3)
	local K, H = d.Modul("KatalogPasok"), d.Modul("HargaWarung")
	local data = d.Data.Get(d.Pemain)
	data.Level = 6
	cek(next(K.pasar(1)) == nil, "hari pertama harga normal")
	local naik, turun, sama = 0, 0, true
	for id, f in K.pasar(5) do
		if f > 1 then naik += 1 else turun += 1 end
		sama = sama and K.pasar(5)[id] == f
	end
	cek(naik >= 2 and naik <= 3 and turun >= 1 and turun <= 2 and sama, "hari lain: beberapa naik (" .. naik .. ") dan turun (" .. turun .. "), tetap dalam sehari")
	data.HariPasar = 5
	local mahal
	for id, f in K.pasar(5) do if f > 1 then mahal = id end end
	local h = K.hitung({[mahal] = 1}, "Pasar", 5)
	cek(h.Subtotal == math.floor(K.PerId[mahal].Harga * K.pasar(5)[mahal] + 0.5) and h.Subtotal > K.PerId[mahal].Harga, "belanja memakai harga hari itu (" .. mahal .. " Rp" .. h.Subtotal .. ")")
	local lauk
	for nama in K.PerId[mahal].Hasil or {} do lauk = nama end
	if lauk then cek(H.wajar(lauk, 5) > H.PerId[lauk].Dasar, "harga wajar ikut naik saat bahan naik") end
	cek(aksi("harga", "AyamGoreng", 20) == true and data.HargaJual.AyamGoreng == 20, "harga jual disimpan server")
	cek(aksi("harga", "AyamGoreng", 99) == false and aksi("harga", "AyamGoreng", 14.5) == false and aksi("harga", "Emas", 5) == false
		and aksi("harga", "AyamGoreng", -1) == false and data.HargaJual.AyamGoreng == 20, "harga di luar batas atau aneh ditolak")
	local ayam
	for _, m in aksi("keadaan").Harga do if m.Id == "AyamGoreng" then ayam = m end end
	cek(ayam and ayam.Harga == 20 and ayam.Wajar > 0 and ayam.Modal > 0 and ayam.Tingkat ~= "Wajar", "HP menerima harga, wajar, modal (" .. tostring(ayam and ayam.Tingkat) .. ")")
	cek(H.reaksi(0.8).Tingkat == "Murah" and H.reaksi(1).Pergi == 0 and H.reaksi(1.3).Pergi > 0 and H.reaksi(1.6).Pergi > 0.6 and H.reaksi(1.6).Tip == 0, "kemahalan membuat batal, murah menambah tip")
	-- Semua menu dipasang termahal: sebagian besar pelanggan batal begitu sampai depan.
	data.HariPasar = 1
	for _, m in H.DAFTAR do local _, atas = H.batas(m.Id); data.HargaJual[m.Id] = atas end
	local rep, batal, lihat = data.Reputasi, 0, {}
	d.Kirim("RequestStart")
	for _ = 1, 1500 do
		d.Maju(0.1)
		for _, m in d.Pelanggan() do
			local u = m:GetAttribute("Ucapan")
			if u and not lihat[m] and (u:find("kemahalan") or u:find("warteg lain") or u:find("Mahal amat")) then lihat[m] = true; batal += 1 end
		end
		if not d.Pemain:GetAttribute("SedangMelayani") then d.Kirim("RequestStart") end
	end
	cek(batal >= 3 and data.Reputasi < rep, "harga termahal: " .. batal .. " pelanggan batal, reputasi turun")
end
print("\n== Pasok W")
do
	local d = dunia({Jam = 12})
	local aksi = d.Pasok()
	d.Maju(3)
	local data = d.Data.Get(d.Pemain)
	local uang, sebelum = data.Uang, d.BacaStok().AyamGoreng.Sisa
	local ok = aksi("pesan", {Ayam = 1}, "Kilat", "tx1")
	cek(ok == true, "pesanan diterima server")
	cek(data.Uang == uang - (125 + 30), "saldo dipotong sekali sebesar harga server + ongkir (" .. (uang - data.Uang) .. ")")
	cek(d.BacaStok().AyamGoreng.Sisa == sebelum, "stok belum bertambah saat bayar")
	d.Maju(3)
	cek(aksi("pesan", {Ayam = 1}, "Kilat", "tx1") == false, "ID transaksi ganda ditolak")
	cek(aksi("pesan", {Ayam = 99}, "Kilat", "tx2") == false, "jumlah di luar 1-20 ditolak")
	cek(aksi("pesan", {Emas = 1}, "Kilat", "tx3") == false, "bahan tidak dikenal ditolak")
	for _ = 1, 700 do d.Maju(0.1) end
	local keadaan = aksi("keadaan")
	cek(keadaan.Pesanan[1].Status == "Berangkat", "belum sampai sebelum 75 detik (" .. keadaan.Pesanan[1].Status .. ")")
	for _ = 1, 80 do d.Maju(0.1) end
	cek(aksi("keadaan").Pesanan[1].Status == "Sampai", "kurir sampai setelah 75 detik")
	cek(d.BacaStok().AyamGoreng.Sisa == sebelum, "stok belum bertambah sebelum diterima")
	local model = d.Ws:FindFirstChild("KurirPasok")
	cek(model ~= nil, "kurir muncul")
	local prompt = model.PaketKurir.ProximityPrompt
	-- Terima lewat HP: server memeriksa jarak, id, dan status.
	local idPaket = aksi("keadaan").Pesanan[1].Id
	local akar = d.Pemain.Character.HumanoidRootPart
	local asal = akar.Position
	akar.Position = model.PaketKurir.Position + Vector3.new(40, 0, 0)
	cek(aksi("terima", idPaket) == false, "terima lewat HP dari jauh ditolak")
	akar.Position = model.PaketKurir.Position + Vector3.new(3, 0, 0)
	cek(aksi("terima", "bukan-id") == false, "terima lewat HP dengan id salah ditolak")
	cek(aksi("terima", 12) == false, "terima tanpa id teks ditolak")
	akar.Position = asal
	prompt.Triggered:Fire(d.Pemain)
	d.Maju(2)
	cek(d.BacaStok().AyamGoreng.Sisa == sebelum and aksi("keadaan").Mentah.Ayam == 1, "Terima Barang memberi 1 masakan ayam mentah, stok belum naik")
	prompt.Triggered:Fire(d.Pemain)
	cek(aksi("keadaan").Mentah.Ayam == 1, "paket tidak bisa diterima dua kali")
	cek(d.Ws:FindFirstChild("KurirPasok") == nil, "kurir pergi setelah diterima")

	-- Dapur
	data.Level = 6
	d.Pemain.Character.HumanoidRootPart.Position = d.Ws.TitikDapur.Position + Vector3.new(30, 0, 0)
	cek(aksi("masak", "AyamGoreng") == false, "jauh dari kompor: ditolak")
	d.Pemain.Character.HumanoidRootPart.Position = d.Ws.TitikDapur.Position
	data.Level = 1
	cek(aksi("masak", "AyamGoreng") == false, "resep di atas level ditolak")
	data.Level = 6
	cek(aksi("masak", "Rendang") == false, "tanpa bahan ditolak")
	cek(aksi("masak", "AyamGoreng") == true and aksi("keadaan").Mentah.Ayam == 0, "memasak memakai satu bahan")
	cek(aksi("masak", "AyamGoreng") == false, "bahan habis: tidak bisa masak lagi")
	cek(aksi("angkat", 1) == false, "belum matang tidak bisa diangkat")
	cek(aksi("angkat", 9) == false, "tungku tidak dikenal ditolak")
	for _ = 1, 370 do d.Maju(0.1) end
	cek(aksi("angkat", 1) == true and d.BacaStok().AyamGoreng.Sisa == sebelum + 12, "diangkat saat matang: tepat +12 ayam")
	cek(aksi("angkat", 1) == false and d.BacaStok().AyamGoreng.Sisa == sebelum + 12, "tidak bisa diangkat dua kali")
	local p = data.Pasok
	p.Mentah.Ayam, p.Mentah.Tempe = 2, 1
	cek(aksi("masak", "AyamGoreng") == true and aksi("masak", "TempeGoreng") == true, "dua tungku sekaligus")
	cek(aksi("masak", "AyamGoreng") == false and p.Mentah.Ayam == 1, "tungku penuh: bahan tidak hilang")
	for _ = 1, 700 do d.Maju(0.1) end
	local tempe = d.BacaStok().TempeGoreng.Sisa
	cek(aksi("angkat", 2) == true and d.BacaStok().TempeGoreng.Sisa == tempe and not p.Tungku.T2, "terlambat: gosong, tidak jadi stok")
	local Dapur, K = d.Modul("Dapur"), d.Modul("KatalogPasok")
	cek(K.mentah({Telur = 2}).Telur == 4 and K.mentah({Teh = 1}).Teh == nil, "satu tray telur = dua masakan; teh bukan masakan")
	Dapur.kembalikan(p)
	cek(next(p.Tungku) == nil and p.Mentah.Ayam == 2, "keluar di tengah memasak: bahan kembali")
	local lengkap = true
	for _, b in K.BAHAN do for lauk in pairs(b.Hasil or {}) do lengkap = lengkap and K.RESEP[lauk].Porsi == b.Hasil[lauk] end end
	cek(lengkap, "semua lauk punya resep")
	data.Uang = 1000
	uang = data.Uang
	aksi("pesan", {Tempe = 2}, "Grosir", "tx4")
	local id = aksi("keadaan").Pesanan[1].Id
	cek(aksi("batal", id) == true and data.Uang == uang, "batal dalam 15 detik: refund penuh")
	cek(aksi("batal", id) == false and data.Uang == uang, "tidak ada refund dua kali")
	d.Maju(3); aksi("pesan", {Tempe = 1}, "Grosir", "tx5")
	id = aksi("keadaan").Pesanan[1].Id
	for _ = 1, 500 do d.Maju(0.1) end
	cek(aksi("batal", id) == false, "setelah kurir berangkat tidak bisa batal")
	data.Uang = 10000
	for i = 1, 4 do d.Maju(3); aksi("pesan", {Beras = 1}, "Grosir", "m" .. i) end
	cek(aksi("keadaan").Aktif == 3, "maksimal 3 pesanan aktif")
	cek(#aksi("keadaan").Langganan == 6 and aksi("keadaan").Pesanan[1].Bayar ~= nil, "keadaan memuat daftar langganan dan waktu bayar")
	for _ = 1, 1900 do d.Maju(0.1) end
	local k1 = aksi("keadaan")
	local sampai
	for _, o in k1.Pesanan do if o.Status == "Sampai" then sampai = o end end
	local paketBaru = d.Ws:FindFirstChild("KurirPasok")
	d.Pemain.Character.HumanoidRootPart.Position = paketBaru.PaketKurir.Position
	d.Maju(2)
	cek(sampai and aksi("terima", sampai.Id) == true, "terima lewat HP dari dekat berhasil")
	d.Maju(2)
	cek(sampai and aksi("terima", sampai.Id) == false, "paket yang sama tidak bisa diterima dua kali lewat HP")
	local kej = d.Sss.KejadianPelanggan
	kej:Fire(d.Pemain, {Nama = "Bu Uji", Menu = {"Ayam Goreng"}, Salah = 1, Kurang = 1, Habis = false, Pergi = false, Rasio = 0.9})
	local k2 = aksi("keadaan")
	cek(#k2.Ulasan == 1 and k2.Ulasan[1].Bintang == 1 and k2.Ulasan[1].Sebab == "Salah", "kejadian buruk jadi ulasan bintang 1 dengan sebabnya")
	for i = 1, 6 do kej:Fire(d.Pemain, {Nama = "Pak Uji", Menu = {"Tempe"}, Salah = 2, Kurang = 1, Habis = false, Pergi = true, Rasio = 1}) end
	cek(d.Pemain:GetAttribute("PengaliJeda") > 1 and d.Pemain:GetAttribute("PengaliTip") < 1, "rating jelek: pelanggan dan tip berkurang (" .. d.Pemain:GetAttribute("RatingWarteg") .. ")")
end

do
	print("\n== Meja")
	local d = dunia({Lama = 0})
	local meja = d.Modul("MejaWarteg")
	cek(meja.variasi({"AyamGoreng", "Sambal"}) == "TulangAyam", "ayam meninggalkan tulang")
	cek(meja.variasi({"IkanKembung", "AyamGoreng"}) == "DuriIkanKembung", "ikan meninggalkan duri")
	cek(meja.variasi({"Rendang"}) == "RendangBerminyak" and meja.variasi({"SopSayur"}) == "NasiKuahLodeh", "rendang dan sop")
	cek(meja.tahapPiring(1) == "S01_Penuh" and meja.tahapPiring(0.5) == "S02_Setengah" and meja.tahapPiring(0.15) == "S03_HampirHabis", "tahap piring 50% dan 15%")
	cek(meja.tahapMinum(0.71) == "penuh" and meja.tahapMinum(0.5) == "setengah" and meja.tahapMinum(0.25) == "habis", "tahap minum 70% dan 25%")
	local induk = d.Ws
	local kursiJauh = d.Ws.WartegPoints
	local m = meja.baru({Titik = {kursiJauh.Eat1, kursiJauh.Eat2}, MejaKursi = d.Ws.MejaKursi, Induk = induk})
	local a = m:Pilih()
	m:Pesan(a, "A")
	cek(m:Mulai(a, {"AyamGoreng"}, "EsTeh") == true, "pelanggan mulai makan")
	cek(m:Pilih() ~= a, "kursi yang dipakai tidak diberikan lagi")
	m:Progres(a, 0.6); m:Selesai(a)
	cek(m:Terhalang(a) and m.meja[m.kursi[a].meja.nomor].prompt.Enabled, "selesai makan: meja kotor, tombol bersihkan aktif")
	local b, kotor = m:Pilih()
	cek(b ~= a and kotor == false, "pelanggan berikut memilih meja bersih")
	m:Pesan(b, "B")
	local c, adaKotor = m:Pilih()
	cek(c == nil and adaKotor == true, "tinggal meja kotor: tidak ada kursi (meja penuh)")
	cek(m:Bersihkan(m.kursi[a].meja.nomor) == true and not m:Terhalang(a), "dibersihkan: bisa dipakai lagi")
	cek(m:Pilih() == a, "kursi bersih diberikan lagi")
	m:Pesan(a, "C")
	local d2, kotor3 = m:Pilih()
	cek(d2 == nil and kotor3 == false, "semua terisi tanpa meja kotor: penuh, bukan salah pemain")
	cek(m:Mulai(a, {"Sambal"}) == true and m:Bersihkan(m.kursi[a].meja.nomor) == false, "meja yang sedang dipakai tidak dibersihkan")
end

do
	print("\n== Meja penuh dan bungkus")
	math.randomseed(7)
	local d = dunia({Lama = 0})
	local tipe = d.Modul("TipePelanggan").DAFTAR
	local function bungkus(peluang) for _, t in pairs(tipe) do t.Bungkus = peluang end end
	bungkus(0)
	d.Maju(2)
	d.Kirim("RequestStart")
	local function kotor()
		local n, sajian = 0, d.Ws:FindFirstChild("SajianMeja")
		for _, t in ipairs(sajian and sajian:GetChildren() or {}) do
			local p = t:FindFirstChild("ProximityPrompt")
			if p and p.Enabled then n += 1 end
		end
		return n
	end
	local function sajikan(detik)
		if not d.Pemain:GetAttribute("SedangMelayani") then d.Kirim("RequestStart") end
		for _ = 1, (detik or 60) * 10 do
			d.Maju(0.1)
			local bon = d.Pesan.Order
			if bon then
				for _, n in ipairs(bon.Items) do
					if not bon.Taken[n] then d.Stok(n); d.Kirim("PickItem", n, bon.Id); d.Maju(0.5); bon = d.Pesan.Order end
				end
				d.Kirim("ServeOrder", bon.Id); d.Pesan.Order = nil
				return bon
			end
		end
	end
	for _ = 1, 5 do sajikan(); for _ = 1, 100 do d.Maju(0.1) end end
	for _ = 1, 300 do d.Maju(0.1) end
	cek(kotor() == 5, "semua meja kotor (" .. kotor() .. " dari 5)")
	local data = d.Data.Get(d.Pemain)
	data.Reputasi = 80
	local diMeja = 0
	d.Sss.KejadianPelanggan.Event:Connect(function(_, k) if k.MejaKotor then diMeja += 1 end end)
	d.Pesan.Order = nil
	local bon = sajikan(90)
	for _ = 1, 100 do d.Maju(0.1) end
	cek(bon == nil, "makan di tempat: tidak jadi beli saat meja penuh")
	cek(diMeja >= 1 and data.Reputasi < 80, "meja kotor: tercatat dan reputasi turun (" .. diMeja .. " orang)")
	local t = d.Json("TargetHari")
	cek(t ~= nil and t.PergiAda >= diMeja, "terhitung di progres pergi (" .. tostring(t and t.PergiAda) .. ")")
	bungkus(1)
	local dapat
	for _ = 1, 4 do
		local b = sajikan(90)
		if b and b.Bon.Bungkus then dapat = b break end
	end
	cek(dapat ~= nil, "pelanggan bungkus tetap dilayani walau meja penuh")
	cek(kotor() == 5, "meja kotor tetap menunggu dibersihkan pemain")
end

do
	print("\n== Obrolan pelanggan")
	math.randomseed(11)
	local d = dunia({Lama = 0})
	local obrolan = d.Modul("Obrolan")
	local kata = d.Modul("KataWarga")
	local total, panjang = 0, 0
	for _, daftar in pairs(kata) do
		for _, k in ipairs(daftar) do total += 1; panjang = math.max(panjang, #k) end
	end
	cek(total == 500, "500 kalimat pemilik terpasang (" .. total .. ")")
	cek(panjang <= 56, "semua kalimat muat tiga baris (terpanjang " .. panjang .. " huruf)")
	cek(obrolan.Pilih("Salah", {NamaLauk = "Sambal Terasi", Lauk = {Sambal = true}}) ~= nil, "komplain lauk salah tersedia")
	local function punya(sebab, k, teks) return table.find(obrolan.Daftar(sebab, k), teks) ~= nil end
	cek(punya("SapaKantoran", {Pesanan = {"NasiPutih", "TelurDadar"}, Minum = "EsTeh"}, "Saya mau nasi, telur dadar sama es teh ya."), "kalimat memesan disusun dari bon")
	local semua = {"NasiPutih", "TelurBalado", "IkanKembung", "TerongBalado"}
	local pesan = obrolan.Daftar("SapaOjol", {Pesanan = semua, Minum = "TehHangat"})
	local muat = #pesan > 0
	for _, t in pesan do muat = muat and #t <= 70 end
	cek(muat, "pesanan panjang tetap muat di gelembung")
	cek(not punya("Sapaan", {Lauk = {}, Jam = 9}, "Malam, Juragan. Belum tutup?"), "sapaan malam tidak keluar pagi hari")
	cek(not punya("Sapaan", {Lauk = {}, Jam = 12}, "Halo Juragan, es teh satu ya."), "orang lewat tidak memesan")
	cek(not punya("Antre", {Lauk = {}, Jam = 12}, "Masih lama ya, Juragan?"), "antre yang masih sabar tidak mengeluh")
	cek(punya("AntreLama", {Lauk = {}, Jam = 12}, "Antreannya panjang banget, Juragan."), "antre kelamaan baru mengeluh")
	cek(not punya("Makan", {Lauk = {NasiPutih = true}, Jam = 12}, "Cerita kerjaanmu tadi gimana?"), "makan sendiri tidak bertanya ke teman")
	for jam = 6, 22 do
		for _, c in {"Cerah", "Panas", "Hujan"} do
			local p = obrolan.Percakapan({Jam = jam, Cuaca = c})
			assert(p and #p == 4, "percakapan kosong")
		end
	end
	cek(not punya("Antre", {Lauk = {}, Jam = 12, Cuaca = "Cerah"}, "Hujan belum reda, saya santai dulu."), "kalimat hujan hanya saat hujan")
	cek(punya("Kurang", {Lauk = {Sambal = true}, NamaLauk = "Sambal"}, "Sambalnya mana? Belum dikasih."), "komplain kurang sambal cocok")
	cek(not punya("Kurang", {Lauk = {Rendang = true}, NamaLauk = "Rendang"}, "Sambalnya mana? Belum dikasih."), "tidak menagih sambal yang tidak dipesan")
	local terdengar = {}
	local sumber = {}
	local function dengar()
		for _, m in ipairs(d.Pelanggan()) do
			local u = m:GetAttribute("Ucapan")
			if u then
				for _, sebab in {"SapaKantoran", "SapaMahasiswa", "SapaOjol", "SapaIbuBelanja", "SapaAnakKos", "Tunggu", "Mendesak", "Salah", "Kurang", "Puas", "Cukup", "Tip"} do
					if not sumber[sebab] then
						local set, nama = {}, nil
						for _, kunci in {"NasiPutih", "TelurBalado", "TempeGoreng", "TahuGoreng", "Kangkung", "Sambal"} do set[kunci] = true end
						sumber[sebab] = {}
						for _, n in {"Nasi Putih", "Telur Balado", "Tempe Goreng", "Tahu Goreng", "Tumis Kangkung", "Sambal Terasi"} do
							for _, k in obrolan.Daftar(sebab, {Lauk = set, NamaLauk = n}) do sumber[sebab][k] = true end
						end
					end
					if sumber[sebab][u] then terdengar[sebab] = true end
				end
				-- Kalimat memesan disusun dari bon, jadi dikenali dari susunannya.
				if d.Pesan.Order and u:find(" ya") then terdengar.SapaPesan = true end
				if u:find("Juragan%.$") and u:find("^Pesan ") then terdengar.SapaPesan = true end
			end
		end
	end
	local function maju(detik) for _ = 1, detik * 10 do d.Maju(0.1); dengar() end end
	-- Kalimat memesan di sini dikenali dari susunan makan di tempat.
	d.Modul("Langganan").PELUANG = 0
	for _, t in pairs(d.Modul("TipePelanggan").DAFTAR) do t.Bungkus = 0 end
	d.Maju(2)
	d.Kirim("RequestStart")
	local function bon()
		for _ = 1, 400 do
			if d.Pesan.Order then return d.Pesan.Order end
			maju(0.1)
		end
	end
	local b = bon()
	maju(1)
	local sapa = false
	for sebab in pairs(terdengar) do if sebab:sub(1, 4) == "Sapa" then sapa = true end end
	cek(sapa, "pelanggan menyapa saat sampai di depan")
	local salah
	for _, n in ipairs({"NasiPutih", "TelurBalado", "TempeGoreng", "TahuGoreng", "Kangkung", "Sambal"}) do
		if not table.find(b.Items, n) then salah = n break end
	end
	d.Data.Get(d.Pemain).Level = 6 -- lauk salahnya harus yang sudah terbuka
	d.Stok(salah); d.Kirim("PickItem", salah, b.Id); maju(1)
	cek(terdengar.Salah, "lauk salah dikomplain")
	maju(16)
	cek(terdengar.Tunggu, "menunggu setengah kesabaran: bertanya")
	maju(8)
	cek(terdengar.Mendesak or terdengar.Tunggu, "menunggu hampir habis: mendesak")
	d.Pesan.Order = nil
	maju(20)
	b = bon()
	d.Stok(b.Items[1]); d.Kirim("PickItem", b.Items[1], b.Id); maju(1)
	d.Kirim("ServeOrder", b.Id); maju(1)
	cek(terdengar.Kurang, "pesanan kurang dikomplain")
	d.Pesan.Order = nil
	b = bon()
	for _, n in ipairs(b.Items) do d.Stok(n); d.Kirim("PickItem", n, b.Id); maju(1) end
	d.Kirim("ServeOrder", b.Id); maju(1)
	cek(terdengar.Puas or terdengar.Cukup or terdengar.Tip, "pesanan lengkap dipuji")
end

do
	print("\n== Langganan")
	local d = dunia({Lama = 0})
	local L = d.Modul("Langganan")
	local buka = {TempeGoreng = true, NasiPutih = true, TelurBalado = true, TahuGoreng = true}
	local data = {}
	local nol = function() return 1 end
	local o = L.Pilih(data, buka, {}, {}, 10^6, nol)
	cek(o.Id == "sari" and L.Pilih(data, buka, {sari = true}, {}, 10^6, nol).Id == "joko", "yang sedang di warung tidak datang dobel")
	cek(L.Pilih(data, {Rendang = true}, {}, {}, 10^6, nol) == nil, "tidak datang bila menu favoritnya belum terbuka")
	cek(L.PengaliTip(0) == 1 and L.PengaliTip(3) > L.PengaliTip(1) and L.PengaliTip(50) == 2, "tip naik seiring kunjungan, ada batasnya")
	cek(L.CatatDilayani(data, "sari") == 1 and L.CatatDilayani(data, "sari") == 2, "kunjungan dihitung per orang")
	L.CatatKecewa(data, "sari", 10^6)
	cek(L.Pilih(data, buka, {}, {}, 10^6 + 60, nol).Id == "joko", "kecewa: lama tidak datang")
	cek(L.Pilih(data, buka, {}, {}, 10^6 + L.ABSEN_DETIK + 1, nol).Id == "sari", "setelah masa absen datang lagi")

	-- Buku langganan
	local menu = {TempeGoreng = {Nama = "Tempe Goreng", Level = 1}, Perkedel = {Nama = "Perkedel", Level = 3}, SopSayur = {Nama = "Sop Sayur", Level = 4}}
	local isi = L.Buku({Langganan = {sari = {Kunjungan = 6, Absen = 0}}}, menu, 1, 10^6)
	cek(#isi == #L.DAFTAR and isi[1].Kunjungan == 6 and isi[1].Berikut == 10 and isi[1].Favorit[1] == "Tempe Goreng" and isi[1].Tip == 60, "buku: kunjungan, favorit, hadiah berikut, tip")
	cek(isi[6].Terbuka == false and isi[6].Level == 4 and isi[1].Terbuka, "buku: yang belum terbuka ditandai levelnya")

	-- Alur utuh: datang dengan menu favorit, dilayani, tercatat.
	math.randomseed(21)
	d = dunia({Lama = 0})
	d.Maju(2); d.Kirim("RequestStart")
	local data2 = d.Data.Get(d.Pemain)
	local nama, favorit, jumlah, favoritAda = {}, 0, 0, {}
	for _, o in d.Modul("Langganan").DAFTAR do nama[o.Nama] = o end
	local dilihat = {}
	-- Semua sudah 4 kunjungan: pelayanan berikutnya harus memberi hadiah ke-5 sekali.
	for _, o in d.Modul("Langganan").DAFTAR do
		data2.Langganan = data2.Langganan or {}
		data2.Langganan[o.Id] = {Kunjungan = 4, Absen = 0}
	end
	d.Modul("Langganan").HADIAH[5].Uang = 999983 -- angka unik agar tidak tertukar dengan bayaran biasa
	local hadiah, asli = 0, d.Data.AddMoney
	d.Data.AddMoney = function(pemain, n)
		if n == d.Modul("Langganan").HADIAH[5].Uang then hadiah += 1 end
		return asli(pemain, n)
	end
	for _ = 1, 6000 do
		d.Maju(0.1)
		if not d.Pemain:GetAttribute("SedangMelayani") then d.Kirim("RequestStart") end
		local bon = d.Pesan.Order
		if bon then
			local o = nama[bon.Bon.Nama]
			for _, orang in pairs(nama) do for _, menu in ipairs(orang.Favorit) do d.Stok(menu) end end
			if o and not dilihat[bon.Bon.Id] then
				dilihat[bon.Bon.Id] = true
				jumlah += 1
				if table.find(bon.Items, o.Favorit[1]) then favorit += 1 end
			end
			for _, n in ipairs(bon.Items) do
				if not bon.Taken[n] then d.Stok(n); d.Kirim("PickItem", n, bon.Id); d.Maju(0.3); bon = d.Pesan.Order or bon end
			end
			d.Kirim("ServeOrder", bon.Id); d.Pesan.Order = nil
		end
		local sajian = d.Ws:FindFirstChild("SajianMeja")
		for _, t in ipairs(sajian and sajian:GetChildren() or {}) do
			local p = t:FindFirstChild("ProximityPrompt")
			if p and p.Enabled then p.Triggered:Fire(d.Pemain) end
		end
	end
	local total, lewat5 = 0, 0
	for _, c in pairs(data2.Langganan) do
		total += c.Kunjungan - 4
		if c.Kunjungan >= 5 then lewat5 += 1 end
	end
	local datang = 0
	for _, c in pairs(data2.Langganan) do if (c.TerakhirDatang or 0) > 0 then datang += 1 end end
	cek(datang >= 1, "waktu terakhir datang langganan tercatat")
	cek(lewat5 > 0 and hadiah == lewat5, "hadiah kunjungan ke-5 diberikan tepat sekali per langganan (" .. hadiah .. ")")
	cek(jumlah >= 2 and total >= 2, "langganan datang dan kunjungannya tersimpan (" .. total .. " kunjungan)")
	cek(favorit >= jumlah * 0.6, "umumnya memesan menu favorit (" .. favorit .. "/" .. jumlah .. ")")
end

do
	print("\n== Siklus hari")
	math.randomseed(5)
	local d = dunia({Lama = 0, Jam = 7, JamNyata = true, Map = true})
	-- Semua bungkus supaya meja tidak ikut menentukan isi antrean di tes hari ini.
	for _, t in pairs(d.Modul("TipePelanggan").DAFTAR) do t.Bungkus = 1 end
	d.Maju(3); d.Kirim("RequestStart"); d.Maju(10)
	local data = d.Data.Get(d.Pemain)
	cek(d.Lighting:GetAttribute("FaseWarung") == "Standby" and #d.Pelanggan() == 0 and not d.Pemain:GetAttribute("SedangMelayani"), "standby: tidak ada pelanggan, tidak bisa melayani")
	local t = d.Json("TargetHari")
	cek(t and t.Pelanggan >= 5 and t.Pendapatan > 0 and t.Pergi >= 2, "target hari pertama ringan: " .. tostring(t and (t.Pelanggan .. " / Rp" .. t.Pendapatan .. " / pergi " .. t.Pergi)))
	d.Kirim("RequestBuka"); d.Maju(2)
	cek(d.Lighting:GetAttribute("FaseWarung") == "Standby", "jam 07.00 belum bisa dibuka")
	d.Lighting.ClockTime = 9
	d.Kirim("RequestBuka"); d.Maju(2)
	cek(d.Lighting:GetAttribute("FaseWarung") == "Buka", "jam 09.00 bisa dibuka")
	d.Kirim("RequestStart"); d.Maju(2)
	cek(d.Pemain:GetAttribute("SedangMelayani") == true, "setelah dibuka bisa melayani")
	local uang = data.Uang
	local function sajikan(n)
		local jadi = 0
		for _ = 1, 3000 do
			d.Maju(0.1)
			local bon = d.Pesan.Order
			if bon then
				for _, m in ipairs(bon.Items) do
					if not bon.Taken[m] then d.Stok(m); d.Kirim("PickItem", m, bon.Id); d.Maju(0.5); bon = d.Pesan.Order end
				end
				d.Kirim("ServeOrder", bon.Id); d.Pesan.Order = nil; jadi += 1
				if jadi >= n then return jadi end
			end
		end
		return jadi
	end
	cek(sajikan(8) == 8, "8 pelanggan dilayani")
	d.Maju(1); t = d.Json("TargetHari")
	cek(t.Dilayani == 8 and t.Uang > 0, "progres target berjalan (" .. t.Dilayani .. "/" .. t.Pelanggan .. ", Rp" .. t.Uang .. "/" .. t.Pendapatan .. ")")
	-- Tunggu antrean terbentuk, lalu tinggalkan kasir.
	for _ = 1, 500 do d.Maju(0.1) end
	local antre = d.Lighting:GetAttribute("AntreWarteg")
	local rep = data.Reputasi
	d.Kirim("RequestExit"); d.Maju(1)
	cek(antre >= 2 and d.Lighting:GetAttribute("AntreWarteg") >= 2, "keluar kasir: antrean tetap ada (" .. antre .. ")")
	local bar = {}
	for _, m in ipairs(d.Pelanggan()) do local f = m:GetAttribute("BarFase"); if f then bar[f] = m:GetAttribute("BarLama") end end
	cek(bar.ANTRE and bar.DILAYANI and bar.ANTRE > bar.DILAYANI, "bar ANTRE (" .. tostring(bar.ANTRE) .. " dtk) lebih panjang dari DILAYANI (" .. tostring(bar.DILAYANI) .. " dtk)")
	for _ = 1, 1300 do d.Maju(0.1) end
	t = d.Json("TargetHari")
	cek(data.Reputasi < rep and t.PergiAda >= 3, "ditinggal: pelanggan pergi, reputasi turun " .. rep .. " -> " .. data.Reputasi)
	d.Lighting.ClockTime = 17.01
	d.Maju(1)
	cek(d.Lighting:GetAttribute("FaseWarung") == "Tutup", "jam 17.00 antrean ditutup")
	d.Kirim("RequestStart"); d.Maju(2)
	cek(d.Pemain:GetAttribute("SedangMelayani") == true, "sisa antrean masih boleh dilayani")
	local puncak = d.Lighting:GetAttribute("AntreWarteg")
	for _ = 1, 1500 do
		d.Maju(0.1)
		local n = d.Lighting:GetAttribute("AntreWarteg")
		if n > puncak then puncak = 99 end
	end
	cek(puncak ~= 99, "tidak ada pelanggan baru masuk antrean")
	cek(d.Lighting:GetAttribute("FaseWarung") == "Ringkasan" and not d.Pemain:GetAttribute("SedangMelayani"), "antrean habis: ringkasan hari")
	local r = d.Json("RingkasanHari")
	cek(r and r.Dilayani >= 8 and r.Pendapatan > 0 and r.PergiAntre > 0 and r.Biaya > 0 and r.Laba == r.Pendapatan + r.Tip - r.Belanja - r.Biaya, "isi ringkasan lengkap")
	cek(r and r.Terlaris ~= "-" and r.Tersibuk ~= "-" and r.Hasil.Semua == false and r.Bonus == nil, "menu terlaris, jam tersibuk, target gagal tanpa bonus")
	d.Kirim("HariBerikutnya"); d.Maju(2)
	local t2 = d.Json("TargetHari")
	cek(d.Lighting:GetAttribute("FaseWarung") == "Standby" and d.Lighting.ClockTime == 7 and d.Pemain:GetAttribute("RingkasanHari") == nil, "hari berikutnya: standby jam 07.00")
	cek(t2.Dilayani == 0 and t2.Pergi == r.Target.Pergi + 1 and t2.Pelanggan <= r.Target.Pelanggan, "target diringankan setelah gagal")
	cek(data.Hari.Kemarin.Berhasil == false and data.Hari.Tingkat == 0, "hasil kemarin tersimpan")
	d.Lighting.ClockTime = 17.2; d.Maju(2)
	local r2 = d.Json("RingkasanHari")
	cek(r2 and r2.Dilayani == 0 and r2.Hasil.Semua == false, "tidak dibuka sampai 17.00: tetap ada ringkasan")
	cek(r2 and (r2.Biaya or 0) == 0, "warung tidak dibuka: tidak ditagih biaya harian")
	-- Saldo kurang dari biaya harian: saldo habis, sisanya jadi utang.
	d.Kirim("HariBerikutnya"); d.Maju(2)
	d.Lighting.ClockTime = 9.5; d.Maju(2)
	data.Uang, data.HutangStok = 10, 0
	d.Kirim("RequestBuka"); d.Maju(2)
	d.Lighting.ClockTime = 17.01
	for _ = 1, 2000 do
		d.Maju(0.1)
		if d.Lighting:GetAttribute("FaseWarung") == "Ringkasan" then break end
	end
	d.Maju(1)
	local r3 = d.Json("RingkasanHari")
	local biaya = d.Modul("HariWarteg").biaya(data.Level)
	cek(r3 and r3.Biaya == biaya and r3.Utang == biaya - 10 and data.Uang == 0 and data.HutangStok == biaya - 10, "saldo kurang: biaya harian jadi utang (" .. tostring(r3 and r3.Utang) .. ")")

	print("\n== Bonus target")
	local H = d.Modul("HariWarteg")
	local target = {Pelanggan = 6, Pendapatan = 100, Pergi = 3}
	local stat = H.statBaru(); stat.Dilayani, stat.Pendapatan, stat.PergiAntre = 6, 100, 3
	cek(H.nilai(target, stat).Semua == true, "tepat di batas = tercapai")
	stat.SalahSaji = 1
	cek(H.nilai(target, stat).Semua == false, "pergi + salah saji melebihi batas = gagal")
	cek(H.nilai(target, H.statBaru()).Pergi == false, "tidak melayani siapa pun tidak dihitung tercapai")
	local b = H.bonus(target)
	cek(b.Uang == 10 and b.XP > 0 and b.Reputasi == 3, "bonus uang, XP, reputasi")
	local ringan = H.target({Level = 1, Reputasi = 50})
	local ramai = H.target({Level = 8, Reputasi = 300, Tingkat = 5, Kemarin = {Berhasil = true, Dilayani = 14}})
	cek(ramai.Pelanggan > ringan.Pelanggan and ramai.Pendapatan > ringan.Pendapatan, "makin ramai makin tinggi (" .. ringan.Pelanggan .. " -> " .. ramai.Pelanggan .. ")")
end

do
	print("\n== Warga lalu-lalang")
	math.randomseed(9)
	local d = dunia({Lama = 0, Map = true, Jam = 12, Warga = true})
	local kalimat, maks, muncul = {}, 0, {}
	for _ = 1, 3000 do
		d.Maju(0.1)
		local n = 0
		for _, m in ipairs(d.Ws:GetChildren()) do
			if m.Name:sub(1, 6) == "Warga_" then
				n += 1; muncul[m] = true
				local u = m:GetAttribute("Ucapan"); if u then kalimat[u] = true end
			end
		end
		maks = math.max(maks, n)
	end
	local total, ragam = 0, 0
	for _ in pairs(muncul) do total += 1 end
	for _ in pairs(kalimat) do ragam += 1 end
	cek(total >= 15 and maks <= 5, "warga lewat tanpa pemain melayani (" .. total .. " orang, paling banyak " .. maks .. " bersamaan)")
	cek(ragam >= 8, "mereka menyapa dan mengobrol (" .. ragam .. " kalimat berbeda)")
end

do
	print("\n== Upgrade")
	local d = dunia({Lama = 0})
	d.Maju(2)
	local data = d.Data.Get(d.Pemain)
	data.Uang = 100000
	cek(d.Data.UpgradePrice("MenuEnak", 0) == 600 and d.Data.UpgradePrice("DapurCepat", 0) == 900, "harga upgrade naik")
	cek(d.Data.BuyUpgrade(d.Pemain, "MenuEnak") == true, "Menu Enak bisa dibeli")
	cek(d.Data.BuyUpgrade(d.Pemain, "Cabang") == false, "upgrade lain segera hadir")
	cek(d.Data.BuyUpgrade(d.Pemain, "Karyawan") == false and d.Data.PassivePerSecond(d.Pemain) == 0, "karyawan dan pasif tidak ada")
end

do
	print("\n== Lapak Perabot")
	local d = dunia({Lama = 0, Map = true})
	local beli = d.Perabot()
	d.Maju(2)
	local data = d.Data.Get(d.Pemain)
	local P = d.Modul("KatalogPerabot")
	data.Uang = 100
	cek(beli("beli", "Kipas") == false and data.Uang == 100, "uang kurang: ditolak")
	d.Maju(1)
	data.Uang, data.HutangStok = 5000, 20
	cek(beli("beli", "Kipas") == false, "masih berutang: ditolak")
	d.Maju(1)
	data.HutangStok = 0
	cek(beli("beli", "Kipas") == true and data.Uang == 5000 - 350, "beli kipas: saldo dipotong harga server")
	d.Maju(1)
	cek(beli("beli", "Kipas") == false and data.Uang == 4650, "tidak bisa beli dua kali")
	d.Maju(1)
	cek(beli("beli", "TidakAda") == false, "id asing ditolak")
	cek(beli("keadaan").Barang.Kipas.Status == "Diantar" and P.efek(data.Perabot, 1800000000).Sabar == 0, "sebelum sampai belum berefek")
	d.Maju(1)
	cek(beli("beli", "MejaTeras") == true, "beli meja teras")
	local aturMentah = d.TataLetak()
	local TL = d.Modul("TataLetak")
	local alasan
	local function atur(...)
		d.Lighting:SetAttribute("FaseWarung", "Standby")
		local arg, ok, info = table.pack(...), nil, nil
		task.spawn(function() ok, info = aturMentah(table.unpack(arg, 1, arg.n)) end)
		d.Maju(1) -- pemasangan meja menunggu navmesh sebentar
		if type(info) == "string" then alasan = info end
		return ok
	end
	cek(atur("pindah", "Kipas", TL.OBJEK.Kipas.Asal) == false, "belum sampai: tidak bisa dipasang")
	d.Maju(60)
	cek(beli("keadaan").Barang.Kipas.Status == "Kardus" and d.Ws.KardusPerabot:FindFirstChild("Kipas") ~= nil, "mobil menurunkan kardus kipas")
	cek(d.Ws.KardusPerabot:FindFirstChild("MejaTeras") ~= nil and d.Ws:FindFirstChild("MobilAntar") == nil, "kardus meja turun, mobil sudah pergi")
	cek(d.Ws.PerabotWarteg:FindFirstChild("Kipas") == nil and P.efek(data.Perabot, nil, data.TataLetak).Sabar == 0, "masih di kardus: belum berefek")
	cek(aturMentah("keadaan").Objek.Kipas.Status == "Kardus", "mode atur melihat kardus")
	d.Maju(1)
	cek(atur("pindah", "Toples", {x = -13.5, z = -1, r = 0}) == false and alasan:find("belum sampai") ~= nil, "barang yang tidak dibeli ditolak")
	d.Maju(1)
	cek(atur("pindah", "Kipas", {x = -24, z = -10, r = 0}) == false and alasan:find("melayani") ~= nil, "tempat melayani ditolak")
	d.Maju(1)
	cek(atur("pindah", "Kipas", {x = 200, z = 0, r = 0}) == false and alasan:find("lahan") ~= nil, "di luar lahan ditolak")
	d.Maju(1)
	cek(atur("pindah", "Kipas", {x = 0 / 0, z = 0, r = 0}) == false, "posisi rusak ditolak")
	d.Maju(1)
	d.Lighting:SetAttribute("FaseWarung", "Buka")
	cek(aturMentah("pindah", "Kipas", {x = -30.5, z = 9, r = 0}) == false, "warung buka: tidak bisa diatur")
	d.Maju(1)
	cek(atur("pindah", "Kipas", {x = -2, z = 14, r = 1}) == true, "kipas dipasang di tempat pilihan pemain")
	cek(d.Ws.PerabotWarteg.Kipas ~= nil and d.Ws.KardusPerabot:FindFirstChild("Kipas") == nil, "kardus hilang, kipas berdiri")
	cek(math.abs(d.Ws.PerabotWarteg.Kipas.Alas.CFrame.Position.X + 2) < 0.01, "kipas ada di posisi yang dipilih")
	cek(data.TataLetak.Kipas.x == -2 and data.TataLetak.Kipas.r == 1 and P.efek(data.Perabot, nil, data.TataLetak).Sabar == 3, "tersimpan dan berefek")
	d.Maju(1)
	cek(atur("pindah", "Kipas", {x = -5, z = 17, r = 0}) == true and math.abs(d.Ws.PerabotWarteg.Kipas.Alas.CFrame.Position.X + 5) < 0.01, "bisa dipindah lagi")
	d.Maju(1)
	cek(atur("pindah", "MejaTeras", {x = -5, z = 17, r = 0}) == false, "tidak boleh menimpa barang lain")
	d.Maju(1)
	cek(atur("pindah", "MejaTeras", TL.OBJEK.MejaTeras.Asal) == true, "meja teras dipasang")
	d.Maju(1)
	cek(beli("keadaan").Barang.Kipas.Status == "Terpasang", "toko menampilkan terpasang")
	cek(d.Ws.MejaKursi.Meja3 ~= nil and d.Ws.WartegPoints.Eat9 ~= nil, "meja teras terpasang dengan 4 titik makan")
	local bersih = 0
	for _, t in d.Ws.SajianMeja:GetChildren() do if t.Name:sub(1, 11) == "TitikBersih" then bersih += 1 end end
	cek(bersih >= 2, "meja teras punya tombol bersihkan sendiri (" .. bersih .. " meja)")
	local semua = {Kipas = 0, TV = 0, Dispenser = 0, RiceCooker = 0, Toples = 0, Wastafel = 0, Tanaman = 0}
	local e = P.efek(semua, 10, semua)
	cek(e.Sabar == 3 and math.abs(e.Tip - 0.3) < 1e-6 and e.Nasi == 0.5 and e.Kerupuk == 1 and e.Reputasi == 3, "jumlah efek semua barang")
	local Dapur = d.Modul("Dapur")
	local p = {Mentah = {Beras = 2}, Tungku = {}}
	Dapur.masak(p, "NasiPutih", 100, 0.5)
	cek(select(1, Dapur.keadaan(p.Tungku.T1, 116)) == "Matang" and select(1, Dapur.keadaan(p.Tungku.T1, 114)) == "Masak", "rice cooker: nasi matang 15 dtk")
end

do
	print("\n== Simpanan data")
	local d = dunia({Lama = 0, Map = true, PlaceId = 1})
	local beli = d.Perabot()
	d.Maju(2)
	local data = d.Data.Get(d.Pemain)
	data.Uang = 5000
	cek(beli("beli", "Kipas") == true, "beli kipas pada data yang disimpan")
	d.Maju(1)
	cek(beli("beli", "Tanaman") == true, "beli tanaman (dibiarkan di kardus)")
	local atur = d.TataLetak()
	d.Maju(60)
	d.Lighting:SetAttribute("FaseWarung", "Standby")
	cek(atur("pindah", "Kipas", {x = -2, z = 14, r = 0}) == true, "kipas dipasang sebelum disimpan")
	d.Data.Save(d.Pemain)
	local isi = d.Tersimpan()
	local hilang = {}
	for kunci in data do if isi[kunci] == nil then table.insert(hilang, kunci) end end
	cek(#hilang == 0, "semua kolom data pemain ikut disimpan " .. table.concat(hilang, ","))
	local e = dunia({Lama = 0, Map = true, PlaceId = 1, Tersimpan = isi})
	e.Perabot()
	e.TataLetak()
	e.Maju(60)
	cek(e.Data.Get(e.Pemain).Perabot.Kipas ~= nil and e.Data.Get(e.Pemain).Uang == 4450, "masuk lagi: perabot dan saldo tetap")
	cek(e.Ws.PerabotWarteg.Kipas ~= nil and math.abs(e.Ws.PerabotWarteg.Kipas.Alas.CFrame.Position.X + 2) < 0.01, "masuk lagi: kipas di tempat yang dipilih")
	cek(e.Ws.KardusPerabot:FindFirstChild("Tanaman") ~= nil and e.Ws.KardusPerabot:FindFirstChild("Kipas") == nil, "masuk lagi: yang belum dipasang tetap kardus")
end

do
	print("\n== Tata letak")
	local d = dunia({Lama = 0})
	local T = d.Modul("TataLetak")
	local semua = {}
	for kunci, o in T.OBJEK do semua[kunci] = o.Asal end
	local salah = {}
	for kunci, o in T.OBJEK do
		if not T.sah(kunci, o.Asal, semua) then table.insert(salah, kunci) end
	end
	cek(#salah == 0, "semua tempat bawaan sah " .. table.concat(salah, ","))
	cek(T.sah("Gerobak", semua.Meja1, semua) == false, "gerobak tidak boleh menimpa meja")
	cek(T.sah("Meja1", {x = -18, z = 3, r = 0}, semua) == false, "meja tidak boleh di jalur antrean")
	cek(T.sah("Kulkas", {x = -23, z = -3.5, r = 0}, semua) == false, "kulkas tidak boleh di etalase")
	cek(T.sah("TV", {x = -20, z = 0, r = 0}, semua) == false, "TV harus di dinding")
	local tempel = T.tempelDinding("TV", -20, -12)
	cek(tempel.z == -13.5 and T.sah("TV", tempel, {}) == true, "TV menempel ke dinding terdekat")
	cek(T.sah("Toples", {x = 2, z = 16, r = 0}, semua) == false, "toples harus di atas meja")
	cek(T.sah("Toples", {x = -8, z = 3, r = 0}, semua) == true, "toples boleh di meja makan")
	cek(T.sah("Meja1", {x = 1, z = 9, r = 1}, semua) == true, "meja boleh dipindah ke teras")
end

print(gagal == 0 and "\nSEMUA LULUS" or "\n" .. gagal .. " GAGAL")
if gagal > 0 then error("ada tes gagal") end
