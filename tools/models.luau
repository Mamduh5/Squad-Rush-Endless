-- Builds the original character models (Edit mode) into ReplicatedStorage.Assets.
-- Each piece is one solid mesh with baked colours; "Rest" is its pose relative to the
-- unit's feet, facing -Z. Re-run any time; it replaces only the pieces it names.
local assets = game.ReplicatedStorage:FindFirstChild("Assets") or Instance.new("Folder")
assets.Name = "Assets"
assets.Parent = game.ReplicatedStorage
local rgb = Color3.fromRGB
local function part(shape, size, cf, color)
	local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	if shape ~= "Wedge" then p.Shape = Enum.PartType[shape] end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local function limb(from, to, width, color)
	local d = to - from
	return part("Cylinder", V(d.Magnitude, width, width), CFrame.lookAt((from + to) / 2, to) * A(0, math.pi / 2, 0), color)
end
local function block(p, s, color, r) return part("Block", s, C(p) * (r or C()), color) end
local function drum(p, height, width, color) return part("Cylinder", V(height, width, width), C(p) * A(0, 0, math.pi / 2), color) end -- upright
local function beam(from, to, width, color) return part("Block", V(width, width, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color) end
local function bake(name, parts)
	local old = assets:FindFirstChild(name)
	if old then old:Destroy() end
	local holder = Instance.new("Folder")
	holder.Parent = workspace
	for _, p in parts do p.Parent = holder end
	local first = table.remove(parts, 1)
	local u = first:UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Performance)
	u.Name, u.Anchored, u.CanCollide, u.CanQuery, u.CanTouch = name, true, false, false, false
	u.SmoothingAngle, u.Material = 40, Enum.Material.SmoothPlastic
	u:SetAttribute("Rest", u.CFrame)
	u.Parent = assets
	holder:Destroy()
	return name .. " " .. u.TriangleCount
end
local out = {}
-- Classic blocky Roblox proportions: square torso, block limbs, drum head. Flat faces keep
-- every unit under a few hundred triangles, so a crowd stays cheap on a phone.
local INK, METAL, STEEL, GOLD = rgb(30, 32, 44), rgb(74, 80, 98), rgb(150, 160, 180), rgb(255, 200, 52)

------------------------------------------------------------------ weapons
-- Built around the grip at the origin, pointing to -Z.
local GUNS = {
	Rifle = function(add)
		add(block(V(0, 0.16, -0.35), V(0.24, 0.34, 1.1), rgb(66, 134, 244)))
		add(block(V(0, 0.08, 0.5), V(0.2, 0.36, 0.7), rgb(38, 84, 176)))
		add(block(V(0, 0.2, -1.35), V(0.14, 0.14, 1.0), INK))
		add(block(V(0, 0.2, -1.86), V(0.22, 0.22, 0.2), STEEL))
		add(block(V(0, -0.22, -0.5), V(0.17, 0.5, 0.26), INK, A(0.25, 0, 0)))
		add(block(V(0, 0.44, -0.3), V(0.14, 0.18, 0.6), INK))
		add(block(V(0, -0.2, 0.05), V(0.17, 0.4, 0.2), INK, A(-0.25, 0, 0)))
	end,
	Shotgun = function(add)
		add(block(V(0, 0.16, -0.2), V(0.36, 0.38, 0.8), STEEL))
		add(block(V(0, 0.04, 0.55), V(0.28, 0.42, 0.85), rgb(196, 84, 44)))
		add(block(V(-0.13, 0.22, -1.15), V(0.22, 0.24, 1.2), INK))
		add(block(V(0.13, 0.22, -1.15), V(0.22, 0.24, 1.2), INK))
		add(block(V(0, 0.02, -1.0), V(0.44, 0.24, 0.6), rgb(196, 84, 44)))
		add(block(V(0, 0.22, -1.72), V(0.54, 0.32, 0.14), GOLD))
		add(block(V(0, -0.2, 0.05), V(0.18, 0.4, 0.22), INK, A(-0.25, 0, 0)))
	end,
	MachineGun = function(add)
		add(block(V(0, 0.16, -0.25), V(0.5, 0.56, 1.1), rgb(84, 128, 72)))
		add(block(V(0, 0.1, 0.55), V(0.26, 0.4, 0.55), INK))
		for _, at in { V(-0.12, 0.3, 0), V(0.12, 0.3, 0), V(-0.12, 0.06, 0), V(0.12, 0.06, 0) } do
			add(block(at + V(0, 0, -1.4), V(0.15, 0.15, 1.3), METAL))
		end
		add(block(V(0, 0.18, -1.25), V(0.5, 0.5, 0.16), GOLD))
		add(block(V(0, 0.18, -2.0), V(0.5, 0.5, 0.16), GOLD))
		add(part("Cylinder", V(0.46, 0.8, 0.8), C(0, -0.32, -0.3), rgb(230, 170, 50)))
		add(block(V(0, 0.54, -0.3), V(0.14, 0.24, 0.5), INK))
	end,
}
for name, build in GUNS do
	local p = {}
	build(function(x) table.insert(p, x) end)
	table.insert(out, bake("Gun" .. name, p))
