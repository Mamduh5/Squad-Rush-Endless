--!strict
-- Pooled tracers, sparks, bursts, flying coins, danger zones, floating numbers and shake.
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local Effects = {}
local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local HIDDEN = C(0, -400, 0)

local folder = Instance.new("Folder")
folder.Name = "Effects"
Effects.root = folder
Effects.shake = 0

------------------------------------------------------------------ tracers
local TRACERS = 130
local tracers: { BasePart }, frames: { CFrame } = {}, {}
local shown = 0
-- size and colour of a shot; muzzle: size and colour of the flash; hit: sparks per hit, their speed;
-- throw: how a kill is flung (sideways, up, back).
local STYLE: { [string]: any } = {
	rifle = { size = V(0.42, 0.42, 4.2), color = rgb(255, 116, 10), flash = 2.6, tint = rgb(255, 140, 30), hits = 3, speed = 16, throw = V(6, 22, 12) },
	shotgun = { size = V(0.62, 0.62, 2.1), color = rgb(255, 92, 60), flash = 4.2, tint = rgb(255, 140, 60), hits = 4, speed = 24, throw = V(12, 24, 26) },
	machinegun = { size = V(0.38, 0.38, 3.4), color = rgb(255, 150, 0), flash = 2.4, tint = rgb(255, 160, 30), hits = 2, speed = 13, throw = V(6, 19, 9), shells = true },
	sniper = { size = V(0.34, 0.34, 18), color = rgb(20, 130, 255), flash = 3.6, tint = rgb(90, 190, 255), hits = 9, speed = 30, throw = V(4, 18, 34) },
	rocket = { size = V(0.8, 0.8, 1.9), color = rgb(240, 74, 48), flash = 3, tint = rgb(255, 170, 90), hits = 0, speed = 10, throw = V(16, 30, 9), smoke = true },
}
local style = STYLE.rifle
local sinceSmoke, sinceShell = 0, 0
local power = 1

function Effects.setWeapon(name: string)
	style = STYLE[name]
	power = 1
	Effects.dress()
end

-- Power crates make every shot of the stage visibly fatter and brighter.
function Effects.setPower(boost: number)
	power = math.min(1.9, boost)
	Effects.dress()
end

function Effects.throw(): Vector3
	return style.throw
end

-- front: how far before the squad's centre the first rank stands. Shots appear there.
function Effects.drawBullets(bullets: { any }, back: number, sway: number, front: number)
	local puffs = style.smoke and os.clock() - sinceSmoke > 0.022
	if puffs then
		sinceSmoke = os.clock()
	end
	local n = 0
	for _, b in bullets do
		if b.z - back < front then
			continue
		end
		n += 1
		frames[n] = CFrame.lookAlong(V(b.x - b.vx * sway, 1.75, -(b.z - back)), V(b.vx, 0, -150))
		if puffs then
			Effects.smoke(frames[n].Position)
		end
		if n >= TRACERS then
			break
		end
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

-- Defeated wind-ups burst into red plastic and brass springs, never into anything alive.
local SPRINGS = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 84, 66)), ColorSequenceKeypoint.new(0.5, rgb(255, 204, 64)), ColorSequenceKeypoint.new(1, rgb(200, 206, 220)) })
local brass: Emitter, trail: Emitter, muzzle: Emitter, spark: Emitter, puff: Emitter, goo: Emitter, chips: Emitter, stars: Emitter, blast: Emitter, rubble: Emitter, paper: Emitter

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

------------------------------------------------------------- danger zones
-- The Brute's warning: a red strip on the road that fills until the blow lands, then
-- building bricks burst out of the same strip. What is painted is exactly what hits.
local strips: { any } = {}
local rocks: { any } = {}
local danger: any = nil
local rings: { any } = {}
local nextRing = 1

