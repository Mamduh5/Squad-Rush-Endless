--!strict
-- Draws squads and enemies with pooled, procedurally animated models.
-- The logical army can be any size; at most Rules.MAX_VISIBLE soldiers are drawn.
local Rules = require(game.ReplicatedStorage.Shared.Rules)

local Units = {}
local Assets = game.ReplicatedStorage.Assets
local HIDDEN = CFrame.new(0, -400, 0)
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.fromRGB(255, 255, 255)
local UPRIGHT = A(0, 0, math.pi / 2)

local folder = Instance.new("Folder")
folder.Name = "Units"
Units.root = folder

local KINDS: { [string]: any } = {
	rifle = { "SoldierRifle", "SoldierLegL", "SoldierLegR" },
	shotgun = { "SoldierShotgun", "SoldierLegL", "SoldierLegR" },
	machinegun = { "SoldierMachineGun", "SoldierLegL", "SoldierLegR" },
	enemy = { "EnemyBody", "EnemyLegL", "EnemyLegR", "EnemyArmL", "EnemyArmR" },
	boss = { "BossBody", "BossLegL", "BossLegR", "BossArmL", "BossArmR" },
}
local ROLES = { "body", "legL", "legR", "armL", "armR" }
local SOLDIER = { legL = V(-0.29, 1.1, 0), legR = V(0.29, 1.1, 0) }
local PIVOTS: { [string]: any } = {
	rifle = SOLDIER, shotgun = SOLDIER, machinegun = SOLDIER,
	enemy = { legL = V(-0.3, 1.1, 0), legR = V(0.3, 1.1, 0), armL = V(-0.82, 1.98, 0.1), armR = V(0.82, 1.98, 0.1) },
	boss = { legL = V(-0.44, 1.14, 0), legR = V(0.44, 1.14, 0), armL = V(-1.14, 2.14, 0), armR = V(1.14, 2.14, 0) },
}
Units.SCALE = { enemy = 1.06, boss = 3.1 }

local pools: { [string]: { any } } = {}
local parts: { BasePart }, frames: { CFrame } = {}, {}
Units.made = 0

local function newRig(kind: string): any
	local scale = Units.SCALE[kind] or 1
	local rig: any = { kind = kind, pieces = {}, scale = scale, flash = 0 }
	for i, name in KINDS[kind] do
		local p = Assets[name]:Clone()
		local rest: CFrame = p:GetAttribute("Rest")
		local role = ROLES[i]
		local pivot = (PIVOTS[kind][role] or Vector3.zero) * scale
		p.Size *= scale
		p.CastShadow = kind == "boss"
		p.CFrame = HIDDEN
		p.Parent = folder
		rig.pieces[i] = { part = p, role = role, pivot = C(pivot), rest = C(-pivot) * (rest.Rotation + rest.Position * scale) }
	end
	rig.body = rig.pieces[1].part
	if kind ~= "boss" then
		-- A soft disc instead of a real shadow: a crowd of real ones halves the frame rate.
		local disc = Instance.new("Part")
		disc.Name = "Shadow"
		disc.Shape = Enum.PartType.Cylinder
		disc.Size = V(0.04, 1.9, 1.9)
		disc.Color, disc.Transparency, disc.Material = Color3.fromRGB(18, 22, 40), 0.62, Enum.Material.SmoothPlastic
		disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
		disc.CFrame = HIDDEN
		disc.Parent = folder
		table.insert(rig.pieces, { part = disc, role = "shadow", lift = 0.04 + Units.made % 8 * 0.006 })
	end
	Units.made += 1
	return rig
end

function Units.take(kind: string): any
	local pool = pools[kind]
	local rig = pool and table.remove(pool)
	return rig or newRig(kind)
end

-- Build the pools a few models per frame, so the first stage does not stutter.
function Units.warm()
	for _, want in { { "rifle", Rules.MAX_VISIBLE }, { "enemy", Rules.MAX_ENEMIES }, { "boss", 1 } } do
		local kind = want[1]
		for i = 1, want[2] do
			Units.give(newRig(kind))
			if i % 3 == 0 then
				task.wait()
			end
		end
	end
end

function Units.give(rig: any)
	if rig.flash > 0 then
		rig.flash = 0
		rig.body.UsePartColor = false
	end
	for _, piece in rig.pieces do
		table.insert(parts, piece.part)
		table.insert(frames, HIDDEN)
	end
	local pool = pools[rig.kind]
	if not pool then
		pool = {}
		pools[rig.kind] = pool
	end
	table.insert(pool, rig)
