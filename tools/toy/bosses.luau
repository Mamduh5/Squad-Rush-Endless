-- The Destroyer and the Automaton. Feet at y = 0, facing -Z; every function is one moving piece
-- that Units.luau turns around its pivot. The wind-up key is the Brute's.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
return function(Kit)
local M = {}
local FWD = A(-math.pi / 2, 0, 0)
local GOLD, INK, CREAM = rgb(255, 196, 40), rgb(44, 46, 62), rgb(255, 244, 214)
local RED, RED2, LAMP, FIRE = rgb(232, 46, 44), rgb(156, 20, 38), rgb(255, 236, 90), rgb(255, 140, 24)

---------------------------------------------------------------- destroyer
-- A toy artillery tank with a shark's face. The lower jaw is the engine door: it drops open
-- while the gun is reloaded and shows the glowing works inside.
local S1, S2, S3 = rgb(92, 108, 140), rgb(56, 66, 94), rgb(150, 168, 200)
function M.DestroyerHull(b)
	b:box(C(0, 1.18, 0.2), V(2.7, 1.3, 4.3), 0.24, S1, { round = true })
	b:box(C(0, 1.86, 0.5), V(2.9, 0.3, 3.5), 0.1, S2)
	-- Upper snout: a wedge that overhangs the mouth.
	b:box(C(0, 1.72, -1.95) * A(0.34, 0, 0), V(2.6, 0.56, 1.5), 0.2, S1, { round = true, taper = { 0.94, 0.9 } })
	b:box(C(0, 1.4, -2.34) * A(0.3, 0, 0), V(2.3, 0.14, 0.5), 0.05, RED2)
	for i = -3, 3 do b:lathe(C(i * 0.31, 1.36, -2.52) * A(math.pi + 0.2, 0, 0), { { 0.15, 0 }, { 0.12, 0.1 }, { 0, 0.34 } }, 5, CREAM) end
	-- Inside the mouth: the engine.
	b:box(C(0, 0.92, -2.0), V(2.1, 0.92, 0.36), 0.08, INK)
	b:drum(C(0, 0.92, -2.2) * FWD, 0.4, 0.16, FIRE, 12, 0.04, { glow = true })
	b:drum(C(0, 0.92, -2.3) * FWD, 0.2, 0.12, LAMP, 10, 0.03, { glow = true })
	for _, s in { -1, 1 } do
		b:drum(C(s * 0.7, 0.92, -2.2) * FWD, 0.22, 0.14, FIRE, 10, 0.03, { glow = true })
		for i = -1, 1 do b:box(C(s * 0.7, 0.92 + i * 0.13, -2.3), V(0.5, 0.05, 0.05), 0.01, INK) end
		-- Angry eyes on the snout.
		b:ball(C(s * 0.74, 2.0, -2.38), V(0.46, 0.38, 0.24), INK, 12)
		b:ball(C(s * 0.72, 1.99, -2.5), V(0.36, 0.29, 0.18), LAMP, 12, { glow = true })
		b:ball(C(s * 0.6, 1.95, -2.67), V(0.11, 0.16, 0.05), INK, 7, { glow = true })
		b:box(C(s * 0.74, 2.33, -2.5) * A(0.2, 0, s * 0.44), V(1.04, 0.2, 0.44), 0.07, S2)
		-- Treads: a wide wedge at the front, thick blocks, red hubs.
		local belt = { { 1.6, 0.1 }, { 2.5, 0.72 }, { 2.66, 1.2 }, { 2.3, 1.62 }, { -2.0, 1.62 }, { -2.5, 1.2 }, { -2.4, 0.6 }, { -1.8, 0.1 } }
		b:cut(C(s * 1.86, 0, 0) * A(0, math.pi / 2, 0), belt, 1.14, 0.1, INK)
		for i = 0, 7 do
			b:box(C(s * 1.86, 0.1, -1.4 + i * 0.44), V(1.26, 0.2, 0.26), 0.05, S2)
			b:box(C(s * 1.86, 1.64, -1.9 + i * 0.54), V(1.26, 0.16, 0.3), 0.05, S2)
		end
		for _, q in { { -2.12, 0.46, -0.6 }, { -2.62, 0.96, -1.35 }, { -2.5, 1.44, -2.2 }, { 2.2, 0.36, 0.7 }, { 2.52, 0.92, 1.5 } } do
			b:box(C(s * 1.86, q[2], q[1]) * A(q[3], 0, 0), V(1.26, 0.18, 0.32), 0.05, S2)
		end
		for i = -1, 1 do
			b:drum(C(s * 2.42, 0.8, 0.05 + i * 1.3) * A(0, 0, math.pi / 2), 0.52, 0.2, S3, 12, 0.06)
			b:drum(C(s * 2.5, 0.8, 0.05 + i * 1.3) * A(0, 0, math.pi / 2), 0.26, 0.22, RED, 10, 0.05)
		end
		-- Hazard stripes on the fenders.
		b:box(C(s * 1.86, 1.86, 0.1), V(1.34, 0.2, 4.2), 0.07, INK)
		for i = 0, 5 do b:box(C(s * 1.86, 1.9, -1.72 + i * 0.72) * A(0, s * 0.5, 0), V(1.06, 0.18, 0.28), 0.04, GOLD) end
		-- Exhaust stacks.
		b:lathe(C(s * 1.0, 1.9, 2.1) * A(0.34, 0, -s * 0.12), { { 0.22, 0 }, { 0.22, 1.0 }, { 0.32, 1.12, nil, true }, { 0.32, 1.34, nil, true }, { 0.22, 1.34, INK }, { 0.18, 1.0 } }, 9, RED2)
	end
