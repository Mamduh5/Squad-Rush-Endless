--!strict
-- The battlefield: a play mat unrolled across a bedroom floor, seen from toy height.
-- A fixed set of floor pieces is recycled ahead of the squad.
local Lighting = game:GetService("Lighting")
local Rng = require(game.ReplicatedStorage.Shared.Rng)
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local Toy = game.ReplicatedStorage:WaitForChild("Toy")

local World = {}
local PIECE, COUNT = 44, 8
local root = Instance.new("Folder")
root.Name = "Battlefield"
World.root = root

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HALF = Rules.ROAD_HALF
local pieces: { any } = {}
local mats: { BasePart }, boards: { BasePart }, walls: { BasePart } = {}, {}, {}

-- Time of day and the colour of the mat keep a long run of stages from looking identical.
local MOODS = {
	{ clock = 14.6, bright = 2.6, haze = rgb(255, 236, 206), density = 0.2, mat = rgb(94, 204, 160), wood = rgb(226, 188, 140), wall = rgb(142, 198, 236), tint = rgb(255, 252, 246) },
	{ clock = 16.4, bright = 2.8, haze = rgb(255, 222, 190), density = 0.24, mat = rgb(255, 120, 104), wood = rgb(218, 176, 130), wall = rgb(236, 178, 150), tint = rgb(255, 248, 238) },
	{ clock = 12.6, bright = 2.4, haze = rgb(214, 226, 244), density = 0.22, mat = rgb(116, 178, 250), wood = rgb(214, 186, 150), wall = rgb(188, 214, 180), tint = rgb(248, 250, 255) },
	{ clock = 8.2, bright = 2.5, haze = rgb(238, 208, 236), density = 0.22, mat = rgb(242, 148, 188), wood = rgb(210, 176, 146), wall = rgb(196, 180, 232), tint = rgb(255, 248, 252) },
}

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

-- name, smallest and largest distance from the middle, length along the road, may face any way
local NEAR = {
	{ "ThingTree", 18.5, 23, 6 }, { "ThingTreePink", 18.5, 23, 6 }, { "ThingBlockA", 19, 23, 8 }, { "ThingBlockB", 19, 23, 8 },
	{ "ThingBlockT", 19, 23, 8 }, { "ThingBlockY", 19, 23, 8 }, { "ThingBlockO", 19, 23, 8 }, { "ThingBlockS", 19, 23, 8 },
	{ "ThingCar", 18.5, 21, 10 }, { "ThingCarBlue", 18.5, 21, 10 }, { "ThingDice", 19, 24, 7 }, { "ThingMarbles", 19, 23, 7 },
	{ "ThingSpool", 19, 23, 7 }, { "ThingCrayonRed", 19, 23, 12 }, { "ThingCrayonPurple", 19, 23, 12 }, { "ThingCrayonGreen", 19, 23, 12 },
	{ "ThingDominoes", 20, 23, 12 },
}
local FAR = {
	{ "ThingHouse", 33, 38, 15 }, { "ThingHouseTeal", 33, 38, 15 }, { "ThingFort", 37, 42, 19 }, { "ThingBooks", 35, 41, 15 },
	{ "ThingTower", 32, 38, 9 }, { "ThingDuck", 32, 38, 11 }, { "ThingPencil", 33, 40, 17 }, { "ThingPencilBlue", 33, 40, 17 }, { "ThingTree", 30, 40, 7 },
}
local ALIGNED = { ThingHouse = true, ThingHouseTeal = true, ThingFort = true, ThingBooks = true }

