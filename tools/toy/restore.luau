-- Rebuilds ReplicatedStorage.Toy from the stored mesh assets in assets.luau (Edit).
-- Pass a name to build a copy beside it for comparison instead.
local as = ...
local AssetService = game:GetService("AssetService")
local list = loadstring(game:GetService("HttpService"):GetAsync("http://localhost/file/tools/toy/assets.luau"))()
local toy = Instance.new("Folder")
toy.Name = as or "Toy"
local running, count, failed = 0, 0, {}
for name, a in list do
	while running >= 8 do task.wait() end
	running += 1
	task.spawn(function()
		local ok, p = pcall(AssetService.CreateMeshPartAsync, AssetService, Content.fromUri(`rbxassetid://{a[1]}`), { CollisionFidelity = Enum.CollisionFidelity.Box })
		if ok then
			local rest = CFrame.new(a[2], a[3], a[4])
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CFrame = name, true, false, false, false, rest
			p.Material, p.Reflectance, p.Color = Enum.Material.SmoothPlastic, a[5], Color3.new(1, 1, 1)
			p:SetAttribute("Rest", rest) p:SetAttribute("Asset", a[1]) p:SetAttribute("Tris", a[6])
			p.Parent = toy
			count += 1
		else table.insert(failed, name .. ": " .. tostring(p)) end
		running -= 1
	end)
end
while running > 0 do task.wait() end
toy:SetAttribute("Count", count)
if not as and #failed == 0 then
	local old = game.ReplicatedStorage:FindFirstChild("Toy")
	if old then old:Destroy() end
end
toy.Parent = game.ReplicatedStorage
return `{count} built; failed: {table.concat(failed, "; ")}`
