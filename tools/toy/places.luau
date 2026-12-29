-- Things that make the battlefields: a study desk, a toy railway, a bedroom floor, and what stands
-- on the road there. A soldier is 3.2 studs tall. Bottom at y = 0, front toward -Z.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
return function(Kit)
local P = {}
local FWD, SIDE, LAY = A(-math.pi / 2, 0, 0), A(0, math.pi / 2, 0), A(0, 0, math.pi / 2)
local RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE, PINK = rgb(238, 66, 60), rgb(255, 142, 44), rgb(255, 206, 52), rgb(98, 200, 84), rgb(58, 146, 246), rgb(154, 98, 236), rgb(255, 146, 178)
local WOOD, WOOD2, WOOD3 = rgb(240, 196, 132), rgb(222, 168, 104), rgb(186, 126, 72)
local INK, CREAM, PAPER, STEEL = rgb(50, 50, 66), rgb(255, 246, 222), rgb(250, 244, 228), rgb(196, 206, 222)
local TEAL = rgb(46, 190, 178)
local function dark(c, k) return c:Lerp(Color3.new(0, 0, 0.05), k or 0.25) end

--------------------------------------------------------------- on the road
-- A kerb of building blocks, 5.5 long, 1.6 wide, along Z.
function P.Divider(b)
	for i, c in { BLUE, CREAM } do
		local z = -1.375 + (i - 1) * 2.75
		b:box(C(0, 0.75, z), V(1.6, 1.5, 2.7), 0.16, c, { round = true })
		for _, s in { -0.6, 0.6 } do b:drum(C(0, 1.62, z + s), 0.42, 0.34, c, 12, 0.08) end
	end
end
-- The nose of a divider: an arrow sign on both sides.
function P.Fork(b)
	b:box(C(0, 0.8, 0), V(2.4, 1.6, 2.6), 0.3, YELLOW, { round = true })
	b:drum(C(0, 2.6, 0), 0.28, 3.2, INK, 8)
	for _, s in { -1, 1 } do
		b:cut(C(s * 1.7, 4.7, 0), { { -1.5 * s, 0.75 }, { 0.5 * s, 0.75 }, { 1.7 * s, 0 }, { 0.5 * s, -0.75 }, { -1.5 * s, -0.75 } }, 0.5, 0.1, YELLOW)
		b:cut(C(s * 1.75, 4.7, 0), { { -1.0 * s, 0.3 }, { 0.3 * s, 0.3 }, { 1.1 * s, 0 }, { 0.3 * s, -0.3 }, { -1.0 * s, -0.3 } }, 0.62, 0.04, INK)
	end
end
-- One 4 x 4 piece of a block wall. thin is cardboard brick, thick is solid building blocks.
function P.WallThin(b)
	for row = 0, 2 do
		for i = 0, 1 do
			local x = (i - 0.5) * 2 + (if row % 2 == 1 then 0.35 else -0.35) * 0.6
			b:box(C(x, 0.62 + row * 1.25, 0) * A(0, (row + i) % 3 * 0.05 - 0.05, 0), V(1.94, 1.18, 1.2), 0.1, if (row + i) % 2 == 0 then rgb(255, 196, 120) else rgb(240, 166, 92))
		end
	end
end
function P.WallThick(b)
	local tint = { RED, BLUE, YELLOW, RED, BLUE, GREEN, RED, YELLOW }
	for row = 0, 3 do
		for i = 0, 1 do
			b:box(C((i - 0.5) * 2, 0.62 + row * 1.25, 0), V(1.98, 1.22, 2.4), 0.12, tint[(row * 3 + i * 2) % 8 + 1], { round = true })
			if row == 3 then for _, z in { -0.55, 0.55 } do for _, x in { -0.45, 0.45 } do b:drum(C((i - 0.5) * 2 + x, 5.08, z), 0.3, 0.3, tint[(row * 3 + i * 2) % 8 + 1], 10, 0.06) end end end
		end
	end
