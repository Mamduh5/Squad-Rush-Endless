-- Things on a bedroom floor, at toy scale. Bottom at y = 0, front toward -Z.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
return function(Kit, Guns)
local T = {}
local FWD, SIDE = A(-math.pi / 2, 0, 0), A(0, math.pi / 2, 0)
local LAY = A(0, 0, math.pi / 2)
local RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE, PINK = rgb(238, 66, 60), rgb(255, 142, 44), rgb(255, 206, 52), rgb(98, 200, 84), rgb(58, 146, 246), rgb(154, 98, 236), rgb(255, 146, 178)
local WOOD, WOOD2, WOOD3 = rgb(240, 196, 132), rgb(222, 168, 104), rgb(186, 126, 72)
local INK, CREAM, PAPER, CARD, CARD2 = rgb(50, 50, 66), rgb(255, 246, 222), rgb(250, 244, 228), rgb(212, 160, 104), rgb(178, 124, 76)
T.COLORS = { Red = RED, Orange = ORANGE, Yellow = YELLOW, Green = GREEN, Blue = BLUE, Purple = PURPLE, Pink = PINK }

function T.Pencil(b, color)
	local r = 0.85
	b:lathe(C(0, r * 0.87, 7.5) * FWD, { { 0.6, 0, PINK }, { 0.78, 0.16 }, { 0.78, 1.0, rgb(190, 200, 214), true }, { 0.84, 1.1 }, { 0.84, 1.9, color, true }, { r, 1.94 }, { r, 12.2, WOOD, true }, { 0.26, 14.0, INK, true }, { 0, 14.7 } }, 6, color, { warp = function(q) return q end })
end
function T.Crayon(b, color)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)
	b:lathe(C(0, 0.95, 4.6) * FWD, { { 0.86, 0 }, { 0.9, 0.1 }, { 0.9, 0.7, color, true }, { 0.98, 0.72 }, { 0.98, 1.3, dark, true }, { 0.98, 1.6, color, true }, { 0.98, 5.8, dark, true }, { 0.98, 6.1, color, true }, { 0.98, 6.9, nil, true }, { 0.88, 6.92, color, true }, { 0.88, 7.4, nil, true }, { 0.6, 7.45 }, { 0.36, 9.0 }, { 0, 9.1 } }, 12, color)
end
local STROKES = {
	A = { { -0.6, -0.8, 0, 0.85 }, { 0.6, -0.8, 0, 0.85 }, { -0.35, -0.2, 0.35, -0.2 } },
	B = { { -0.5, -0.8, -0.5, 0.8 }, { -0.5, 0.8, 0.3, 0.7 }, { 0.3, 0.7, 0.3, 0.1 }, { -0.5, 0.04, 0.42, 0.04 }, { 0.5, 0, 0.5, -0.7 }, { -0.5, -0.8, 0.42, -0.76 } },
	T = { { -0.65, 0.76, 0.65, 0.76 }, { 0, 0.76, 0, -0.8 } },
	R = { { -0.5, -0.8, -0.5, 0.8 }, { -0.5, 0.8, 0.35, 0.74 }, { 0.42, 0.7, 0.42, 0.1 }, { -0.5, 0.04, 0.35, 0.04 }, { 0.0, 0, 0.5, -0.8 } },
	M = { { -0.62, -0.8, -0.62, 0.8 }, { 0.62, -0.8, 0.62, 0.8 }, { -0.62, 0.8, 0, -0.1 }, { 0.62, 0.8, 0, -0.1 } },
	Y = { { -0.6, 0.8, 0, 0.05 }, { 0.6, 0.8, 0, 0.05 }, { 0, 0.05, 0, -0.8 } },
	O = { { -0.55, 0.45, -0.55, -0.45 }, { 0.55, 0.45, 0.55, -0.45 }, { -0.55, 0.45, 0, 0.8 }, { 0.55, 0.45, 0, 0.8 }, { -0.55, -0.45, 0, -0.8 }, { 0.55, -0.45, 0, -0.8 } },
	S = { { 0.5, 0.7, -0.45, 0.7 }, { -0.5, 0.65, -0.5, 0.1 }, { -0.45, 0.04, 0.45, 0.0 }, { 0.5, -0.05, 0.5, -0.65 }, { 0.45, -0.74, -0.5, -0.74 } },
}
function T.Block(b, letter, color, at, size)
	size = size or 5
	at = at or C(0, size / 2, 0)
	b:box(at, V(size, size, size), size * 0.09, WOOD, { round = true })
	for f = 0, 3 do
		local face = at * A(0, f * math.pi / 2, 0) * C(0, 0, -size / 2)
		for _, e in { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } } do -- raised frame
			local v = V(if e[1] ~= 0 then 0.09 else 0.8, if e[2] ~= 0 then 0.09 else 0.8, 0.05) * size
			b:box(face * C(e[1] * size * 0.37, e[2] * size * 0.37, 0), v, 0.05 * size / 5, color)
		end
		for _, k in STROKES[letter] do
			local p, q = V(-k[1], k[2], 0) * size * 0.24, V(-k[3], k[4], 0) * size * 0.24
			local d = q - p
			b:box(face * C((p + q) / 2) * A(0, 0, math.atan2(d.Y, d.X)), V(d.Magnitude + size * 0.1, size * 0.11, size * 0.06), 0.06 * size / 5, color)
		end
	end
