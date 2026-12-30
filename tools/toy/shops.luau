-- The Boost Lab, the Robux shop and the artwork of the packs it sells. Front toward -Z.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
return function(Kit)
local S = {}
local FWD, LAY = A(-math.pi / 2, 0, 0), A(0, 0, math.pi / 2)
local RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE, PINK = rgb(238, 66, 60), rgb(255, 142, 44), rgb(255, 206, 52), rgb(98, 200, 84), rgb(58, 146, 246), rgb(154, 98, 236), rgb(255, 146, 178)
local GOLD, GOLD2, PALE = rgb(255, 206, 52), rgb(236, 160, 24), rgb(255, 232, 120)
local TEAL, TEAL2 = rgb(34, 178, 172), rgb(20, 118, 124)
local WOOD, WOOD2, WOOD3 = rgb(240, 196, 132), rgb(222, 168, 104), rgb(186, 126, 72)
local INK, CREAM, GLASS = rgb(40, 42, 66), rgb(255, 246, 222), rgb(214, 240, 250)
local VIOLET, VIOLET2 = rgb(108, 58, 190), rgb(78, 36, 140)

-- One coin standing up, face toward -Z. Few sides when it is one of many.
local function coin(b, cf, r, sides, plain)
	b:lathe(cf * FWD, { { 0.86 * r, -0.13 * r, GOLD }, { r, -0.08 * r }, { r, 0.08 * r }, { 0.86 * r, 0.13 * r, nil, true }, { 0.72 * r, 0.13 * r, GOLD2, true }, { 0.7 * r, 0.08 * r } }, sides or 14, GOLD)
	if not plain then b:cut(cf * C(0, 0, -0.1 * r), Kit.star(0.52 * r), 0.12 * r, 0.03 * r, PALE) end
end
local function flat(b, x, y, z, r, turn) coin(b, C(x, y, z) * A(math.pi / 2, turn or 0, 0), r, 14, true) end
local function stack(b, x, z, count, r)
	for i = 1, count do flat(b, x + math.sin(i * 2.1) * 0.09 * r, (i - 0.5) * 0.27 * r, z + math.cos(i * 1.7) * 0.09 * r, r) end
	coin(b, C(x, count * 0.27 * r, z) * A(math.pi / 2, 0, 0), r, 14)
end
local HUES = { rgb(206, 84, 255), rgb(40, 160, 255), rgb(255, 70, 140), rgb(60, 206, 110) }
local function gem(b, cf, s, hue)
	b:lathe(cf, { { 0, -s }, { 0.92 * s, 0.12 * s, hue:Lerp(CREAM, 0.25), true }, { 0.92 * s, 0.24 * s, hue:Lerp(CREAM, 0.45), true }, { 0.6 * s, 0.62 * s, hue:Lerp(CREAM, 0.65), true } }, 8, hue, { glow = true })
end

------------------------------------------------------------------------- packs
function S.PackCoin1(b) -- a stack
	stack(b, -0.9, 0.5, 5, 1.05) stack(b, 1.15, 0.7, 3, 1.05)
	coin(b, C(0.25, 1.02, -0.85) * A(0.14, 0.25, 0), 1.1, 22)
	flat(b, -1.7, 0.14, -0.9, 0.8) flat(b, 2.0, 0.14, -0.7, 0.8)
end
function S.PackCoin2(b) -- a sack
	b:lathe(C(0, 0, 0.5), { { 1.5, 0 }, { 2.15, 0.5 }, { 2.3, 1.4 }, { 1.9, 2.5 }, { 1.35, 3.05, RED, true }, { 1.4, 3.35, WOOD2, true }, { 1.75, 3.9 }, { 1.45, 3.95, rgb(120, 74, 40), true }, { 1.3, 3.6 } }, 16, WOOD2)
	b:cut(C(0, 1.55, -1.72) * A(-0.06, 0, 0), Kit.star(1.05), 0.24, 0.06, GOLD)
	for i = 0, 4 do local a = i * 1.256 coin(b, C(math.cos(a) * 0.72, 4.05 + i % 2 * 0.2, 0.5 + math.sin(a) * 0.72) * A(0.5 * math.sin(a * 2), a, 0.5), 0.78, 12, true) end
	coin(b, C(0.1, 4.7, 0.2) * A(0.1, 0.3, 0.1), 0.95, 20)
	stack(b, -2.5, -0.9, 3, 0.85) flat(b, 2.5, 0.12, -1.0, 0.85) coin(b, C(2.3, 0.86, -0.6) * A(0.3, -0.4, 0), 0.88, 18)
