-- Alat uji sementara (Play di Studio saja). Jangan dipasang di game yang dirilis.
local RS = game:GetService("ReplicatedStorage")
local DS = require(game:GetService("ServerScriptService"):WaitForChild("DataService"))
local hasil = Instance.new("StringValue") hasil.Name = "_UjiServer" hasil.Parent = RS
local errs, contoh = 0, ""
game:GetService("LogService").MessageOut:Connect(function(m, t)
	if t == Enum.MessageType.MessageError then errs += 1 contoh = m:sub(1, 120) end
end)
local n, total, maks = 0, 0, 0
game:GetService("RunService").Heartbeat:Connect(function(dt) n += 1 total += dt maks = math.max(maks, dt) end)
game.Players.PlayerAdded:Connect(function() end)
while task.wait(1) do
	local p = game.Players:GetPlayers()[1]
	local d = p and DS.Get(p)
	if d and d.Level < 6 then d.Level = 6 DS.AddMoney(p, 0) end
	hasil.Value = ("server err=%d hb=%.1fms maks=%.0fms mem=%.0fMB %s"):format(errs, total / math.max(n, 1) * 1000, maks * 1000, game:GetService("Stats"):GetTotalMemoryUsageMb(), contoh)
end