end
function T.Books(b)
	local y = 0
	for i, k in { { BLUE, 13, 1.9, 9.5, 0.06 }, { RED, 11.5, 1.5, 8.6, -0.1 }, { YELLOW, 9.5, 1.7, 7.4, 0.16 } } do
		local at = C(0, y + k[3] / 2, 0) * A(0, k[5], 0)
		local dark = k[1]:Lerp(Color3.new(0, 0, 0), 0.18)
		b:box(at * C(0.25, 0, 0), V(k[2] - 0.5, k[3] - 0.4, k[4] - 0.5), 0.05, PAPER)
		for _, s in { -1, 1 } do b:box(at * C(0, s * (k[3] / 2 - 0.13), 0), V(k[2], 0.26, k[4]), 0.1, k[1]) end
		b:box(at * C(-k[2] / 2 + 0.1, 0, 0), V(0.5, k[3], k[4]), 0.18, k[1])
		b:box(at * C(-k[2] / 2 - 0.05, 0, k[4] * 0.3), V(0.36, k[3] * 0.7, 0.8), 0.06, CREAM)
		for s = 1, 2 do b:box(at * C(0.25, (s - 1.5) * k[3] * 0.22, 0), V(k[2] - 0.44, 0.05, k[4] - 0.44), 0.01, rgb(222, 212, 190)) end
		if i == 3 then b:cut(at * C(0.6, k[3] / 2 + 0.02, 0) * A(-math.pi / 2, 0, 0), Kit.star(2.0), 0.12, 0.03, CREAM) end
		y += k[3]
	end
end
function T.Dominoes(b)
	for i = 0, 4 do
		local at = C(math.sin(i * 0.4) * 1.6, 2.6, -4 + i * 2.1) * A(if i == 0 then -0.5 else 0, i * 0.2 - 0.4, 0) * (if i == 0 then C(0, -0.35, -0.4) else C())
		b:box(at, V(2.7, 5.2, 0.85), 0.2, CREAM)
		b:box(at, V(2.3, 0.14, 0.92), 0.02, INK)
		for _, p in ({ { { 0, 1 } }, { { -1, 1 }, { 1, -1 } }, { { -1, 1 }, { 0, 0 }, { 1, -1 } }, { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } }, { { 0, 0 }, { 1, 1 } } })[i + 1] do
			for _, h in { 1.3, -1.3 } do b:drum(at * C(p[1] * 0.6, h + p[2] * 0.6 * (if h > 0 then 1 else -1), 0) * FWD, 0.28, 0.94, ({ RED, BLUE, GREEN, ORANGE, PURPLE })[i + 1], 8, 0.03) end
		end
	end
