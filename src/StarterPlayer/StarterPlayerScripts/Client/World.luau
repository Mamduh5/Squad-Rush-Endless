--!strict
-- The battlefield: a fixed set of road pieces recycled ahead of the squad.
local Lighting = game:GetService("Lighting")
local Rng = require(game.ReplicatedStorage.Shared.Rng)
local Rules = require(game.ReplicatedStorage.Shared.Rules)

local World = {}
local PIECE, COUNT = 44, 8
local root = Instance.new("Folder")
root.Name = "Battlefield"
World.root = root

local rgb = Color3.fromRGB
local pieces: { any } = {}
local far: { BasePart } = {}
local ground: { BasePart } = {}

-- Small lighting moods keep a long run of stages from looking identical.
local MOODS = {
	{ clock = 15.2, bright = 2.7, haze = rgb(190, 214, 236), density = 0.27, grass = rgb(112, 190, 84), tint = rgb(255, 252, 244) },
	{ clock = 16.5, bright = 2.9, haze = rgb(244, 196, 150), density = 0.3, grass = rgb(166, 172, 76), tint = rgb(255, 242, 222) },
	{ clock = 13.2, bright = 2.4, haze = rgb(202, 210, 216), density = 0.36, grass = rgb(92, 172, 104), tint = rgb(246, 250, 255) },
	{ clock = 7.4, bright = 2.5, haze = rgb(214, 196, 226), density = 0.3, grass = rgb(104, 170, 120), tint = rgb(250, 244, 255) },
}

local function part(size: Vector3, position: Vector3, color: Color3, material: Enum.Material?, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Size, p.Position, p.Color = size, position, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	return p
end

local VARIANTS = {
	Car = { "Car", "CarRed", "CarGold", "CarBlue" }, Tree = { "Tree", "Tree", "TreeGold" },
	Container = { "Container", "ContainerDark" }, Shop = { "Shop", "ShopPale" },
}
function World.model(name: string, rng: any?): Model
	local list = VARIANTS[name]
	return game.ReplicatedStorage.Assets.Scenery:FindFirstChild(if list and rng then rng:pick(list) else name):Clone()
end

local function place(name: string, parent: Instance, x: number, z: number, turn: number, scale: number, rng: any)
	local m = World.model(name, rng)
	m:ScaleTo(scale)
	local box = m:GetExtentsSize()
	m:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, turn, 0))
	local center = m:GetBoundingBox().Position
	m:PivotTo(m:GetPivot() + Vector3.new(x - center.X, box.Y / 2 - center.Y - 0.05, z - center.Z))
	m.Parent = parent
end

