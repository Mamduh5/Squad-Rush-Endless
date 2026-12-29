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
-------------------------------------------------------------- the toy railway
-- Painted wood: bare beech, a few strong colours, brass. 31 long in all, 5.6 wide.
local BEECH, BRASS, SLATE = rgb(238, 200, 146), rgb(255, 200, 70), rgb(64, 70, 92)
local function wheels(b, list, r)
	for _, z in list do for _, s in { -1, 1 } do
		b:drum(C(s * 2.35, r + 0.35, z) * LAY, r, 0.7, RED, 16, 0.12)
		b:drum(C(s * 2.75, r + 0.35, z) * LAY, r * 0.4, 0.3, BRASS, 10, 0.06)
	end end
end
function P.TrainEngine(b) -- 12 long, 8.6 tall, a friendly face of brass and a red cow-catcher
	b:box(C(0, 2, 0), V(4.6, 1.1, 11.4), 0.25, SLATE)
	wheels(b, { -3.9, -0.6 }, 1.25) wheels(b, { 3.6 }, 1.6)
	b:lathe(C(0, 4.5, 1) * FWD, { { 2.1, -0.5, BLUE }, { 2.1, 6, BRASS, true }, { 2.25, 6.05 }, { 2.25, 6.5, SLATE, true }, { 1.95, 6.6 }, { 1.7, 6.9 }, { 0, 7 } }, 20, BLUE)
	for _, z in { -0.9, -3.2 } do b:lathe(C(0, 4.5, z) * FWD, { { 2.2, -0.2 }, { 2.2, 0.2 } }, 20, BRASS) end
	b:drum(C(0, 4.9, -5.95) * FWD, 0.75, 0.5, rgb(255, 240, 180), 14, 0.12, { glow = true })
	b:lathe(C(0, 6.3, -3.9), { { 0.7, 0 }, { 0.65, 1.2 }, { 1.15, 2.2, BRASS, true }, { 1.2, 2.6 }, { 0.8, 2.62, INK, true }, { 0.7, 2.2 } }, 14, SLATE)
	b:ball(C(0, 6.6, -1.4), V(1.5, 1.6, 1.5), BRASS, 12)
	b:box(C(0, 4.6, 3.6), V(4.8, 4.4, 4), 0.25, RED, { round = true })
	b:box(C(0, 7.2, 3.6), V(5.6, 0.7, 5), 0.25, BLUE, { round = true })
	for _, s in { -1, 1 } do
		b:box(C(s * 2.42, 5.2, 3.6), V(0.2, 1.7, 2.1), 0.05, rgb(255, 232, 150))
		b:drum(C(s * 1.5, 2.6, -5.9) * FWD, 0.5, 0.5, BRASS, 12, 0.1)
		for i = 0, 2 do b:limb(V(s * (0.4 + i * 0.85), 2.1, -5.7), V(s * (0.2 + i * 0.7), 0.5, -7), 0.2, 0.2, RED, 6) end
	end
	b:cut(C(0, 6.4, 1.52), Kit.star(0.7), 0.2, 0.04, YELLOW)
end
local function wagon(b, color)
	b:box(C(0, 2, 0), V(4.4, 0.8, 8.4), 0.2, SLATE)
	wheels(b, { -2.6, 2.6 }, 1.1)
	b:box(C(0, 3.5, 0), V(5, 2.4, 8), 0.3, color, { round = true })
	b:box(C(0, 4.55, 0), V(5.3, 0.5, 8.3), 0.15, CREAM)
	b:drum(C(0, 2, -4.6) * FWD, 0.35, 0.9, BRASS, 8)