end
function T.Fort(b)
	-- A shoebox castle: cardboard walls, tape, a drawn star and a flag.
	local wall = { { -7, 0 }, { -7, 7 }, { -5.2, 7 }, { -5.2, 5.6 }, { -3.4, 5.6 }, { -3.4, 7 }, { -1.6, 7 }, { -1.6, 5.6 }, { 1.6, 5.6 }, { 1.6, 7 }, { 3.4, 7 }, { 3.4, 5.6 }, { 5.2, 5.6 }, { 5.2, 7 }, { 7, 7 }, { 7, 0 }, { 2, 0 }, { 2, 2.6 }, { 1.2, 3.6 }, { -1.2, 3.6 }, { -2, 2.6 }, { -2, 0 } }
	b:cut(C(0, 0, -4), wall, 0.6, 0.06, CARD)
	b:cut(C(0, 0, 4), { { -7, 0 }, { -7, 6 }, { 7, 6 }, { 7, 0 } }, 0.6, 0.06, CARD2)
	for _, s in { -1, 1 } do
		b:cut(C(s * 6.7, 0, 0) * SIDE, { { -4, 0 }, { -4, 6 }, { 4, 6 }, { 4, 0 } }, 0.6, 0.06, CARD)
		b:box(C(s * 7.0, 3.6, -4.1) * A(0, 0, s * 0.05), V(0.9, 2.2, 0.9), 0.05, rgb(248, 232, 176)) -- tape
		b:box(C(s * 6, 9, -2.6), V(4, 11, 4), 0.12, CARD)
		b:box(C(s * 6, 14.6, -2.6), V(4.7, 0.9, 4.7), 0.12, CARD2)
		b:lathe(C(s * 6, 15, -2.6), { { 3, 0 }, { 0, 5.4 } }, 10, if s < 0 then BLUE else RED)
		b:box(C(s * 6, 10.6, -4.62), V(1.4, 2, 0.1), 0.03, INK)
		b:drum(C(s * 6, 21, -2.6), 0.12, 3, INK, 5, 0.02)
		b:cut(C(s * 6 + 1.1, 21.7, -2.6), { { -1, 0.8 }, { 1.2, 0 }, { -1, -0.8 } }, 0.16, 0.03, YELLOW)
	end
	b:cut(C(0, 4.75, -4.34), Kit.star(0.9), 0.14, 0.03, YELLOW)
	for i = -3, 3 do if i ~= 0 then b:box(C(i * 1.95, 1.7, -4.32), V(0.1, 3, 0.06), 0.01, CARD2) end end
end
function T.House(b, roof, door)
	-- Stacked wooden blocks, the way a child builds a town.
	b:box(C(0, 3, 0), V(8, 6, 7), 0.4, WOOD, { round = true })
	b:cut(C(0, 6, 0), { { -5, 0 }, { 0, 4.6 }, { 5, 0 } }, 8, 0.25, roof)
	b:box(C(2.5, 9.2, 1.4), V(1.5, 3.4, 1.5), 0.2, YELLOW)
	b:box(C(0, 1.9, -3.5), V(2.3, 3.8, 0.4), 0.12, door)
	b:ball(C(0.7, 1.9, -3.76), 0.2, YELLOW, 6)
	for _, s in { -1, 1 } do
		b:box(C(s * 2.7, 3.6, -3.5), V(1.8, 1.8, 0.36), 0.1, CREAM)
		b:box(C(s * 2.7, 3.6, -3.62), V(1.36, 1.36, 0.3), 0.06, rgb(132, 212, 255))
		b:box(C(s * 2.7, 3.6, -3.72), V(0.18, 1.5, 0.2), 0.03, CREAM) b:box(C(s * 2.7, 3.6, -3.72), V(1.5, 0.18, 0.2), 0.03, CREAM)
		b:drum(C(s * 5.4, 2.2, -1.6), 1.0, 4.4, if s < 0 then door else roof, 14, 0.2)
		b:lathe(C(s * 5.4, 4.4, -1.6), { { 1.3, 0 }, { 0, 2.4 } }, 14, if s < 0 then roof else door)
	end
