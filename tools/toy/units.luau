-- Characters of the Toy Army. Feet at y = 0, facing -Z. Each entry is one moving piece;
-- pieces are separate meshes that the client swings around the pivots in Units.luau.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
return function(Kit, Guns)
local U = {}
local FWD = A(-math.pi / 2, 0, 0)
local GOLD, INK, CREAM = rgb(255, 196, 40), rgb(44, 46, 62), rgb(255, 244, 214)

------------------------------------------------------------------- soldier
-- One plastic, three greens: the classic army man, with a big helmet and a big heart.
local G1, G2, G3, G4 = rgb(122, 214, 74), rgb(72, 176, 62), rgb(34, 116, 58), rgb(206, 244, 150)
function U.SoldierBody(b)
	b:box(C(0, 1.52, 0), V(1.16, 1.0, 0.74), 0.24, G1, { round = true, taper = { 1.1, 1.05 } })
	b:box(C(0, 1.08, 0), V(1.14, 0.24, 0.82), 0.09, G3)
	b:box(C(0, 1.08, -0.42), V(0.28, 0.24, 0.1), 0.04, GOLD)
	for _, s in { -1, 1 } do
		b:box(C(s * 0.44, 1.12, -0.36), V(0.28, 0.3, 0.2), 0.06, G2)
		b:box(C(s * 0.32, 1.62, -0.38) * A(0.05, 0, s * 0.1), V(0.15, 0.86, 0.1), 0.04, G3) -- straps
	end
	b:box(C(0, 1.6, 0.52), V(0.92, 0.82, 0.42), 0.13, G2, { round = true }) -- pack
	b:box(C(0, 1.44, 0.74), V(0.56, 0.36, 0.14), 0.05, G3)
	b:limb(V(-0.46, 2.08, 0.52), V(0.46, 2.08, 0.52), 0.18, 0.18, G4, 8) -- bedroll
	for _, s in { -1, 1 } do b:drum(C(s * 0.27, 2.08, 0.52) * A(0, 0, math.pi / 2), 0.2, 0.1, G3, 8, 0.02) end
	-- Head: friendly jaw under a helmet that is a little too big.
	b:ball(C(0, 2.42, -0.02), V(0.52, 0.5, 0.5), G4, 12)
	b:ball(C(0, 2.36, -0.52), V(0.12, 0.1, 0.12), G4, 6)
	b:box(C(0.01, 2.19, -0.45) * A(0.3, 0, 0), V(0.2, 0.055, 0.08), 0.015, G3) -- a confident smile
	b:box(C(0.15, 2.235, -0.43) * A(0.3, -0.3, 0.75), V(0.12, 0.055, 0.08), 0.015, G3)
	b:box(C(-0.12, 2.225, -0.43) * A(0.3, 0.3, -0.6), V(0.12, 0.055, 0.08), 0.015, G3)
	for _, s in { -1, 1 } do 
		b:ball(C(s * 0.2, 2.43, -0.46), V(0.105, 0.14, 0.07), INK, 8, { glow = true })
		b:ball(C(s * 0.2 - 0.03, 2.48, -0.525), 0.035, CREAM, 4, { glow = true })
	end
	b:lathe(C(0, 2.56, 0.06) * A(0.12, 0, 0), {
		{ 0.6, 0.02 }, { 0.83, 0 }, { 0.86, 0.07 }, { 0.72, 0.17, G3 }, { 0.71, 0.32, G2 }, { 0.66, 0.5 }, { 0.5, 0.71 }, { 0.26, 0.83 }, { 0, 0.87 },
	}, 14, G2, { warp = function(q) return V(q.X, q.Y, q.Z * 1.08) end })
	b:cut(C(0, 2.94, -0.7) * A(0.5, 0, 0), Kit.star(0.22), 0.1, 0.02, GOLD, { glow = true })
	b:box(C(0.24, 2.78, 0.86) * A(-0.12, 0.25, 0.14), V(0.34, 0.46, 0.07), 0.02, CREAM)
	b:box(C(0.25, 2.8, 0.9) * A(-0.12, 0.25, 0.14 + math.pi / 4), V(0.13, 0.13, 0.06), 0.01, rgb(230, 40, 50)) -- a playing card in the band
