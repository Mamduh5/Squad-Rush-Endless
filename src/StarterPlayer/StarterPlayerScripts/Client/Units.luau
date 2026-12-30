--!strict
-- Draws squads and enemies with pooled, procedurally animated models.
-- The logical army can be any size; at most Rules.MAX_VISIBLE soldiers are drawn.
local Rules = require(game.ReplicatedStorage.Shared.Rules)

local Units = {}
local Assets = game.ReplicatedStorage:WaitForChild("Toy")
local HIDDEN = CFrame.new(0, -400, 0)
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local UPRIGHT = A(0, 0, math.pi / 2)

local folder = Instance.new("Folder")
folder.Name = "Units"
Units.root = folder

local ROLES = { "body", "legL", "legR", "armL", "armR", "key", "crown" }
local LIMBS = { armL = "ArmL", armR = "ArmR", legL = "LegL", legR = "LegR", body = "Body", key = "Key", crown = "Crown" }
local function limbs(prefix: string, roles: { string }): any
	local out = {}
	for _, role in roles do
		out[role] = prefix .. LIMBS[role]
	end
	return out
end
local function soldier(gun: string): any
	local out = limbs("Soldier", { "body", "legL", "legR" })
	out.arms = "SoldierArms" .. gun
	return out
end
local FIVE = { "body", "legL", "legR", "armL", "armR" }
local KINDS: { [string]: any } = {
	grunt = limbs("Grunt", FIVE), runner = limbs("Runner", { "body", "legL", "legR" }), heavy = limbs("Heavy", FIVE),
	boss = limbs("Brute", { "body", "legL", "legR", "armL", "armR", "key" }),
	king = limbs("Brute", ROLES),
	destroyer = { body = "DestroyerHull", turret = "DestroyerTurret", gun = "DestroyerGun", jaw = "DestroyerJaw", key = "BruteKey" },
	automaton = { body = "AutomatonBody", head = "AutomatonHead", armL = "AutomatonArmL", armR = "AutomatonArmR", legL = "AutomatonLegL", legR = "AutomatonLegR", gear = "Cog", key = "BruteKey" },
}
for _, name in { "destroyer", "automaton" } do -- elites wear the crown
	KINDS[name .. "King"] = table.clone(KINDS[name])
	KINDS[name .. "King"].crown = "BruteCrown"
end
local SOLDIER = { legL = V(-0.29, 1.05, 0), legR = V(0.29, 1.05, 0), arms = V(0, 1.8, 0) }
local BRUTE = { legL = V(-0.5, 1.1, 0), legR = V(0.5, 1.1, 0), armL = V(-1.2, 2.14, 0), armR = V(1.2, 2.14, 0) }
local PIVOTS: { [string]: any } = {
	runner = { legL = V(-0.34, 0.74, 0.12), legR = V(0.34, 0.74, 0.12) },
	heavy = { legL = V(-0.58, 0.88, 0.05), legR = V(0.58, 0.88, 0.05), armL = V(-1.34, 2.2, 0), armR = V(1.34, 2.2, 0) },
	grunt = { legL = V(-0.32, 0.9, 0), legR = V(0.32, 0.9, 0), armL = V(-0.76, 1.72, 0), armR = V(0.76, 1.72, 0) },
	boss = BRUTE, king = BRUTE,
	destroyer = { turret = V(0, 2, 0.55), gun = V(0, 2.62, -0.6), jaw = V(0, 0.56, -2.2) },
	automaton = { head = V(0, 3.5, 0), armL = V(-1.5, 2.96, 0), armR = V(1.5, 2.96, 0), legL = V(-0.56, 1, 0), legR = V(0.56, 1, 0) },
}
PIVOTS.destroyerKing, PIVOTS.automatonKing = PIVOTS.destroyer, PIVOTS.automaton
-- Where key, crown and chest gear sit on the machines, in the model's own units.
local MACHINE: { [string]: any } = {
	destroyer = { key = C(0, 1.8, 2.3) * A(0.3, 0, 0), crown = V(0, 0.92, 0.64) },
	automaton = { key = C(0, 2.7, 1.1) * A(0.5, 0, 0), crown = V(0, 1.32, 0.24), gear = V(0, 2.5, -0.86) },
}
MACHINE.destroyerKing, MACHINE.automatonKing = MACHINE.destroyer, MACHINE.automaton
local CROWD = { grunt = true, runner = true }
for name, weapon in Rules.WEAPONS do
	KINDS[name], PIVOTS[name], CROWD[name] = soldier(weapon.model), SOLDIER, true