end
function P.CrateCoin(b)
	b:box(C(0, 1.7, 0), V(4.4, 3.2, 3.4), 0.3, rgb(196, 112, 52), { round = true })
	b:lathe(C(0, 3.1, 0) * LAY, { { 1.75, -2.2 }, { 1.75, 2.2 } }, 14, rgb(224, 138, 66))
	for _, x in { -1.6, 1.6 } do
		b:box(C(x, 1.7, 0), V(0.6, 3.4, 3.6), 0.12, YELLOW)
		b:lathe(C(x, 3.1, 0) * LAY, { { 1.86, -0.3 }, { 1.86, 0.3 } }, 14, YELLOW)
	end
	b:drum(C(0, 2.6, -1.85) * FWD, 1.05, 0.5, YELLOW, 18, 0.12)
	b:cut(C(0, 2.6, -2.12), Kit.star(0.66), 0.16, 0.04, rgb(255, 236, 140))
end

-- Carried by the soldiers of a big army.
function P.Standard(b)
	b:drum(C(0, 2.3, 0), 0.09, 4.6, WOOD3, 8)
	b:ball(C(0, 4.75, 0), 0.2, YELLOW, 8)
	b:box(C(0, 3.75, 0.95), V(0.12, 1.5, 1.8), 0.03, rgb(64, 190, 96), { warp = function(q) return V(q.X + math.sin((q.Z + 0.9) * 2.6) * 0.14, q.Y, q.Z) end })
	b:box(C(0, 4.42, 0.95), V(0.16, 0.2, 1.8), 0.03, YELLOW, { warp = function(q) return V(q.X + math.sin((q.Z + 0.9) * 2.6) * 0.14, q.Y, q.Z) end })
end

------------------------------------------------------------------ the desk
function P.DeskLamp(b) -- 30 tall, leans over the road toward -X
	b:lathe(C(), { { 5.4, 0 }, { 5.6, 0.3 }, { 5.4, 1.1 }, { 3.6, 1.7 }, { 0.9, 1.9 } }, 24, RED)
	b:limb(V(0, 1.6, 0), V(4.4, 15, 0), 0.5, 0.5, STEEL, 10)
	b:ball(C(4.4, 15.2, 0), 1.2, dark(RED), 12)
	b:limb(V(4.4, 15.2, 0), V(-3.4, 25.5, 0), 0.5, 0.5, STEEL, 10)
	b:ball(C(-3.4, 25.6, 0), 1.1, dark(RED), 12)
	local head = C(-6, 24.6, 0) * A(0, 0, -0.5)
	b:lathe(head, { { 4.7, -3.4, CREAM, true }, { 4.9, -3.2, RED }, { 3.2, 0.4 }, { 1.7, 2.2 }, { 1.3, 3.2 }, { 0, 3.5 } }, 22, RED)
	b:ball(head * C(0, -2.9, 0), V(2.5, 2, 2.5), rgb(255, 236, 170), 14, { glow = true })
end
function P.PenPot(b) -- 7 across, 15 tall
	b:lathe(C(), { { 3.0, 0 }, { 3.2, 0.2 }, { 3.4, 7.4, rgb(255, 255, 255), true }, { 3.45, 7.9 }, { 2.9, 7.9, INK, true }, { 2.8, 6.6 } }, 20, TEAL)
	for i = 0, 2 do b:lathe(C(0, 1.6 + i * 1.9, 0), { { 3.27 + i * 0.05, 0 }, { 3.29 + i * 0.05, 0.6 } }, 20, CREAM) end
	for i, q in { { YELLOW, 0.14, 0.9, 15 }, { RED, -0.16, 2.6, 13.6 }, { BLUE, 0.2, 4.4, 14.4 } } do
		local at = C(0, 1, 0) * A(0, q[3], 0) * A(0, 0, q[2])
		b:lathe(at * C(1.2 * (i - 2), 0, 0), { { 0.62, 0, q[1], true }, { 0.62, q[4] - 2.6, WOOD, true }, { 0.2, q[4] - 0.7, q[1], true }, { 0, q[4] } }, 6, q[1])
	end
	b:lathe(C(-0.4, 1, 1.5) * A(-0.14, 0, 0), { { 0.5, 0, WOOD }, { 0.44, 12.2, STEEL, true }, { 0.6, 13, rgb(210, 150, 90), true }, { 0.75, 14 }, { 0, 16.2 } }, 9, WOOD)