end
function U.arms(b, gun)
	-- Drawn around the shoulders so that the whole weapon kicks and sways as one.
	local hold = V(0.3, 1.62, -0.72)
	local far = if gun == "Rocket" then V(-0.1, 1.72, -1.15) else V(0.08, 1.66, -1.62)
	b:ball(C(0.68, 1.86, -0.02), 0.29, G1, 8) b:ball(C(-0.68, 1.86, -0.02), 0.29, G1, 8)
	b:limb(V(0.7, 1.84, -0.02), V(0.74, 1.42, -0.32), 0.24, 0.21, G1, 8) b:limb(V(0.74, 1.42, -0.32), hold + V(0.06, -0.2, 0.06), 0.2, 0.16, G1, 8)
	b:limb(V(-0.7, 1.84, -0.02), V(-0.56, 1.5, -0.66), 0.24, 0.21, G1, 8) b:limb(V(-0.56, 1.5, -0.66), far, 0.2, 0.16, G1, 8)
	b:ball(C(hold + V(0.02, -0.18, 0.02)), 0.24, G4, 8) b:ball(C(far), 0.24, G4, 8)
	b.at = C(hold) * A(0, 0.1, 0) * (if gun == "Rocket" then C(0, 0.12, 0) else C())
	Guns[gun](b)
	b.at = C()
end
function U.SoldierLeg(b, s)
	b:box(C(s * 0.29, 0.74, 0), V(0.52, 0.8, 0.56), 0.16, G1, { taper = { 1.06, 1.08 } })
	b:box(C(s * 0.29, 0.8, -0.28), V(0.34, 0.26, 0.12), 0.05, G2) -- knee pad
	b:box(C(s * 0.3, 0.4, 0.0), V(0.54, 0.2, 0.6), 0.06, G3)
	b:box(C(s * 0.31, 0.18, -0.12), V(0.6, 0.36, 0.94), 0.14, G3)
end

--------------------------------------------------------------- wind-up grunt
local TIN, TIN2, PLATE, EYE = rgb(238, 62, 48), rgb(168, 26, 40), rgb(255, 226, 150), rgb(255, 250, 200)
local function key(b, at, s, color)
	-- The butterfly key every wind-up toy carries; it stands above the head to be seen.
	b.at = at
	b:drum(C(0, 0.3 * s, 0), 0.09 * s, 0.7 * s, INK, 6, 0.02)
	for _, d in { -1, 1 } do
		local e = 0.09 * s
		b:lathe(C(d * 0.33 * s, 0.74 * s, 0) * A(math.pi / 2, 0, 0) , { { 0, -0.02 * s, INK }, { 0.17 * s, -0.02 * s, color, true }, { 0.19 * s, -e }, { 0.33 * s, -e }, { 0.37 * s, 0 }, { 0.33 * s, e }, { 0.19 * s, e }, { 0.17 * s, 0.02 * s, INK, true }, { 0, 0.02 * s } }, 12, color)
	end
	b.at = C()
