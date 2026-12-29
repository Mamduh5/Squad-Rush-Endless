-- Run in Studio Edit after the scenery exists: tinted copies, so streets are not all alike.
local scenery = game.ReplicatedStorage.Assets.Scenery
local TINTS = {
	Car = { CarRed = Color3.fromRGB(255, 196, 184), CarGold = Color3.fromRGB(255, 232, 170), CarBlue = Color3.fromRGB(190, 210, 255) },
	Tree = { TreeGold = Color3.fromRGB(255, 226, 120) },
	Container = { ContainerDark = Color3.fromRGB(205, 215, 235) },
	Shop = { ShopPale = Color3.fromRGB(235, 235, 245) },
}
local made = {}
for base, list in TINTS do
	for name, tint in list do
		local old = scenery:FindFirstChild(name)
		if old then old:Destroy() end
		local copy = scenery[base]:Clone()
		copy.Name = name
		for _, d in copy:GetDescendants() do
			if d:IsA("MeshPart") then
				local s = Instance.new("SurfaceAppearance")
				s.ColorMap = d.TextureID
				s.Color = tint
				s.Parent = d
			end
		end
		copy.Parent = scenery
		table.insert(made, name)
	end
end
return table.concat(made, ", ")
