-- Five oversized toy blasters. Grip at the origin, muzzle toward -Z, orange toy tips.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local TIP, INK, WHITE = rgb(255, 122, 24), rgb(46, 50, 66), rgb(246, 244, 236)
local FWD = A(-math.pi / 2, 0, 0) -- turns an upright shape to point at -Z
local SIDE = A(0, math.pi / 2, 0) -- lets an outline drawn as (forward, up) lie along the gun
local function at(y, z, x) return C(x or 0, y, z) end
-- Outline points: x = distance forward, y = up.
local function plate(b, points, width, color, bevel) b:cut(SIDE, points, width, bevel or 0.05, color) end
local function grip(b, color)
	b:box(C(0, -0.24, 0.06) * A(-0.28, 0, 0), V(0.22, 0.52, 0.28), 0.07, color)
end

local Guns = {}
function Guns.Rifle(b)
	local MAIN, DEEP = rgb(38, 128, 255), rgb(20, 72, 186)
	plate(b, { { -0.95, -0.2 }, { -0.95, 0.3 }, { -0.35, 0.4 }, { 0.85, 0.4 }, { 1.0, 0.28 }, { 1.0, 0.0 }, { 0.1, -0.06 }, { -0.3, 0.02 } }, 0.34, MAIN, 0.07)
	plate(b, { { -0.9, 0.06 }, { -0.9, 0.2 }, { 0.85, 0.26 }, { 0.85, 0.14 } }, 0.4, WHITE, 0.02)
	plate(b, { { 0.28, 0.02 }, { 0.62, 0.02 }, { 0.78, -0.52 }, { 0.48, -0.58 } }, 0.24, DEEP, 0.05)
	b:drum(at(0.18, -1.35) * FWD, 0.13, 0.9, INK, 8)
	b:drum(at(0.18, -1.82) * FWD, 0.2, 0.34, TIP, 10, 0.05)
	b:drum(at(0.58, -0.25) * FWD, 0.14, 0.72, INK, 8, 0.04) -- scope
	b:drum(at(0.58, -0.66) * FWD, 0.19, 0.16, DEEP, 8, 0.03)
	b:box(at(0.44, -0.25), V(0.12, 0.2, 0.3), 0.03, DEEP)
	grip(b, DEEP)
end
function Guns.Shotgun(b)
	local MAIN, WOOD = rgb(232, 48, 52), rgb(246, 176, 70)
	plate(b, { { -1.05, -0.34 }, { -1.05, 0.14 }, { -0.4, 0.34 }, { -0.1, 0.3 }, { -0.1, 0.0 }, { -0.45, 0.0 } }, 0.32, WOOD, 0.07)
	b:box(at(0.18, -0.28), V(0.46, 0.5, 0.9), 0.1, MAIN)
	for _, x in { -0.17, 0.17 } do b:drum(at(0.24, -1.15, x) * FWD, 0.19, 1.1, INK, 10) end
	b:box(at(0.08, -1.12), V(0.62, 0.3, 0.62), 0.1, WOOD) -- pump
	-- One wide bell says "short and wide" from any distance.
	b:lathe(at(0.24, -1.6) * FWD, { { 0.3, 0 }, { 0.36, 0.16 }, { 0.58, 0.46, nil, true }, { 0.46, 0.46, rgb(120, 40, 10) }, { 0.24, 0.2 } }, 12, TIP, { warp = function(q) return V(q.X * 1.15, q.Y, q.Z * 0.85) end })
	grip(b, WOOD)