end
function U.GruntBody(b)
	b:lathe(C(0, 0, 0), { { 0.44, 0.78 }, { 0.64, 0.84 }, { 0.68, 0.96, TIN2, true }, { 0.68, 1.1, TIN, true }, { 0.72, 1.46 }, { 0.66, 1.78, TIN2, true }, { 0.6, 1.92 }, { 0.36, 1.98 } }, 14, TIN2)
	b:box(C(0, 1.42, -0.63) * A(-0.02, 0, 0), V(0.72, 0.46, 0.18), 0.07, PLATE)
	for i = -1, 1 do b:ball(C(i * 0.21, 1.42, -0.72), 0.08, ({ rgb(70, 190, 255), GOLD, rgb(120, 220, 90) })[i + 2], 6, { glow = true }) end
	b:drum(C(0, 2.02, 0), 0.26, 0.2, INK, 8)
	-- Head: a tin can with a slot mouth, angry brows and lamp eyes.
	b:lathe(C(0, 2.06, -0.04), { { 0.58, 0 }, { 0.66, 0.07 }, { 0.66, 0.62, TIN2, true }, { 0.7, 0.62, nil, true }, { 0.7, 0.74, TIN }, { 0.52, 0.94 }, { 0.26, 1.06 }, { 0, 1.1 } }, 14, PLATE)
	for _, s in { -1, 1 } do
		b:drum(C(s * 0.27, 2.46, -0.62) * FWD, 0.24, 0.2, INK, 10, 0.03)
		b:ball(C(s * 0.27, 2.46, -0.7), V(0.18, 0.18, 0.1), EYE, 8, { glow = true })
		b:ball(C(s * 0.24, 2.44, -0.79), V(0.08, 0.1, 0.04), INK, 6, { glow = true })
		b:box(C(s * 0.29, 2.7, -0.7) * A(0, 0, s * 0.42), V(0.5, 0.14, 0.18), 0.04, TIN2)
		b:drum(C(s * 0.72, 2.42, -0.04) * A(0, 0, math.pi / 2), 0.2, 0.18, TIN2, 8, 0.04) -- ear bolts
	end
	b:box(C(0, 2.17, -0.64), V(0.62, 0.17, 0.12), 0.04, INK)
	for i = -1, 1 do b:box(C(i * 0.18, 2.17, -0.7), V(0.1, 0.17, 0.06), 0.015, CREAM) end
	key(b, C(0, 2.0, 0.66) * A(0.16, 0, 0), 1.25, GOLD)
end
function U.GruntArm(b, s)
	b:drum(C(s * 0.76, 1.72, 0) * A(0, 0, math.pi / 2), 0.24, 0.24, TIN2, 10, 0.05)
	b:limb(V(s * 0.88, 1.7, 0), V(s * 0.86, 1.62, -0.62), 0.14, 0.14, PLATE, 7)
	b:drum(C(s * 0.86, 1.62, -0.66) * FWD, 0.23, 0.24, TIN, 9, 0.05)
	for _, d in { -1, 1 } do
		b:limb(V(s * 0.86 + d * 0.13, 1.62, -0.78), V(s * 0.86 + d * 0.22, 1.62, -1.0), 0.09, 0.09, INK, 6)
		b:limb(V(s * 0.86 + d * 0.22, 1.62, -1.0), V(s * 0.86 + d * 0.08, 1.62, -1.2), 0.09, 0.06, INK, 6)
	end
end
function U.GruntLeg(b, s)
	b:drum(C(s * 0.32, 0.62, 0), 0.17, 0.62, PLATE, 8, 0.03)
	b:box(C(s * 0.34, 0.2, -0.12), V(0.56, 0.4, 0.86), 0.15, TIN2)
	b:box(C(s * 0.34, 0.06, -0.12), V(0.6, 0.12, 0.92), 0.04, INK)
end