local function build(index: number)
	local rng = Rng.new(index, 4242)
	local m = Instance.new("Model")
	m.Name = "Piece" .. index
	local half = Rules.ROAD_HALF
	part(Vector3.new(half * 2 + 3, 1, PIECE), Vector3.new(0, -0.5, 0), rgb(98, 99, 108), nil, m)
	for _, side in { -1, 1 } do
		-- Two shades of grass: plain colour is much cheaper to draw than a grass texture,
		-- and the bands rushing by show the speed.
		for band = 0, 1 do
			local g = part(Vector3.new(90, 1, PIECE / 2), Vector3.new(side * (half + 6.5 + 45), -0.62, (band - 0.5) * PIECE / 2), rgb(124, 168, 92), nil, m)
			g:SetAttribute("Band", band)
			table.insert(ground, g)
		end
		for slab = 0, 7 do -- pavement slabs
			part(Vector3.new(5, 1.1, PIECE / 8), Vector3.new(side * (half + 4), -0.42, (slab - 3.5) * PIECE / 8), if slab % 2 == 0 then rgb(196, 192, 184) else rgb(182, 177, 168), nil, m)
		end
		local curb = part(Vector3.new(0.6, 1.2, PIECE), Vector3.new(side * (half + 1.6), -0.25, 0), rgb(232, 226, 210), nil, m)
		curb.CastShadow = true
	end
	for i = -2, 1 do
		part(Vector3.new(0.34, 0.06, 5), Vector3.new(0, 0.02, i * 11 + 5.5), rgb(224, 222, 214), nil, m)
	end
	-- Tall things stay behind the pavement so they never cover the road.
	for _, side in { -1, 1 } do
		local z = -PIECE / 2 + rng:range(3, 7)
		while z < PIECE / 2 - 4 do
			local roll = rng:unit()
			if roll < 0.2 and z < PIECE / 2 - 12 then
				place("Shop", m, side * rng:range(27, 31), z + 6, if side > 0 then math.pi / 2 else -math.pi / 2, 0.72, rng)
				z += 17
			elseif roll < 0.52 then
				place("Tree", m, side * rng:range(20, 33), z, rng:range(0, 6), rng:range(0.7, 1.05), rng)
				z += 8
			elseif roll < 0.68 then
				place("Car", m, side * rng:range(17.5, 19.5), z + 3, rng:range(-0.5, 0.5) + (if rng:chance(0.5) then math.pi else 0), 0.95, rng)
				z += 13
			elseif roll < 0.8 then
				place("Container", m, side * rng:range(21, 25), z + 4, rng:range(-0.4, 0.4) + math.pi / 2, 0.95, rng)
				z += 13
			elseif roll < 0.92 then
				place("Rocks", m, side * rng:range(18, 28), z, rng:range(0, 6), rng:range(0.5, 0.9), rng)
				z += 6
			else
				z += 7
			end
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") then
			d.CastShadow = true
		end
	end
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored, base.Transparency, base.CanCollide, base.CanQuery, base.CanTouch = true, 1, false, false, false
	base.Size = Vector3.one
	base.Position = Vector3.zero
	base.Parent = m
	m.PrimaryPart = base
	m.Parent = root
	pieces[index] = { model = m, slot = nil }
end

function World.init()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Parent = Lighting
	atmosphere.Glare, atmosphere.Haze, atmosphere.Offset = 0, 1.4, 0.1
	World.atmosphere = atmosphere
	for _, e in Lighting:GetChildren() do
		if e:IsA("PostEffect") then
			e:Destroy()
		end
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 18, 1.6
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast = 0.18, 0.08
	grade.Parent = Lighting
	World.grade = grade
	for i = 1, COUNT do
		build(i)
	end
	-- Distant land and hills travel with the squad, so the road never ends in the sky.
	local rng = Rng.new(9, 4242)
	World.far = Instance.new("Model")
	World.far.Name = "Distance"
	local plain = part(Vector3.new(1400, 1, 900), Vector3.new(0, -1.4, -250), rgb(124, 168, 92), nil, World.far)
	table.insert(far, plain)
	World.far.PrimaryPart = plain
	for i = 0, 10 do
		local x = -400 + i * 80 + rng:range(-20, 20)
		local hill = part(Vector3.new(rng:range(150, 230), rng:range(50, 105), 90), Vector3.new(x, -8, -430 - rng:range(0, 40)), rgb(124, 168, 92), nil, World.far)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = hill
		table.insert(far, hill)
	end
	World.far.Parent = root
	World.lobby()
end

-- The shared plaza has one friendly afternoon mood; the battlefield is put away.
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
	World.atmosphere.Color = mood.haze
	World.atmosphere.Decay = mood.haze
	World.atmosphere.Density = mood.density
	World.grade.TintColor = mood.tint
	for _, g in ground do
		g.Color = if g:GetAttribute("Band") == 0 then mood.grass else mood.grass:Lerp(rgb(20, 60, 20), 0.09)
	end
	for i, g in far do
		g.Color = if i == 1 then mood.grass else mood.grass:Lerp(mood.haze, 0.25 + i % 3 * 0.12)
	end
	World.offset = Rng.new(stage, 5):int(0, COUNT - 1)
	for _, p in pieces do
		p.slot = nil
	end
	World.update(0)
end

function World.update(z: number)
	World.far:PivotTo(CFrame.new(0, -1.4, -250 - math.floor(z / 8) * 8))
	local first = math.floor(z / PIECE) - 1
	for i = 0, COUNT - 1 do
		local slot = first + i
		local piece = pieces[(slot + World.offset) % COUNT + 1]
		if piece.slot ~= slot then
			piece.slot = slot
			piece.model:PivotTo(CFrame.new(0, 0, -(slot * PIECE + PIECE / 2)))
		end
	end
end

return World