end
function M.DestroyerJaw(b) -- hinge at (0, 0.56, -2.2)
	b:box(C(0, 0.86, -2.42) * A(-0.12, 0, 0), V(2.36, 0.74, 0.34), 0.14, S1, { round = true })
	b:box(C(0, 1.2, -2.42) * A(-0.12, 0, 0), V(2.2, 0.12, 0.3), 0.04, RED2)
	b:box(C(0, 0.56, -2.4), V(2.0, 0.24, 0.3), 0.07, S2)
	for i = -3, 3 do b:lathe(C(i * 0.31 + 0.15, 1.22, -2.5), { { 0.14, 0 }, { 0.11, 0.08 }, { 0, 0.28 } }, 5, CREAM) end
	for _, s in { -1, 1 } do b:ball(C(s * 0.95, 0.84, -2.62), 0.09, GOLD, 6) end
end
function M.DestroyerTurret(b) -- pivot (0, 2.0, 0.55)
	b:drum(C(0, 2.06, 0.55), 1.22, 0.24, INK, 16, 0.05)
	b:box(C(0, 2.62, 0.62), V(2.7, 1.0, 2.5), 0.3, RED, { round = true, taper = { 0.78, 0.76 } })
	b:box(C(0, 2.24, 0.62), V(2.76, 0.22, 2.56), 0.08, RED2)
	b:box(C(0, 2.6, -0.62) * A(-0.2, 0, 0), V(1.5, 0.94, 0.5), 0.18, S2, { round = true })
	for _, s in { -1, 1 } do
		-- A rack with the next shells on each side.
		b:box(C(s * 1.42, 2.46, 0.72), V(0.3, 0.34, 1.7), 0.08, INK)
		for i = -1, 1 do
			b:lathe(C(s * 1.5, 2.5, 0.72 + i * 0.54), { { 0.2, -0.24 }, { 0.22, -0.18, S3 }, { 0.22, 0.24, GOLD, true }, { 0.22, 0.34, RED }, { 0.16, 0.58 }, { 0, 0.72 } }, 9, S3)
		end
		b:ball(C(s * 0.86, 2.98, -0.36), 0.08, GOLD, 6)
	end
	b:cut(C(0, 3.14, 1.2) * A(-math.pi / 2, 0, 0), Kit.star(0.5), 0.12, 0.03, CREAM, { glow = true })
	-- The general: a tin officer with a far too big cap.
	b:drum(C(0, 3.14, 0.42), 0.56, 0.2, INK, 12, 0.06)
	b:drum(C(0, 3.36, 0.42), 0.34, 0.4, RED2, 10, 0.06)
	b:ball(C(0, 3.72, 0.36), V(0.38, 0.36, 0.36), rgb(255, 226, 150), 11)
	b:lathe(C(0, 3.88, 0.4) * A(0.14, 0, 0), { { 0.4, 0 }, { 0.42, 0.14, GOLD, true }, { 0.42, 0.22, S2, true }, { 0.66, 0.42 }, { 0.62, 0.54 }, { 0.3, 0.62 }, { 0, 0.62 } }, 13, INK)
	b:box(C(0, 3.9, -0.02) * A(0.34, 0, 0), V(0.62, 0.07, 0.34), 0.03, INK)
	b:ball(C(0, 4.16, -0.14), V(0.13, 0.13, 0.08), GOLD, 7, { glow = true })
	for _, s in { -1, 1 } do
		b:ball(C(s * 0.15, 3.74, 0.02), V(0.07, 0.09, 0.05), INK, 6, { glow = true })
		b:box(C(s * 0.15, 3.56, 0.0) * A(0, 0, -s * 0.36), V(0.28, 0.1, 0.12), 0.03, INK) -- moustache
	end
