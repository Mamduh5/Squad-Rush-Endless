-- Stores freshly baked meshes as Roblox mesh assets and points ReplicatedStorage.Toy at them.
-- Roblox cannot version mesh assets yet, so every revision is a new asset: store only what is
-- finished. Args: names or nil.
local want = ...
local AssetService = game:GetService("AssetService")
local toy = game.ReplicatedStorage.Toy
local done, failed, queue = {}, {}, {}
for name, mesh in _G.toyMeshes do
	if toy:FindFirstChild(name) and (not want or table.find(want, name)) then table.insert(queue, { name, mesh }) end
end
table.sort(queue, function(a, b) return a[1] < b[1] end)
local start, running = os.clock(), 0
local function one(name, mesh)
	local part = toy[name]
	for _ = 1, 4 do
		local ok, result = pcall(AssetService.CreatePlatformContentAsync, AssetService, mesh, Enum.AssetType.Mesh, { Name = "Toy " .. name, Description = "Toy model part" })
		if ok then
			local made, new = pcall(AssetService.CreateMeshPartAsync, AssetService, result, { CollisionFidelity = Enum.CollisionFidelity.Box })
			if not made then failed[name] = tostring(new) return end
			new.Name, new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch = name, true, false, false, false
			new.Material, new.Reflectance, new.Color, new.CFrame, new.Size = part.Material, part.Reflectance, part.Color, part.CFrame, part.Size
			for k, v in part:GetAttributes() do new:SetAttribute(k, v) end
			new:SetAttribute("Asset", tonumber(result.Uri:match("(%d+)")))
			part:Destroy()
			new.Parent = toy
			_G.toyMeshes[name] = nil
			table.insert(done, name)
			return
		end
		local code = if typeof(result) == "table" then result.Code else tostring(result)
		failed[name] = `{code} {if typeof(result) == "table" then result.Message else ""}`
		if code == "RateLimited" then task.wait(result.RetryAfter or 20) else return end
	end
end
for _, q in queue do
	while running >= 4 do task.wait(0.1) end
	if os.clock() - start > 220 then break end
	running += 1
	task.spawn(function() one(q[1], q[2]) running -= 1 end)
end
while running > 0 do task.wait(0.1) end
for _, n in done do failed[n] = nil end
return `{#done} of {#queue} stored in {math.floor(os.clock() - start)} s; failed: {game:GetService("HttpService"):JSONEncode(failed)}`