------------------------------------------------------------- wind-up runner
-- A clockwork mouse, all ears and sneakers: low, long and always leaning into the sprint.
local MOUSE, MOUSE2, EAR, SHOE = rgb(244, 74, 160), rgb(176, 30, 112), rgb(255, 196, 222), rgb(255, 214, 60)
function U.RunnerBody(b)
	b:ball(C(0, 1.06, 0.12) * A(0.1, 0, 0), V(0.6, 0.56, 0.98), MOUSE, 14)
	b:lathe(C(0, 1.06, 0.12) * A(0.1, 0, 0) * FWD, { { 0.6, -0.1 }, { 0.64, -0.06 }, { 0.64, 0.06 }, { 0.6, 0.1 } }, 14, PLATE, { warp = function(q) return V(q.X, q.Y, q.Z * 0.94) end }) -- the seam of the tin
	b:ball(C(0, 1.14, -0.82), V(0.5, 0.46, 0.56), MOUSE, 12)
	b:lathe(C(0, 1.08, -1.16) * A(0.06, 0, 0) * FWD, { { 0.34, 0 }, { 0.22, 0.32 }, { 0.1, 0.46 }, { 0, 0.48 } }, 10, EAR)
	b:ball(C(0, 1.1, -1.66), 0.15, INK, 8)
	for _, s in { -1, 1 } do
		b:lathe(C(s * 0.52, 1.68, -0.56) * A(0.16, -s * 0.32, -s * 0.24) * FWD, { { 0.4, -0.08 }, { 0.5, -0.02 }, { 0.5, 0.06 }, { 0.42, 0.1, EAR, true }, { 0.36, 0.05 } }, 14, MOUSE2)
		b:ball(C(s * 0.23, 1.32, -1.2), V(0.15, 0.19, 0.09), EYE, 8, { glow = true })
		b:ball(C(s * 0.2, 1.31, -1.285), V(0.07, 0.1, 0.03), INK, 6, { glow = true })
		b:box(C(s * 0.25, 1.52, -1.18) * A(0.2, 0, s * 0.5), V(0.36, 0.1, 0.12), 0.03, MOUSE2)
		b:box(C(s * 0.065, 0.86, -1.4), V(0.11, 0.2, 0.07), 0.02, CREAM)
		for i = -1, 1 do b:limb(V(s * 0.16, 1.06 + i * 0.03, -1.44), V(s * 0.62, 1.1 + i * 0.16, -1.3), 0.025, 0.02, INK, 4) end
	end
	local tail = {}
	for i = 0, 10 do local k = i / 10 table.insert(tail, V(math.sin(k * 5) * 0.18, 1.05 + k * k * 0.9, 1.0 + k * 0.95)) end
	b:wire(tail, 0.07, EAR, 6)
	key(b, C(0, 1.42, 0.36) * A(0.3, 0, 0), 1.05, GOLD)
end
function U.RunnerLeg(b, s)
	b:limb(V(s * 0.34, 0.74, 0.16), V(s * 0.36, 0.32, 0.02), 0.13, 0.1, INK, 7)
	b:box(C(s * 0.37, 0.2, -0.14), V(0.4, 0.34, 0.78), 0.13, SHOE, { round = true })
	b:box(C(s * 0.37, 0.06, -0.14), V(0.43, 0.12, 0.84), 0.04, CREAM)
end