end

----------------------------------------------------------------- soldier
local SHIRT, VEST, SKIN, PANTS = rgb(24, 118, 240), rgb(28, 50, 104), rgb(255, 214, 64), rgb(70, 160, 74)
local function soldier(gun)
	local p = {
		block(V(0, 1.6, 0), V(1.16, 1.06, 0.6), SHIRT),
		block(V(0, 1.66, 0), V(1.22, 0.62, 0.7), VEST),
		block(V(-0.28, 1.42, -0.38), V(0.3, 0.28, 0.12), GOLD), block(V(0.28, 1.42, -0.38), V(0.3, 0.28, 0.12), GOLD),
		block(V(0, 1.68, 0.48), V(0.8, 0.74, 0.34), rgb(204, 160, 92)), -- pack
		drum(V(0, 2.53, 0), 0.84, 0.98, SKIN),
		block(V(-0.18, 2.56, -0.47), V(0.12, 0.24, 0.08), INK), block(V(0.18, 2.56, -0.47), V(0.12, 0.24, 0.08), INK),
		block(V(0, 2.3, -0.46), V(0.34, 0.08, 0.08), INK),
		drum(V(0, 2.94, 0), 0.36, 1.16, SHIRT), -- helmet
		block(V(0, 2.8, -0.52), V(0.96, 0.12, 0.42), VEST),
		block(V(0, 3.16, 0), V(0.7, 0.14, 0.7), SHIRT),
		block(V(0, 2.98, -0.58), V(0.24, 0.24, 0.1), GOLD, A(0, 0, math.pi / 4)),
		beam(V(0.74, 2.02, 0.12), V(0.62, 1.52, -0.62), 0.42, SHIRT), beam(V(0.62, 1.54, -0.6), V(0.4, 1.56, -0.9), 0.36, SKIN),
		beam(V(-0.74, 2.02, 0.12), V(-0.3, 1.56, -0.95), 0.42, SHIRT), beam(V(-0.3, 1.56, -0.95), V(0.12, 1.6, -1.45), 0.34, SKIN),
	}
	local at = C(0.34, 1.72, -0.86)
	GUNS[gun](function(x)
		x.CFrame = at * x.CFrame
		table.insert(p, x)
	end)
	table.insert(out, bake("Soldier" .. gun, p))
end
soldier("Rifle") soldier("Shotgun") soldier("MachineGun")
for _, side in { -1, 1 } do
	table.insert(out, bake(if side < 0 then "SoldierLegL" else "SoldierLegR", {
		block(V(side * 0.29, 0.62, 0), V(0.54, 0.98, 0.58), PANTS),
		block(V(side * 0.29, 0.16, -0.06), V(0.58, 0.32, 0.76), INK),
	}))
end

------------------------------------------------------------------- zombie
local FLESH, DARK, RAG, TROUSER, BONE = rgb(120, 200, 78), rgb(74, 138, 50), rgb(206, 52, 50), rgb(84, 62, 110), rgb(255, 248, 214)
table.insert(out, bake("EnemyBody", {
	block(V(0, 1.6, 0), V(1.2, 1.06, 0.62), RAG),
	block(V(0.22, 1.16, 0), V(0.8, 0.3, 0.68), rgb(136, 28, 40), A(0, 0, 0.25)),
	block(V(-0.36, 1.78, -0.3), V(0.3, 0.42, 0.1), FLESH, A(0, 0, 0.4)), -- torn shirt
	drum(V(0, 2.56, -0.08), 0.94, 1.08, FLESH),
	block(V(-0.22, 2.68, -0.6), V(0.3, 0.3, 0.1), rgb(255, 246, 120)), block(V(0.22, 2.68, -0.6), V(0.3, 0.3, 0.1), rgb(255, 246, 120)),
	block(V(-0.18, 2.66, -0.66), V(0.12, 0.14, 0.08), INK), block(V(0.18, 2.66, -0.66), V(0.12, 0.14, 0.08), INK),
	block(V(-0.24, 2.9, -0.6), V(0.42, 0.12, 0.16), DARK, A(0, 0, -0.4)), block(V(0.24, 2.9, -0.6), V(0.42, 0.12, 0.16), DARK, A(0, 0, 0.4)),
	block(V(0, 2.32, -0.58), V(0.56, 0.24, 0.12), INK),
	block(V(-0.14, 2.38, -0.64), V(0.14, 0.12, 0.08), BONE), block(V(0.16, 2.26, -0.64), V(0.14, 0.12, 0.08), BONE),
	block(V(0.1, 3.1, 0.05), V(0.7, 0.2, 0.6), DARK, A(0, 0.3, 0.1)),
}))
for _, side in { -1, 1 } do
	local S = if side < 0 then "L" else "R"
	table.insert(out, bake("EnemyArm" .. S, {
		beam(V(side * 0.82, 1.98, 0.2), V(side * 0.76, 1.96, -0.5), 0.46, RAG),
		beam(V(side * 0.76, 1.96, -0.45), V(side * 0.66, 2.0, -1.3), 0.42, FLESH),
		block(V(side * 0.54, 2.0, -1.42), V(0.12, 0.14, 0.26), BONE), block(V(side * 0.78, 2.0, -1.42), V(0.12, 0.14, 0.26), BONE),
	}))
	table.insert(out, bake("EnemyLeg" .. S, {
		block(V(side * 0.3, 0.68, 0), V(0.56, 0.86, 0.6), TROUSER),
		block(V(side * 0.3, 0.16, -0.08), V(0.54, 0.32, 0.76), DARK),
	}))
