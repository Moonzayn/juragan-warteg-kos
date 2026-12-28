--[[ Pemasang piring & minuman (mode Edit). Aman dijalankan ulang.
Gelas hias tetap di meja makan diarsipkan supaya tidak bertabrakan dengan gelas
pesanan yang digambar MejaWarteg. ]]
local SS = game:GetService("ServerStorage")
local arsip = SS:FindFirstChild("_ArsipAsetLama") or Instance.new("Folder")
arsip.Name, arsip.Parent = "_ArsipAsetLama", SS
local hias = workspace:FindFirstChild("HiasanSajiJW")
local n = 0
for _, nama in {"EsTeh", "EsJeruk", "TehHangat"} do
	local d = hias and hias:FindFirstChild(nama)
	if d then
		d:SetAttribute("AsalArsip", "Workspace.HiasanSajiJW")
		d.Parent = arsip
		n += 1
	end
end
return "gelas hias diarsipkan: " .. n