end
-- Legs: steps per second, stride, sideways roll. A Runner scurries, a Heavy stomps.
local GAIT: { [string]: { number } } = {
	grunt = { 9, 0.75, 0.09 }, runner = { 21, 1.05, 0.05 }, heavy = { 6, 0.5, 0.13 }, boss = { 5, 0.8, 0.09 }, king = { 5, 0.8, 0.09 },
}
local SHADOW = { runner = 2.2, heavy = 3.7 }
local KEY = C(0, 2.0, 0.75) * A(0.42, 0, 0) -- where the Brute's wind-up key sits
Units.SCALE = { grunt = 1.32, runner = 1.4, heavy = 1.6, boss = 3.6, king = 3.9, destroyer = 3.3, destroyerKing = 3.55, automaton = 3, automatonKing = 3.2 }
Units.elite = false -- an elite stage's Brute wears a crown

local pools: { [string]: { any } } = {}
local parts: { BasePart }, frames: { CFrame } = {}, {}
Units.made = 0

local function newRig(kind: string): any
	local scale = Units.SCALE[kind] or 1
	local rig: any = { kind = kind, pieces = {}, scale = scale, flash = 0 }
	local machine = MACHINE[kind]
	local big = kind == "boss" or kind == "king" or machine ~= nil
	rig.machine = machine
	for role, name in KINDS[kind] do
		local p = Assets[name]:Clone()
		local rest: CFrame = p:GetAttribute("Rest")
		local pivot = (PIVOTS[kind][role] or Vector3.zero) * scale
		p.Size *= if role == "gear" then scale * 0.66 else scale
		p.CastShadow = big
		p.CFrame = HIDDEN
		p.Parent = folder
		table.insert(rig.pieces, { part = p, role = role, pivot = C(pivot), rest = C(-pivot) * (rest.Rotation + rest.Position * scale), full = p.Size, pivot1 = pivot, rest1 = rest.Rotation + rest.Position * scale })
		if role == "body" then
			rig.body = p
			if CROWD[kind] then
				-- No two castings are quite the same shade; a crowd stays a crowd of toys.
				local k = 0.84 + math.random() * 0.16
				p.Color = Color3.new(k, k, k)
			end
		end
	end
	if not big then
		local wide = SHADOW[kind] or 1.9
		-- A soft disc instead of a real shadow: a crowd of real ones halves the frame rate.
		local disc = Instance.new("Part")
		disc.Name = "Shadow"
		disc.Shape = Enum.PartType.Cylinder
		disc.Size = V(0.04, wide, wide)
		disc.Color, disc.Transparency, disc.Material = Color3.fromRGB(18, 22, 40), 0.62, Enum.Material.SmoothPlastic
		disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
		disc.CFrame = HIDDEN
		disc.Parent = folder
		table.insert(rig.pieces, { part = disc, role = "shadow", lift = 0.04 + Units.made % 8 * 0.006, full = disc.Size })
	end
	Units.made += 1
	return rig
end

-- Soldiers of a big army are drawn a little smaller.
local function resize(rig: any, size: number)
	if rig.size == size or (not rig.size and size == 1) then
		return
	end
	rig.size = size
	for _, piece in rig.pieces do
		piece.part.Size = if piece.role == "shadow" then V(0.04, piece.full.Y * size, piece.full.Z * size) else piece.full * size
		if piece.pivot1 then
			local pivot = piece.pivot1 * size
			piece.pivot, piece.rest = C(pivot), C(-pivot) * (piece.rest1.Rotation + piece.rest1.Position * size)
		end
	end
end

function Units.take(kind: string, size: number?): any
	local pool = pools[kind]
	local rig = pool and table.remove(pool)
	if not rig and Rules.WEAPONS[kind] then
		-- Another weapon's soldier only needs new arms.
		for name in Rules.WEAPONS do
			if pools[name] and #pools[name] > 0 then
				rig = table.remove(pools[name])
				resize(rig, 1)
				local fresh = Assets[KINDS[kind].arms]:Clone()
				local rest: CFrame = fresh:GetAttribute("Rest")
				fresh.CastShadow, fresh.CFrame, fresh.Parent = false, HIDDEN, folder
				for _, piece in rig.pieces do
					if piece.role == "arms" then
						piece.part:Destroy()
						piece.part, piece.full = fresh, fresh.Size
						piece.rest1 = rest
						piece.rest = C(-piece.pivot1) * rest
					end
				end
				rig.kind = kind
				break
			end
		end
	end
	rig = rig or newRig(kind)
	resize(rig, size or 1)
	return rig