local function scatter(m: Instance, rng: any, side: number, list: { any }, gap: number, offset: number)
	local z = -PIECE / 2 + 1 + offset
	local last = nil
	while true do
		local pick = rng:pick(list)
		if pick == last then
			pick = list[(table.find(list, pick) :: number) % #list + 1]
		end
		if z + pick[4] > PIECE / 2 - 0.5 then
			break
		end
		last = pick
		local turn = if ALIGNED[pick[1]] then side * math.pi / 2 + rng:range(-0.3, 0.3) else side * math.pi / 2 + rng:range(-0.9, 0.9)
		World.toy(pick[1], C(side * rng:range(pick[2], pick[3]), 0, z + pick[4] / 2) * A(0, turn, 0), nil, m)
		z += pick[4] + rng:range(gap * 0.4, gap)
	end
end

local function build(index: number)
	local rng = Rng.new(index, 4242)
	local m = Instance.new("Model")
	m.Name = "Piece" .. index
	-- The printed road, then a thick foam rim, then floorboards.
	part(V(HALF * 2 + 2, 1, PIECE), C(0, -0.5, 0), rgb(104, 116, 146), m)
	for i = -2, 1 do
		part(V(0.5, 0.06, 5.4), C(0, 0.02, i * 11 + 5.5), rgb(255, 246, 222), m)
	end
	for _, side in { -1, 1 } do
		part(V(0.55, 0.07, PIECE), C(side * (HALF + 0.55), 0.02, 0), rgb(255, 246, 222), m)
		for i = 0, 3 do -- foam tiles in two tones
			local tile = part(V(4.6, 1.3, PIECE / 4), C(side * (HALF + 3.3), -0.4, (i - 1.5) * PIECE / 4), rgb(94, 204, 160), m)
			tile:SetAttribute("Tone", i % 2)
			table.insert(mats, tile)
		end
		for b = 0, 5 do -- floorboards with staggered ends
			local x = side * (HALF + 5.4 + 7 + b * 14)
			local cut = (b * 17 + index * 13) % 5 * 4 - 8
			for half = 0, 1 do
				local from, to = if half == 0 then -PIECE / 2 else cut, if half == 0 then cut else PIECE / 2
				local board = part(V(13.8, 1, to - from - 0.2), C(x, -0.62, (from + to) / 2), rgb(226, 170, 108), m)
				board:SetAttribute("Tone", (b * 3 + half * 2 + index) % 4)
				table.insert(boards, board)
			end
		end
		part(V(84, 0.6, PIECE), C(side * (HALF + 5.4 + 42), -0.75, 0), rgb(120, 78, 48), m) -- dark gaps
		-- Rulers line the mat now and then; everything tall stays behind them.
		if (index + (if side > 0 then 1 else 0)) % 3 == 0 then
			for i = 0, 3 do
				World.toy("Ruler", C(side * (HALF + 7.4), 0, (i - 1.5) * PIECE / 4) * A(0, if side > 0 then 0 else math.pi, 0), nil, m)
			end
		end
		scatter(m, rng, side, NEAR, 7, rng:range(0, 5))
		scatter(m, rng, side, FAR, 6, rng:range(0, 6))
	end
	local base = part(Vector3.one, C(), rgb(0, 0, 0), m)
	base.Name, base.Transparency = "Base", 1
	m.PrimaryPart = base
	m.Parent = root
	pieces[index] = { model = m, slot = nil }
end

-- The far end of the room. It travels with the squad, like a horizon.
local function room()
	local far = Instance.new("Model")
	far.Name = "Distance"
	World.far = far
	local CREAM = rgb(255, 246, 226)
	local floor = part(V(1500, 1, 900), C(0, -1.5, -250), rgb(226, 170, 108), far)
	floor:SetAttribute("Tone", 1)
	table.insert(boards, floor)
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
	for i = 1, COUNT do
		build(i)
	end
	room()
	World.lobby()
end

-- The shared headquarters has one friendly afternoon mood; the battlefield is put away.
function World.lobby()
	root.Parent = nil
	Lighting.ClockTime, Lighting.Brightness = 14.4, 2.9
	World.atmosphere.Color, World.atmosphere.Decay = rgb(196, 222, 246), rgb(150, 190, 236)
	World.atmosphere.Density = 0.22
	World.grade.TintColor = rgb(255, 252, 246)
end

function World.start(stage: number)
	root.Parent = workspace
	local mood = MOODS[math.floor((stage - 1) / 2) % #MOODS + 1]
	Lighting.ClockTime = mood.clock
	Lighting.Brightness = mood.bright
	World.atmosphere.Color, World.atmosphere.Decay = mood.haze, mood.haze
	World.atmosphere.Density = mood.density
	World.grade.TintColor = mood.tint
	for _, t in mats do
		t.Color = if t:GetAttribute("Tone") == 0 then mood.mat else mood.mat:Lerp(rgb(255, 255, 255), 0.22)
	end
	for _, b in boards do
		b.Color = mood.wood:Lerp(rgb(120, 70, 40), b:GetAttribute("Tone") * 0.07)
	end
	for _, w in walls do
		w.Color = if w:GetAttribute("Stripe") then mood.wall:Lerp(rgb(255, 255, 255), 0.22) else mood.wall
	end
	World.offset = Rng.new(stage, 5):int(0, COUNT - 1)
	for _, p in pieces do
		p.slot = nil
	end
	World.update(0)
end

function World.update(z: number)
	World.far:PivotTo(C(0, -1.5, -250 - math.floor(z / 8) * 8))
	local first = math.floor(z / PIECE) - 1
	for i = 0, COUNT - 1 do
		local slot = first + i
		local piece = pieces[(slot + World.offset) % COUNT + 1]
		if piece.slot ~= slot then
			piece.slot = slot
			piece.model:PivotTo(C(0, 0, -(slot * PIECE + PIECE / 2)))
		end
	end
end

return World