end
function M.DestroyerGun(b) -- pivot (0, 2.62, -0.6): short, fat and pointed at the ceiling
	b:lathe(C(0, 2.62, -0.6) * FWD, { { 0.6, -0.1 }, { 0.62, 0.3, nil, true }, { 0.5, 0.36, S1 }, { 0.5, 0.9, GOLD, true }, { 0.58, 0.94 }, { 0.58, 1.12, S1, true }, { 0.5, 1.16 }, { 0.54, 1.9 } }, 14, S2)
	b:lathe(C(0, 2.62, -2.42) * FWD, { { 0.74, 0 }, { 0.8, 0.05 }, { 0.8, 0.66 }, { 0.74, 0.72, nil, true }, { 0.52, 0.72, INK, true }, { 0.48, 0.3 } }, 14, RED)
	for _, s in { -1, 1 } do b:box(C(s * 0.82, 2.62, -2.76), V(0.14, 0.34, 0.42), 0.04, INK) end
	for _, s in { -1, 1 } do b:drum(C(s * 0.4, 2.12, -1.0) * FWD, 0.13, 1.1, S3, 8, 0.03) end -- recoil cylinders
end
function M.Shell(b) -- flies along -Z
	b:lathe(FWD, { { 0.36, -0.9 }, { 0.5, -0.6, GOLD }, { 0.5, -0.4, S2, true }, { 0.52, 0.2, CREAM, true }, { 0.5, 0.36, RED, true }, { 0.36, 0.74 }, { 0, 1.02 } }, 12, S2)
	for i = 0, 3 do b:box(A(0, 0, i * math.pi / 2 + math.pi / 4) * C(0, 0.56, 0.78), V(0.09, 0.5, 0.5), 0.03, RED) end
end

