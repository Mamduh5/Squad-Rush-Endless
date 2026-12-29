--!strict
-- Pooled tracers, sparks, bursts, floating numbers and camera shake.
local Effects = {}
local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local HIDDEN = C(0, -400, 0)

local folder = Instance.new("Folder")
folder.Name = "Effects"
Effects.root = folder
Effects.shake = 0

------------------------------------------------------------------ tracers
local TRACERS = 110
local tracers: { BasePart }, frames: { CFrame } = {}, {}
local shown = 0
local STYLE = {
	rifle = { V(0.26, 0.26, 5), rgb(255, 222, 110) },
	shotgun = { V(0.3, 0.3, 2.4), rgb(255, 160, 74) },
	machinegun = { V(0.22, 0.22, 4), rgb(255, 240, 150) },
}

function Effects.setWeapon(name: string)
	for _, t in tracers do
		t.Size, t.Color = STYLE[name][1], STYLE[name][2]
	end
end

function Effects.drawBullets(bullets: { any }, back: number, sway: number)
	local n = math.min(#bullets, TRACERS)
	for i = 1, n do
		local b = bullets[i]
		frames[i] = CFrame.lookAlong(V(b.x - b.vx * sway, 1.65, -(b.z - back)), V(b.vx, 0, -150))
	end
	for i = n + 1, shown do
		frames[i] = HIDDEN
	end
	local moved = math.max(n, shown)
	if moved > 0 then
		workspace:BulkMoveTo(table.move(tracers, 1, moved, 1, {}), table.move(frames, 1, moved, 1, {}), Enum.BulkMoveMode.FireCFrameChanged)
	end
	shown = n
end

---------------------------------------------------------------- particles
type Emitter = { spots: { Attachment }, emitters: { ParticleEmitter }, next: number }
local host: Part

local function sequence(...: number): NumberSequence
	local points, list = {}, { ... }
	for i, v in list do
		table.insert(points, NumberSequenceKeypoint.new((i - 1) / (#list - 1), v))
	end
	return NumberSequence.new(points)
end

local function makeEmitter(count: number, props: { [string]: any }): Emitter
	local out: Emitter = { spots = {}, emitters = {}, next = 1 }
	for i = 1, count do
		local a = Instance.new("Attachment")
		a.Parent = host
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = a
		out.spots[i], out.emitters[i] = a, e
	end
	return out
end

local function emit(set: Emitter, position: Vector3, amount: number)
	local i = set.next
	set.next = i % #set.spots + 1
	set.spots[i].WorldPosition = position
	set.emitters[i]:Emit(amount)
end

local muzzle: Emitter, spark: Emitter, puff: Emitter, goo: Emitter, chips: Emitter, stars: Emitter, blast: Emitter

------------------------------------------------------------ floating numbers
local labels: { any } = {}
local nextLabel = 1

function Effects.anchor(): BasePart
	local a = Instance.new("Part")
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow, a.Transparency = true, false, false, false, false, 1
	a.Size = Vector3.one * 0.2
	a.Parent = folder
	return a
end

local function makeLabels()
	for i = 1, 14 do
		-- Each label has its own anchor part; billboards are culled by their part.
		local a = Effects.anchor()
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(9, 3)
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		gui.Enabled = false
		gui.Adornee = a
		gui.Parent = a
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.TextScaled = true
		t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Parent = gui
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color = 3, rgb(24, 28, 44)
		s.Parent = t
		labels[i] = { spot = a, gui = gui, text = t, stroke = s, time = 9, from = Vector3.zero, big = 1 }
	end
end

function Effects.text(text: string, color: Color3, position: Vector3, big: number?)
	local l = labels[nextLabel]
	nextLabel = nextLabel % #labels + 1
	l.text.Text, l.text.TextColor3 = text, color
	l.time, l.from, l.big = 0, position, big or 1
	l.gui.Enabled = true
end

------------------------------------------------------------------ public
function Effects.init()
	host = Instance.new("Part")
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency = true, false, false, false, 1
	host.Size, host.Position = Vector3.one, V(0, -60, 0)
	host.Parent = folder
	for i = 1, TRACERS do
		local t = Instance.new("Part")
		t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false
		t.Material = Enum.Material.Neon
		t.Size, t.Color, t.CFrame = STYLE.rifle[1], STYLE.rifle[2], HIDDEN
		t.Parent = folder
		tracers[i] = t
	end
	local star, smoke = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
	local fire, square = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/SquareParticle.png"
	muzzle = makeEmitter(10, {
		Texture = star, Color = ColorSequence.new(rgb(255, 240, 170), rgb(255, 170, 60)), LightEmission = 1, Size = sequence(1.7, 0.2),
		Lifetime = NumberRange.new(0.05, 0.08), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
	})
	spark = makeEmitter(14, {
		Texture = star, Color = ColorSequence.new(rgb(255, 250, 200), rgb(255, 180, 60)), LightEmission = 0.9, Size = sequence(0.75, 0),
		Lifetime = NumberRange.new(0.12, 0.26), Speed = NumberRange.new(9, 20), SpreadAngle = Vector2.new(180, 180), Drag = 5,
	})
	goo = makeEmitter(10, {
		Texture = "rbxasset://textures/particles/SquareParticle.png", Color = ColorSequence.new(rgb(168, 232, 92), rgb(98, 160, 52)), Size = sequence(0.6, 0.45, 0),
		Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(9, 19), SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, -50, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), LightInfluence = 0.4,
	})
	puff = makeEmitter(12, {
		Texture = smoke, Color = ColorSequence.new(rgb(235, 235, 225)), Size = sequence(1.4, 3.6), Transparency = sequence(0.35, 1),
		Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
	})
	chips = makeEmitter(6, {
		Texture = square, Color = ColorSequence.new(rgb(214, 160, 98), rgb(150, 104, 62)), Size = sequence(0.95, 0.7, 0),
		Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(14, 30), SpreadAngle = Vector2.new(75, 75), Acceleration = V(0, -60, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400), LightInfluence = 0.6,
	})
	stars = makeEmitter(6, {
		Texture = star, Color = ColorSequence.new(rgb(150, 235, 255), rgb(90, 160, 255)), LightEmission = 0.8, Size = sequence(1.3, 0),
		Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8, 20), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 14, 0),
	})
	blast = makeEmitter(4, {
		Texture = fire, Color = ColorSequence.new(rgb(255, 230, 140), rgb(255, 110, 40)), LightEmission = 0.8, Size = sequence(2.5, 6.5), Transparency = sequence(0, 0.2, 1),
		Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(5, 14), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
	})
	makeLabels()
	folder.Parent = workspace
end

function Effects.muzzle(positions: { Vector3 })
	for _, p in positions do
		emit(muzzle, p, 1)
	end
end

function Effects.spark(p: Vector3, amount: number?)
	emit(spark, p, amount or 3)
end

function Effects.kill(p: Vector3, big: boolean?)
	emit(goo, p, if big then 60 else 9)
	emit(puff, p, if big then 14 else 2)
	if big then
		emit(blast, p, 16)
		emit(stars, p, 40)
	end
end

function Effects.crate(p: Vector3)
	emit(chips, p, 22)
	emit(stars, p, 16)
	emit(puff, p, 5)
end

function Effects.crash(p: Vector3)
	emit(chips, p, 14)
	emit(puff, p, 6)
end

function Effects.join(p: Vector3)
	emit(stars, p, 24)
end

function Effects.bump(amount: number)
	Effects.shake = math.min(1.4, math.max(Effects.shake, amount))
end

function Effects.update(dt: number)
	Effects.shake = math.max(0, Effects.shake - dt * 2.6)
	for _, l in labels do
		if l.time < 1 then
			l.time += dt * 1.1
			local t = l.time
			if t >= 1 then
				l.gui.Enabled = false
			else
				local pop = if t < 0.15 then 0.5 + t / 0.15 * 0.7 elseif t < 0.25 then 1.2 - (t - 0.15) * 2 else 1
				l.gui.Size = UDim2.fromScale(9 * pop * l.big, 3 * pop * l.big)
				l.spot.Position = l.from + V(0, t * 4, 0)
				local fade = math.clamp((t - 0.65) / 0.35, 0, 1)
				l.text.TextTransparency, l.stroke.Transparency = fade, fade
			end
		end
	end
end

function Effects.clear()
	for i = 1, shown do
		tracers[i].CFrame = HIDDEN
	end
	shown = 0
	for _, l in labels do
		l.time = 9
		l.gui.Enabled = false
	end
end

return Effects