--------------------------------------------------------------- walking safe
-- The Heavy: a money box on legs. Its round door is a shield, and its eyes barely fit the slot.
local STEEL, STEEL2, DOOR, RIVET = rgb(186, 48, 62), rgb(112, 24, 50), rgb(150, 164, 190), rgb(228, 234, 244)
function U.HeavyBody(b)
	b:box(C(0, 1.86, 0.08), V(2.34, 2.2, 1.5), 0.22, STEEL, { round = true })
	b:box(C(0, 2.98, 0.08), V(1.9, 0.26, 1.2), 0.1, STEEL2)
	b:box(C(0, 3.12, 0.08), V(0.7, 0.08, 0.16), 0.02, INK) -- coin slot
	b:box(C(0, 0.84, 0.08), V(2.0, 0.24, 1.3), 0.08, STEEL2)
	for _, x in { -1, 1 } do
		b:box(C(x * 1.08, 1.86, -0.62), V(0.24, 2.28, 0.24), 0.07, STEEL2)
		for _, y in { 0.98, 2.74 } do b:ball(C(x * 1.08, y, -0.76), 0.1, GOLD, 7) end
		b:drum(C(x * 1.24, 2.22, 0.02) * A(0, 0, math.pi / 2), 0.42, 0.3, STEEL2, 12, 0.08)
	end
	-- The vault door with its wheel.
	b:lathe(C(0, 1.62, -0.66) * FWD, { { 0.86, 0 }, { 0.9, 0.05 }, { 0.9, 0.2, RIVET, true }, { 0.76, 0.26, DOOR, true }, { 0.74, 0.18 }, { 0.3, 0.2 }, { 0.28, 0.32 }, { 0, 0.34 } }, 20, DOOR)
	for i = 0, 7 do local a = i / 8 * math.pi * 2 b:ball(C(math.cos(a) * 0.83, 1.62 + math.sin(a) * 0.83, -0.9), 0.055, INK, 5) end
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.3
		local d = V(math.sin(a), math.cos(a), 0)
		b:limb(V(0, 1.62, -1.02), V(0, 1.62, -1.04) + d * 0.46, 0.06, 0.05, GOLD, 6) b:ball(C(V(0, 1.62, -1.04) + d * 0.48), 0.11, TIN, 7)
	end
	b:ball(C(0, 1.62, -1.03), 0.13, GOLD, 8)
	-- Eyes in the dark above the door.
	b:box(C(0, 2.68, -0.68), V(1.62, 0.36, 0.1), 0.05, INK)
	for _, s in { -1, 1 } do
		b:ball(C(s * 0.36, 2.68, -0.74), V(0.22, 0.14, 0.06), EYE, 8, { glow = true })
		b:ball(C(s * 0.3, 2.67, -0.795), V(0.07, 0.1, 0.03), INK, 6, { glow = true })
		b:box(C(s * 0.4, 2.86, -0.8) * A(0, 0, s * 0.34), V(0.82, 0.16, 0.16), 0.05, STEEL2)
	end
	key(b, C(0, 2.0, 0.84) * A(0.5, 0, 0), 1.5, GOLD)
end
function U.HeavyArm(b, s)
	b:limb(V(s * 1.34, 2.2, 0), V(s * 1.5, 1.5, -0.26), 0.24, 0.24, INK, 9)
	b:drum(C(s * 1.5, 1.4, -0.32) * A(0.5, 0, 0), 0.36, 0.26, GOLD, 12, 0.07)
	b:box(C(s * 1.5, 1.06, -0.52) * A(0.5, 0, 0), V(0.74, 0.68, 0.74), 0.2, STEEL, { round = true })
	for i = -1, 1 do b:box(C(s * 1.5 + i * 0.23, 0.98, -0.94) * A(0.5, 0, 0), V(0.2, 0.44, 0.22), 0.07, STEEL2) end
end
function U.HeavyLeg(b, s)
	b:drum(C(s * 0.58, 0.62, 0.05), 0.32, 0.5, INK, 10, 0.05)
	b:box(C(s * 0.6, 0.24, -0.08), V(0.94, 0.48, 1.24), 0.16, STEEL2, { round = true })
	b:box(C(s * 0.6, 0.08, -0.7), V(0.7, 0.16, 0.12), 0.04, RIVET)
end