end

-- swing: leg angle, bob: body height, tilt: extra body rotation, reach: arm sway, lift: both arms up
local function pose(rig: any, root: CFrame, swing: number, bob: number, tilt: CFrame, reach: number, lift: number?)
	local n = #parts
	local up = lift or 0
	for i, piece in rig.pieces do
		local role = piece.role
		local cf
		if role == "body" then
			cf = root * C(0, bob, 0) * tilt * piece.rest
		elseif role == "legL" then
			cf = root * piece.pivot * A(swing, 0, 0) * piece.rest
		elseif role == "legR" then
			cf = root * piece.pivot * A(-swing, 0, 0) * piece.rest
		elseif role == "shadow" then
			local at = root.Position
			cf = if at.Y < -1.2 then HIDDEN else C(at.X, piece.lift, at.Z) * UPRIGHT
		elseif role == "armL" then
			cf = root * C(0, bob, 0) * tilt * piece.pivot * A(up + reach, 0, 0) * piece.rest
		else
			cf = root * C(0, bob, 0) * tilt * piece.pivot * A(up - reach, 0, 0) * piece.rest
		end
		parts[n + i] = piece.part
		frames[n + i] = cf
	end
end

local function flash(rig: any, duration: number)
	if rig.flash <= 0 then
		rig.body.Color = WHITE
		rig.body.UsePartColor = true
	end
	rig.flash = duration
end
Units.flash = flash

local function cool(rig: any, dt: number)
	if rig.flash > 0 then
		rig.flash -= dt
		if rig.flash <= 0 then
			rig.body.UsePartColor = false
		end
	end
end

------------------------------------------------------------------------ squad
local squad: { any } = {}
local weapon = "rifle"
local falling: { any } = {}
local MAX_FALLING = 26
Units.squad = squad

local function slot(i: number): (number, number)
	-- A sunflower spiral packs any count evenly, and joining or leaving moves nobody else.
	local r = 0.72 * math.sqrt(i - 0.5)
	local a = i * 2.399963
	return r * math.cos(a), r * math.sin(a)
end

local function fall(rig: any, root: CFrame, push: Vector3, heavy: boolean?)
	if #falling >= MAX_FALLING then
		Units.give(table.remove(falling, 1).rig)
	end
	table.insert(falling, { rig = rig, root = root, velocity = push, time = 0, spin = math.random() * 2 - 1, heavy = heavy })
end

function Units.setWeapon(name: string)
	if name ~= weapon then
		weapon = name
		local count = #squad
		Units.clearSquad()
		Units.setCount(count, true)
	end
end

function Units.clearSquad()
	for _, s in squad do
		Units.give(s.rig)
	end
	table.clear(squad)
end

function Units.setCount(army: number, instant: boolean?)
	local want = math.min(army, Rules.MAX_VISIBLE)
	while #squad < want do
		local i = #squad + 1
		local x, z = slot(i)
		table.insert(squad, {
			rig = Units.take(weapon), x = x * 1.3, z = if instant then z else z + 5, y = 0,
			phase = math.random() * 6.28, grow = if instant then 1 else 0, kick = 0,
		})
	end
	while #squad > want do
		Units.give(table.remove(squad).rig)
	end
end

-- Knock down some drawn soldiers near a point (squad-relative x), then close ranks.
function Units.casualties(count: number, armyAfter: number, near: number, root: CFrame)
	local drawn = #squad
	if drawn == 0 then
		return -- an earlier hit in the same step already took the last soldier
	end
	local before = armyAfter + count
	local lost = math.clamp(math.ceil(drawn * count / math.max(1, before)), 1, math.min(8, drawn))
	for _ = 1, lost do
		local best, score = nil, math.huge
		for i, s in squad do
			local d = math.abs(s.x - near) + s.z * 0.5 + math.random()
			if d < score then
				best, score = i, d
			end
		end
		if best then
			local s = table.remove(squad, best)
			fall(s.rig, root * C(s.x, 0, s.z), V(math.random(-4, 4), 11, 9))
		end
	end
	Units.setCount(armyAfter)
end

