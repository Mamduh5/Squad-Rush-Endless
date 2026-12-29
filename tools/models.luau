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
local function ball(p, s, color) return part("Ball", V(s, s, s), C(p), color) end
local function block(p, s, color, r) return part("Block", s, C(p) * (r or C()), color) end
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

----------------------------------------------------------------- soldier
local BLUE, DEEP, VEST, SKIN = rgb(58, 124, 236), rgb(34, 78, 168), rgb(44, 56, 84), rgb(244, 196, 154)
local BOOT, METAL, WOOD, GOLD = rgb(38, 40, 50), rgb(60, 64, 76), rgb(150, 98, 58), rgb(255, 205, 74)
local function soldier(gun)
	local p = {
		block(V(0, 1.62, 0), V(0.98, 0.95, 0.62), BLUE),
		block(V(0, 1.66, -0.06), V(1.06, 0.66, 0.66), VEST),
		block(V(0, 1.18, 0), V(1.0, 0.18, 0.66), BOOT),
		block(V(-0.27, 1.5, -0.41), V(0.3, 0.3, 0.14), DEEP),
		block(V(0.27, 1.5, -0.41), V(0.3, 0.3, 0.14), DEEP),
		block(V(0, 1.7, 0.5), V(0.76, 0.8, 0.42), DEEP), -- pack
		part("Cylinder", V(0.86, 0.34, 0.34), C(0, 2.2, 0.5), rgb(196, 176, 126)), -- bedroll
		ball(V(-0.6, 1.92, 0), 0.5, BLUE), ball(V(0.6, 1.92, 0), 0.5, BLUE),
		ball(V(0, 2.48, -0.04), 0.86, SKIN),
		block(V(0, 2.2, -0.3), V(0.5, 0.1, 0.24), DEEP), -- strap
		ball(V(-0.16, 2.48, -0.44), 0.12, BOOT), ball(V(0.16, 2.48, -0.44), 0.12, BOOT),
		-- helmet
		part("Cylinder", V(0.16, 1.16, 1.2), C(0, 2.62, 0) * A(0, 0, math.pi / 2), DEEP),
		ball(V(0, 2.72, 0.02), 1.02, BLUE),
		block(V(0, 2.96, -0.42), V(0.26, 0.26, 0.12), GOLD, A(math.rad(-38), 0, 0)),
		-- arms holding the weapon
		limb(V(0.62, 1.9, 0), V(0.56, 1.48, -0.42), 0.32, BLUE), limb(V(0.56, 1.48, -0.42), V(0.24, 1.54, -0.72), 0.28, BLUE),
		limb(V(-0.62, 1.9, 0), V(-0.5, 1.5, -0.62), 0.32, BLUE), limb(V(-0.5, 1.5, -0.62), V(0.08, 1.58, -1.18), 0.28, BLUE),
		ball(V(0.22, 1.54, -0.74), 0.3, SKIN), ball(V(0.1, 1.58, -1.2), 0.3, SKIN),
	}
	local function add(x) table.insert(p, x) end
	if gun == "Rifle" then
		add(block(V(0.2, 1.7, -0.85), V(0.17, 0.26, 0.9), METAL))
		add(block(V(0.2, 1.64, -0.2), V(0.15, 0.3, 0.5), WOOD))
		add(limb(V(0.2, 1.74, -1.2), V(0.2, 1.74, -2.05), 0.12, BOOT))
		add(block(V(0.2, 1.42, -0.92), V(0.12, 0.36, 0.2), BOOT, A(0.25, 0, 0)))
		add(block(V(0.2, 1.9, -0.8), V(0.09, 0.12, 0.42), BOOT))
	elseif gun == "Shotgun" then
		add(block(V(0.2, 1.7, -0.7), V(0.24, 0.3, 0.7), METAL))
		add(block(V(0.2, 1.62, -0.12), V(0.2, 0.36, 0.6), rgb(168, 74, 46)))
		add(limb(V(0.1, 1.76, -1.0), V(0.1, 1.76, -1.75), 0.2, BOOT))
		add(limb(V(0.3, 1.76, -1.0), V(0.3, 1.76, -1.75), 0.2, BOOT))
		add(block(V(0.2, 1.62, -1.25), V(0.36, 0.22, 0.44), rgb(168, 74, 46)))
	else
		add(block(V(0.2, 1.68, -0.8), V(0.34, 0.4, 1.0), METAL))
		add(limb(V(0.2, 1.74, -1.25), V(0.2, 1.74, -2.2), 0.24, BOOT))
		add(part("Cylinder", V(0.5, 0.56, 0.56), C(0.2, 1.36, -0.86), rgb(98, 118, 74)))
		add(block(V(0.2, 1.62, -0.14), V(0.18, 0.3, 0.4), BOOT))
		add(limb(V(0.2, 1.74, -2.1), V(0.2, 1.74, -2.3), 0.34, GOLD))
	end
	table.insert(out, bake("Soldier" .. gun, p))