end
function T.Tower(b)
	T.Block(b, "A", RED, C(0, 2.5, 0) * A(0, 0.2, 0))
	T.Block(b, "T", BLUE, C(0.3, 7.5, 0.1) * A(0, -0.35, 0))
	b:cut(C(0.2, 10, 0) * A(0, 0.3, 0), { { -2.6, 0 }, { -2.6, 3 }, { 2.6, 3 }, { 2.6, 0 }, { 1.5, 0 }, { 1.1, 1.1 }, { 0, 1.6 }, { -1.1, 1.1 }, { -1.5, 0 } }, 2.6, 0.16, GREEN)
	b:lathe(C(0.2, 13, 0), { { 1.7, 0 }, { 0, 3.4 } }, 14, YELLOW)
end
function T.Tree(b, leaf)
	local deep = leaf:Lerp(Color3.new(0, 0.1, 0.05), 0.22)
	b:drum(C(0, 0.22, 0), 1.9, 0.44, GREEN, 14, 0.12) -- moulded base
	b:drum(C(0, 1.1, 0), 0.5, 1.7, WOOD3, 8, 0.05)
	for i, k in { { 2.9, 1.6 }, { 2.35, 3.5 }, { 1.75, 5.3 } } do
		b:lathe(C(0, k[2], 0) * A(0, i * 0.5, 0), { { k[1] * 0.55, 0.1, deep }, { k[1], 0, leaf }, { k[1] * 0.98, 0.28 }, { k[1] * 0.42, 2.0 }, { 0, 2.5 } }, 11, leaf)
	end
end
function T.Car(b, color)
	b:box(C(0, 1.25, 0), V(3.8, 1.3, 7.4), 0.5, color, { round = true })
	b:box(C(0, 2.3, 0.6), V(3.1, 1.4, 3.6), 0.55, color, { round = true, taper = { 0.8, 0.75 } })
	b:box(C(0, 2.3, 0.6), V(3.2, 0.8, 3.0), 0.2, rgb(150, 222, 255), { taper = { 0.86, 0.9 } })
	b:box(C(0, 2.3, 0.6), V(2.7, 0.8, 3.7), 0.2, rgb(150, 222, 255), { taper = { 0.9, 0.82 } })
	b:box(C(0, 1.98, -2.0), V(0.9, 0.12, 3.2), 0.04, CREAM) b:box(C(0, 3.06, 0.6), V(0.9, 0.12, 2.2), 0.04, CREAM)
	b:box(C(0, 0.95, -3.7), V(3.6, 0.5, 0.5), 0.16, rgb(214, 220, 232)) b:box(C(0, 0.95, 3.7), V(3.6, 0.5, 0.5), 0.16, rgb(214, 220, 232))
	for _, s in { -1, 1 } do
		b:ball(C(s * 1.2, 1.5, -3.62), V(0.42, 0.42, 0.2), CREAM, 8)
		for _, z in { -2.2, 2.3 } do
			b:drum(C(s * 1.75, 0.86, z) * LAY, 0.86, 0.8, INK, 14, 0.14)
			b:drum(C(s * 2.05, 0.86, z) * LAY, 0.46, 0.36, YELLOW, 10, 0.07)
		end
	end
end
function T.Duck(b)
	b:ball(C(0, 3, 0.8), V(3.5, 2.9, 4.3), YELLOW, 16, { warp = function(q) return V(q.X, math.max(q.Y, -2.9) + math.max(0, q.Z - 1.5) ^ 1.5 * 0.3, q.Z) end })
	b:ball(C(0, 7.1, -1.4), V(2.3, 2.2, 2.3), YELLOW, 14)
	b:ball(C(0, 6.7, -3.7), V(1.25, 0.42, 1.1), ORANGE, 10) b:ball(C(0, 6.3, -3.5), V(1.0, 0.32, 0.8), ORANGE:Lerp(RED, 0.3), 10)
	for _, s in { -1, 1 } do
		b:ball(C(s * 1.05, 7.7, -3.15), V(0.42, 0.52, 0.3), INK, 8) b:ball(C(s * 0.95, 7.9, -3.42), 0.14, CREAM, 6)
		b:ball(C(s * 3.2, 3.5, 1.4), V(0.7, 1.5, 2.4), rgb(255, 190, 30), 10)
	end