function Units.recoil()
	for _ = 1, math.min(#squad, 10) do
		squad[math.random(#squad)].kick = 1
	end
end

-- Muzzle positions of a few front soldiers, for flashes.
function Units.muzzles(root: CFrame, count: number): { Vector3 }
	local out = {}
	for _ = 1, math.min(count, #squad) do
		local s = squad[math.random(#squad)]
		table.insert(out, (root * C(s.x + 0.2, 1.75, s.z - 2.1)).Position)
	end
	return out
end

-- mode: "run", "aim" or "cheer"
function Units.drawSquad(root: CFrame, dt: number, lean: number, mode: string, clock: number)
	local pull = 1 - math.exp(-14 * dt)
	for i, s in squad do
		local x, z = slot(i)
		s.x += (x - s.x) * pull
		s.z += (z - s.z) * pull
		s.kick = math.max(0, s.kick - dt * 9)
		s.grow = math.min(1, s.grow + dt * 5)
		local swing, bob, tilt = 0, 0, C()
		if mode == "run" then
			local t = clock * 13 + s.phase
			swing = math.sin(t) * 0.75
			bob = math.abs(math.cos(t)) * 0.13
			tilt = A(-0.07 + s.kick * 0.1, 0, 0)
		elseif mode == "cheer" then
			local t = clock * 9 + s.phase
			bob = math.max(0, math.sin(t)) * 0.9
			swing = math.sin(t) * 0.3
			tilt = A(0.25, 0, 0)
		else
			bob = math.sin(clock * 2.4 + s.phase) * 0.03
			tilt = A(s.kick * 0.1, 0, 0)
		end
		local drop = (1 - s.grow) ^ 2 * 5
		local ground = if mode == "cheer" then bob else 0
		pose(s.rig, root * C(s.x, drop + ground, s.z + s.kick * 0.12) * A(0, 0, -lean), swing, if mode == "cheer" then 0 else bob, tilt, 0)
	end
end

---------------------------------------------------------------- lobby squads
-- A few soldiers trailing an avatar. They walk in world space, so turning looks natural.
function Units.newParty(): any
	return { list = {}, weapon = "rifle" }
end

function Units.setParty(party: any, name: string, count: number, at: Vector3)
	if party.weapon ~= name or count == 0 then
		for _, s in party.list do
			Units.give(s.rig)
		end
		table.clear(party.list)
		party.weapon = name
	end
	while #party.list > count do
		Units.give(table.remove(party.list).rig)
	end
	while #party.list < count do
		table.insert(party.list, { rig = Units.take(name), at = at, face = 0, phase = math.random() * 6.28 })
	end
end

function Units.drawParty(party: any, leader: CFrame, floor: number, dt: number, clock: number)
	local look = leader.LookVector * V(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else V(0, 0, -1)
	local right = V(-look.Z, 0, look.X)
	local home = leader.Position * V(1, 0, 1)
	for i, s in party.list do
		-- Two files with a gap, so the camera behind the avatar still sees past them.
		local row, side = math.floor((i - 1) / 2), if i % 2 == 0 then 1 else -1
		local goal = home - look * (row * 2.3 - 0.6) + right * side * (4.2 + row * 0.5)
		local gap = goal - s.at
		local distance = gap.Magnitude
		if distance > 40 then
			s.at, distance = goal, 0
		end
		local step = math.min(distance, math.max(4, distance * 5) * dt)
		local moving = distance > 0.7
		if moving then
			s.at += gap.Unit * step
		end
		local want = if moving then math.atan2(-gap.X, -gap.Z) else math.atan2(-look.X, -look.Z)
		s.face += math.atan2(math.sin(want - s.face), math.cos(want - s.face)) * (1 - math.exp(-9 * dt))
		local t = clock * 12 + s.phase
		local root = C(s.at.X, floor, s.at.Z) * A(0, s.face, 0)
		pose(s.rig, root, if moving then math.sin(t) * 0.7 else 0, if moving then math.abs(math.cos(t)) * 0.13 else math.sin(clock * 2.4 + s.phase) * 0.03, C(), 0)
	end
end

---------------------------------------------------------------------- enemies
local enemies: { [number]: any } = {}
Units.enemies = enemies

function Units.drawEnemies(list: { any }, alpha: number, dt: number, clock: number, squadZ: number)
	for _, e in list do
		-- The simulation stops in the step that kills the Brute, so the dead stay on its list.
		-- Drawing them again would raise a second Brute beside the falling one.
		if e.hp <= 1e-9 then
			continue
		end
		local view = enemies[e.id]
		if not view then
			local kind = if e.boss then "boss" else "enemy"
			view = { rig = Units.take(kind), phase = (e.id * 1.7) % 6.28, x = e.x, z = e.z, age = 0, push = 0, seen = 0 }
			enemies[e.id] = view
		end
		view.seen = clock
		view.age += dt
		local x = view.x + (e.x - view.x) * alpha
		local z = view.z + (e.z - view.z) * alpha
		local running = e.z - squadZ < Rules.AGGRO
		view.push = math.max(0, view.push - dt * 6)
		local rate = if e.boss then 5 else 11
		if e.boss and e.state ~= "walk" then
			running = false
		end
		local t = clock * (if running then rate else 2.5) + view.phase
		local amount = if running then 0.8 else 0.08
		local lift, lean, roll = 0, 0, math.sin(t) * 0.09
		if e.boss then
			-- Fists go up for the whole warning and come down with the slam.
			if e.state == "warn" then
				local k = math.min(1, e.clock / (e.tell * 0.55))
				lift = 2.5 * (1 - (1 - k) ^ 2)
				lean = 0.24 * k
				roll = math.sin(clock * 46) * 0.02 * k
			elseif e.state == "rest" or e.state == "stun" then
				local k = math.min(1, e.clock / 0.09)
				local back = math.clamp((e.clock - 0.45) / 0.4, 0, 1)
				lift = 2.5 + (0.55 - 2.5) * k - 0.55 * back
				lean = (0.24 - 0.62 * k) * (1 - back)
				if e.state == "stun" then
					lean -= 0.22 * back
					roll = math.sin(clock * 7) * 0.13 * back
				end
			end
		end
		cool(view.rig, dt)
		local rise = math.min(1, view.age * 3)
		local root = C(x, (rise - 1) * 3 * view.rig.scale, -z - view.push * (if e.boss then 0.2 else 0.5)) * A(0, math.pi + math.sin(t * 0.5) * 0.08, 0)
		pose(view.rig, root, math.sin(t) * amount, math.abs(math.cos(t)) * 0.16 * view.rig.scale * amount, A(view.push * (if e.boss then 0.05 else 0.28) + lean, 0, roll), math.sin(t) * 0.22 * amount, lift)
	end
	for id, view in enemies do
		if view.seen ~= clock then
			Units.give(view.rig)
			enemies[id] = nil
		end
	end
end

-- Remember positions before each simulation step so drawing can interpolate.
function Units.remember(list: { any })
	for _, e in list do
		local view = enemies[e.id]
		if view then
			view.x, view.z = e.x, e.z
		end
	end
end

function Units.hitEnemy(id: number)
	local view = enemies[id]
	if view then
		view.push = 1
		flash(view.rig, 0.07)
	end
end

function Units.killEnemy(id: number, x: number, z: number, boss: boolean, squashed: boolean?)
	local view = enemies[id]
	if view then
		enemies[id] = nil
		fall(view.rig, C(x, 0, -z) * A(0, math.pi, 0), if boss then V(0, 9, -7) elseif squashed then V(math.random(-9, 9), 13, -5) else V(math.random(-5, 5), 12, -17), boss)
	end
end

function Units.clearEnemies()
	for id, view in enemies do
		Units.give(view.rig)
		enemies[id] = nil
	end
	for _, f in falling do
		Units.give(f.rig)
	end
	table.clear(falling)
end

function Units.drawFalling(dt: number)
	for i = #falling, 1, -1 do
		local f = falling[i]
		f.time += dt
		local t = f.time
		cool(f.rig, dt)
		local life = if f.heavy then 2.2 else 0.85
		if t > life then
			table.remove(falling, i)
			Units.give(f.rig)
		else
			local v: Vector3 = f.velocity
			local y = math.max(0, v.Y * t - 32 * t * t)
			local slide = math.min(t, 0.6)
			local sink = math.max(0, t - (life - 0.3)) * 5 * f.rig.scale
			local turn = math.min(1, t * (if f.heavy then 1.6 else 3.6)) * math.pi / 2
			local root = f.root + V(v.X * slide, y - sink, v.Z * slide)
			pose(f.rig, root * C(0, 0.3 * f.rig.scale * math.min(1, t * 4), 0) * A(turn, f.spin * turn, 0), 0.5, 0, C(), 0.6)
		end
	end
end

function Units.flush()
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
end

function Units.counts(): (number, number)
	local e = 0
	for _ in enemies do
		e += 1
	end
	return #squad, e
end

return Units