end
soldier("Rifle") soldier("Shotgun") soldier("MachineGun")
for _, side in { -1, 1 } do
	table.insert(out, bake(if side < 0 then "SoldierLegL" else "SoldierLegR", {
		limb(V(side * 0.26, 1.16, 0), V(side * 0.26, 0.28, 0), 0.42, DEEP),
		block(V(side * 0.26, 0.17, -0.09), V(0.42, 0.34, 0.68), BOOT),
		block(V(side * 0.26, 0.72, -0.17), V(0.36, 0.26, 0.16), VEST),
	}))
end

----------------------------------------------------------------- enemy
local FLESH, DARK, SHIRT, RAG, BONE = rgb(142, 206, 82), rgb(92, 150, 54), rgb(214, 62, 58), rgb(140, 36, 48), rgb(250, 240, 200)
local lean = C(0, 1.1, 0) * A(math.rad(-16), 0, 0) * C(0, -1.1, 0)
local function L(x, y, z) return (lean * C(x, y, z)).Position end
local function enemyBody(name, boss)
	local p = {
		block(L(0, 1.6, 0), V(1.14, 1.0, 0.68), SHIRT, lean.Rotation),
		block(L(0.2, 1.2, 0), V(0.86, 0.3, 0.74), RAG, lean.Rotation * A(0, 0, 0.2)),
		ball(L(0, 2.1, 0.12), 0.96, FLESH), -- hunched neck
		ball(L(0, 2.56, -0.3), 1.12, FLESH),
		block(L(0, 2.26, -0.58), V(0.72, 0.3, 0.42), DARK, lean.Rotation), -- jaw
		block(L(-0.2, 2.42, -0.8), V(0.12, 0.16, 0.08), BONE, lean.Rotation), block(L(0.04, 2.42, -0.8), V(0.12, 0.13, 0.08), BONE, lean.Rotation),
		block(L(0.24, 2.42, -0.8), V(0.12, 0.17, 0.08), BONE, lean.Rotation),
		ball(L(-0.25, 2.72, -0.72), 0.34, rgb(255, 246, 120)), ball(L(0.25, 2.72, -0.72), 0.34, rgb(255, 246, 120)),
		ball(L(-0.25, 2.72, -0.88), 0.13, rgb(120, 20, 20)), ball(L(0.25, 2.72, -0.88), 0.13, rgb(120, 20, 20)),
		block(L(-0.26, 2.95, -0.74), V(0.42, 0.12, 0.2), DARK, lean.Rotation * A(0, 0, -0.45)),
		block(L(0.26, 2.95, -0.74), V(0.42, 0.12, 0.2), DARK, lean.Rotation * A(0, 0, 0.45)),
		ball(L(-0.66, 2.0, 0), 0.56, RAG), ball(L(0.66, 2.0, 0), 0.56, SHIRT),
	}
	if boss then
		for _, s in { -1, 1 } do
			table.insert(p, ball(L(s * 0.74, 2.08, 0), 0.92, rgb(76, 72, 92)))
			table.insert(p, part("Wedge", V(0.2, 0.62, 0.34), C(L(s * 0.86, 2.66, 0)) * A(0, 0, -s * 0.35), BONE))
			table.insert(p, limb(L(s * 0.42, 2.95, -0.3), L(s * 0.78, 3.4, -0.42), 0.26, BONE))
			table.insert(p, ball(L(s * 0.8, 3.46, -0.44), 0.2, BONE))
		end
		table.insert(p, block(L(0, 1.62, -0.38), V(0.94, 0.7, 0.14), rgb(76, 72, 92), lean.Rotation))
		table.insert(p, block(L(0, 1.62, -0.48), V(0.34, 0.34, 0.1), GOLD, lean.Rotation * A(0, 0, math.pi / 4)))
	end
	table.insert(out, bake(name, p))
end
enemyBody("EnemyBody", false)
enemyBody("BossBody", true)
for _, side in { -1, 1 } do
	local S = if side < 0 then "L" else "R"
	table.insert(out, bake("EnemyArm" .. S, {
		limb(L(side * 0.72, 1.98, 0), L(side * 0.68, 1.9, -0.7), 0.34, FLESH), limb(L(side * 0.68, 1.9, -0.7), L(side * 0.5, 2.0, -1.4), 0.3, FLESH),
		ball(L(side * 0.5, 2.0, -1.45), 0.42, DARK),
		block(L(side * 0.36, 2.06, -1.68), V(0.1, 0.1, 0.26), BONE), block(L(side * 0.52, 2.06, -1.72), V(0.1, 0.1, 0.26), BONE),
	}))
	table.insert(out, bake("EnemyLeg" .. S, {
		limb(V(side * 0.3, 1.16, 0), V(side * 0.3, 0.28, 0), 0.44, rgb(72, 66, 96)),
		block(V(side * 0.3, 0.16, -0.12), V(0.44, 0.32, 0.74), DARK),
		block(V(side * 0.3, 0.5, 0), V(0.5, 0.16, 0.5), rgb(52, 48, 72)),
	}))
end
return table.concat(out, ", ")