end
function T.Spool(b, color)
	b:drum(C(0, 0.4, 0), 2.4, 0.8, WOOD, 16, 0.15) b:drum(C(0, 5.0, 0), 2.4, 0.8, WOOD, 16, 0.15)
	local prof, dark = {}, color:Lerp(Color3.new(0, 0, 0), 0.16)
	for i = 0, 7 do table.insert(prof, { 1.75, 0.75 + i * 0.49, if i % 2 == 0 then color else dark }) table.insert(prof, { 1.95, 1.0 + i * 0.49 }) end
	b:lathe(C(), prof, 14, color)
	b:drum(C(0, 5.42, 0), 0.6, 0.08, INK, 10, 0.01)
end
function T.Dice(b)
	local at = C(0, 2.1, 0) * A(0, 0.5, 0)
	b:box(at, V(4.2, 4.2, 4.2), 0.7, RED, { round = true })
	for f, set in { [0] = { { 0, 0 } }, [1] = { { -1, 1 }, { 1, -1 } }, [2] = { { -1, 1 }, { 0, 0 }, { 1, -1 } }, [3] = { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } } } do
		for _, p in set do b:drum(at * A(0, f * math.pi / 2, 0) * C(p[1], p[2], -2.08) * FWD, 0.42, 0.14, CREAM, 10, 0.03) end
	end
	for _, p in { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { 0, 0 } } do b:drum(at * C(p[1], 2.08, p[2]), 0.42, 0.14, CREAM, 10, 0.03) end
end
function T.Marbles(b)
	for _, m in { { 0, 0, 1.5, BLUE, CREAM }, { 2.7, 0.8, 1.1, ORANGE, YELLOW }, { 0.9, 2.6, 1.2, GREEN, CREAM } } do
		local at = C(m[1], m[3], m[2]) * A(0.6, 0.4, 0.5)
		b:lathe(at, { { 0, -m[3] }, { 0.6 * m[3], -0.8 * m[3] }, { 0.92 * m[3], -0.38 * m[3], m[5], true }, { m[3], 0 }, { 0.97 * m[3], 0.22 * m[3], m[4], true }, { 0.71 * m[3], 0.7 * m[3] }, { 0, m[3] } }, 14, m[4])
	end
end
function T.Ruler(b) -- kerb, 11 studs long, 2.2 wide
	b:box(C(0, 0.24, 0), V(2.2, 0.6, 11), 0.1, YELLOW)
	for i = 0, 10 do
		local long = i % 5 == 0
		b:box(C(if long then -0.45 else -0.7, 0.54, -5 + i), V(if long then 1.1 else 0.6, 0.06, 0.16), 0.01, INK)
	end
end
------------------------------------------------------------------ gameplay
function T.Barricade(b) -- 4.6 wide
	for _, s in { -1, 1 } do
		b:cut(C(s * 1.6, 0, 0) * SIDE, { { -1.0, 0 }, { -0.35, 2.9 }, { 0.35, 2.9 }, { 1.0, 0 }, { 0.55, 0 }, { 0, 1.6 }, { -0.55, 0 } }, 0.5, 0.08, ORANGE)
		b:drum(C(s * 1.6, 3.1, 0), 0.34, 0.24, INK, 10, 0.05)
		b:ball(C(s * 1.6, 3.42, 0), V(0.36, 0.4, 0.36), rgb(255, 224, 90), 10, { glow = true })
	end
	for _, y in { 1.05, 2.15 } do
		b:box(C(0, y, -0.48), V(4.6, 0.8, 0.34), 0.1, CREAM)
		for i = -2, 2 do b:cut(C(i * 0.92, y, -0.5), { { -0.42, -0.38 }, { -0.02, 0.38 }, { 0.42, 0.38 }, { 0.02, -0.38 } }, 0.4, 0.02, RED) end
	end
