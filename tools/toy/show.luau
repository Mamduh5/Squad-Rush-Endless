-- Lines the models up for a look (Edit). Returns nothing useful; remove Workspace.ToyShow afterwards.
local T = game.ReplicatedStorage.Toy
local old = workspace:FindFirstChild("ToyShow") if old then old:Destroy() end
local f = Instance.new("Folder") f.Name = "ToyShow" f.Parent = workspace
local function put(names, at, scale)
	for _, n in names do
		local p = T[n]:Clone()
		local rest = p:GetAttribute("Rest")
		p.Size *= scale or 1
		p.CFrame = at * (rest.Rotation + rest.Position * (scale or 1))
		p.CastShadow = true p.Parent = f
	end
end
local floor = Instance.new("Part") floor.Anchored = true floor.Size = Vector3.new(120, 1, 120) floor.Position = Vector3.new(0, -0.5, -600) floor.Color = Color3.fromRGB(214, 160, 104) floor.Material = Enum.Material.SmoothPlastic floor.Parent = f
local C, A = CFrame.new, CFrame.Angles
local turn = A(0, math.pi, 0)
local function soldier(gun, at) put({ "SoldierBody", "SoldierArms" .. gun, "SoldierLegL", "SoldierLegR" }, at) end
for i, g in { "Rifle", "Shotgun", "MachineGun", "Sniper", "Rocket" } do
	soldier(g, C(-14 + i * 3.2, 0, -600) * A(0, math.pi - 0.5, 0))
	soldier(g, C(-14 + i * 3.2, 0, -606) * A(0, 0.35, 0))
end
put({ "GruntBody", "GruntArmL", "GruntArmR", "GruntLegL", "GruntLegR" }, C(6, 0, -600) * A(0, math.pi - 0.4, 0), 1.06)
put({ "GruntBody", "GruntArmL", "GruntArmR", "GruntLegL", "GruntLegR" }, C(9, 0, -600) * A(0, math.pi + 0.5, 0), 1.06)
put({ "BruteBody", "BruteArmL", "BruteArmR", "BruteLegL", "BruteLegR", "BruteCrown" }, C(18, 0, -604) * A(0, math.pi - 0.35, 0), 3)
local function boss(at, automaton)
	if automaton then
		put({ "AutomatonBody", "AutomatonHead", "AutomatonArmL", "AutomatonArmR", "AutomatonLegL", "AutomatonLegR" }, at, 3)
		put({ "BruteKey" }, at * C(0, 2.7 * 3, 1.1 * 3) * A(0.5, 0, 0), 3)
		put({ "Cog" }, at * C(0, 2.5 * 3, -0.86 * 3), 0.66 * 3)
	else
		put({ "DestroyerHull", "DestroyerTurret", "DestroyerGun", "DestroyerJaw" }, at, 3)
		put({ "BruteKey" }, at * C(0, 1.8 * 3, 2.3 * 3) * A(0.3, 0, 0), 3)
	end
end
if T:FindFirstChild("DestroyerHull") then
	boss(C(38, 0, -604) * A(0, math.pi - 0.5, 0)) boss(C(56, 0, -604) * A(0, math.pi + 0.5, 0), true)
	put({ "Cog" }, C(66, 3.5, -596), 3.5) put({ "Shell" }, C(47, 2, -592) * A(0, 1.2, 0), 1.6)
end
put({ "BruteKey" }, C(18, 0, -604) * A(0, math.pi - 0.35, 0) * C(0, 2.1 * 3, 0.75 * 3) * A(0.5, 0, 0), 3)
put({ "TankHull", "TankTurret", "TankGun" }, C(-20, 0, -602) * A(0, math.pi - 0.55, 0))
for i, turnBy in { math.pi - 0.45, math.pi + 0.6 } do
	put({ "RunnerBody", "RunnerLegL", "RunnerLegR" }, C(5 + i * 3, 0, -594) * A(0, turnBy, 0), 1.2)
	put({ "HeavyBody", "HeavyArmL", "HeavyArmR", "HeavyLegL", "HeavyLegR" }, C(-13 + i * 4.4, 0, -592) * A(0, turnBy, 0), 1.35)
end
for i, n in { "Tent", "Chest", "Board" } do put({ n }, C(-52 + i * 20, 0, -616) * A(0, math.pi - 0.25, 0)) end
if T:FindFirstChild("Store") then
	put({ "Store" }, C(-16, 0, -575) * A(0, math.pi - 0.2, 0)) put({ "Lab" }, C(12, 0, -575) * A(0, math.pi + 0.2, 0))
	for i = 1, 3 do put({ "PackCoin" .. i }, C(-22 + i * 8, 0, -558) * A(0, math.pi, 0)) put({ "PackGem" .. i }, C(4 + i * 8, 0, -558) * A(0, math.pi, 0)) end
end
put({ "Gem" }, C(3, 1.5, -592) * A(0, math.pi, 0))
local x, z = -40, -640
for _, p in T:GetChildren() do
	if p.Name:match("^Thing") or p.Name:match("^Crate") or p.Name:match("^Gate") or p.Name == "Ruler" or p.Name == "Barricade" then
		local w = p.Size.X
		put({ p.Name }, C(x + w / 2, 0, z) * A(0, math.pi, 0))
		x += w + 2.5
		if x > 40 then x = -40 z -= 22 end
	end
end
return "shown"