end

-------------------------------------------------------------------- brute
local HIDE, HIDE2, PLATE = rgb(150, 72, 200), rgb(104, 44, 150), rgb(54, 52, 72)
local brute = {
	block(V(0, 1.66, 0), V(1.7, 1.2, 0.92), HIDE),
	block(V(0, 1.74, -0.06), V(1.34, 0.84, 0.96), PLATE),
	block(V(0, 1.76, -0.56), V(0.42, 0.42, 0.1), GOLD, A(0, 0, math.pi / 4)),
	block(V(0, 1.06, 0), V(1.4, 0.26, 0.96), PLATE), block(V(0, 1.06, -0.5), V(0.36, 0.3, 0.1), GOLD),
	block(V(0, 2.56, -0.26), V(0.98, 0.8, 0.86), HIDE),
	block(V(0, 2.28, -0.62), V(0.9, 0.34, 0.3), HIDE2),
	block(V(-0.3, 2.5, -0.72), V(0.16, 0.34, 0.14), BONE), block(V(0.3, 2.5, -0.72), V(0.16, 0.34, 0.14), BONE), -- tusks
	block(V(-0.24, 2.76, -0.68), V(0.28, 0.16, 0.08), rgb(255, 70, 50)), block(V(0.24, 2.76, -0.68), V(0.28, 0.16, 0.08), rgb(255, 70, 50)),
	block(V(0, 2.92, -0.68), V(0.9, 0.14, 0.16), HIDE2),
}
for _, s in { -1, 1 } do
	table.insert(brute, block(V(s * 0.98, 2.24, 0), V(0.66, 0.5, 1.0), PLATE, A(0, 0, -s * 0.15)))
	table.insert(brute, part("Wedge", V(0.26, 0.5, 0.4), C(s * 1.02, 2.7, 0) * A(0, if s > 0 then 0 else math.pi, 0), BONE))
	table.insert(brute, beam(V(s * 0.46, 2.86, -0.2), V(s * 0.86, 3.2, -0.3), 0.26, BONE))
	table.insert(brute, beam(V(s * 0.84, 3.16, -0.3), V(s * 0.84, 3.6, -0.44), 0.18, BONE))
end
table.insert(out, bake("BossBody", brute))
for _, side in { -1, 1 } do
	local S = if side < 0 then "L" else "R"
	-- Arms hang forward; both swing overhead for the slam.
	table.insert(out, bake("BossArm" .. S, {
		beam(V(side * 1.14, 2.14, 0), V(side * 1.2, 1.3, -0.3), 0.56, HIDE),
		beam(V(side * 1.2, 1.36, -0.28), V(side * 1.12, 0.78, -0.7), 0.62, HIDE2),
		block(V(side * 1.16, 1.0, -0.54), V(0.74, 0.34, 0.74), PLATE, A(0.6, 0, 0)),
		block(V(side * 1.1, 0.6, -0.84), V(0.78, 0.66, 0.78), PLATE),
		block(V(side * 1.1, 0.6, -1.26), V(0.2, 0.2, 0.18), GOLD),
	}))
	table.insert(out, bake("BossLeg" .. S, {
		block(V(side * 0.44, 0.7, 0), V(0.7, 0.9, 0.78), HIDE2),
		block(V(side * 0.44, 0.2, -0.1), V(0.8, 0.4, 1.0), PLATE),
	}))
end

------------------------------------------------------------- coin and gem
table.insert(out, bake("Coin", {
	part("Cylinder", V(0.3, 2, 2), C(), rgb(255, 190, 40)),
	part("Cylinder", V(0.36, 1.5, 1.5), C(), rgb(255, 222, 96)),
	block(V(0, 0, 0), V(0.44, 0.9, 0.28), rgb(236, 150, 24)),
}))
local gem = {}
for i = 0, 5 do -- six-sided crystal from tilted slabs
	local turn = A(0, i * math.pi / 3, 0)
	table.insert(gem, part("Wedge", V(0.94, 1.2, 0.8), turn * C(0, -0.5, -0.4) * A(math.pi, 0, 0) * A(0, math.pi, 0), if i % 2 == 0 then rgb(206, 96, 255) else rgb(166, 62, 240)))
	table.insert(gem, part("Wedge", V(0.94, 0.5, 0.8), turn * C(0, 0.35, -0.4) * A(0, math.pi, 0) * A(0, math.pi, 0), if i % 2 == 0 then rgb(236, 170, 255) else rgb(214, 126, 255)))
end
table.insert(out, bake("Gem", gem))
return table.concat(out, ", ")