end
local function crate(b, main, deep)
	b:box(C(0, 2, 0), V(4.1, 3.8, 4.1), 0.3, main, { round = true })
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do b:box(C(x * 1.86, 2, z * 1.86), V(0.7, 4.1, 0.7), 0.16, deep) end end
	for _, y in { 0.35, 3.65 } do for _, s in { -1, 1 } do
		b:box(C(0, y, s * 1.92), V(3.4, 0.56, 0.56), 0.14, deep) b:box(C(s * 1.92, y, 0), V(0.56, 0.56, 3.4), 0.14, deep)
	end end
end
function T.CrateArmy(b)
	crate(b, rgb(122, 214, 74), rgb(34, 116, 58))
	b:cut(C(0, 2, -2.06), Kit.star(1.15), 0.24, 0.05, CREAM)
	b:lathe(C(0, 3.95, 0), { { 1.45, 0.02 }, { 1.8, 0 }, { 1.86, 0.14 }, { 1.5, 0.34, rgb(34, 116, 58) }, { 1.46, 0.6, rgb(72, 176, 62) }, { 1.3, 1.1 }, { 0.8, 1.6 }, { 0, 1.8 } }, 14, rgb(72, 176, 62))
	b:cut(C(0, 4.95, -1.42) * A(0.4, 0, 0), Kit.star(0.42), 0.14, 0.03, YELLOW, { glow = true })
end
function T.CrateFire(b)
	crate(b, rgb(255, 178, 48), rgb(214, 92, 24))
	local bolt = { { 0.35, 1.25 }, { -0.75, -0.1 }, { -0.1, -0.1 }, { -0.4, -1.25 }, { 0.75, 0.2 }, { 0.1, 0.2 } }
	b:cut(C(0, 2, -2.06), bolt, 0.24, 0.05, CREAM)
	for i = -1, 1 do -- shells sticking out
		b:lathe(C(i * 1.05, 3.9, 0) * A(0, 0, -i * 0.12), { { 0.46, 0, YELLOW }, { 0.46, 1.1, RED, true }, { 0.42, 1.5 }, { 0.2, 1.95 }, { 0, 2.05 } }, 10, YELLOW)
	end
end
function T.GatePost(b, color)
	local deep = color:Lerp(Color3.new(0, 0, 0.1), 0.35)
	b:box(C(0, 0.35, 0), V(1.5, 0.7, 1.7), 0.2, deep)
	b:drum(C(0, 3.8, 0), 0.46, 6.6, color, 10, 0.06)
	for _, y in { 1.4, 6.2 } do b:drum(C(0, y, 0), 0.58, 0.4, CREAM, 10, 0.08) end
	b:ball(C(0, 7.7, 0), 0.72, YELLOW, 10)
end
function T.Booth(b) -- a shoebox on its side: 28 wide, 14 high, 11 deep, open toward -Z
	b:box(C(0, 0.4, 0), V(28, 0.8, 11), 0.12, CARD2)
	b:box(C(0, 7.4, 5.2), V(28, 13.4, 0.6), 0.1, WOOD) -- pegboard
	for x = -6, 6 do for y = 0, 4 do b:drum(C(x * 2, 3 + y * 2.2, 4.88) * FWD, 0.17, 0.1, WOOD3, 6, 0.01) end end
	for _, s in { -1, 1 } do
		b:cut(C(s * 13.7, 0, 0) * SIDE, { { -5.5, 0.4 }, { -5.5, 14 }, { 2.5, 14 }, { 5.5, 10 }, { 5.5, 0.4 } }, 0.7, 0.08, CARD)
		b:box(C(s * 13.8, 10.6, 3.6), V(1.0, 5, 2), 0.06, rgb(248, 232, 176)) -- tape
	end
	b:box(C(0, 14.2, 0.8), V(29.4, 0.7, 11.4), 0.12, CARD)
	-- The lid became a striped awning, held up by two pencils.
	for i = 0, 9 do b:box(C(-13.23 + i * 2.94, 12.9, -7.2) * A(-0.28, 0, 0), V(2.94, 0.6, 6.4), 0.12, if i % 2 == 0 then RED else CREAM) end
	b:box(C(0, 11.7, -10.3) * A(-0.28, 0, 0), V(29.4, 1.3, 0.5), 0.12, RED)
	for _, s in { -1, 1 } do
		b:lathe(C(s * 13.6, 0, -9.8), { { 0.5, 0, WOOD, true }, { 0.62, 0.3, YELLOW }, { 0.62, 10.6, rgb(190, 200, 214), true }, { 0.62, 11.3, PINK, true }, { 0.6, 11.9 } }, 6, YELLOW)
	end