end
function Guns.MachineGun(b)
	local MAIN, DEEP = rgb(255, 200, 34), rgb(222, 140, 16)
	b:box(at(0.16, -0.2), V(0.56, 0.62, 1.15), 0.13, MAIN)
	b:box(at(0.1, 0.62), V(0.3, 0.44, 0.6), 0.09, INK)
	for i = 0, 5 do
		local a = i * math.pi / 3
		b:drum(C(math.cos(a) * 0.2, 0.2 + math.sin(a) * 0.2, -1.42) * FWD, 0.09, 1.3, INK, 6, 0.02)
	end
	b:drum(at(0.2, -0.92) * FWD, 0.36, 0.2, DEEP, 12, 0.05)
	b:drum(at(0.2, -1.95) * FWD, 0.36, 0.26, TIP, 12, 0.06)
	b:drum(C(0.02, -0.34, -0.42) * A(0, 0, math.pi / 2), 0.46, 0.44, DEEP, 12, 0.08) -- drum magazine
	b:drum(C(0.02, -0.34, -0.42) * A(0, 0, math.pi / 2), 0.2, 0.54, WHITE, 8, 0.04)
	b:wire({ V(0, 0.44, 0.1), V(0, 0.78, 0), V(0, 0.78, -0.55), V(0, 0.44, -0.65) }, 0.08, INK, 6)
	grip(b, INK)
end
function Guns.Sniper(b)
	local MAIN, DEEP = rgb(150, 84, 240), rgb(92, 44, 176)
	plate(b, { { -1.15, -0.26 }, { -1.15, 0.26 }, { -0.5, 0.3 }, { 0.95, 0.3 }, { 1.25, 0.2 }, { 1.25, 0.04 }, { 0.2, -0.04 }, { -0.2, 0.04 }, { -0.55, -0.04 } }, 0.28, MAIN, 0.06)
	b:drum(at(0.18, -1.95) * FWD, 0.1, 1.7, INK, 8) -- very long barrel
	b:box(at(0.18, -2.82), V(0.36, 0.28, 0.36), 0.07, TIP)
	b:drum(at(0.6, -0.3) * FWD, 0.17, 1.0, INK, 10, 0.04)
	b:lathe(at(0.6, -0.78) * FWD, { { 0.17, 0 }, { 0.29, 0.22 }, { 0.29, 0.34, nil, true }, { 0.23, 0.34, rgb(120, 230, 255) } }, 10, DEEP)
	b:drum(at(0.6, 0.24) * FWD, 0.24, 0.2, DEEP, 10, 0.04)
	b:box(at(0.4, -0.3), V(0.12, 0.2, 0.5), 0.03, DEEP)
	for _, s in { -1, 1 } do b:limb(V(s * 0.06, 0.08, -1.35), V(s * 0.34, -0.42, -1.6), 0.06, 0.07, INK, 6) end
	grip(b, DEEP)
end
function Guns.Rocket(b)
	local MAIN, DEEP = rgb(60, 72, 98), rgb(250, 208, 60)
	b:lathe(at(0.42, 0.95) * FWD, { { 0.46, 0 }, { 0.34, 0.24 }, { 0.32, 0.5 }, { 0.32, 1.95 }, { 0.42, 2.2 }, { 0.44, 2.3, nil, true }, { 0.34, 2.3, rgb(24, 26, 36) } }, 12, MAIN)
	b:drum(at(0.42, 0.18) * FWD, 0.36, 0.18, DEEP, 12, 0.03)
	b:drum(at(0.42, -0.72) * FWD, 0.36, 0.18, DEEP, 12, 0.03)
	b:lathe(at(0.42, -1.3) * FWD, { { 0.3, 0 }, { 0.34, 0.2 }, { 0.3, 0.42 }, { 0.17, 0.7 }, { 0, 0.86 } }, 12, TIP) -- the rocket peeks out
	b:drum(at(0.42, -1.42) * FWD, 0.345, 0.1, WHITE, 12, 0.02)
	b:box(C(-0.38, 0.62, -0.35), V(0.18, 0.34, 0.3), 0.05, DEEP) -- sight
	b:box(C(0, -0.14, -0.62) * A(-0.2, 0, 0), V(0.2, 0.42, 0.24), 0.06, MAIN)
	grip(b, MAIN)
end
Guns.NAMES = { "Rifle", "Shotgun", "MachineGun", "Sniper", "Rocket" }
return Guns