local function flat(color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Color, p.Material, p.CFrame, p.Size = color, material, HIDDEN, Vector3.one
	p.Parent = folder
	return p
end

local BRICKS = { rgb(238, 66, 60), rgb(255, 206, 52), rgb(58, 146, 246), rgb(98, 200, 84), rgb(240, 196, 132) }
local function makeDanger()
	for i = 1, 2 do
		strips[i] = { back = flat(rgb(255, 60, 50), Enum.Material.Neon), fill = flat(rgb(255, 40, 30), Enum.Material.Neon), left = flat(rgb(255, 235, 120), Enum.Material.Neon), right = flat(rgb(255, 235, 120), Enum.Material.Neon) }
		strips[i].back.Name = "Danger"
		strips[i].back.Transparency, strips[i].fill.Transparency = 0.72, 0.35
	end
	for i = 1, 14 do
		rocks[i] = { part = flat(BRICKS[i % #BRICKS + 1], Enum.Material.SmoothPlastic), time = 9 }
	end
end

-- The other bosses' attacks. Each place counts its own time down and fills up; when it is full it
-- is hit. Round for a shell, a lane for a mallet blow, a band across the road for the wheel.
local zones: { any } = {}
local shells: { any } = {}
local craters: { any } = {}
local bolts: { any } = {}
local wheels: { any } = {}
local nextShell, nextCrater, nextWheel = 1, 1, 1
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local WHEEL = 3.5 -- its radius

local function disc(color: Color3): Part
	local p = flat(color, Enum.Material.SmoothPlastic)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function makeZones()
	local toys = game.ReplicatedStorage:WaitForChild("Toy")
	local function toy(name: string, scale: number): MeshPart
		local p = toys:WaitForChild(name):Clone()
		p.Size *= scale
		p.CastShadow, p.CFrame, p.Parent = false, HIDDEN, folder
		return p
	end
	for i = 1, 7 do
		local z = { time = 9, seconds = 0, after = 0, edge = disc(rgb(255, 235, 120)), back = disc(rgb(176, 26, 34)), fill = disc(rgb(255, 72, 40)), box = flat(rgb(255, 60, 50), Enum.Material.Neon), full = flat(rgb(255, 44, 30), Enum.Material.Neon), left = flat(rgb(255, 235, 120), Enum.Material.Neon), right = flat(rgb(255, 235, 120), Enum.Material.Neon) }
		z.fill.Material, z.box.Transparency, z.full.Transparency = Enum.Material.Neon, 0.7, 0.4
		zones[i] = z
	end
	for i = 1, 5 do
		shells[i] = { part = toy("Shell", 2.1), time = 9 }
		craters[i] = { part = disc(rgb(58, 44, 46)), rim = disc(rgb(255, 150, 50)), time = 9 }
	end
	for i = 1, 2 do
		wheels[i] = { part = toy("Cog", WHEEL), time = 9 }
	end
	for i = 1, 20 do
		bolts[i] = { part = flat(rgb(150, 236, 255), Enum.Material.Neon), time = 9 }
	end
end

local function hideZone(z: any)
	z.time, z.seconds, z.after, z.red = 9, 0, 0, nil
	for _, key in { "edge", "back", "fill", "box", "full", "left", "right" } do
		z[key].CFrame = HIDDEN
		if z[key].Name == "Danger" then
			z[key].Name = "Part"
		end
	end
end

-- e: the simulation's event. at: how far ahead of the squad's centre its first rank stands.
function Effects.zone(e: any, squadZ: number, at: number, muzzle: Vector3?)
	local z = nil
	for _, one in zones do
		if one.time >= one.seconds + one.after then
			z = one
			break
		end
	end
	if not z then
		return
	end
	hideZone(z)
	z.time, z.seconds, z.x, z.half, z.lane, z.from, z.to = 0, e.time, e.x, e.half, e.lane, e.from, e.to
	if e.lane then
		z.near, z.far = squadZ - 9, e.z - 4
	elseif e.from then
		z.after = Rules.STRIKES.roll -- red until the wheel has passed
		z.near, z.far = squadZ - 5, squadZ + at + 7
		local w = wheels[nextWheel]
		nextWheel = nextWheel % #wheels + 1
		w.time, w.wait, w.from, w.to, w.z, w.side = 0, e.time, e.from, e.to, squadZ + at * 0.6, if e.from < e.to then 1 else -1
	else
		z.middle = squadZ + at + 1.4 -- its front half shows ahead of the first rank
		z.near, z.far = z.middle - e.half, z.middle + e.half
		if muzzle then
			local s = shells[nextShell]
			nextShell = nextShell % #shells + 1
			s.from, s.to, s.time, s.seconds = muzzle, V(e.x, 0.6, -z.middle), 0, e.time
			emit(blast, muzzle, 6)
			emit(puff, muzzle, 10)
		end
	end
	local main = if e.lane or e.from then z.box else z.back
	main.Name = "Danger"
	main:SetAttribute("Seconds", e.time) -- read by the automatic player, which only knows what is drawn
	main:SetAttribute("Since", os.clock())
end

function Effects.land(e: any, squadZ: number, at: number)
	if e.wheel then
		emit(chips, V(e.x, 1.5, -(squadZ + 1)), 14)
		emit(puff, V(e.x, 1, -(squadZ + 1)), 8)
	elseif e.lane then
		-- The blow runs down the lane as sparks.
		local n, length = 10, e.z - 4 - (squadZ - 7)
		local first = nil
		for i, b in bolts do
			if b.time >= 0.42 then
				first = first or i
			end
		end
		local start = if first and first > 10 then 11 else 1
		for i = 0, n - 1 do
			local b = bolts[start + i]
			b.time, b.x, b.half, b.z0, b.z1 = 0, e.x, e.half, e.z - 4 - length * i / n, e.z - 4 - length * (i + 1) / n
		end
		for k = 0, 3 do
			emit(stars, V(e.x + (math.random() * 2 - 1) * e.half, 0.8, -(squadZ - 2 + length * k / 4)), 9)
		end
	else
		local p = V(e.x, 0.5, -(squadZ + at + 1.4))
		local c = craters[nextCrater]
		nextCrater = nextCrater % #craters + 1
		c.at, c.half, c.time = p, e.half, 0
		Effects.blast(p, e.half + 1, true)
		emit(blast, p + V(0, 2, 0), 16)
		emit(chips, p, 16)
	end
end

-- While one lane is still to be hit, the lanes after it only show their yellow edges. Otherwise
-- the whole road would be red, with the safe place among it.
local function held(z: any): boolean
	for _, o in zones do
		if o ~= z and (o.lane or o.from) and o.time < o.seconds + o.after and o.seconds - o.time < z.seconds - z.time - 0.2 then
			return true
		end
	end
	return false
end

local function drawZones(dt: number)
	for _, z in zones do
		if z.time < z.seconds + z.after then
			z.time += dt
			local k = math.min(1, z.time / z.seconds)
			if z.time >= z.seconds + z.after then
				hideZone(z)
			elseif z.lane or z.from then
				local length, middle, width = z.far - z.near, -(z.far + z.near) / 2, z.half * 2
				z.red = z.red or (if held(z) then nil else z.time - dt)
				k = if z.red then math.clamp((z.time - z.red) / math.max(0.05, z.seconds - z.red), 0, 1) else 0
				local blink = if k > 0.7 and k < 1 then math.floor(z.time * 16) % 2 * 0.25 else 0
				z.box.Size, z.box.CFrame = V(width, 0.05, length), if z.red then C(z.x, 0.07, middle) else HIDDEN
				z.full.Transparency = 0.45 - blink
				if not z.red then
					z.full.CFrame = HIDDEN
				elseif z.lane then
					z.full.Size, z.full.CFrame = V(width, 0.05, math.max(0.1, length * k)), C(z.x, 0.1, -(z.far - length * k / 2))
				else -- fills from the side the wheel comes from
					local side = if z.from < z.to then 1 else -1
					z.full.Size, z.full.CFrame = V(math.max(0.1, width * k), 0.05, length), C(z.from + side * width * k / 2, 0.1, middle)
				end
				z.left.Size, z.right.Size = V(0.35, 0.06, length), V(0.35, 0.06, length)
				z.left.CFrame, z.right.CFrame = C(z.x - z.half, 0.12, middle), C(z.x + z.half, 0.12, middle)
			else
				local wide, pulse = z.half * 2, 1 + math.sin(z.time * 20) * 0.03
				z.edge.Size, z.edge.CFrame = V(0.06, wide * pulse + 0.9, wide * pulse + 0.9), C(z.x, 0.08, -z.middle) * FLAT
				z.back.Size, z.back.CFrame = V(0.06, wide, wide), C(z.x, 0.12, -z.middle) * FLAT
				z.fill.Size, z.fill.CFrame = V(0.06, math.max(0.1, wide * k), math.max(0.1, wide * k)), C(z.x, 0.16, -z.middle) * FLAT
			end
		end
	end
	for _, s in shells do
		if s.time < 1 then
			local before = s.last or s.from
			s.time += dt / s.seconds
			if s.time >= 1 then
				s.part.CFrame, s.last = HIDDEN, nil
			else
				-- Up out of the picture, then straight down onto its circle.
				local t = s.time
				local flat = math.clamp((t - 0.05) / 0.7, 0, 1)
				local p = V(s.from.X + (s.to.X - s.from.X) * flat, if t < 0.5 then s.from.Y + 70 * (1 - (1 - t * 2) ^ 2) else s.to.Y + (s.from.Y + 70) * (1 - (t * 2 - 1) ^ 1.6), s.from.Z + (s.to.Z - s.from.Z) * flat)
				if (p - before).Magnitude > 0.01 then
					s.part.CFrame = CFrame.lookAt(p, p + (p - before), V(1, 0, 0)) * CFrame.Angles(0, 0, t * 9)
				end
				s.last = p
				if t < 0.35 or t > 0.6 then
					emit(trail, p, 1)
				end
			end
		end
	end
	for _, c in craters do
		if c.time < 1.7 then
			c.time += dt
			if c.time >= 1.7 then
				c.part.CFrame, c.rim.CFrame = HIDDEN, HIDDEN
			else
				local fade = math.clamp((c.time - 1) / 0.7, 0, 1)
				local wide = c.half * 1.9
				c.part.Size, c.part.CFrame, c.part.Transparency = V(0.05, wide, wide), C(c.at.X, 0.06, c.at.Z) * FLAT, 0.15 + 0.85 * fade
				c.rim.Size, c.rim.CFrame, c.rim.Transparency = V(0.05, wide + 0.7, wide + 0.7), C(c.at.X, 0.04, c.at.Z) * FLAT, math.clamp(c.time * 1.4, 0, 1)
			end
		end
	end
	for i, b in bolts do
		if b.time < 0.42 then
			b.time += dt
			if b.time >= 0.42 then
				b.part.CFrame = HIDDEN
			else
				-- A new zigzag every frame.
				local wave = math.floor(b.time * 26)
				local a = b.x + (if (i + wave) % 2 == 0 then 1 else -1) * b.half * (0.35 + 0.5 * math.random())
				local c = b.x - (if (i + wave) % 2 == 0 then 1 else -1) * b.half * (0.35 + 0.5 * math.random())
				local p, q = V(a, 0.9 + math.random(), -b.z0), V(c, 0.9 + math.random(), -b.z1)
				local thick = 0.75 * (1 - b.time / 0.5)
				b.part.Size, b.part.CFrame = V(thick, thick, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q)
			end
		end
	end
	for _, w in wheels do
		if w.time < 9 then
			w.time += dt
			local roll, turn = (w.time - w.wait) / 0.8, 0
			local x, y, tip = w.from - w.side * 2, WHEEL, 0
			if roll < 0 then
				-- It drops in at the edge of the road and spins on the spot until it goes.
				local come = math.min(1, w.time / 0.35)
				y = WHEEL + (1 - come) ^ 2 * 24
				turn = w.time * w.time * 14
				if come >= 1 and math.random() < dt * 30 then
					emit(spark, V(x, 0.4, -w.z), 3)
				end
			elseif roll < 1 then
				x = w.from - w.side * 2 + (w.to - w.from + w.side * 2) * roll
				turn = (x - w.from) / WHEEL * w.side + w.wait * w.wait * 14
				if math.random() < dt * 40 then
					emit(puff, V(x - w.side * 2, 0.4, -w.z), 1)
				end
			else
				-- At the end it falls over flat and sinks away.
				local k = (roll - 1) * 0.8
				x, tip = w.to, math.min(1, k * 3.4) ^ 2
				y = WHEEL * (1 - tip) + 0.6 - math.max(0, k - 0.5) * 6
				turn = (w.to - w.from) / WHEEL * w.side + w.wait * w.wait * 14
				if k > 0.8 then
					w.time = 9
				end
			end
			w.part.CFrame = if w.time >= 9 then HIDDEN else C(x, y, -w.z) * CFrame.Angles(-tip * math.pi / 2, 0, 0) * CFrame.Angles(0, 0, -turn * w.side)
		end
	end
end

local function clearDanger()
	danger = nil
	for _, s in strips do
		s.back.CFrame, s.fill.CFrame, s.left.CFrame, s.right.CFrame = HIDDEN, HIDDEN, HIDDEN, HIDDEN
	end
end

-- Nothing more is announced once the fight is decided.
function Effects.calm()
	clearDanger()
	for _, z in zones do
		hideZone(z)
	end
	for _, s in shells do
		s.time, s.last, s.part.CFrame = 9, nil, HIDDEN
	end
	for _, w in wheels do
		w.time, w.part.CFrame = 9, HIDDEN
	end
end

function Effects.warn(lanes: { number }, half: number, seconds: number, bossZ: number, squadZ: number)
	danger = { lanes = lanes, half = half, seconds = seconds, time = 0, near = squadZ - 9, far = bossZ - 4 }
end

function Effects.slam(lanes: { number }, half: number, bossZ: number, squadZ: number)
	clearDanger()
	local per = math.floor(#rocks / #lanes)
	for l, lane in lanes do
		for i = 1, per do
			local r = rocks[(l - 1) * per + i]
			local along = (i - 0.5) / per
			local z = bossZ - 6 + (squadZ - 4 - bossZ + 6) * along
			local size = 1.6 + math.random() * 1.8
			r.part.Size = V(size, size, size)
			r.at = C(lane + (math.random() * 2 - 1) * (half - 1), 0, -z) * CFrame.Angles(math.random() - 0.5, math.random() * 6, math.random() - 0.5)
			r.time, r.size = -along * 0.12, size
		end
	end
end

local function drawDanger(dt: number)
	if danger then
		danger.time += dt
		local k = math.min(1, danger.time / danger.seconds)
		local length, middle = danger.far - danger.near, -(danger.far + danger.near) / 2
		local blink = if k > 0.7 then math.floor(danger.time * 16) % 2 * 0.25 else 0
		for i, lane in danger.lanes do
			local s, width = strips[i], danger.half * 2
			s.back.Size, s.back.CFrame = V(width, 0.05, length), C(lane, 0.07, middle)
			s.fill.Size, s.fill.CFrame = V(width, 0.05, math.max(0.1, length * k)), C(lane, 0.1, -(danger.far - length * k / 2))
			s.fill.Transparency = 0.45 - blink
			s.left.Size, s.right.Size = V(0.35, 0.06, length), V(0.35, 0.06, length)
			s.left.CFrame, s.right.CFrame = C(lane - danger.half, 0.12, middle), C(lane + danger.half, 0.12, middle)
		end
	end
	for _, r in rocks do
		if r.time < 0.9 then
			local before = r.time
			r.time += dt
			if r.time >= 0.9 then
				r.part.CFrame = HIDDEN
			elseif r.time > 0 then
				if before <= 0 then
					emit(rubble, r.at.Position + V(0, 1, 0), 5)
				end
				local up = if r.time < 0.1 then r.time / 0.1 elseif r.time > 0.55 then 1 - (r.time - 0.55) / 0.35 else 1
				r.part.CFrame = r.at + V(0, (up - 1) * r.size * 1.6 + 0.3, 0)
			end
		end
	end
end

------------------------------------------------------------------- coins
-- Coins hop out of a defeated enemy and fly to the squad.
local coins: { any } = {}
local nextCoin = 1

local lastCoin = 0
function Effects.coin(from: Vector3, always: boolean?)
	if not always and os.clock() - lastCoin < 0.13 then
		return -- a few flying coins tell the story; the counter has the true sum
	end
	lastCoin = os.clock()
	local c = coins[nextCoin]
	nextCoin = nextCoin % #coins + 1
	c.from, c.time, c.side = from, 0, math.random() * 4 - 2
end

local function drawCoins(dt: number, squad: Vector3)
	for i, c in coins do
		if c.time < 0.75 then
			c.time += dt
			local t = c.time
			if t >= 0.75 then
				c.part.CFrame = HIDDEN
				if Effects.onCoin then
					Effects.onCoin()
				end
			else
				local hop = c.from + V(c.side * math.min(t, 0.4) * 2, math.sin(math.min(1, t / 0.45) * math.pi) * 3.4, 0)
				local pull = math.clamp((t - 0.35) / 0.4, 0, 1) ^ 2
				c.part.CFrame = C(hop:Lerp(squad + V(0, 3, 0), pull)) * CFrame.Angles(0, t * 11 + i, 0)
			end
		end
	end
end

------------------------------------------------------------------ public
Effects.onCoin = nil :: (() -> ())?
function Effects.init()
	host = Instance.new("Part")
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency = true, false, false, false, 1
	host.Size, host.Position = Vector3.one, V(0, -60, 0)
	host.Parent = folder
	for i = 1, TRACERS do
		local t = Instance.new("Part")
		t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false
		t.Material = Enum.Material.Neon
		t.Size, t.Color, t.CFrame = STYLE.rifle.size, STYLE.rifle.color, HIDDEN
		t.Parent = folder
		tracers[i] = t
	end
	local star, smoke = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
	local fire, square = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/SquareParticle.png"
	trail = makeEmitter(12, {
		Texture = smoke, Color = ColorSequence.new(rgb(255, 214, 150), rgb(240, 240, 236)), Size = sequence(0.7, 1.7), Transparency = sequence(0.25, 1),
		Lifetime = NumberRange.new(0.28, 0.42), Speed = NumberRange.new(0, 1), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
	})
	brass = makeEmitter(4, {
		Texture = square, Color = ColorSequence.new(rgb(255, 214, 90), rgb(214, 150, 50)), Size = sequence(0.3, 0.26, 0),
		Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(9, 14), SpreadAngle = Vector2.new(35, 35), Acceleration = V(0, -46, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-600, 600),
	})
	muzzle = makeEmitter(10, {
		Texture = star, Color = ColorSequence.new(rgb(255, 240, 170), rgb(255, 170, 60)), LightEmission = 1, Size = sequence(1.7, 0.2),
		Lifetime = NumberRange.new(0.05, 0.08), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
	})
	spark = makeEmitter(14, {
		Texture = star, Color = ColorSequence.new(rgb(255, 250, 200), rgb(255, 180, 60)), LightEmission = 0.9, Size = sequence(0.75, 0),
		Lifetime = NumberRange.new(0.12, 0.26), Speed = NumberRange.new(9, 20), SpreadAngle = Vector2.new(180, 180), Drag = 5,
	})
	goo = makeEmitter(10, {
		Texture = "rbxasset://textures/particles/SquareParticle.png", Color = SPRINGS, Size = sequence(0.95, 0.8, 0),
		Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(9, 19), SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, -50, 0),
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
	rubble = makeEmitter(8, {
		Texture = square, Color = ColorSequence.new(rgb(255, 236, 190), rgb(222, 168, 104)), Size = sequence(0.7, 0.5, 0),
		Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, -60, 0),
		Rotation = NumberRange.new(0, 360), LightInfluence = 0.7,
	})
	paper = makeEmitter(3, {
		Texture = square, Color = ColorSequence.new(rgb(96, 184, 255)), Size = sequence(0.7, 0.6, 0), Transparency = sequence(0, 0.2, 1),
		Lifetime = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(12, 26), SpreadAngle = Vector2.new(80, 80), Acceleration = V(0, -40, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-500, 500),
	})
	stars = makeEmitter(6, {
		Texture = star, Color = ColorSequence.new(rgb(150, 235, 255), rgb(90, 160, 255)), LightEmission = 0.8, Size = sequence(1.3, 0),
		Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8, 20), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 14, 0),
	})
	blast = makeEmitter(4, {
		Texture = fire, Color = ColorSequence.new(rgb(255, 230, 140), rgb(255, 110, 40)), LightEmission = 0.8, Size = sequence(2.5, 6.5), Transparency = sequence(0, 0.2, 1),
		Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(5, 14), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
	})
	Effects.dress()
	makeLabels()
	makeDanger()
	makeZones()
	for i = 1, 8 do
		local ring = flat(rgb(255, 140, 56), Enum.Material.Neon)
		ring.Shape = Enum.PartType.Cylinder
		rings[i] = { part = ring, time = 9 }
	end
	for i = 1, 20 do
		local c = game.ReplicatedStorage:WaitForChild("Toy"):WaitForChild("Coin"):Clone()
		c.Size *= 0.8
		c.CastShadow, c.CFrame = false, HIDDEN
		c.Parent = folder
		coins[i] = { part = c, time = 9 }
	end
	folder.Parent = workspace
end

-- Gives the pooled shots, flashes and sparks the look of the weapon in use.
function Effects.dress()
	local fat = 1 + (power - 1) * 0.8
	for _, t in tracers do
		t.Size, t.Color = V(style.size.X * fat, style.size.Y * fat, style.size.Z), style.color:Lerp(rgb(255, 40, 20), math.min(0.6, (power - 1) * 1.2))
	end
	for _, e in muzzle.emitters do
		e.Size, e.Color = sequence(style.flash * fat, 0.2), ColorSequence.new(rgb(255, 250, 220), style.tint)
	end
	for _, e in spark.emitters do
		e.Speed, e.Color = NumberRange.new(style.speed * 0.5, style.speed), ColorSequence.new(rgb(255, 252, 226), style.color)
	end
end

function Effects.muzzle(positions: { Vector3 })
	for _, p in positions do
		emit(muzzle, p, 1)
	end
	if style.shells and positions[1] and os.clock() - sinceShell > 0.07 then
		sinceShell = os.clock()
		emit(brass, positions[1] + V(0.4, 0.3, 1), 1)
	end
end

-- amount: 1 is an ordinary hit of the current weapon
function Effects.spark(p: Vector3, amount: number?)
	local count = math.ceil(style.hits * (amount or 1))
	if count > 0 then
		emit(spark, p, count)
	end
end

function Effects.smoke(p: Vector3)
	emit(trail, p, 1)
end

-- A round burst. The ring on the ground is exactly the area that was hit.
function Effects.blast(p: Vector3, radius: number, big: boolean?)
	local r = rings[nextRing]
	nextRing = nextRing % #rings + 1
	r.at, r.radius, r.time = p, radius, 0
	r.part.Color = if big then rgb(255, 206, 70) else rgb(255, 140, 56)
	emit(blast, p + V(0, 0.6, 0), if big then 14 else 7)
	emit(puff, p + V(0, 0.4, 0), if big then 8 else 4)
	emit(rubble, p, if big then 14 else 6)
end
local function drawRings(dt: number)
	for _, r in rings do
		if r.time < 0.3 then
			r.time += dt
			if r.time >= 0.3 then
				r.part.CFrame = HIDDEN
			else
				local k = 1 - (1 - r.time / 0.3) ^ 2
				local width = r.radius * 2 * (0.35 + 0.65 * k)
				r.part.Size = V(0.05, width, width)
				r.part.CFrame = C(r.at.X, 0.16, r.at.Z) * CFrame.Angles(0, 0, math.pi / 2)
				r.part.Transparency = 0.3 + 0.7 * k
			end
		end
	end
end

-- A flat ring on the ground: something heavy happened here.
function Effects.ring(p: Vector3, radius: number, color: Color3)
	local r = rings[nextRing]
	nextRing = nextRing % #rings + 1
	r.at, r.radius, r.time = p, radius, 0
	r.part.Color = color
end

function Effects.kill(p: Vector3, big: boolean?)
	emit(goo, p, if big then 60 else 11)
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

-- A gate bursts into paper confetti of its colour.
function Effects.confetti(p: Vector3, color: Color3)
	for _, e in paper.emitters do
		e.Color = ColorSequence.new(color, color:Lerp(rgb(255, 255, 255), 0.6))
	end
	for x = -3, 3, 3 do
		emit(paper, p + V(x, 0, 0), 9)
	end
end

function Effects.crash(p: Vector3)
	emit(chips, p, 14)
	emit(puff, p, 6)
end

-- The tank's big arcing shell. The simulation reports the hit; this is only the flight.
local shell: any = nil
function Effects.shell(from: Vector3, to: Vector3, seconds: number)
	if not shell then
		shell = { part = flat(rgb(255, 142, 40), Enum.Material.SmoothPlastic) }
		shell.part.Shape, shell.part.Size = Enum.PartType.Ball, V(1.9, 1.9, 1.9)
	end
	shell.from, shell.to, shell.time, shell.seconds = from, to, 0, seconds
	emit(blast, from, 5)
	emit(puff, from, 9)
	Effects.ring(V(from.X, 0, from.Z + 3), 5, rgb(255, 236, 200))
end
local function drawShell(dt: number)
	if shell and shell.time < 1 then
		shell.time += dt / shell.seconds
		local t = shell.time
		shell.part.CFrame = if t >= 1 then HIDDEN else C(shell.from:Lerp(shell.to, t) + V(0, math.sin(t * math.pi) * 5, 0))
	end
end

function Effects.join(p: Vector3, amount: number?)
	emit(stars, p, amount or 24)
end

function Effects.bump(amount: number)
	Effects.shake = math.min(1.4, math.max(Effects.shake, amount))
end

function Effects.update(dt: number, squad: Vector3)
	drawDanger(dt)
	drawZones(dt)
	drawShell(dt)
	drawRings(dt)
	drawCoins(dt, squad)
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
	Effects.calm()
	for _, c in craters do
		c.time, c.part.CFrame, c.rim.CFrame = 9, HIDDEN, HIDDEN
	end
	for _, b in bolts do
		b.time, b.part.CFrame = 9, HIDDEN
	end
	for _, r in rocks do
		r.time, r.part.CFrame = 9, HIDDEN
	end
	for _, c in coins do
		c.time, c.part.CFrame = 9, HIDDEN
	end
	for _, r in rings do
		r.time, r.part.CFrame = 9, HIDDEN
	end
	if shell then
		shell.time, shell.part.CFrame = 9, HIDDEN
	end
	for _, l in labels do
		l.time = 9
		l.gui.Enabled = false
	end
end

return Effects
