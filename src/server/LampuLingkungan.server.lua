-- Lampu jalan environment: menyala malam atau hujan, mengikuti CuacaState.
local state = game:GetService("ReplicatedStorage"):WaitForChild("CuacaState")
local folder = workspace:WaitForChild("EnvironmentTerpasang")
local terakhir
local function perbarui()
	local nyala = state:GetAttribute("Fase") == "Malam" or state:GetAttribute("Cuaca") == "Hujan"
	if nyala == terakhir then return end
	terakhir = nyala
	for _, d in folder:GetDescendants() do
		if d:IsA("PointLight") then d.Enabled = nyala
		elseif d.Name == "BohlamWarm" then d.Material = nyala and Enum.Material.Neon or Enum.Material.SmoothPlastic end
	end
end
state.AttributeChanged:Connect(perbarui)
perbarui()