end
function S.PackCoin3(b) -- a chest
	b:box(C(0, 1.5, 0.4), V(6, 3, 3.8), 0.24, WOOD3, { round = true })
	for _, x in { -2.3, 2.3 } do b:box(C(x, 1.5, 0.4), V(0.7, 3.14, 3.96), 0.08, GOLD) end
	b:box(C(0, 2.95, 0.4), V(6.2, 0.36, 4), 0.1, GOLD)
	b:box(C(0, 4.5, 2.7) * A(-0.4, 0, 0), V(6.2, 3.6, 1.3), 0.4, WOOD3, { round = true })
	for _, x in { -2.3, 2.3 } do b:box(C(x, 4.5, 2.7) * A(-0.4, 0, 0), V(0.7, 3.74, 1.44), 0.08, GOLD) end
	b:box(C(0, 4.5, 2.06) * A(-0.4, 0, 0), V(4.6, 2.8, 0.2), 0.08, RED)
	b:box(C(0, 2.3, -1.56), V(1.2, 1.4, 0.36), 0.12, GOLD) b:drum(C(0, 2.4, -1.76) * FWD, 0.26, 0.12, INK, 10, 0.02)
	b:ball(C(0, 2.9, 0.4), V(2.7, 1.2, 1.7), GOLD2, 14)
	for i = 0, 15 do -- lying on the heap, each facing outward
		local up, a = 1 - i * 0.052, i * 2.4
		local s = math.sqrt(1 - up * up)
		local d = V(math.cos(a) * s, up, math.sin(a) * s)
		local at = V(0, 2.9, 0.4) + d * V(2.75, 1.25, 1.7)
		coin(b, CFrame.lookAt(at, at + (d / V(2.7, 1.2, 1.7)).Unit + V(0.2 * math.sin(i), 0, 0.2), V(0.3, 0, 1)), 0.74, 12, i % 2 == 1)
	end
	coin(b, C(-0.3, 4.75, 0) * A(0.1, 0.25, 0.1), 1.05, 20)
	stack(b, -3.4, -2.1, 3, 0.8) stack(b, 3.3, -2.3, 2, 0.8) coin(b, C(-1.5, 0.84, -2.2) * A(0.25, 0.3, 0), 0.86, 18) flat(b, 1.4, 0.12, -2.4, 0.8)
end
function S.PackGem1(b) -- a pouch
	b:lathe(C(0, 0, 0.6), { { 1.2, 0 }, { 1.85, 0.4 }, { 1.95, 1.1 }, { 1.45, 2.0 }, { 1.0, 2.35, GOLD, true }, { 1.05, 2.6, PURPLE, true }, { 1.5, 3.1 }, { 1.2, 3.12, VIOLET2, true }, { 1.0, 2.8 } }, 16, PURPLE)
	gem(b, C(0, 3.7, 0.5) * A(0.2, 0.3, 0.1), 1.05, HUES[1])
	gem(b, C(-1.6, 0.85, -1.1) * A(-0.5, 0.2, 0.4), 0.95, HUES[2]) gem(b, C(1.5, 0.8, -1.2) * A(-0.5, 0.5, -0.4), 0.9, HUES[1])