-------------------------------------------------------------------- brute
-- A giant wind-up gorilla. Boxing gloves announce exactly what he is about to do.
local FUR, FUR2, SKIN, GLOVE, GLOVE2 = rgb(112, 72, 196), rgb(66, 38, 132), rgb(190, 156, 246), rgb(240, 40, 44), rgb(170, 16, 34)
function U.BruteBody(b)
	b:box(C(0, 1.72, 0.06), V(2.0, 1.5, 1.3), 0.5, FUR, { round = true, taper = { 1.18, 1.1 } })
	b:box(C(0, 1.0, 0.04), V(1.5, 0.6, 1.08), 0.26, FUR2, { round = true })
	b:box(C(0, 1.62, -0.6), V(1.34, 1.0, 0.36), 0.16, PLATE, { round = true }) -- tin belly
	b:lathe(C(0, 1.56, -0.76) * FWD, { { 0.36, 0 }, { 0.36, 0.08, CREAM, true }, { 0.29, 0.08 }, { 0, 0.09 } }, 14, GOLD) -- pressure dial
	b:box(C(0.07, 1.63, -0.86) * A(0, 0, -0.8), V(0.06, 0.26, 0.04), 0.01, GLOVE, { glow = true })
	for _, x in { -0.52, 0.52 } do for _, y in { 1.28, 1.98 } do b:ball(C(x, y, -0.78), 0.06, INK, 6) end end
	b:box(C(0, 2.38, 0.06), V(1.9, 0.24, 1.2), 0.1, GOLD) -- collar
	for _, s in { -1, 1 } do b:ball(C(s * 1.12, 2.18, 0), V(0.52, 0.48, 0.56), FUR, 12) end
	-- Head pushed forward and low between the shoulders.
	b:ball(C(0, 2.86, -0.34), V(0.66, 0.62, 0.62), FUR, 14)
	b:lathe(C(0, 3.16, -0.2) * A(-0.2, 0, 0), { { 0.5, 0 }, { 0.36, 0.26 }, { 0, 0.4 } }, 10, FUR2) -- crest
	b:ball(C(0, 2.66, -0.78), V(0.52, 0.36, 0.34), SKIN, 12)
	b:box(C(0, 3.06, -0.74) * A(0.2, 0, 0), V(1.06, 0.2, 0.3), 0.08, FUR2)
	for _, s in { -1, 1 } do
		b:box(C(s * 0.29, 3.05, -0.86) * A(0.1, 0, s * 0.42), V(0.58, 0.17, 0.2), 0.05, FUR2)
		b:ball(C(s * 0.27, 2.84, -0.92), V(0.2, 0.17, 0.12), rgb(255, 236, 90), 8, { glow = true })
		b:ball(C(s * 0.23, 2.83, -1.03), V(0.07, 0.09, 0.03), INK, 6, { glow = true })
		b:lathe(C(s * 0.27, 2.52, -1.02) * A(-0.15, 0, -s * 0.12), { { 0.09, 0 }, { 0.08, 0.14 }, { 0, 0.32 } }, 7, CREAM) -- tusks
		b:ball(C(s * 0.66, 2.9, -0.28), V(0.14, 0.22, 0.2), SKIN, 8)
		b:ball(C(s * 0.1, 2.78, -1.1), 0.05, FUR2, 6)
	end
	b:box(C(0, 2.52, -1.05), V(0.66, 0.1, 0.12), 0.03, INK)
end
function U.BruteKey(b) key(b, C(0, 0, 0), 2.3, GOLD) end
function U.BruteCrown(b) -- elites only
	b:lathe(C(0, 3.36, -0.24) * A(-0.12, 0, 0), { { 0.5, 0 }, { 0.54, 0.05 }, { 0.54, 0.2 }, { 0.48, 0.22, nil, true }, { 0.4, 0.22, nil, true }, { 0.4, 0.04 } }, 12, GOLD)
	for i = 0, 5 do
		local a = i * math.pi / 3 + math.pi / 6
		b:lathe(C(0, 3.36, -0.24) * A(-0.12, 0, 0) * C(math.sin(a) * 0.48, 0.14, -math.cos(a) * 0.48), { { 0.15, 0 }, { 0.1, 0.24 }, { 0, 0.4 } }, 6, GOLD)
		b:ball(C(0, 3.36, -0.24) * A(-0.12, 0, 0) * C(math.sin(a) * 0.48, 0.58, -math.cos(a) * 0.48), 0.09, if i % 2 == 0 then GLOVE else rgb(70, 190, 255), 6, { glow = true })
	end