end
function P.Mug(b)
	b:lathe(C(), { { 2.9, 0 }, { 3.3, 0.4 }, { 3.4, 6.6, nil, true }, { 3.2, 6.9 }, { 2.9, 6.8, rgb(92, 52, 34), true }, { 2.8, 5.9 }, { 0, 5.9 } }, 20, ORANGE)
	for i = 0, 5 do
		local a0, a1 = -1.2 + i * 0.4, -1.2 + (i + 1) * 0.4
		b:limb(V(3 + math.cos(a0) * 2, 3.6 + math.sin(a0) * 2.1, 0), V(3 + math.cos(a1) * 2, 3.6 + math.sin(a1) * 2.1, 0), 0.42, 0.42, ORANGE, 8)
	end
	b:cut(C(0, 3.6, -3.32), Kit.star(1.5), 0.24, 0.05, CREAM)
end
function P.Eraser(b)
	b:box(C(0, 1.5, 0), V(7.6, 3, 4), 0.5, PINK, { round = true })
	b:box(C(1, 1.5, 0), V(4.4, 3.16, 4.16), 0.1, BLUE)
	b:box(C(1, 1.5, 0), V(1.3, 3.24, 4.24), 0.04, CREAM)
end
function P.Sticky(b) -- a stack of notes with a curled one on top
	for i, c in { YELLOW, PINK, rgb(150, 226, 130) } do b:box(C(0, i * 0.8 - 0.4, 0) * A(0, i * 0.07, 0), V(6.4, 0.78, 6.4), 0.06, c) end
	b:box(C(0, 2.55, 0.3) * A(0, 0.3, 0), V(6.2, 0.12, 6.2), 0.02, YELLOW, { warp = function(q) return V(q.X, q.Y + math.max(0, -q.Z - 0.6) ^ 2 * 0.17, q.Z) end })
end
function P.Sharpener(b)
	b:box(C(0, 1.7, 0), V(3.2, 3.4, 5), 0.2, rgb(120, 220, 90), { taper = { 0.8, 1 } })
	b:box(C(0, 3.45, 0) * A(0, 0.1, 0), V(1.2, 0.14, 4.2), 0.03, STEEL)
	b:drum(C(0, 3.6, 0.2), 0.4, 0.2, INK, 8, 0.04)
	b:drum(C(0, 1.7, -2.45) * FWD, 0.95, 0.2, INK, 14, 0.03)
	for i, z in { -4.4, -5.4, -3.9 } do b:lathe(C(1.6 - i * 1.1, 0.3, z) * A(1.2, i * 1.3, 0.2), { { 0.4, 0 }, { 1.0, 0.5 } }, 9, if i == 2 then WOOD else YELLOW) end
end
function P.Glue(b)
	b:drum(C(0, 1.1, 0), 1.75, 2.2, ORANGE, 14, 0.15)
	b:drum(C(0, 5, 0), 1.6, 5.8, CREAM, 14, 0.1)
	b:drum(C(0, 5, 0), 1.66, 2.8, BLUE, 14, 0.04)
	b:cut(C(0, 5, -1.62), Kit.star(0.8), 0.2, 0.04, YELLOW)
	b:drum(C(0, 8.8, 0), 1.45, 2, ORANGE, 14, 0.2)
end
function P.BookRow(b) -- upright books, 20 wide, 15 tall, spines toward -Z
	local x = -9.6
	for i, q in { { RED, 2.6, 14 }, { TEAL, 1.9, 12.4 }, { YELLOW, 2.9, 15 }, { PURPLE, 2.1, 11.6 }, { BLUE, 2.7, 13.4 }, { ORANGE, 1.8, 12.6 }, { GREEN, 2.4, 14.4 } } do
		local lean = if i == 7 then 0.14 else 0
		local at = C(x + q[2] / 2 + (if i == 7 then 0.9 else 0), q[3] / 2, 0) * A(0, 0, lean)
		b:box(at * C(0, 0, 0.3), V(q[2] - 0.5, q[3] - 0.5, 8.6), 0.05, PAPER)
		for _, s in { -1, 1 } do b:box(at * C(s * (q[2] / 2 - 0.14), 0, 0), V(0.28, q[3], 9), 0.1, q[1]) end
		b:box(at * C(0, 0, -4.4), V(q[2], q[3], 0.5), 0.2, q[1])
		for _, y in { -0.32, 0.3 } do b:box(at * C(0, y * q[3], -4.6), V(q[2] + 0.04, 0.7, 0.3), 0.05, CREAM) end
		if i % 2 == 1 then b:cut(at * C(0, 0, -4.66), Kit.star(q[2] * 0.36), 0.2, 0.04, CREAM) end
		x += q[2] + 0.12
	end