end
function S.PackGem2(b) -- an open case
	b:box(C(0, 1.0, 0.2), V(5.4, 2, 3.4), 0.3, PURPLE, { round = true })
	b:box(C(0, 1.98, 0.2), V(5.6, 0.3, 3.6), 0.1, GOLD) b:box(C(0, 2.1, 0.2), V(4.8, 0.2, 2.8), 0.06, VIOLET2)
	b:box(C(0, 3.7, 2.3) * A(-0.35, 0, 0), V(5.4, 3.2, 0.9), 0.3, PURPLE, { round = true }) b:box(C(0, 3.72, 1.82) * A(-0.35, 0, 0), V(4.4, 2.3, 0.2), 0.08, PINK)
	b:box(C(0, 1.4, -1.55), V(1, 1.1, 0.3), 0.1, GOLD)
	for i, g in { { -1.6, 0.8, 0.8 }, { 0, 1.1, 0.95 }, { 1.6, 0.8, 0.8 }, { -0.85, -0.3, 0.8 }, { 0.85, -0.3, 0.8 } } do gem(b, C(g[1], 2.5 + g[3] * 0.55, g[2]) * A(-0.35, i, 0.12 * (i % 3 - 1)), g[3], HUES[i % 4 + 1]) end
	gem(b, C(-2.7, 0.8, -1.9) * A(-0.5, 0.2, 0.5), 0.9, HUES[1])
end
function S.PackGem3(b) -- a vault
	b:box(C(0, 2.9, 0.8), V(5.8, 5.4, 4), 0.5, rgb(92, 108, 150), { round = true })
	b:drum(C(0, 2.9, -1.2) * FWD, 2.2, 0.36, GOLD, 24, 0.1) b:drum(C(0, 2.9, -1.3) * FWD, 1.85, 0.34, VIOLET2, 24, 0.05)
	for _, x in { -2, 2 } do for _, z in { -0.6, 2.2 } do b:box(C(x, 0.2, z), V(1, 0.7, 1), 0.2, INK) end end
	-- The round door stands open to the side.
	local D = C(2.6, 2.9, -1.5) * A(0, -1.15, 0) * C(2.1, 0, 0)
	b:drum(D * FWD, 2.1, 0.6, rgb(120, 138, 184), 24, 0.14)
	for _, s in { -1, 1 } do
		b:drum(D * C(0, 0, s * 0.34) * FWD, 1.3, 0.24, GOLD, 20, 0.06)
		for i = 0, 2 do b:box(D * C(0, 0, s * 0.52) * A(0, 0, i * math.pi / 3), V(2.4, 0.26, 0.2), 0.08, CREAM) end
	end
	for i, g in { { -0.7, 1.9, -1.9, 0.85 }, { 0.7, 2.1, -1.8, 0.85 }, { 0, 3.1, -1.6, 0.9 }, { -1.5, 0.85, -2.7, 0.95 }, { 0.2, 0.9, -3.0, 1.05 }, { -2.9, 0.75, -2.0, 0.85 }, { 1.7, 0.75, -3.2, 0.8 } } do gem(b, C(g[1], g[2], g[3]) * A(-0.45, i * 1.3, 0.25 * (i % 3 - 1)), g[4], HUES[i % 4 + 1]) end
end