end
function T.Turntable(b) -- a jar lid that shows off the tank, radius 5
	b:lathe(C(), { { 5.4, 0 }, { 5.6, 0.2 }, { 5.6, 0.7 }, { 5.3, 0.95, CREAM, true }, { 4.6, 0.95, BLUE, true }, { 4.5, 0.85 }, { 0, 0.85 } }, 26, BLUE)
	for i = 0, 25 do local a = i / 26 * math.pi * 2 b:box(C(math.cos(a) * 5.6, 0.42, math.sin(a) * 5.6) * A(0, -a, 0), V(0.24, 0.6, 0.4), 0.06, BLUE) end
	b:cut(C(0, 0.9, 0) * A(-math.pi / 2, 0, 0), Kit.star(3.6), 0.16, 0.04, YELLOW)
end
function T.FloorStar(b) b:cut(C(0, 0, 0) * A(-math.pi / 2, 0, 0), Kit.star(13, 0.5), 0.3, 0.12, YELLOW) end
function T.Coin(b) -- a chocolate coin in gold foil, face toward -Z
	b:lathe(FWD, { { 0.86, -0.13, YELLOW }, { 1, -0.08 }, { 1, 0.08 }, { 0.86, 0.13, nil, true }, { 0.74, 0.13, rgb(236, 160, 24), true }, { 0.72, 0.08 } }, 18, YELLOW)
	b:lathe(A(math.pi / 2, 0, 0), { { 0.86, 0.13, YELLOW, true }, { 0.74, 0.13, rgb(236, 160, 24), true }, { 0.72, 0.08 } }, 18, YELLOW)
	for _, s in { -1, 1 } do b:cut(C(0, 0, s * 0.1), Kit.star(0.52), 0.12, 0.03, rgb(255, 232, 120)) end
end
function T.Gem(b) -- a cut plastic jewel, face toward -Z
	b:lathe(A(0, math.pi / 8, 0), { { 0, -1 }, { 0.92, 0.12, rgb(206, 116, 255), true }, { 0.92, 0.22, rgb(232, 172, 255), true }, { 0.6, 0.62, rgb(250, 224, 255), true } }, 8, rgb(150, 62, 232))
end
function T.Tent(b) -- a handkerchief camp: 13 wide, 9 high, open toward -Z
	local cloth, dark = rgb(98, 186, 84), rgb(58, 136, 66)
	for _, s in { -1, 1 } do
		for i = 0, 5 do b:box(C(s * 3.2, 4.4, -4.6 + i * 1.9) * A(0, 0, s * 0.62), V(0.3, 10.4, 1.9), 0.06, if i % 2 == 0 then cloth else CREAM) end
		b:cut(C(s * 3.1, 0, -5.5) * A(0, s * 0.25, 0), { { -s * 2.9, 7.6 }, { -s * 1.2, 0.2 }, { s * 2.6, 0.2 } }, 0.25, 0.05, dark) -- door flaps
		b:limb(V(s * 6.6, 0.3, -4.4), V(s * 8.2, 0, -5.4), 0.14, 0.1, WOOD3, 6)
	end
	b:cut(C(0, 0, 5.2), { { -5.9, 0.1 }, { 5.9, 0.1 }, { 0, 8.3 } }, 0.3, 0.05, dark)
	for _, z in { -5.6, 5.6 } do b:lathe(C(0, 0, z), { { 0.3, 0, WOOD, true }, { 0.36, 0.2, YELLOW }, { 0.36, 9.8, WOOD, true }, { 0.12, 10.5, INK, true }, { 0, 10.8 } }, 6, YELLOW) end
	b:cut(C(1.7, 9.4, -5.6), { { -1.5, 0.9 }, { 1.7, 0.0 }, { -1.5, -0.9 } }, 0.14, 0.03, RED, { glow = true })
	b:cut(C(0, 6.6, -6.0), Kit.star(1.1), 0.24, 0.05, YELLOW, { glow = true })
	for i = 0, 2 do b:box(C(-3 + i * 3, 0.5, 1), V(2.2, 0.8, 5), 0.3, if i % 2 == 0 then BLUE else ORANGE, { round = true }) end -- matchbox beds