end
function P.Globe(b) -- 21 tall landmark
	b:lathe(C(), { { 5, 0 }, { 5.2, 0.3 }, { 4.6, 1.2 }, { 1.2, 2 }, { 0.7, 4 } }, 20, WOOD3)
	local at = C(0, 11.6, 0) * A(0, 0, 0.4)
	b:ball(at, 6.6, rgb(74, 172, 244), 22)
	-- Continents as raised plastic patches.
	for _, q in { { 0.2, 0.3, 2.9 }, { 0.9, -0.3, 2.3 }, { -1.1, 0.5, 2.6 }, { -1.5, -0.5, 2.1 }, { 2.2, 0.2, 2.8 }, { 2.9, -0.7, 2.2 }, { -2.3, 0.7, 2 } } do
		local dir = (A(0, q[1], 0) * A(q[2], 0, 0)).LookVector
		b:ball(at * CFrame.lookAlong(dir * 5.15, dir), V(q[3] * 1.1, q[3] * 0.85, 1.75), if q[1] > 1 then YELLOW else GREEN, 11)
	end
	local prev
	for i = 0, 12 do
		local a = -1.75 + i * 0.29
		local p = (at * C(math.cos(a) * 7.5, math.sin(a) * 7.5, 0)).Position
		if prev then b:limb(prev, p, 0.34, 0.34, YELLOW, 7) end
		prev = p
	end
end
function P.Calculator(b) -- 9 x 14, propped up toward -Z
	local at = C(0, 1.2, 0) * A(0.2, 0, 0)
	b:box(at, V(9, 1.4, 14), 0.4, INK, { round = true })
	b:box(at * C(0, 0.72, 4.6), V(7.6, 0.2, 3), 0.06, rgb(176, 214, 160))
	for i = 0, 2 do b:box(at * C(-1 + i * 1.6, 0.84, 4.6), V(0.3, 0.1, 1.7), 0.02, INK) end
	for r = 0, 3 do for c = 0, 3 do b:box(at * C(-2.9 + c * 1.95, 0.86, 1.6 - r * 2.2), V(1.5, 0.6, 1.6), 0.16, if c == 3 then ORANGE elseif r == 3 then RED else CREAM) end end
end
function P.Clip(b) -- paper clip standing as an arch
	local pts = {}
	for i = 0, 8 do local a = math.pi * i / 8 table.insert(pts, V(math.cos(a) * 2.2, 5 + math.sin(a) * 2.2, 0)) end
	b:wire({ V(2.2, 0, 0), pts[1] }, 0.24, TEAL, 7) b:wire(pts, 0.24, TEAL, 7) b:wire({ pts[9], V(-2.2, 0, 0) }, 0.24, TEAL, 7)
	b:wire({ V(1.2, 0, 0.3), V(1.2, 4.6, 0.3), V(0.8, 5.5, 0.3), V(0, 5.9, 0.3), V(-0.8, 5.5, 0.3), V(-1.2, 4.6, 0.3), V(-1.2, 1.2, 0.3) }, 0.24, TEAL, 7)
end
-- A wooden ruler as a bridge: 22 long, 14.6 wide, top at y = 0.
function P.RulerBridge(b)
	b:box(C(0, -0.45, 0), V(14.6, 0.9, 21.9), 0.16, YELLOW)
	for i = 0, 21 do
		local long = i % 5 == 0
		for _, s in { -1, 1 } do b:box(C(s * (if long then 6.3 else 6.7), 0.005, -10.5 + i), V(if long then 1.8 else 1, 0.05, 0.18), 0.01, INK) end
	end
end
return P
end