--------------------------------------------------------------------- buildings
function S.Store(b) -- the Robux shop: a toy till under an awning, 22 wide, 17 high, 11 deep
	b:box(C(0, 0.35, 0), V(23, 0.7, 11.6), 0.14, TEAL2) b:box(C(0, 0.6, 0), V(22, 0.4, 10.6), 0.08, CREAM)
	b:box(C(0, 6.6, 4.7), V(21, 11.8, 0.7), 0.14, rgb(38, 62, 112))
	for i = -3, 3 do b:box(C(i * 3, 6.6, 4.3), V(0.16, 11.4, 0.1), 0.03, rgb(56, 88, 150)) end
	for _, s in { -1, 1 } do
		local prof = {} -- candy posts
		for i = 0, 8 do table.insert(prof, { 0.62, 0.6 + i * 1.3, if i % 2 == 0 then RED else CREAM, true }) end
		table.insert(prof, { 0.62, 12.4 })
		b:lathe(C(s * 10.3, 0, -4.6), prof, 10, RED)
		b:ball(C(s * 10.3, 12.7, -4.6), 0.95, GOLD, 10)
		b:box(C(s * 10.4, 4.4, 1.6), V(0.6, 7.6, 6.4), 0.14, TEAL)
	end
	for i = 0, 8 do -- striped awning with round tongues
		local x, hue = -9.96 + i * 2.49, if i % 2 == 0 then TEAL else CREAM
		b:box(C(x, 12.4, -3.4) * A(-0.36, 0, 0), V(2.49, 0.5, 7.4), 0.1, hue)
		b:drum(C(x, 10.95, -6.9) * FWD, 1.24, 0.42, hue, 14, 0.08)
	end
	b:box(C(0, 13.6, 1.6), V(22.6, 0.7, 6.8), 0.14, TEAL2)
	-- Counter with a star, a till and the goods on shelves behind it.
	b:box(C(0, 2.1, -3.2), V(17.4, 3.2, 2.6), 0.3, BLUE, { round = true }) b:box(C(0, 3.85, -3.2), V(18.4, 0.5, 3.4), 0.16, GOLD)
	for _, x in { -5.6, 0, 5.6 } do b:cut(C(x, 2.0, -4.5), Kit.star(1.15), 0.24, 0.06, PALE) end
	b:box(C(6, 5, -3.0), V(3, 1.9, 2.2), 0.3, RED, { round = true }) b:box(C(6, 6.4, -2.7) * A(0.35, 0, 0), V(2.5, 1.3, 0.5), 0.12, INK)
	for i = 0, 5 do b:drum(C(5.2 + i % 3 * 0.8, 4.75 + math.floor(i / 3) * 0.6, -4.14) * FWD, 0.24, 0.2, CREAM, 8, 0.04) end
	for _, y in { 5.6, 8.9 } do b:box(C(0, y, 3.5), V(19.6, 0.4, 2.4), 0.08, WOOD) end
	for i, x in { -8, -4.6, 4.6, 8 } do
		local hue = ({ RED, GREEN, PURPLE, ORANGE })[i]
		b:box(C(x, 6.95, 3.4), V(2.3, 2.3, 2), 0.14, hue) b:box(C(x, 6.95, 3.4), V(0.5, 2.4, 2.1), 0.05, CREAM) b:ball(C(x, 8.25, 3.0), V(0.6, 0.3, 0.3), CREAM, 8)
	end
	for i = -2, 2 do
		if i % 2 == 0 then gem(b, C(i * 3.6, 10.1, 3.4), 1.05, HUES[1]) else coin(b, C(i * 3.6, 10.1, 3.4), 1.05, 16) end
	end
	-- One huge coin and one huge jewel over the roof: legible from the arrival point.
	coin(b, C(-7.9, 17.0, -0.6) * A(0, 0.12, 0), 3.0, 28)
	gem(b, C(8.0, 17.1, -0.6) * A(0.12, 0.4, -0.08), 3.1, HUES[1])
	for _, x in { -7.9, 8 } do b:drum(C(x, 14, 0), 1.5, 0.9, GOLD, 16, 0.14) end