end

-- Build the pools a few models per frame, so the first stage does not stutter.
function Units.warm(gun: string)
	for _, want in { { gun, Rules.MAX_VISIBLE + 4 }, { "grunt", 40 }, { "runner", 16 }, { "heavy", 7 }, { "boss", 1 } } do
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
		rig.body.Material = Enum.Material.SmoothPlastic
	end
	for _, piece in rig.pieces do
		if rig.hot and piece.role ~= "shadow" then
			piece.part.Color = Color3.new(1, 1, 1)
		end
		table.insert(parts, piece.part)
		table.insert(frames, HIDDEN)
	end
	rig.hot = nil
	local pool = pools[rig.kind]
	if not pool then
		pool = {}
		pools[rig.kind] = pool
	end
	table.insert(pool, rig)
end

-- swing: leg angle, bob: body height, tilt: extra body rotation, reach: arm sway, lift: both arms up,
-- wind: how far the Brute's key has turned
local function pose(rig: any, root: CFrame, swing: number, bob: number, tilt: CFrame, reach: number, lift: number?, wind: number?)
	local n = #parts
	local up = lift or 0
	for i, piece in rig.pieces do
		local role = piece.role
		local cf
		if role == "body" or role == "crown" then
			cf = root * C(0, bob, 0) * tilt * piece.rest
		elseif role == "arms" then
			cf = root * C(0, bob, 0) * tilt * piece.pivot * A(reach, 0, 0) * piece.rest
		elseif role == "key" then
			cf = root * C(0, bob, 0) * tilt * (KEY.Rotation + KEY.Position * rig.scale) * A(0, wind or 0, 0) * piece.rest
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

-- The Destroyer and the Automaton. m: smoothed values of their moving pieces.
local function poseMachine(rig: any, root: CFrame, m: any)
	local s, set = rig.scale, rig.machine
	local tilt = root * C(0, m.bob or 0, 0) * A(m.lean or 0, 0, m.roll or 0)
	local top = if rig.kind:find("^d")
		then tilt * C(PIVOTS.destroyer.turret * s) * C(0, m.pop or 0, 0) * A(m.tumble or 0, m.yaw or 0, 0) * C(-PIVOTS.destroyer.turret * s)
		else tilt * C(PIVOTS.automaton.head * s) * C(0, m.pop or 0, 0) * A(m.nod or 0, m.yaw or 0, m.tumble or 0) * C(-PIVOTS.automaton.head * s)
	for _, piece in rig.pieces do
		local role, cf = piece.role, tilt * piece.rest
		if role == "turret" or role == "head" then
			cf = top * C(piece.pivot1) * piece.rest
		elseif role == "gun" then
			cf = top * C(0, 0, (m.kick or 0) * 0.5 * s) * piece.pivot * A(m.pitch or 0, 0, 0) * piece.rest
		elseif role == "jaw" then
			cf = tilt * piece.pivot * A(-(m.jaw or 0), 0, 0) * piece.rest
		elseif role == "armL" or role == "armR" then
			local side = if role == "armL" then -1 else 1
			cf = tilt * piece.pivot * A(if side < 0 then m.left or 0 else m.right or 0, 0, side * (m.wide or 0.05)) * piece.rest
		elseif role == "legL" or role == "legR" then
			local step = (m.step or 0) * (if role == "legL" then 1 else -1)
			cf = root * piece.pivot * C(0, math.max(0, step) * 0.35 * s, 0) * A(step * 0.35, 0, 0) * piece.rest
		elseif role == "gear" then
			cf = tilt * C(set.gear * s) * A(0, 0, m.gear or 0)
		elseif role == "key" then
			cf = tilt * (set.key.Rotation + set.key.Position * s) * A(0, m.wind or 0, 0) * piece.rest
		elseif role == "crown" then
			cf = top * C(set.crown * s) * piece.rest
		end
		table.insert(parts, piece.part)
		table.insert(frames, cf)
	end
end

local function flash(rig: any, duration: number)
	if rig.flash <= 0 then
		rig.body.Material = Enum.Material.Neon -- the plastic lights up from inside
	end
	rig.flash = duration
end
Units.flash = flash

local function cool(rig: any, dt: number)
	if rig.flash > 0 then
		rig.flash -= dt
		if rig.flash <= 0 then
			rig.body.Material = Enum.Material.SmoothPlastic
		end
	end
end