end
function U.BruteArm(b, s)
	b:limb(V(s * 1.2, 2.14, 0), V(s * 1.42, 1.44, -0.22), 0.34, 0.3, FUR, 10)
	-- A spring forearm between two tin cuffs.
	b:drum(C(s * 1.42, 1.38, -0.26) * A(0.7, 0, 0), 0.36, 0.2, GOLD, 12, 0.05)
	local coil = {}
	for i = 0, 18 do
		local a, k = i / 18 * math.pi * 6, i / 18
		table.insert(coil, V(s * (1.42 - 0.02 * k), 1.36 - 0.4 * k, -0.3 - 0.34 * k) + V(math.cos(a) * 0.24, math.sin(a) * 0.16, -math.sin(a) * 0.18))
	end
	b:wire(coil, 0.06, INK, 5)
	b:drum(C(s * 1.4, 0.92, -0.68) * A(0.7, 0, 0), 0.4, 0.26, CREAM, 12, 0.08)
	b:ball(C(s * 1.38, 0.62, -0.98), V(0.6, 0.56, 0.66), GLOVE, 14)
	b:ball(C(s * 0.96, 0.78, -1.06), V(0.24, 0.24, 0.36), GLOVE, 9)
	b:box(C(s * 1.38, 0.86, -0.74) * A(0.75, 0, 0), V(0.86, 0.1, 0.8), 0.04, GLOVE2)
end
function U.BruteLeg(b, s)
	b:limb(V(s * 0.5, 1.06, 0.04), V(s * 0.56, 0.44, 0), 0.38, 0.34, FUR2, 10)
	b:box(C(s * 0.58, 0.2, -0.16), V(0.82, 0.4, 1.12), 0.16, FUR2, { round = true })
	for i = -1, 1 do b:ball(C(s * 0.58 + i * 0.25, 0.18, -0.7), V(0.15, 0.17, 0.18), SKIN, 7) end
end

--------------------------------------------------------------------- tank
-- As wide as it is long: big treads, a pumpkin of a turret and a far too fat gun.
local T1, T2 = rgb(255, 200, 58), rgb(240, 134, 34) -- bright like the weapons, so it stands out among the soldiers
function U.TankHull(b)
	b:box(C(0, 1.5, 0.05), V(2.9, 1.1, 5.1), 0.34, T1, { round = true, warp = function(q) return V(q.X, q.Y * (if q.Y > 0 and q.Z < -1.6 then 0.45 else 1), q.Z) end })
	b:box(C(0, 1.02, -2.5) * A(0.5, 0, 0), V(2.7, 0.8, 0.4), 0.14, T2)
	b:cut(C(0, 1.4, -2.76) * A(0.32, 0, 0), Kit.star(0.46), 0.14, 0.03, CREAM, { glow = true })
	b:box(C(0, 1.9, 2.1), V(2.2, 0.5, 0.9), 0.16, T2) -- engine
	for i = -2, 2 do b:box(C(i * 0.38, 2.18, 2.1), V(0.18, 0.1, 0.72), 0.03, G3) end
	for _, s in { -1, 1 } do
		b:lathe(C(s * 0.86, 1.86, 2.62) * A(1.0, 0, 0), { { 0.2, 0 }, { 0.2, 0.5 }, { 0.28, 0.66, nil, true }, { 0.18, 0.66, INK }, { 0.14, 0.5 } }, 8, GOLD)
		b:drum(C(s * 1.0, 1.62, -2.34) * FWD, 0.24, 0.3, INK, 10, 0.05)
		b:ball(C(s * 1.0, 1.62, -2.46), V(0.18, 0.18, 0.1), CREAM, 8, { glow = true })
		-- Tread: a rounded belt with thick rubber blocks and candy-coloured wheels.
		local belt = {}
		for i = 0, 7 do local a = -math.pi / 2 + i / 7 * math.pi table.insert(belt, { 2.0 + math.cos(a) * 0.82, 0.92 + math.sin(a) * 0.82 }) end
		for i = 0, 7 do local a = math.pi / 2 + i / 7 * math.pi table.insert(belt, { -2.0 + math.cos(a) * 0.82, 0.92 + math.sin(a) * 0.82 }) end
		b:cut(C(s * 1.86, 0, 0) * A(0, math.pi / 2, 0), belt, 1.12, 0.1, INK)
		for i = 0, 8 do for _, y in { 0.08, 1.78 } do b:box(C(s * 1.86, y, -2.0 + i * 0.5), V(1.24, 0.2, 0.28), 0.05, rgb(70, 74, 92)) end end
		for _, z in { -1, 1 } do for i = -1, 1 do
			local a = i * 0.85
			b:box(C(s * 1.86, 0.92 + math.sin(a) * 0.86, z * (2.0 + math.cos(a) * 0.86)) * A(z * -a, 0, 0), V(1.24, 0.28, 0.2), 0.05, rgb(70, 74, 92))
		end end
		for i = -1, 1 do
			b:drum(C(s * 2.4, 0.92, i * 1.45) * A(0, 0, math.pi / 2), 0.56, 0.24, CREAM, 14, 0.07)
			b:drum(C(s * 2.5, 0.92, i * 1.45) * A(0, 0, math.pi / 2), 0.24, 0.24, GOLD, 10, 0.05)
		end
		b:box(C(s * 1.86, 1.98, 0), V(1.3, 0.22, 4.3), 0.1, T2) -- fenders
	end