---------------------------------------------------------------- automaton
-- A tin robot from the top shelf: dome head, a gear turning in the chest window, mallet fists.
local T1, T2, T3, CU = rgb(48, 196, 190), rgb(18, 112, 126), rgb(168, 238, 226), rgb(244, 128, 48)
function M.AutomatonBody(b)
	b:box(C(0, 2.42, 0), V(2.3, 1.9, 1.5), 0.26, T1, { round = true, taper = { 1.12, 1.04 } })
	b:box(C(0, 3.4, 0), V(1.9, 0.2, 1.2), 0.08, T2)
	b:lathe(C(0, 1.1, 0), { { 0.62, 0 }, { 0.78, 0.08 }, { 0.62, 0.17 }, { 0.78, 0.26 }, { 0.62, 0.35 }, { 0.7, 0.44 } }, 14, INK) -- bellows
	b:box(C(0, 1.06, 0), V(1.7, 0.34, 1.16), 0.12, CU, { round = true })
	-- Chest window. The gear itself is a separate piece.
	b:lathe(C(0, 2.5, -0.7) * FWD, { { 0.88, 0 }, { 0.92, 0.05 }, { 0.92, 0.18, nil, true }, { 0.78, 0.24, nil, true }, { 0.74, 0.1, INK, true }, { 0, 0.08 } }, 20, GOLD)
	for i = 0, 7 do local a = i / 8 * math.pi * 2 + 0.2 b:ball(C(math.cos(a) * 0.85, 2.5 + math.sin(a) * 0.85, -0.93), 0.05, INK, 5) end
	for i, c in { rgb(255, 84, 66), GOLD, rgb(120, 220, 90) } do b:ball(C(-0.56 + i * 0.28, 1.5, -0.74), 0.1, c, 7, { glow = true }) end
	for _, s in { -1, 1 } do
		b:drum(C(s * 1.32, 2.96, 0) * A(0, 0, math.pi / 2), 0.46, 0.34, T2, 14, 0.09)
		b:drum(C(s * 1.5, 2.96, 0) * A(0, 0, math.pi / 2), 0.24, 0.16, GOLD, 10, 0.04)
		for _, y in { 1.72, 3.18 } do b:ball(C(s * 1.04, y, -0.7), 0.08, CREAM, 6) end
		b:box(C(s * 1.2, 2.1, 0.1), V(0.12, 0.7, 0.8), 0.04, CU)
	end
	b:box(C(0, 2.5, 0.84), V(1.4, 1.2, 0.3), 0.1, T2)
	b:drum(C(0, 2.7, 1.02) * FWD, 0.34, 0.24, GOLD, 12, 0.05)
end
function M.AutomatonHead(b) -- pivot (0, 3.5, 0)
	b:drum(C(0, 3.56, 0), 0.46, 0.26, INK, 12, 0.05)
	b:box(C(0, 4.12, 0), V(1.72, 1.0, 1.3), 0.24, CREAM, { round = true })
	b:box(C(0, 4.12, 0.06), V(1.84, 0.3, 1.24), 0.08, CU)
	b:lathe(C(0, 4.58, 0), { { 0.62, 0 }, { 0.66, 0.06, T3, true }, { 0.6, 0.24 }, { 0.42, 0.46 }, { 0.2, 0.56 }, { 0, 0.58 } }, 14, GOLD)
	b:limb(V(0, 5.1, 0), V(0, 5.42, 0), 0.05, 0.05, INK, 6)
	b:ball(C(0, 5.52, 0), 0.16, RED, 9, { glow = true })
	for _, s in { -1, 1 } do
		b:drum(C(s * 0.42, 4.24, -0.68) * FWD, 0.35, 0.2, INK, 14, 0.04)
		b:drum(C(s * 0.42, 4.24, -0.78) * FWD, 0.28, 0.12, rgb(255, 92, 40), 14, 0.03, { glow = true })
		b:ball(C(s * 0.42, 4.24, -0.84), V(0.13, 0.13, 0.06), LAMP, 9, { glow = true })
		b:box(C(s * 0.44, 4.58, -0.74) * A(0.1, 0, s * 0.26), V(0.84, 0.15, 0.3), 0.05, T2)
		b:drum(C(s * 0.96, 4.16, 0) * A(0, 0, math.pi / 2), 0.26, 0.22, T2, 10, 0.05)
		b:limb(V(s * 1.08, 4.16, 0), V(s * 1.28, 4.62, 0), 0.05, 0.05, INK, 5)
		b:ball(C(s * 1.3, 4.7, 0), 0.11, GOLD, 7)
	end
	b:box(C(0, 3.83, -0.66), V(1.0, 0.24, 0.12), 0.05, INK)
	for i = -2, 2 do b:box(C(i * 0.19, 3.83, -0.73), V(0.1, 0.24, 0.07), 0.02, T3) end