------------------------------------------------------------------------ squad
local squad: { any } = {}
local weapon = "rifle"
local falling: { any } = {}
local MAX_FALLING = 34
local tank: any = nil
Units.squad = squad
Units.escort = 0 -- 0 without a tank, 1 once it has taken its place

-- Standards show an army that is larger than what is drawn: one more each time it doubles.
local flags: { any } = {}
local MAX_FLAGS = 8
local BEARERS = { 1, 2, 9, 10, 25, 28, 41, 44 }
local function setFlags(count: number)
	count = math.min(count, MAX_FLAGS)
	while #flags < count do
		local p = Assets.Standard:Clone()
		p.CastShadow, p.CFrame, p.Parent = false, HIDDEN, folder
		table.insert(flags, { part = p, rest = p:GetAttribute("Rest"), age = 0 })
	end
	while #flags > count do
		table.remove(flags).part:Destroy()
	end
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
		local count, carried = #squad, #flags
		Units.clearSquad()
		Units.setCount(count, true)
		setFlags(carried)
	end
end

function Units.clearSquad()
	for _, s in squad do
		Units.give(s.rig)
	end
	table.clear(squad)
	setFlags(0)
end

-- wait: seconds before the first new soldier appears.
function Units.setCount(army: number, instant: boolean?, wait: number?)
	local want = math.min(army, Rules.MAX_VISIBLE)
	local late = wait or 0
	local size = Rules.stature(want)
	local each = math.min(0.04, 0.6 / math.max(1, want - #squad)) -- a crowd arrives within half a second
	for _, s in squad do
		resize(s.rig, size)
	end
	while #squad < want do
		local i = #squad + 1
		local x, z = Rules.slot(i, want, tank ~= nil)
		table.insert(squad, {
			rig = Units.take(weapon, size), x = x, z = if instant then z else z + 2.5, phase = (i * 0.37) % 1 * 1.1,
			grow = if instant then 1 else -late, kick = 0, hop = 0, side = if x < 0 then -1 else 1,
		})
		late += each -- recruits hop in one after another
	end
	while #squad > want do
		Units.give(table.remove(squad).rig)
	end
	setFlags(Rules.standards(army))
end

-- A wave of little jumps from front to back: the squad grew.
function Units.rally()
	for i, s in squad do
		s.hop = 1 + i * 0.05
	end
end

-- Knock down some drawn soldiers near a point (squad-relative x), then close ranks.
function Units.casualties(count: number, armyAfter: number, near: number, root: CFrame)
	local drawn = #squad
	if drawn == 0 then
		return -- an earlier hit in the same step already took the last soldier
	end
	local before = armyAfter + count
	local lost = math.clamp(math.ceil(drawn * count / math.max(1, before)), 1, math.min(16, drawn))
	for _ = 1, lost do
		local best, score = nil, math.huge
		for i, s in squad do
			local d = math.abs(s.x - near) + s.z * 0.6 + math.random() * 1.5
			if d < score then
				best, score = i, d
			end
		end
		if best then
			local s = table.remove(squad, best)
			-- They tumble out to the side, where they are seen, not under the others.
			fall(s.rig, root * C(s.x, 0, s.z), V((if s.x + math.random() - 0.5 < 0 then -1 else 1) * math.random(9, 15), 20, math.random(-8, 2)))
		end
	end
	Units.setCount(armyAfter, false, 0.3) -- a gap stays open for a moment before others step in
end

-- The first ranks do the shooting. Slots are counted from the front.
function Units.recoil()
	for i = 1, math.min(#squad, 20) do
		if math.random() < 0.7 then
			squad[i].kick = 1
		end
	end
end

-- Muzzle positions of a few front soldiers, for flashes.
function Units.muzzles(root: CFrame, count: number): { Vector3 }
	local out = {}
	local front = math.min(#squad, if tank then 2 else Rules.files(#squad))
	for _ = 1, math.min(count, front + 1) do
		local s = squad[math.random(front)]
		if s.grow < 0.5 then
			continue
		end
		table.insert(out, (root * C(s.x + 0.2, 1.8, s.z - 2.9)).Position)
	end
	return out
end

-- mode: "run", "aim" or "cheer"
function Units.drawSquad(root: CFrame, dt: number, lean: number, mode: string, clock: number)
	local pull = 1 - math.exp(-9 * dt)
	local count, escorted = #squad, tank ~= nil
	for i, s in squad do
		local x, z = Rules.slot(i, count, escorted)
		s.x += (x - s.x) * pull
		s.z += (z - s.z) * pull
		s.kick = math.max(0, s.kick - dt * 9)
		s.hop = math.max(0, s.hop - dt * 3.2)
		s.grow = math.min(1, s.grow + dt * (if s.grow < 0 then 1 else 4.5))
		local swing, bob, tilt = 0, 0, C()
		if mode == "run" then
			local t = clock * 13 + math.abs(s.z) * 0.12 -- in step, rank by rank
			swing = math.sin(t) * 0.75
			bob = math.abs(math.cos(t)) * 0.13
			tilt = A(-0.07 + s.kick * 0.1, 0, 0)
		elseif mode == "cheer" then
			local t = clock * 9 + s.phase
			bob = math.max(0, math.sin(t)) * 0.9
			swing = math.sin(t) * 0.3
			tilt = A(0.1, 0, math.sin(t * 0.5) * 0.08)
		else
			bob = math.sin(clock * 2.4 + s.phase) * 0.03
			tilt = A(s.kick * 0.1, 0, 0)
		end
		-- Recruits jump in from behind and land in their place.
		local fresh = 1 - math.max(0, s.grow)
		local drop = if s.grow < 0 then -400 else math.sin(fresh * math.pi) * 2.6 + (if s.hop > 0 and s.hop < 1 then math.sin(s.hop * math.pi) * 1.1 else 0)
		local ground = if mode == "cheer" then bob else 0
		local aim = if mode == "cheer" then 0.42 + math.sin(clock * 9 + s.phase) * 0.3 elseif mode == "run" then math.sin(clock * 13 + s.phase) * 0.05 + s.kick * 0.2 else s.kick * 0.2
		pose(s.rig, root * C(s.x + s.side * fresh * 5, drop + ground, s.z + s.kick * 0.16 + fresh * 2) * A(0, 0, -lean), swing, if mode == "cheer" then 0 else bob, tilt, aim)
	end
	for i, f in flags do
		local s = squad[BEARERS[i]] or squad[1]
		f.age += dt
		table.insert(parts, f.part)
		table.insert(frames, if not s or s.grow < 1 then HIDDEN else root * C(s.x - 0.35, 1.2 + math.max(0, 1 - f.age * 3) * 4, s.z + 0.55) * A(0.1 + math.sin(clock * 5 + i) * 0.05, math.sin(clock * 3.4 + i * 1.7) * 0.25, math.sin(clock * 4.2 + i) * 0.05) * f.rest)
	end
end

------------------------------------------------------------------------- tank
-- One support tank. It rolls in from behind and takes the front of the formation, soldiers on both sides.
local TANK = 1.05
local MOUNT, BREECH = V(0, 2.1, 0.1) * TANK, V(0, 2.78, -1.6) * TANK
function Units.setTank(on: boolean, instant: boolean?)
	if on and not tank then
		tank = { time = if instant then 9 else 0, kick = 0, aim = 0 }
		for _, name in { "TankHull", "TankTurret", "TankGun" } do
			local p = Assets[name]:Clone()
			local rest: CFrame = p:GetAttribute("Rest")
			p.Size *= TANK
			p.CastShadow, p.CFrame, p.Parent = true, HIDDEN, folder
			tank[name] = { part = p, rest = rest.Rotation + rest.Position * TANK }
		end
	elseif not on and tank then
		for _, name in { "TankHull", "TankTurret", "TankGun" } do
			tank[name].part:Destroy()
		end
		tank, Units.escort = nil, 0
	end
end

function Units.fireTank()
	if tank then
		tank.kick = 1
	end
end

function Units.tankMuzzle(root: CFrame): Vector3
	return (root * C(0, 2.78 * TANK, Rules.tankSlot(#squad) - 4.1 * TANK)).Position
end

-- aim: sideways angle of the turret toward its target
function Units.drawTank(root: CFrame, dt: number, moving: boolean, clock: number, aim: number)
	if tank == nil then
		Units.escort = 0
	end
	if not tank then
		return
	end
	tank.time += dt
	tank.kick = math.max(0, tank.kick - dt * 2.6)
	local home = Rules.tankSlot(#squad)
	tank.z = home + ((tank.z or home) - home) * math.exp(-5 * dt)
	tank.aim += (aim - tank.aim) * (1 - math.exp(-7 * dt))
	Units.escort = math.min(1, tank.time / 0.7)
	local arrive = 1 - math.min(1, tank.time / 0.9)
	local rumble = if moving then math.sin(clock * 31) * 0.035 else 0
	local hull = root * C(0, rumble, tank.z + arrive ^ 2 * 24 + tank.kick ^ 2 * 0.7) * A(tank.kick ^ 2 * 0.12 + math.sin(clock * 9) * (if moving then 0.012 else 0), 0, 0)
	local turret = hull * C(MOUNT) * A(0, tank.aim, 0) * C(-MOUNT)
	local gun = turret * C(0, 0, tank.kick ^ 3 * 1.3)
	for name, cf in { TankHull = hull, TankTurret = turret, TankGun = gun } do
		table.insert(parts, tank[name].part)
		table.insert(frames, cf * tank[name].rest)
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

-- Moves a value toward its goal at a given speed (per second, exponential).
local function ease(m: any, name: string, goal: number, speed: number, dt: number)
	m[name] = (m[name] or 0) + (goal - (m[name] or 0)) * (1 - math.exp(-speed * dt))
end

local function drawDestroyer(view: any, e: any, x: number, z: number, dt: number, clock: number, squadX: number)
	local m, state = view.machine, e.state
	local open = state == "stun"
	local moving = math.clamp((x - (view.at or x)) / math.max(dt, 1e-3) / 7, -1, 1)
	view.at = x
	m.kick = math.max(0, (m.kick or 0) - dt * 4)
	ease(m, "yaw", if open then math.sin(clock * 2.2) * 0.25 else math.atan2(squadX - x, 24) * 0.9, 7, dt)
	ease(m, "pitch", if open then -0.12 elseif state == "attack" then 0.62 else 0.36, 9, dt)
	-- The jaw is open exactly as long as he takes extra damage.
	ease(m, "jaw", if open then (if e.clock > e.tell - 0.3 then 0 else 1.45) elseif state == "roar" then 0.5 + math.sin(clock * 40) * 0.4 else 0, 16, dt)
	ease(m, "lean", if state == "roar" then 0.14 else m.kick * 0.1, 14, dt)
	ease(m, "roll", -moving * 0.05, 8, dt)
	m.bob = math.sin(clock * (if open then 9 else 30)) * (if state == "walk" or state == "roar" or math.abs(moving) > 0.1 then 0.09 else 0.035)
	m.wind = (m.wind or 0) + dt * (if open then 0.6 elseif state == "attack" or e.raged then 9 else 3)
	poseMachine(view.rig, C(x, 0, -z + m.kick * 1.4) * A(0, math.pi - moving * 0.22, 0), m)
end

local function drawAutomaton(view: any, e: any, x: number, z: number, dt: number, clock: number, squadX: number)
	local m, state = view.machine, e.state
	local down = state == "stun"
	local wake = down and e.clock > e.tell - 0.55 -- the key spins and he straightens up again
	local left, right, wide, step, speed = 0.15, 0.15, 0.05, 0, 2.2
	if state == "walk" or state == "idle" then
		step = math.sin(clock * 7.5)
		left, right = step * 0.4, -step * 0.4
	elseif state == "attack" then
		speed = 9
		-- The mallets show what comes: both apart for the outer lanes, both together for the middle.
		local soon = nil
		for _, zone in e.zones do
			if zone.lane and not zone.done and (not soon or zone.land < soon.land) then
				soon = zone
			end
		end
		if soon then
			local ready = soon.land - e.clock > 0.09
			left, right = if ready then 2.75 else 0.5, if ready then 2.75 else 0.5
			wide = if math.abs(soon.x) < 1 then -0.3 else 0.5
		else
			for _, zone in e.zones do
				if zone.from and not zone.done then
					-- A wide swing: he sends the wheel across.
					local k = if e.clock < zone.land - 0.15 then 1 else -0.6
					left, right = if zone.from > 0 then 1.7 * k else 0.4, if zone.from > 0 then 0.4 else 1.7 * k
					wide = 0.6
				end
			end
		end
	elseif state == "roar" then
		left, right, wide, speed = 2.4, 2.4, 0.6, 16
	elseif down and not wake then
		left, right, wide, speed = 0.35, 0.35, 0.02, 0.25
	elseif wake then
		speed = 22
	end
	local quick = if state == "attack" then 30 else 10
	ease(m, "left", left, quick, dt)
	ease(m, "right", right, quick, dt)
	ease(m, "wide", wide, 14, dt)
	ease(m, "lean", if down and not wake then -0.32 elseif state == "roar" then 0.16 else 0, if wake then 7 else 9, dt)
	ease(m, "nod", if down and not wake then -0.6 else 0, 9, dt)
	ease(m, "bob", if down and not wake then -0.35 else math.abs(step) * 0.2, 9, dt)
	m.roll = if state == "roar" then math.sin(clock * 50) * 0.03 elseif down and not wake then math.sin(clock * 3) * 0.03 else -step * 0.05
	m.step = step
	if state == "roar" then
		m.yaw = (m.yaw or 0) + dt * 15 -- his head spins right round
	else
		m.yaw = math.atan2(math.sin(m.yaw or 0), math.cos(m.yaw or 0))
		ease(m, "yaw", if down then 0 else math.atan2(squadX - x, 24) * 0.7, 6, dt)
	end
	m.gear = (m.gear or 0) + dt * speed * (if e.raged then 1.6 else 1)
	m.wind = (m.wind or 0) + dt * speed * 1.4
	poseMachine(view.rig, C(x, 0, -z) * A(0, math.pi, 0), m)
end

-- A shot of the Destroyer: recoil, and where the shell leaves the barrel.
function Units.bossShot(id: number): Vector3?
	local view = enemies[id]
	if view and view.machine then
		view.machine.kick = 1
		for _, piece in view.rig.pieces do
			if piece.role == "gun" then
				return (piece.part.CFrame * C(0, 0, -piece.part.Size.Z / 2)).Position
			end
		end
	end
	return nil
end

function Units.drawEnemies(list: { any }, alpha: number, dt: number, clock: number, squadZ: number, squadX: number?)
	for _, e in list do
		-- The simulation stops in the step that kills the Brute, so the dead stay on its list.
		-- Drawing them again would raise a second Brute beside the falling one.
		if e.hp <= 1e-9 then
			continue
		end
		local view = enemies[e.id]
		if not view then
			local kind = if not e.boss then e.role elseif e.kind ~= "brute" and e.kind ~= "" then (if Units.elite then e.kind .. "King" else e.kind) elseif Units.elite then "king" else "boss"
			view = { rig = Units.take(kind), phase = (e.id * 1.7) % 6.28, x = e.x, z = e.z, age = 0, push = 0, seen = 0, lift = 0, lean = 0 }
			if view.rig.machine then
				view.machine = {} :: any
			end
			enemies[e.id] = view
			if e.skull then
				-- The leader of a pack that is stronger than it is worth.
				local gui = Instance.new("BillboardGui")
				gui.Size, gui.StudsOffsetWorldSpace, gui.LightInfluence = UDim2.fromScale(4.4, 4.4), V(0, 7.5, 0), 0
				local t = Instance.new("TextLabel")
				t.Size, t.BackgroundColor3, t.Text, t.TextScaled = UDim2.fromScale(1, 1), Color3.fromRGB(224, 38, 46), "💀", true
				t.Parent = gui
				Instance.new("UICorner", t).CornerRadius = UDim.new(0.5, 0)
				local edge = Instance.new("UIStroke")
				edge.ApplyStrokeMode, edge.Color, edge.Thickness = Enum.ApplyStrokeMode.Border, Color3.new(1, 1, 1), 3
				edge.Parent = t
				gui.Name, gui.Adornee, gui.Parent = "Skull", view.rig.body, folder
				view.skull = gui
			end
		end
		view.seen = clock
		view.age += dt
		local x = view.x + (e.x - view.x) * alpha
		local z = view.z + (e.z - view.z) * alpha
		if view.machine then
			view.push = math.max(0, view.push - dt * 6)
			if e.raged and not view.rig.hot then
				view.rig.hot = true
				for _, piece in view.rig.pieces do
					piece.part.Color = Color3.fromRGB(255, 160, 140)
				end
			end
			cool(view.rig, dt)
			local draw = if e.kind == "destroyer" then drawDestroyer else drawAutomaton
			draw(view, e, x, z, dt, clock, squadX or 0)
			continue
		end
		local running = e.z - squadZ < Rules.AGGRO
		view.push = math.max(0, view.push - dt * 6)
		local gait = GAIT[view.rig.kind]
		if e.boss and e.state ~= "walk" then
			running = false
		end
		-- They march in step and break into a run for the last stretch, leaning into it.
		local charge = running and not e.boss and e.z - squadZ < Rules.CHARGE
		view.charge = (view.charge or 0) + ((if charge then 1 else 0) - (view.charge or 0)) * (1 - math.exp(-8 * dt))
		view.step = (view.step or 0) + dt * (if running then gait[1] * (1 + 0.6 * view.charge) else 2.5)
		local t = view.step + view.phase * (if e.boss then 1 else 0.12 + view.charge * 0.5)
		local amount = if running then gait[2] else 0.08
		local lift, lean, roll = 0, 0, math.sin(t) * gait[3]
		if e.boss then
			if e.raged and not view.rig.hot then
				view.rig.hot = true -- from now on he glows with anger
				for _, piece in view.rig.pieces do
					if piece.role ~= "shadow" then
						piece.part.Color = Color3.fromRGB(255, 138, 120)
					end
				end
			end
			-- Fists go up for the whole warning and come down with the slam.
			if e.state == "warn" then
				local k = math.min(1, e.clock / (e.tell * 0.55))
				lift = 2.5 * (1 - (1 - k) ^ 2)
				lean = 0.24 * k
				roll = math.sin(clock * 46) * 0.02 * k
			elseif e.state == "roar" then
				lift, lean = 1.9, -0.3
				roll = math.sin(clock * 52) * 0.05
			elseif e.state == "again" then
				lift, lean = 1.6, 0.1 -- already swinging back up for the second slam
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
			local quick = 1 - math.exp(-34 * dt)
			view.lift += (lift - view.lift) * quick
			view.lean += (lean - view.lean) * quick
			lift, lean = view.lift, view.lean
		end
		cool(view.rig, dt)
		local rise = math.min(1, view.age * 3)
		local root = C(x, (rise - 1) * 3 * view.rig.scale, -z - view.push * (if CROWD[view.rig.kind] then 0.5 else 0.15)) * A(0, math.pi + math.sin(t * 0.5) * 0.08, 0)
		pose(view.rig, root, math.sin(t) * amount, math.abs(math.cos(t)) * 0.16 * view.rig.scale * amount, A(view.push * (if CROWD[view.rig.kind] then 0.28 else 0.05) + lean - 0.2 * view.charge, 0, roll), math.sin(t) * 0.22 * amount, lift, clock * (if e.state == "warn" or e.raged then 14 elseif e.state == "stun" then 0.4 else 2.2))
	end
	for id, view in enemies do
		if view.seen ~= clock then
			if view.skull then
				view.skull:Destroy()
			end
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
		-- The Brute and the Heavies are hit all the time: they blink now and then instead of glowing throughout.
		if CROWD[view.rig.kind] then
			flash(view.rig, 0.07)
		elseif os.clock() - (view.blink or 0) > (if view.rig.kind == "heavy" then 0.12 else 0.22) then
			view.blink = os.clock()
			flash(view.rig, 0.045)
		end
	end
end

-- push: how the weapon throws what it kills (sideways spread, up, back)
function Units.killEnemy(id: number, x: number, z: number, boss: boolean, squashed: boolean?, idle: boolean?, push: Vector3?)
	local view = enemies[id]
	if view then
		enemies[id] = nil
		if view.skull then
			view.skull:Destroy()
		end
		fall(view.rig, C(x, 0, -z) * A(0, math.pi, 0), if boss then V(0, 9, -7) elseif idle then V(0, 5, -3) elseif view.rig.kind == "heavy" then V(math.random(-2, 2), 8, -8) elseif squashed then V(math.random(-9, 9), 13, -5) else V((math.random() * 2 - 1) * (if push then push.X else 5), if push then push.Y else 12, -(if push then push.Z else 17)), boss)
	end
end

function Units.clearEnemies()
	for id, view in enemies do
		if view.skull then
			view.skull:Destroy()
		end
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
		local life = if f.heavy then 2.2 else 0.95
		if f.rig.machine and t <= life then
			-- The machines come apart: the turret or the head jumps off on its spring, the rest keels over.
			local tank, hop = f.rig.kind:find("^d") ~= nil, math.min(t, 1.3)
			local high = math.max(0, 26 * hop - 22 * hop * hop)
			local sag = math.min(1, t * 1.7) ^ 2
			local sink = math.max(0, t - (life - 0.35)) * 12
			poseMachine(f.rig, f.root * C(0, -sink, 0), {
				pop = high + (if tank then 0 else 0.4), tumble = hop * (if tank then 2.1 else 1.4), yaw = hop * 7 * (if f.spin < 0 then -1 else 1),
				pitch = -0.3, jaw = 1.7, lean = if tank then 0.1 * sag else 1.45 * sag, roll = if tank then f.spin * 0.22 * sag else f.spin * 0.12 * sag,
				bob = if tank then -0.5 * sag else 0.5 * sag, left = 1.2 + math.sin(t * 24) * 0.4 * (1 - sag), right = 1.2 - math.sin(t * 24) * 0.4 * (1 - sag), wide = 0.4, gear = t * 4, wind = t * 20 * (1 - sag),
			})
			continue
		end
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