end
function U.TankTurret(b) -- pivot at (0, 2.1, 0.1)
	b:drum(C(0, 2.12, 0.1), 1.24, 0.24, G3, 18, 0.06)
	b:lathe(C(0, 2.2, 0.1), { { 1.36, 0 }, { 1.52, 0.2 }, { 1.52, 0.52 }, { 1.36, 0.9 }, { 0.98, 1.2 }, { 0.5, 1.32 }, { 0, 1.34 } }, 18, T1, { warp = function(q) return V(q.X, q.Y, q.Z * 1.08) end })
	b:lathe(C(0, 2.56, 0.1), { { 1.5, 0 }, { 1.57, 0.05 }, { 1.57, 0.17 }, { 1.48, 0.22 } }, 18, CREAM, { warp = function(q) return V(q.X, q.Y, q.Z * 1.08) end })
	b:box(C(0, 2.78, -1.46), V(1.3, 0.98, 0.6), 0.24, T2, { round = true }) -- mantlet
	-- The driver peeks out of the hatch.
	b:drum(C(0.34, 3.5, 0.4), 0.62, 0.3, G3, 12, 0.08)
	b:drum(C(0.34, 3.78, 1.06) * A(1.25, 0, 0), 0.6, 0.14, T2, 12, 0.04)
	b:ball(C(0.34, 3.88, 0.36), V(0.42, 0.42, 0.42), G4, 10)
	for _, s in { -1, 1 } do b:ball(C(0.34 + s * 0.16, 3.92, -0.02), V(0.07, 0.1, 0.05), INK, 6, { glow = true }) end
	b:lathe(C(0.34, 3.96, 0.4), { { 0.5, 0 }, { 0.62, 0 }, { 0.64, 0.06 }, { 0.54, 0.14 }, { 0.5, 0.34 }, { 0.34, 0.52 }, { 0, 0.62 } }, 12, G2)
	b:cut(C(-0.72, 3.3, 0.72) * A(-math.pi / 2 + 0.42, 0, 0) * A(0, -0.4, 0), Kit.star(0.62), 0.3, 0.04, CREAM, { glow = true })
	b:drum(C(-0.86, 4.0, 0.7), 0.045, 2.1, INK, 6, 0.01)
	b:cut(C(-0.86, 4.75, 1.16) * A(0, math.pi / 2, 0), { { 0.44, 0.3 }, { -0.5, 0.0 }, { 0.44, -0.3 } }, 0.08, 0.02, GOLD, { glow = true }) -- pennant
end
function U.TankGun(b) -- pivot at (0, 2.78, -1.6)
	b:lathe(C(0, 2.78, -1.6) * FWD, { { 0.5, 0 }, { 0.5, 0.36, nil, true }, { 0.4, 0.4 }, { 0.42, 1.5 }, { 0.42, 1.64 } }, 14, T2)
	b:lathe(C(0, 2.78, -3.18) * FWD, { { 0.6, 0 }, { 0.64, 0.03 }, { 0.64, 0.68 }, { 0.58, 0.72, nil, true }, { 0.42, 0.72, INK, true }, { 0.38, 0.4 } }, 14, rgb(255, 122, 24))
end
return U
end