end
function M.AutomatonArm(b, s) -- pivot (s * 1.5, 2.96, 0)
	b:ball(C(s * 1.66, 2.92, 0), 0.34, T1, 10)
	local coil = {}
	for i = 0, 24 do
		local a, k = i / 24 * math.pi * 8, i / 24
		table.insert(coil, V(s * (1.7 + 0.06 * k), 2.62 - 1.0 * k, -0.06 - 0.3 * k) + V(math.cos(a) * 0.24, 0, math.sin(a) * 0.24))
	end
	b:wire(coil, 0.07, INK, 5)
	b:limb(V(s * 1.7, 2.7, -0.02), V(s * 1.76, 1.56, -0.38), 0.13, 0.13, T3, 7)
	b:drum(C(s * 1.76, 1.52, -0.4) * A(0.3, 0, 0), 0.38, 0.24, GOLD, 12, 0.05)
	-- Mallet: a barrel lying across, with rubber ends.
	b:drum(C(s * 1.8, 1.02, -0.5) * A(math.pi / 2, 0, 0), 0.56, 1.3, CU, 16, 0.08)
	for _, d in { -1, 1 } do
		b:drum(C(s * 1.8, 1.02, -0.5 + d * 0.72) * A(math.pi / 2, 0, 0), 0.62, 0.26, CREAM, 16, 0.08)
		b:drum(C(s * 1.8, 1.02, -0.5 + d * 0.36) * A(math.pi / 2, 0, 0), 0.6, 0.12, INK, 16, 0.03)
	end
end
function M.AutomatonLeg(b, s) -- pivot (s * 0.56, 1.0, 0)
	b:drum(C(s * 0.56, 0.72, 0), 0.32, 0.6, T3, 10, 0.05)
	for i = 0, 1 do b:drum(C(s * 0.56, 0.62 + i * 0.22, 0), 0.38, 0.1, INK, 10, 0.03) end
	b:box(C(s * 0.62, 0.28, -0.12), V(1.0, 0.56, 1.44), 0.18, T1, { round = true })
	b:box(C(s * 0.62, 0.08, -0.12), V(1.08, 0.16, 1.54), 0.05, T2)
	for i = -1, 1 do b:box(C(s * 0.62 + i * 0.28, 0.34, -0.86), V(0.16, 0.28, 0.1), 0.04, GOLD) end
end
-- The wheel he rolls across the road, and in small the one in his chest. Radius 1, axis along Z.
function M.Cog(b)
	local line, n = {}, 10
	for i = 0, n - 1 do
		for _, q in { { -0.34, 0.8 }, { -0.2, 1 }, { 0.2, 1 }, { 0.34, 0.8 } } do
			local a = (i + q[1]) / n * math.pi * 2
			table.insert(line, { math.cos(a) * q[2], math.sin(a) * q[2] })
		end
	end
	b:cut(C(), line, 0.3, 0.03, GOLD)
	b:drum(A(math.pi / 2, 0, 0), 0.68, 0.36, CU, 20, 0.03)
	b:drum(A(math.pi / 2, 0, 0), 0.24, 0.5, CREAM, 12, 0.04)
	b:drum(A(math.pi / 2, 0, 0), 0.11, 0.56, INK, 8, 0.02)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		b:drum(C(math.cos(a) * 0.46, math.sin(a) * 0.46, 0) * A(math.pi / 2, 0, 0), 0.13, 0.38, INK, 10, 0.01)
	end
end
return M
end
