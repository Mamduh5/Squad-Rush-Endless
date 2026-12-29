--!strict
-- The battlefields: places in one child's room, seen from toy height. A place is a fixed set of
-- ground strips and toys that is recycled ahead of the squad. Bridges cut a gap into the ground.
local Lighting = game:GetService("Lighting")
local Shared = game.ReplicatedStorage.Shared
local Rng = require(Shared.Rng)
local Rules = require(Shared.Rules)
local Stage = require(Shared.Stage)
local Toy = game.ReplicatedStorage:WaitForChild("Toy")

local World = {}
local PIECE, COUNT = 44, 8 -- a bridge is never shorter than a piece, so a strip is cut at most once
local root = Instance.new("Folder")
root.Name = "Battlefield"
World.root = root

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HALF = Rules.ROAD_HALF
local HIDDEN = C(0, -900, 0)
local WHITE = rgb(255, 255, 255)
local pieces: { any } = {}
local gaps: { any } = {}
local walls: { BasePart } = {}
local place, horizon = "", nil :: BasePart?

-- name, smallest and largest distance from the middle, length along the road
local PLACES: { [string]: any } = {
	bedroom = {
		floor = -26, reach = 420,
		near = {
			{ "ThingTree", 18.5, 23, 6 }, { "ThingTreePink", 18.5, 23, 6 }, { "ThingBlockA", 19, 23, 8 }, { "ThingBlockB", 19, 23, 8 },
			{ "ThingBlockT", 19, 23, 8 }, { "ThingBlockY", 19, 23, 8 }, { "ThingBlockO", 19, 23, 8 }, { "ThingBlockS", 19, 23, 8 },
			{ "ThingCar", 18.5, 21, 10 }, { "ThingCarBlue", 18.5, 21, 10 }, { "ThingDice", 19, 24, 7 }, { "ThingMarbles", 19, 23, 7 },
			{ "ThingSpool", 19, 23, 7 }, { "ThingCrayonRed", 19, 23, 12 }, { "ThingCrayonPurple", 19, 23, 12 }, { "ThingCrayonGreen", 19, 23, 12 },
			{ "ThingDominoes", 20, 23, 12 },
		},
		far = {
			{ "ThingHouse", 33, 38, 15 }, { "ThingHouseTeal", 33, 38, 15 }, { "ThingFort", 37, 42, 19 }, { "ThingBooks", 35, 41, 15 },
			{ "ThingTower", 32, 38, 9 }, { "ThingDuck", 32, 38, 11 }, { "ThingPencil", 33, 40, 17 }, { "ThingPencilBlue", 33, 40, 17 }, { "ThingTree", 30, 40, 7 },
		},
		moods = {
			{ clock = 14.6, bright = 2.6, haze = rgb(255, 236, 206), density = 0.2, road = rgb(104, 116, 146), mat = rgb(94, 204, 160), ground = rgb(226, 188, 140), wall = rgb(142, 198, 236), tint = rgb(255, 252, 246) },
			{ clock = 16.4, bright = 2.8, haze = rgb(255, 222, 190), density = 0.24, road = rgb(110, 108, 140), mat = rgb(255, 120, 104), ground = rgb(218, 176, 130), wall = rgb(236, 178, 150), tint = rgb(255, 248, 238) },
			{ clock = 8.2, bright = 2.5, haze = rgb(238, 208, 236), density = 0.22, road = rgb(104, 112, 150), mat = rgb(242, 148, 188), ground = rgb(210, 176, 146), wall = rgb(196, 180, 232), tint = rgb(255, 248, 252) },
		},
	},
	desk = {
		floor = -74, reach = 92,
		near = {
			{ "PenPot", 22, 24, 9 }, { "Mug", 22, 24, 10 }, { "Eraser", 20.5, 23, 9 }, { "Sticky", 21, 24, 8 }, { "Sharpener", 20, 23, 9 },
			{ "Glue", 19.5, 23, 6 }, { "Clip", 19.5, 22, 6 }, { "ThingCrayonRed", 19.5, 23, 12 }, { "ThingCrayonGreen", 19.5, 23, 12 }, { "ThingDominoes", 20.5, 23, 12 },
			{ "Eraser", 20.5, 23, 9 }, { "Clip", 19.5, 22, 6 },
		},
		far = {
			{ "BookRow", 39, 44, 23 }, { "Globe", 37, 43, 17 }, { "Calculator", 35, 41, 16 }, { "ThingBooks", 36, 42, 15 }, { "PenPot", 34, 40, 9 },
			{ "ThingPencil", 34, 41, 17 }, { "ThingPencilBlue", 34, 41, 17 }, { "BookRow", 39, 44, 23 }, { "Mug", 34, 40, 10 },
		},
		lamp = true,
		moods = {
			{ clock = 17.55, bright = 1.9, haze = rgb(112, 120, 190), density = 0.26, road = rgb(250, 242, 222), mat = rgb(44, 150, 142), ground = rgb(176, 116, 72), wall = rgb(72, 84, 150), tint = rgb(255, 244, 226), dim = true },
			{ clock = 9.4, bright = 2.5, haze = rgb(226, 236, 246), density = 0.2, road = rgb(250, 244, 228), mat = rgb(226, 92, 88), ground = rgb(212, 158, 104), wall = rgb(180, 214, 190), tint = rgb(252, 252, 255) },
			{ clock = 17.55, bright = 1.8, haze = rgb(150, 96, 150), density = 0.26, road = rgb(248, 236, 220), mat = rgb(112, 92, 190), ground = rgb(150, 98, 80), wall = rgb(112, 70, 128), tint = rgb(255, 240, 236), dim = true },
		},
	},
}
PLACES.railway = {
	floor = -26, reach = 420,
	near = {
		{ "Signal", 22, 24, 7 }, { "Barrels", 21.5, 24, 8 }, { "Bench", 21.5, 24, 8 }, { "CrossSign", 21.5, 23, 7 }, { "ThingTree", 21.5, 25, 6 },
		{ "ThingTree", 21.5, 25, 6 }, { "ThingBlockR", 21.5, 24, 8 }, { "Barrels", 21.5, 24, 8 }, { "ThingSpool", 21.5, 24, 7 },
	},
	far = {
		{ "Station", 38, 41, 26 }, { "WaterTower", 34, 40, 11 }, { "Windmill", 38, 43, 17 }, { "Tunnel", 38, 42, 24 }, { "ThingHouse", 34, 39, 15 },
		{ "ThingHouseTeal", 34, 39, 15 }, { "TrainToys", 33, 36, 11 }, { "TrainCoal", 33, 36, 11 }, { "ThingTree", 31, 42, 7 }, { "ThingTree", 31, 42, 7 },
	},
	moods = {
		{ clock = 10.4, bright = 2.6, haze = rgb(214, 236, 250), density = 0.2, road = rgb(232, 196, 142), mat = rgb(94, 176, 92), ground = rgb(122, 194, 104), wall = rgb(250, 214, 150), tint = rgb(255, 254, 246) },
		{ clock = 17.1, bright = 2.6, haze = rgb(255, 204, 170), density = 0.24, road = rgb(226, 184, 134), mat = rgb(150, 160, 78), ground = rgb(176, 178, 92), wall = rgb(238, 150, 122), tint = rgb(255, 246, 234) },
		{ clock = 17.55, bright = 1.9, haze = rgb(110, 132, 190), density = 0.24, road = rgb(222, 188, 146), mat = rgb(48, 120, 104), ground = rgb(66, 138, 112), wall = rgb(70, 92, 150), tint = rgb(240, 246, 255), dim = true },
	},
}
-- Every stage crosses three stretches of its place, each with its own road and a gateway into it.
local STRETCHES: { [string]: { any } } = {
	bedroom = {
		{ name = "PLAY MAT", line = rgb(255, 246, 222), edge = rgb(255, 246, 222) },
		{ name = "CANDY LANE", road = rgb(150, 112, 176), line = rgb(255, 214, 236), edge = rgb(255, 170, 208) },
		{ name = "MIDNIGHT MAT", road = rgb(58, 72, 124), line = rgb(255, 214, 92), edge = rgb(255, 214, 92) },
	},
	desk = {
		{ name = "NOTEBOOK", line = rgb(128, 180, 236), edge = rgb(238, 96, 92) },
		{ name = "CARDBOARD PASS", road = rgb(206, 162, 108), line = rgb(232, 200, 152), edge = rgb(142, 96, 58) },
		{ name = "BLUEPRINT", road = rgb(52, 100, 180), line = rgb(122, 170, 232), edge = rgb(240, 246, 255) },
	},
	railway = {
		{ name = "PLANK LINE", line = rgb(196, 152, 98), edge = rgb(206, 70, 60) },
		{ name = "COBBLE TOWN", road = rgb(152, 158, 178), line = rgb(188, 194, 212), edge = rgb(250, 250, 250) },
		{ name = "GRAND STATION", road = rgb(56, 116, 132), line = rgb(122, 182, 190), edge = rgb(255, 206, 70) },
	},
}
local ALIGNED = { ThingHouse = true, ThingHouseTeal = true, ThingFort = true, ThingBooks = true, BookRow = true, Calculator = true, Mug = true, Station = true, Tunnel = true, Windmill = true, Signal = true, CrossSign = true, Bench = true }