end
function T.Chest(b) -- a jewellery box: 9 wide, open toward -Z
	b:box(C(0, 1.9, 0), V(9, 3.8, 6), 0.3, PURPLE, { round = true })
	b:box(C(0, 0.35, 0), V(9.6, 0.7, 6.6), 0.16, rgb(108, 58, 190))
	for _, x in { -3.4, 3.4 } do b:box(C(x, 1.95, 0), V(0.8, 3.98, 6.2), 0.1, YELLOW) end
	b:box(C(0, 3.7, 0), V(8.4, 0.4, 5.4), 0.1, rgb(78, 36, 140))
	b:box(C(0, 5.7, 3.4) * A(-0.32, 0, 0), V(9.2, 5, 1.1), 0.4, PURPLE, { round = true })
	b:box(C(0, 5.7, 2.78) * A(-0.32, 0, 0), V(7.6, 3.8, 0.2), 0.08, PINK)
	b:box(C(0, 2.6, -3.1), V(1.5, 1.7, 0.4), 0.14, YELLOW)
	b:drum(C(0, 2.8, -3.34) * FWD, 0.3, 0.12, INK, 10, 0.02)
	for i, g in { { -2.6, 0.8, 0.9 }, { -0.9, -0.4, 1.15 }, { 1.1, 0.9, 1.3 }, { 2.9, -0.5, 0.95 }, { 0.3, 1.6, 1 } } do
		b.at = C(g[1], 4.2 + g[3] * 0.5, g[2]) * A(0.25 * (i % 3 - 1), i, 0.3 * (i % 2 * 2 - 1))
		local s = g[3]
		local hue = ({ rgb(40, 160, 255), rgb(206, 84, 255), rgb(60, 206, 90), rgb(255, 70, 120) })[i % 4 + 1]
		b:lathe(C(), { { 0, -s }, { 0.92 * s, 0.1 * s, hue:Lerp(CREAM, 0.25), true }, { 0.92 * s, 0.22 * s, hue:Lerp(CREAM, 0.45), true }, { 0.6 * s, 0.6 * s, hue:Lerp(CREAM, 0.6), true } }, 8, hue, { glow = true })
	end
	b.at = C()
end
function T.Board(b) -- a chalkboard between two pencils: 22 wide, 17 high, face toward -Z
	for _, s in { -1, 1 } do
		b:lathe(C(s * 11.2, 0, 0), { { 0.7, 0, WOOD, true }, { 0.85, 0.4, BLUE }, { 0.85, 16.4, rgb(190, 200, 214), true }, { 0.85, 17.3, PINK, true }, { 0.8, 18.3 } }, 6, BLUE)
		b:box(C(s * 11.2, 0.5, 0), V(3.4, 1, 5), 0.3, WOOD2, { round = true })
	end
	b:box(C(0, 8.7, 0), V(22, 15, 0.7), 0.16, WOOD)
	b:box(C(0, 8.7, -0.3), V(20.6, 13.6, 0.3), 0.05, rgb(34, 62, 56))
	b:box(C(0, 1.4, -1.1), V(20, 0.4, 1.8), 0.1, WOOD2)
	for i, c in { PINK, YELLOW, CREAM } do b:drum(C(-7 + i * 2.6, 1.8, -1.1) * A(0, 0.4 * i, 0) * LAY, 0.24, 1.9, c, 8, 0.05) end
	b:cut(C(0, 17, -0.2), Kit.star(2.1), 0.7, 0.14, YELLOW)
end
return T
end
