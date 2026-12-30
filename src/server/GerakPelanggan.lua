--[[
GerakPelanggan: menjalankan NPC di atas JalurNPC dan menghitung rute.
Server hanya menulis satu atribut per perjalanan dan satu PivotTo saat tiba.
Lama jalan dihitung dari panjang rute, jadi NPC tidak bisa menunggu selamanya
pada tween atau MoveToFinished yang tidak pernah selesai.
]]
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jalur = require(ReplicatedStorage:WaitForChild("JalurNPC", 10))

local Gerak = {}
local aktif = setmetatable({}, {__mode = "k"}) -- [model] = jalur terakhir

local function yawModel(model)
	local arah = model:GetPivot().LookVector
	return Jalur.YawKeArah(arah.X, arah.Z)
end

-- Posisi dan yaw sebenarnya saat ini, termasuk di tengah jalan.
function Gerak.Posisi(model)
	local jalur = aktif[model]
	if jalur then
		local posisi, yaw = Jalur.Contoh(jalur, workspace:GetServerTimeNow())
		return posisi, yaw
	end
	return model:GetPivot().Position, yawModel(model)
end

function Gerak.Siapkan(model, posisi, yaw)
	for _, bagian in ipairs(model:GetDescendants()) do
		if bagian:IsA("BasePart") then
			bagian.Anchored = true
			bagian.CanCollide = false
			bagian.CanTouch = false
			bagian.CanQuery = false
		end
	end
	model:PivotTo(CFrame.new(posisi) * CFrame.Angles(0, yaw, 0))
	aktif[model] = Jalur.Buat(workspace:GetServerTimeNow(), 1, yaw, yaw, {posisi})
end

-- Diisi MelayaniServer: function(model, namaKlip).
Gerak.Animasi = function() end

-- Diisi MelayaniServer: function(a, b) -> true bila garisnya memotong antrean.
Gerak.Terlarang = function() return false end