local function part(size: Vector3, cf: CFrame, color: Color3, parent: Instance, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	if shape then
		p.Shape = shape
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- A toy model standing at a point; every model carries its own offset from the ground.
function World.toy(name: string, at: CFrame, scale: number?, parent: Instance?): MeshPart
	local p = Toy[name]:Clone()
	local rest: CFrame = p:GetAttribute("Rest")
	local s = scale or 1
	p.Size *= s
	p.CFrame = at * (rest.Rotation + rest.Position * s)
	p.Parent = parent
	return p
end

------------------------------------------------------------------------ pieces
-- A piece runs from 0 to PIECE along the road. key: which colour of the mood it takes; tone: how
-- far towards white (above 0) or dark (below 0).
local function strip(piece: any, x: number, top: number, width: number, thick: number, from: number, to: number, key: any, tone: number?)
	local p = part(V(width, thick, to - from), HIDDEN, WHITE, root)
	table.insert(piece.strips, { part = p, x = x, y = top - thick / 2, from = from, to = to, key = key, tone = tone or 0, cut = false })
end

local function stand(piece: any, name: string, x: number, z: number, turn: number, reach: number): MeshPart
	local p = World.toy(name, C(), nil, root)
	local rest = p:GetAttribute("Rest")
	table.insert(piece.toys, { part = p, at = C(x, 0, 0) * A(0, turn, 0) * rest, other = C(-x, 0, 0) * A(0, -turn, 0) * rest, z = z, reach = reach })
	return p
end

local function scatter(piece: any, rng: any, side: number, list: { any }, gap: number, offset: number)
	local z = 1 + offset
	local last = nil
	while true do
		local pick = rng:pick(list)
		if pick == last then
			pick = list[(table.find(list, pick) :: number) % #list + 1]
		end
		if z + pick[4] > PIECE - 0.5 then
			break
		end
		last = pick
		local turn = side * math.pi / 2 + (if ALIGNED[pick[1]] then rng:range(-0.3, 0.3) else rng:range(-0.9, 0.9))
		stand(piece, pick[1], side * rng:range(pick[2], pick[3]), z + pick[4] / 2, turn, pick[4] / 2)
		z += pick[4] + rng:range(gap * 0.4, gap)
	end
end

local ROADS: { [string]: (any, number) -> () } = {
	-- A play mat with foam tiles on floorboards.
	bedroom = function(piece, index)
		strip(piece, 0, 0, HALF * 2 + 2, 1, 0, PIECE, "road")
		for i = 0, 3 do
			strip(piece, 0, 0.05, 0.5, 0.1, i * 11 + 2.8, i * 11 + 8.2, "line")
		end
		for _, side in { -1, 1 } do
			strip(piece, side * (HALF + 0.55), 0.06, 0.55, 0.1, 0, PIECE, "edge")
			for i = 0, 3 do
				strip(piece, side * (HALF + 3.3), 0.25, 4.6, 1.3, i * 11, i * 11 + 11, "mat", if i % 2 == 0 then 0 else 0.22)
			end
			for b = 0, 5 do -- floorboards with staggered ends
				local cut = 22 + (b * 17 + index * 13) % 5 * 4 - 8
				local x = side * (HALF + 12.4 + b * 14)
				strip(piece, x, -0.12, 13.8, 1, 0, cut - 0.2, "ground", -(b * 3 + index) % 4 * 0.07)
				strip(piece, x, -0.12, 13.8, 1, cut, PIECE - 0.2, "ground", -(b * 3 + 2 + index) % 4 * 0.07)
			end
			strip(piece, side * (HALF + 200), -0.45, 390, 1, 0, PIECE, "ground", -0.45)
			if (index + (if side > 0 then 1 else 0)) % 3 == 0 then
				for i = 0, 3 do
					stand(piece, "Ruler", side * (HALF + 7.4), (i + 0.5) * PIECE / 4, if side > 0 then 0 else math.pi, 6)
				end
			end
		end
	end,
	-- A sheet of ruled paper on a desk pad; the desk ends in the evening room.
	desk = function(piece, index)
		strip(piece, 0, 0, HALF * 2 + 2, 0.5, 0, PIECE, "road")
		for i = 0, 7 do
			strip(piece, 0, 0.04, HALF * 2 + 2, 0.08, i * 5.5 + 2.5, i * 5.5 + 2.8, "line")
		end
		for _, side in { -1, 1 } do
			strip(piece, side * (HALF + 0.3), 0.05, 0.4, 0.08, 0, PIECE, "edge")
			strip(piece, side * (HALF + 3.6), -0.1, 5.4, 0.6, 0, PIECE, "mat")
			strip(piece, side * (HALF + 5.7), 0, 0.35, 0.5, 0, PIECE, "mat", 0.4)
			for i = 0, 3 do -- stitches of the pad
				strip(piece, side * (HALF + 5), -0.04, 0.2, 0.1, i * 11 + 2, i * 11 + 9, "mat", 0.55)
			end
			for b = 0, 3 do -- broad planks of the desk top
				strip(piece, side * (HALF + 16.4 + b * 21), -0.3, 20.8, 2, 0, PIECE, "ground", -(b * 2 + (if side > 0 then 1 else 0)) % 3 * 0.09)
			end
			strip(piece, side * (HALF + 43), -0.5, 86, 5, 0, PIECE, "ground", -0.5)
		end
	end,
}

-- Wide planks between two painted kerbs on a green rug, with a real toy track alongside.
ROADS.railway = function(piece, index)
	strip(piece, 0, 0, HALF * 2 + 2, 1, 0, PIECE, "road")
	for i = 0, 7 do
		strip(piece, 0, 0.04, HALF * 2 + 1, 0.08, i * 5.5 + 2.6, i * 5.5 + 2.95, "line")
	end
	for _, side in { -1, 1 } do
		strip(piece, side * (HALF + 0.7), 0.35, 0.9, 1.2, 0, PIECE, "edge")
		strip(piece, side * (HALF + 4.9), -0.05, 7.6, 1, 0, PIECE, "mat", 0.12)
		strip(piece, side * (HALF + 27), -0.12, 38, 1, 0, PIECE, "mat")
		for i = 0, 3 do -- broad mown bands on the rug
			strip(piece, side * (HALF + 27), -0.06, 38, 1, i * 11, i * 11 + 5.5, "mat", 0.1)
		end
		strip(piece, side * (HALF + 220), -0.4, 350, 1, 0, PIECE, "ground", -0.12)
		for i = 0, 3 do
			stand(piece, "Track", side * (HALF + 5), i * 11 + 5.5, 0, 5)
		end
	end
end

local function build(index: number)
	local rng = Rng.new(index, 4242, #place)
	local info = PLACES[place]
	local piece = { strips = {}, toys = {}, slot = nil :: number? }
	ROADS[place](piece, index)
	for _, side in { -1, 1 } do
		scatter(piece, rng, side, info.near, 7, rng:range(0, 5))
		if info.lamp and index % 4 == (if side > 0 then 1 else 3) then
			local lamp = stand(piece, "DeskLamp", side * 33, 22, if side > 0 then 0 else math.pi, 8)
			lamp.CastShadow = false
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 206, 140), 50, 1.15, false
			local spot = Instance.new("Attachment")
			spot.Parent = lamp
			spot.CFrame = C(-3, 7, 0)
			light.Parent = spot
			piece.light = light
			scatter(piece, rng, side, { { "Sticky", 34, 38, 9 } }, 40, 32)
		else
			scatter(piece, rng, side, info.far, 6, rng:range(0, 6))
		end
	end
	pieces[index] = piece
end

local function shade(color: Color3, tone: number): Color3
	return if tone >= 0 then color:Lerp(WHITE, tone) else color:Lerp(rgb(70, 36, 20), -tone)
end

local mood: any
local third = math.huge -- length of one stretch
-- Paints a piece as the first, second or third stretch of the stage.
local function paint(piece: any, stretch: number)
	piece.stretch = stretch
	local look = STRETCHES[place][stretch]
	for _, s in piece.strips do
		s.part.Color = shade(if type(s.key) == "string" then look[s.key] or mood[s.key] else s.key, s.tone)
	end
end

local parts: { BasePart }, frames: { CFrame } = {}, {}
local function put(piece: any, slot: number)
	piece.slot = slot
	local start = slot * PIECE
	local stretch = math.clamp(math.floor((start + PIECE / 2) / third) + 1, 1, 3)
	if piece.stretch ~= stretch then
		paint(piece, stretch)
	end
	-- Every second time around, the toys change sides.
	local swap = math.floor((slot + World.offset) / COUNT) % 2 == 1
	for _, s in piece.strips do
		local from, to = start + s.from, start + s.to
		for _, g in gaps do
			if from < g.to and to > g.from then
				if from < g.from then
					to = g.from
				else
					from = math.max(from, g.to)
				end
			end
		end
		local cut = to - from < s.to - s.from - 0.01
		if cut or s.cut then
			s.part.Size = V(s.part.Size.X, s.part.Size.Y, math.max(0.05, to - from))
			s.cut = cut
		end
		table.insert(parts, s.part)
		table.insert(frames, if to - from < 0.06 then HIDDEN else C(s.x, s.y, -(from + to) / 2))
	end
	for _, t in piece.toys do
		local z, hidden = start + t.z, false
		for _, g in gaps do
			hidden = hidden or (z + t.reach > g.from and z - t.reach < g.to)
		end
		table.insert(parts, t.part)
		table.insert(frames, if hidden then HIDDEN else C(0, 0, -z) * (if swap then t.other else t.at))
	end
end

-- The far end of the room. It travels with the squad, like a horizon.
local function room()
	local far = Instance.new("Model")
	far.Name = "Distance"
	World.far = far
	local CREAM = rgb(255, 246, 226)
	local floor = part(V(1500, 1, 900), C(0, -1.5, -250), rgb(226, 170, 108), far)
	World.floor = floor
	table.insert(walls, part(V(1500, 420, 4), C(0, 200, -470), rgb(142, 198, 236), far))
	for i = -8, 8 do -- wallpaper stripes
		local stripe = part(V(34, 420, 1), C(i * 84 + 20, 200, -467.6), rgb(142, 198, 236), far)
		stripe:SetAttribute("Stripe", true)
		table.insert(walls, stripe)
	end
	part(V(1500, 26, 8), C(0, 12, -466), CREAM, far)
	part(V(1500, 3, 11), C(0, 26, -466), rgb(236, 222, 196), far)
	-- A bed on the left, a toy shelf on the right, a rug and a ball between them.
	part(V(210, 46, 120), C(-250, 62, -400), rgb(88, 134, 226), far)
	part(V(214, 12, 124), C(-250, 88, -400), rgb(255, 214, 92), far)
	for _, x in { -345, -155 } do
		part(V(16, 44, 16), C(x, 20, -345), rgb(168, 108, 62), far)
		part(V(22, 22, 22), C(x, 100, -345), rgb(196, 130, 76), far, Enum.PartType.Ball)
	end
	part(V(170, 8, 60), C(215, 58, -420), rgb(196, 130, 76), far)
	part(V(170, 8, 60), C(215, 8, -420), rgb(196, 130, 76), far)
	for _, x in { 128, 215, 302 } do
		part(V(8, 150, 60), C(x, 75, -420), rgb(176, 112, 64), far)
	end
	local tint = { rgb(238, 66, 60), rgb(255, 206, 52), rgb(58, 146, 246), rgb(98, 200, 84), rgb(154, 98, 236) }
	for i = 0, 6 do
		part(V(9, 30 + i * 13 % 12, 40), C(140 + i * 10, 12 + (30 + i * 13 % 12) / 2, -412), tint[i % 5 + 1], far)
	end
	part(V(34, 34, 34), C(258, 29, -410), rgb(255, 142, 44), far, Enum.PartType.Ball)
	part(V(56, 56, 56), C(40, 27, -395), rgb(238, 66, 60), far, Enum.PartType.Ball)
	part(V(58, 12, 58), C(40, 27, -395) * A(0.5, 0, 0.35), CREAM, far, Enum.PartType.Cylinder).Size = V(10, 56.6, 56.6)
	far.PrimaryPart = floor
	far.Parent = root
end

function World.init()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Parent = Lighting
	atmosphere.Glare, atmosphere.Haze, atmosphere.Offset = 0, 1, 0.1
	World.atmosphere = atmosphere
	for _, e in Lighting:GetChildren() do
		if e:IsA("PostEffect") then
			e:Destroy()
		end
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.3, 18, 1.7
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast = 0.12, 0.06
	grade.Parent = Lighting
	World.grade = grade
	World.daylight = Lighting.Ambient
	room()
	World.lobby()
end

-- The shared headquarters has one friendly afternoon mood; the battlefield is put away.
function World.lobby()
	root.Parent = nil
	Lighting.ClockTime, Lighting.Brightness = 14.4, 2.9
	Lighting.Ambient = World.daylight
	World.atmosphere.Color, World.atmosphere.Decay = rgb(196, 222, 246), rgb(150, 190, 236)
	World.atmosphere.Density = 0.22
	World.grade.TintColor = rgb(255, 252, 246)
end

-- A gateway of oversized toys over the road, with the name of the stretch that begins there.
local gateways: { any } = {}
local function gateway(z: number, name: string)
	local m = Instance.new("Model")
	m.Name = "Gateway"
	local at = C(0, 0, -z)
	local color = rgb(238, 66, 60)
	local beams = {}
	if place == "desk" then
		for _, side in { -1, 1 } do
			World.toy("PenPot", at * C(side * 19.5, 0, 0) * A(0, side, 0), 1.55, m)
		end
		beams[1] = World.toy("ThingPencil", at * C(0, 24.6, 0) * A(0, math.pi / 2, 0), 3, m)
		color = rgb(46, 190, 178)
	elseif place == "bedroom" then
		for _, side in { -1, 1 } do
			World.toy("ThingTower", at * C(side * 18.5, 0, 0), 1.55, m)
		end
		beams[1] = World.toy("Ruler", at * C(0, 25.2, 0) * A(0, math.pi / 2, 0), 4, m)
		color = rgb(154, 98, 236)
	else
		for _, side in { -1, 1 } do
			World.toy("Signal", at * C(side * 16.5, 0, 0) * A(0, math.pi, 0), 2.15, m)
		end
		for i = 0, 7 do
			beams[i + 1] = part(V(4.4, 1.7, 1.7), at * C(-15.4 + i * 4.4, 25, 0), if i % 2 == 0 then rgb(238, 66, 60) else rgb(255, 246, 222), m)
		end
	end
	local sign = part(V(19, 4.6, 0.7), at * C(0, 22, 1.4), color, m)
	local back = part(V(20, 5.6, 0.5), at * C(0, 22, 1.2), rgb(255, 246, 222), m)
	table.insert(beams, sign)
	table.insert(beams, back)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 20, 0.2
	gui.Parent = sign
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Size, t.Position = 1, UDim2.fromScale(0.94, 0.8), UDim2.fromScale(0.03, 0.1)
	t.TextScaled, t.FontFace, t.TextColor3, t.Text = true, Font.new("rbxasset://fonts/families/FredokaOne.json"), WHITE, name
	t.Parent = gui
	m.Parent = root
	table.insert(gateways, { model = m, z = z, beams = beams, text = t, shown = 1 })
end

-- layout: nil draws the place without the stage's own roads (the result scene).
function World.start(stage: number, layout: any?)
	root.Parent = workspace
	local theme, tour = Stage.theme(stage)
	if place ~= theme then
		for _, piece in pieces do
			for _, s in piece.strips do
				s.part:Destroy()
			end
			for _, t in piece.toys do
				t.part:Destroy()
			end
		end
		table.clear(pieces)
		place = theme
		for i = 1, COUNT do
			build(i)
		end
	end
	local info = PLACES[theme]
	mood = info.moods[tour % #info.moods + 1]
	table.clear(gaps)
	for _, r in if layout then layout.roads else {} do
		if r.kind == "bridge" then
			table.insert(gaps, r)
		end
	end
	Lighting.ClockTime, Lighting.Brightness = mood.clock, mood.bright
	Lighting.Ambient = if mood.dim then rgb(136, 132, 168) else World.daylight
	World.atmosphere.Color, World.atmosphere.Decay = mood.haze, mood.haze
	World.atmosphere.Density = mood.density
	World.grade.TintColor = mood.tint
	for _, g in gateways do
		g.model:Destroy()
	end
	table.clear(gateways)
	third = if layout then math.ceil(layout.length / 3 / PIECE) * PIECE else math.huge
	if layout then
		for i = 1, 2 do
			local z, free = i * third, true
			for _, r in gaps do
				free = free and (z < r.from - 14 or z > r.to + 14)
			end
			if free then
				gateway(z, STRETCHES[theme][i + 1].name)
			end
		end
	end
	for _, piece in pieces do
		piece.slot, piece.stretch = nil, nil
		if piece.light then
			piece.light.Enabled = mood.dim == true
		end
	end
	for _, w in walls do
		w.Color = if w:GetAttribute("Stripe") then mood.wall:Lerp(WHITE, 0.22) else mood.wall
	end
	World.floor.Color = shade(if theme == "railway" then mood.ground else PLACES.bedroom.moods[1].ground, if mood.dim then -0.55 else -0.2)
	if not horizon then
		horizon = part(V(10, 2, 200), HIDDEN, WHITE, root)
	end
	local h = horizon :: BasePart
	h.Size, h.Color = V((HALF + info.reach) * 2, 2, 190), shade(mood.ground, -0.12)
	World.offset = Rng.new(stage, 5):int(0, COUNT - 1)
	World.sink = info.floor
	World.update(0)
end

function World.update(z: number)
	local first = math.floor(z / PIECE) - 1
	local step = math.floor(z / 8) * 8
	-- The far wall slides by a little: the squad crosses the room.
	local way = if third < math.huge then math.min(1, step / (third * 3)) else 0.5
	World.far:PivotTo(C(70 - 140 * way, World.sink, -270 + 50 * way - step))
	table.insert(parts, horizon :: BasePart)
	table.insert(frames, C(0, -1.4, -((first + COUNT) * PIECE + 95)))
	for i = #gateways, 1, -1 do
		local g = gateways[i]
		-- Read from afar, gone before it could cover the road.
		local shown = math.clamp((g.z - z - 30) / 22, 0, 1)
		if shown ~= g.shown then
			g.shown = shown
			for _, p in g.beams do
				p.Transparency = 1 - shown
			end
			g.text.TextTransparency = 1 - shown
		end
		if g.z < z - 45 then
			g.model:Destroy()
			table.remove(gateways, i)
		end
	end
	for i = 0, COUNT - 1 do
		local slot = first + i
		local piece = pieces[(slot + World.offset) % COUNT + 1]
		if piece.slot ~= slot then
			put(piece, slot)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(parts)
	table.clear(frames)
end

return World