end
function P.TrainCoal(b)
	wagon(b, GREEN)
	for i = 0, 8 do b:ball(C((i % 3 - 1) * 1.45, 4.9 + (i * 7 % 4) * 0.12, (i // 3 - 1) * 2.4) * A(i, i * 2, 0), V(1.9, 1.5, 2.3), if i % 2 == 0 then INK else SLATE, 7) end
end
function P.TrainToys(b)
	wagon(b, ORANGE)
	b:box(C(-1, 5.8, -2) * A(0, 0.3, 0.1), V(2.2, 2.2, 2.2), 0.3, BLUE, { round = true })
	b:ball(C(1.1, 5.7, -1.6), 1.35, YELLOW, 14)
	b:box(C(0.7, 5.8, 1.6) * A(0.1, -0.4, 0), V(2.4, 2.2, 2.4), 0.3, RED, { round = true })
	b:ball(C(-1.2, 5.7, 1.4), 1.2, PINK, 14)
end
-- 11 long, 6 wide: three rail lengths of it cross under the squad without bumping.
function P.Track(b)
	for i = 0, 3 do b:box(C(0, 0.12, -4.125 + i * 2.75), V(6, 0.24, 1.2), 0.08, rgb(160, 104, 62)) end
	for _, s in { -1, 1 } do b:box(C(s * 1.9, 0.33, 0), V(0.5, 0.3, 11), 0.08, STEEL) end
end
function P.Signal(b) -- 12 tall, one lamp lit
	b:lathe(C(), { { 1.3, 0 }, { 1.3, 0.4 }, { 0.5, 0.9 } }, 14, SLATE)
	for i = 0, 3 do b:drum(C(0, 1.6 + i * 1.9, 0), 0.34, 1.92, if i % 2 == 0 then RED else CREAM, 10, 0.03) end
	b:box(C(0, 9.8, 0), V(2.3, 4.4, 1.3), 0.35, SLATE, { round = true })
	b:drum(C(0, 10.8, -0.75) * FWD, 0.72, 0.3, rgb(120, 40, 44), 14, 0.08)
	b:drum(C(0, 8.9, -0.75) * FWD, 0.72, 0.34, rgb(110, 255, 130), 14, 0.08, { glow = true })
	for _, y in { 11.5, 9.6 } do b:box(C(0, y, -1.1), V(1.9, 0.2, 0.9), 0.06, SLATE) end
end
function P.CrossSign(b) -- the warning cross at a level crossing
	b:drum(C(0, 3.4, 0), 0.28, 6.8, STEEL, 10)
	for _, s in { -1, 1 } do
		b:box(C(0, 7, 0) * A(0, 0, s * 0.8), V(5.4, 1.1, 0.35), 0.1, CREAM)
		for _, e in { -1, 1 } do b:box(C(0, 7, -0.03) * A(0, 0, s * 0.8) * C(e * 2.1, 0, 0), V(1.1, 1.14, 0.36), 0.05, RED) end
	end
	b:box(C(0, 4.6, 0), V(3, 1.1, 0.5), 0.15, SLATE)
	for _, s in { -1, 1 } do b:drum(C(s * 0.8, 4.6, -0.3) * FWD, 0.42, 0.3, rgb(255, 70, 60), 12, 0.05, { glow = true }) end
end
function P.Station(b) -- 24 wide, 19 tall, clock tower in the middle, front toward -Z
	b:box(C(0, 0.6, -1.5), V(25, 1.2, 14), 0.2, BEECH)
	b:box(C(0, 4.6, 1), V(22, 7, 8), 0.25, CREAM)
	for i = 0, 5 do local x = -9 + i * 3.6 if math.abs(x) > 2 then
		b:box(C(x, 4.6, -3.05), V(1.9, 3, 0.3), 0.08, BLUE) b:box(C(x, 6.3, -3.1), V(2.4, 0.5, 0.5), 0.08, RED)
	end end
	for _, s in { -1, 1 } do b:cut(C(s * 6.9, 8, 1) * SIDE, { { -5.2, 0 }, { 5.2, 0 }, { 0, 3.6 } }, 9.4, 0.15, RED) end
	b:box(C(0, 7.6, 0), V(5.6, 14, 7), 0.25, BEECH)
	b:box(C(0, 3.2, -3.6), V(2.8, 4.6, 0.4), 0.1, RED)
	b:drum(C(0, 11.3, -3.55) * FWD, 1.9, 0.4, CREAM, 20, 0.08) b:lathe(C(0, 11.3, -3.6) * FWD, { { 2.15, -0.2 }, { 2.15, 0.12 } }, 20, BRASS)
	b:box(C(0, 11.8, -3.95), V(0.28, 1.4, 0.16), 0.03, INK) b:box(C(0.45, 11.3, -3.95), V(1.1, 0.26, 0.16), 0.03, INK)
	b:lathe(C(0, 14.5, 0) * A(0, math.pi / 4, 0), { { 5, 0 }, { 0.3, 4.4 }, { 0, 4.5 } }, 4, RED) b:ball(C(0, 19, 0), 0.5, BRASS, 10)
	for i = 0, 5 do local x = -10.5 + i * 4.2 b:drum(C(x, 3.3, -7.6), 0.26, 4.4, SLATE, 8) end
	b:box(C(0, 5.7, -6), V(24, 0.5, 5), 0.12, GREEN)
	for i = 0, 7 do b:box(C(-10.5 + i * 3, 5.75, -6), V(1.5, 0.52, 5.06), 0.05, CREAM) end
end
function P.WaterTower(b) -- 17 tall
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do b:limb(V(x * 3, 0, z * 3), V(x * 2.2, 8, z * 2.2), 0.4, 0.4, rgb(186, 126, 72), 8) end end
	b:box(C(0, 4, 0), V(5.6, 0.4, 5.6), 0.1, BEECH)
	b:lathe(C(0, 8, 0), { { 3.6, 0 }, { 3.7, 0.4 }, { 3.7, 5.4, BRASS, true }, { 3.8, 5.6 }, { 4.2, 5.8, RED, true }, { 0.4, 8.6 }, { 0, 8.8 } }, 18, rgb(210, 150, 92))
	for _, y in { 9.4, 12 } do b:lathe(C(0, y, 0), { { 3.82, 0 }, { 3.82, 0.4 } }, 18, SLATE) end
	b:limb(V(0, 9, -3.4), V(0, 7.6, -6), 0.45, 0.45, SLATE, 10)
end
function P.Windmill(b) -- 22 tall landmark
	b:lathe(C(), { { 5, 0, BEECH }, { 4.9, 1.4, CREAM, true }, { 3.3, 12.6, RED, true }, { 3.8, 12.8 }, { 2.4, 15.4 }, { 0, 16.2 } }, 10, BEECH)
	b:box(C(0, 2.6, -4.5) * A(0.13, 0, 0), V(2.2, 4, 0.6), 0.12, BLUE)
	for _, y in { 7, 10.4 } do b:drum(C(0, y, -4.95 + y * 0.12) * FWD, 0.75, 0.4, BLUE, 12, 0.06) end
	b:drum(C(0, 13.6, -4) * FWD, 0.8, 2, BRASS, 12, 0.12)
	for i = 0, 3 do
		local at = C(0, 13.6, -4.7) * A(0, 0, i * math.pi / 2 + 0.4)
		b:box(at * C(0, 4.4, 0), V(0.4, 8.4, 0.3), 0.06, rgb(186, 126, 72))
		b:box(at * C(0.95, 5.2, 0.05), V(1.7, 6.2, 0.2), 0.05, if i % 2 == 0 then YELLOW else CREAM)
	end
end
function P.Tunnel(b) -- a felt hill with a stone mouth, 22 wide, 14 tall
	b:ball(C(0, 1.5, 1), V(11, 12, 8.5), rgb(108, 190, 92), 18, { warp = function(q) return V(q.X, math.max(q.Y, -1.5), q.Z) end })
	b:ball(C(-7, 0.6, 2.5), V(6.5, 6.4, 6), rgb(88, 170, 84), 14, { warp = function(q) return V(q.X, math.max(q.Y, -0.6), q.Z) end })
	b:drum(C(0, 3, -5.8) * FWD, 3.1, 5, INK, 18, 0.1) b:box(C(0, 1.6, -5.8), V(6.2, 3.2, 5), 0.1, INK)
	for i = 0, 8 do
		local a = math.pi * i / 8
		b:box(C(math.cos(a) * 3.8, 3 + math.sin(a) * 3.8, -7.4) * A(0, 0, a), V(1.5, 1.45, 2.2), 0.2, if i % 2 == 0 then rgb(206, 198, 190) else rgb(178, 172, 170))
	end
	for _, s in { -1, 1 } do b:box(C(s * 3.8, 1.3, -7.4), V(1.6, 2.6, 2.3), 0.2, rgb(190, 184, 180)) end
end
function P.Bench(b)
	for _, x in { -2, 2 } do b:box(C(x, 0.8, 0), V(0.4, 1.6, 1.8), 0.08, SLATE) end
	for i = 0, 2 do b:box(C(0, 1.7, -0.6 + i * 0.6), V(5.4, 0.25, 0.5), 0.06, BEECH) end
	for i = 0, 1 do b:box(C(0, 2.5 + i * 0.75, 0.95), V(5.4, 0.6, 0.25), 0.06, BEECH) end
	b:box(C(-3.9, 1, 0.2) * A(0, 0.2, 0), V(1.4, 1.9, 2.3), 0.25, ORANGE, { round = true }) b:box(C(-3.9, 2.1, 0.2) * A(0, 0.2, 0), V(0.3, 0.4, 1), 0.08, SLATE)
end
function P.Barrels(b)
	for i, q in { { -1.6, 0 }, { 1.6, 0.4 }, { 0.1, 2.6 } } do
		b:lathe(C(q[1], 0, q[2]), { { 1.2, 0 }, { 1.5, 1.5 }, { 1.2, 3 } }, 14, if i == 2 then RED elseif i == 1 then BEECH else BLUE)
		for _, y in { 0.7, 2 } do b:lathe(C(q[1], y, q[2]), { { 1.46, 0 }, { 1.46, 0.3 } }, 14, SLATE) end
	end
end
-- A bridge of toy planks on two beams: 22 long, 14.6 wide, top at y = 0.
function P.PlankBridge(b)
	for i = 0, 10 do b:box(C(0, -0.4, -9.95 + i * 1.99), V(14.6, 0.8, 1.86), 0.12, if i % 3 == 0 then rgb(222, 168, 104) elseif i % 3 == 1 then BEECH else rgb(230, 184, 124)) end
	for _, s in { -1, 1 } do b:box(C(s * 5.4, -1.5, 0), V(1.4, 1.6, 21.9), 0.2, RED) end
end
return P
end