end
function S.Lab(b) -- the Boost Lab: a chemistry set, 20 wide, 14 high, 10 deep
	b:box(C(0, 0.35, 0), V(21, 0.7, 11), 0.14, VIOLET) b:box(C(0, 0.6, 0), V(20, 0.4, 10), 0.08, CREAM)
	b:box(C(0, 5.2, 4.5), V(20, 9, 0.8), 0.3, rgb(196, 170, 244), { round = true }) b:box(C(0, 9.8, 4.4), V(20.8, 0.8, 1.4), 0.2, VIOLET)
	for i = 0, 2 do -- dials
		local x = -7.6 + i * 7.6
		if i ~= 1 then
			b:drum(C(x, 7.2, 4.0) * FWD, 1.5, 0.4, GOLD, 18, 0.1) b:drum(C(x, 7.2, 3.85) * FWD, 1.2, 0.3, CREAM, 18, 0.03)
			b:box(C(x, 7.2, 3.62) * A(0, 0, 0.7 - i) * C(0, 0.4, 0), V(0.2, 1, 0.12), 0.04, RED)
		end
	end
	-- The reactor in the middle: the big jewel floats over it, between two sparking rods.
	b:lathe(C(0, 0.6, 0.6), { { 3.5, 0, INK }, { 3.5, 0.7, PURPLE, true }, { 2.9, 1.3 }, { 2.2, 2.4, GOLD, true }, { 2.5, 2.6 }, { 2.5, 3.0, PURPLE, true }, { 1.8, 3.4, rgb(255, 160, 255), true }, { 1.4, 3.5 } }, 20, PURPLE)
	for _, s in { -1, 1 } do
		b:wire({ V(s * 3.4, 0.6, 1.4), V(s * 4.3, 4, 1.2), V(s * 4.4, 8, 1.0), V(s * 3.6, 10.6, 0.8) }, 0.34, rgb(92, 108, 150), 8)
		for i = 0, 4 do b:drum(C(s * 4.38, 4.4 + i * 0.75, 1.15), 0.85, 0.34, ORANGE, 12, 0.08) end
		b:ball(C(s * 3.3, 10.9, 0.7), 0.95, GOLD, 12, { glow = true })
	end
	-- Flasks, as toys: the liquid is simply another colour of plastic.
	b:lathe(C(-7.4, 0.6, 0.4), { { 2.5, 0, GREEN }, { 2.7, 0.4 }, { 1.9, 2.5, rgb(170, 240, 160), true }, { 1.86, 2.6, GLASS }, { 0.8, 4.8 }, { 0.8, 6.0 }, { 1.15, 6.2 }, { 1.15, 6.6 } }, 18, GREEN)
	for i, q in { V(-7.6, 7.6, 0.4), V(-6.8, 8.5, 0.2), V(-7.7, 9.4, 0.6) } do b:ball(C(q), 0.75 - i * 0.13, rgb(150, 236, 120), 8, { glow = true }) end
	b:lathe(C(7.4, 0.6, 0.4), { { 1.7, 0, WOOD3 }, { 1.4, 0.7, WOOD3, true }, { 1.3, 0.8, BLUE }, { 2.4, 1.9 }, { 2.5, 2.9, rgb(160, 214, 255), true }, { 2.46, 3.0, GLASS }, { 1.7, 4.5 }, { 0.75, 5.2 }, { 0.75, 6.8 }, { 1.05, 7.0 }, { 1.05, 7.4 } }, 18, BLUE)
	for i, q in { V(7.2, 8.2, 0.3), V(7.9, 9.1, 0.5) } do b:ball(C(q), 0.7 - i * 0.14, rgb(130, 206, 255), 8, { glow = true }) end
	-- A rack of test tubes in front.
	for _, y in { 1.4, 2.8 } do b:box(C(-4.4, y, -3.6), V(5, 0.35, 1.5), 0.08, WOOD) end
	for _, x in { -6.7, -2.1 } do b:box(C(x, 1.8, -3.6), V(0.4, 2.6, 1.5), 0.08, WOOD2) end
	for i, hue in { PINK, YELLOW, BLUE, GREEN } do b:lathe(C(-7.05 + i * 1.08, 1.2, -3.6), { { 0, 0 }, { 0.32, 0.2, hue }, { 0.36, 1.6, GLASS, true }, { 0.36, 2.9 }, { 0.46, 3.0 }, { 0.46, 3.2 } }, 10, hue) end
	b:box(C(4.6, 1.5, -3.4), V(4.6, 1.9, 2.2), 0.3, rgb(92, 108, 150), { round = true }) -- control desk
	for i, hue in { RED, YELLOW, GREEN } do b:ball(C(2.4 + i * 1.1, 2.5, -3.6), 0.4, hue, 8, { glow = true }) end
	b:limb(V(6.3, 2.3, -3.2), V(6.5, 3.6, -3.6), 0.12, 0.12, CREAM, 6) b:ball(C(6.5, 3.8, -3.65), 0.36, RED, 8)
end
return S
end