-- Ada NPC lain yang sedang berada di, atau sedang menuju, titik ini?
function Gerak.AdaOrang(titik, jarak, kecuali)
	local sekarang = workspace:GetServerTimeNow()
	for model, jalur in pairs(aktif) do
		if model ~= kecuali and model.Parent and ((Jalur.Contoh(jalur, sekarang) - titik).Magnitude < jarak
			or (jalur.Titik[#jalur.Titik] - titik).Magnitude < jarak) then
			return true
		end
	end
	return false
end

local JARAK_AMAN = 2 -- stud antar pusat badan
local LANGKAH, HORIZON = 0.25, 24 -- detik
local GESER = {0, 2.4, -2.4, 4.8, -4.8}
local TUNDA = {0, 0.5, 1, 1.5, 2, 3, 4, 5, 6, 8}

-- Titik tengah rute digeser ke samping; nil bila gesernya menabrak dinding/meja.
-- "tetap" titik pertama tidak digeser (lajur keluar di samping antrean).
local function geserRute(semua, geser, tetap)
	if geser == 0 then return semua end
	if tetap == math.huge then return nil end
	local hasil = {}
	for index = 1, math.min(tetap, #semua - 2) do table.insert(hasil, semua[index]) end
	local titik = {}
	for index = #hasil + 1, #semua do table.insert(titik, semua[index]) end
	table.insert(hasil, titik[1])
	local tengah = {}
	for index = 2, #titik - 1 do table.insert(tengah, titik[index]) end
	if #tengah == 0 then
		if (titik[#titik] - titik[1]).Magnitude < 6 then return nil end
		tengah = {titik[1]:Lerp(titik[#titik], 0.3), titik[1]:Lerp(titik[#titik], 0.7)}
	end
	for index, t in ipairs(tengah) do
		local arah = (tengah[index + 1] or titik[#titik]) - (index > 1 and tengah[index - 1] or titik[1])
		arah = Vector3.new(arah.X, 0, arah.Z)
		if arah.Magnitude < 0.05 then return nil end
		table.insert(hasil, t + arah.Unit:Cross(Vector3.yAxis) * geser)
	end
	table.insert(hasil, titik[#titik])
	local tinggi = Vector3.new(0, 1.5, 0)
	for index = 2, #hasil do
		if index > tetap + 1 and Gerak.Terlarang(hasil[index - 1], hasil[index]) then return nil end
		if workspace:Raycast(hasil[index - 1] + tinggi, hasil[index] - hasil[index - 1]) then return nil end
	end
	return hasil
end

-- Pilih geseran + tunda pertama yang tidak bertabrakan dengan jalur NPC lain.
-- Posisi NPC lain dihitung sekali per langkah waktu, jadi murah.
local function rencanakan(model, titik, laju, yaw, yawAkhir, opsi)
	local tetap, tundaMaks = opsi.Tetap or 0, opsi.Tunda
	local sekarang = workspace:GetServerTimeNow()
	local lain = {}
	for m, jalur in pairs(aktif) do
		if m ~= model and m.Parent then
			-- Yang pulang hilang di ujung rute; yang singgah di gerbang segera maju.
			-- Keduanya tidak dianggap menghalangi titik itu selamanya.
			local habis = m:GetAttribute("Pulang") and jalur.Mulai + jalur.Durasi
				or jalur.Singgah and jalur.Mulai + jalur.Durasi + 1 or math.huge
			local jejak = {}
			for i = 0, HORIZON / LANGKAH do
				local p = Jalur.Contoh(jalur, sekarang + i * LANGKAH)
				local saat = sekarang + i * LANGKAH
				if saat > habis then break end
				if jalur.Singgah and saat < jalur.Mulai then continue end -- belum terlihat
				jejak[i + 1] = p
			end
			table.insert(lain, jejak)
		end
	end
	local terbaik, nilaiTerbaik
	for _, geser in ipairs(GESER) do
		local rute = geserRute(titik, geser, tetap)
		if not rute then continue end
		for _, tunda in ipairs(TUNDA) do
			if tunda > tundaMaks then break end
			local jalur = Jalur.Buat(sekarang + tunda, laju, yaw, yawAkhir, rute)
			local bentrok = 0
			for i = (opsi.Singgah and tunda or 0) / LANGKAH, math.min(HORIZON, tunda + jalur.Durasi + (opsi.Singgah and 1 or 0)) / LANGKAH do
				local p = Jalur.Contoh(jalur, sekarang + i * LANGKAH)
				for _, jejak in ipairs(lain) do
					local q = jejak[i + 1]
					if q then
						local x, z = p.X - q.X, p.Z - q.Z
						if x * x + z * z < JARAK_AMAN * JARAK_AMAN then bentrok += 1 end
					end
				end
			end
			if not nilaiTerbaik or bentrok < nilaiTerbaik then terbaik, nilaiTerbaik = jalur, bentrok end
			if bentrok == 0 then return jalur end
		end
	end
	return terbaik
end

-- Jalan dari posisi sekarang lewat titik-titik. Menunggu sampai tiba.
-- opsi nil = langsung jalan persis di rute. Dengan opsi, rute direncanakan agar
-- tidak menembus NPC lain: Tunda = paling lama menunggu (detik), Tetap = jumlah
-- titik awal yang tidak boleh digeser (math.huge = semua), Singgah = titik akhir
-- hanya dilewati sebentar. false bila model hilang atau perjalanan diganti.
function Gerak.Jalan(model, titik, laju, yawAkhir, opsi)
	if not model.Parent then return false end
	local sekarang = workspace:GetServerTimeNow()
	local posisi, yaw = Gerak.Posisi(model)
	local semua = {posisi}
	for _, t in ipairs(titik) do table.insert(semua, t) end
	local jalur = opsi and rencanakan(model, semua, laju, yaw, yawAkhir, opsi)
		or Jalur.Buat(sekarang, laju, yaw, yawAkhir, semua)
	jalur.Singgah = opsi ~= nil and opsi.Singgah == true
	aktif[model] = jalur
	model:SetAttribute("LajuJalan", laju)
	model:SetAttribute(Jalur.ATRIBUT, Jalur.Tulis(jalur))
	local tunda = jalur.Mulai - sekarang
	if tunda > 0 then
		if model:GetAttribute("KlipNPC") == "Jalan" then Gerak.Animasi(model, "AntreIdle") end
		task.wait(tunda)
		if aktif[model] ~= jalur or not model.Parent then return false end
	end
	Gerak.Animasi(model, "Jalan")
	task.wait(jalur.Durasi)
	if aktif[model] ~= jalur or not model.Parent then return false end
	model:PivotTo(CFrame.new(jalur.Titik[#jalur.Titik]) * CFrame.Angles(0, jalur.YawAkhir, 0))
	return true
end

function Gerak.Lupakan(model)
	aktif[model] = nil
end

-- Rute statis dari a ke b mengitari meja/dinding. Ketinggian mengikuti kedua
-- ujung. Gagal mencari rute = garis lurus, tidak pernah error.
local simpanan = {}
function Gerak.Rute(kunci, a, b)
	if simpanan[kunci] then return simpanan[kunci] end
	local titik = {}
	local ok, status = pcall(function()
		local path = PathfindingService:CreatePath({AgentRadius = 1.3, AgentHeight = 5.5, AgentCanJump = false})
		path:ComputeAsync(a, b)
		if path.Status ~= Enum.PathStatus.Success then return path.Status.Name end
		local waypoint = path:GetWaypoints()
		local total, ditempuh = 0, 0
		for index = 2, #waypoint do
			total += (waypoint[index].Position - waypoint[index - 1].Position).Magnitude
		end
		for index = 2, #waypoint - 1 do
			local p = waypoint[index].Position
			ditempuh += (p - waypoint[index - 1].Position).Magnitude
			table.insert(titik, Vector3.new(p.X, a.Y + (b.Y - a.Y) * ditempuh / math.max(total, 0.01), p.Z))
		end
		return "Success"
	end)
	table.insert(titik, b)
	if ok and status == "Success" then
		simpanan[kunci] = titik
	else
		warn("[GerakPelanggan] Rute " .. kunci .. " tidak ditemukan (" .. tostring(status) .. "), pakai garis lurus.")
		simpanan[kunci] = titik
		task.delay(60, function() simpanan[kunci] = nil end) -- coba lagi nanti
	end
	return titik
end

-- Meja atau penghalang dipindah: rute lama tidak berlaku lagi.
function Gerak.LupakanRute() table.clear(simpanan) end

return Gerak
