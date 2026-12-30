--!strict
--!native
-- The whole stage as a pure fixed-step simulation. The client runs it for instant
-- response; the server replays the same steering inputs and decides the outcome.
local Rules = require(script.Parent.Rules)
local Rng = require(script.Parent.Rng)

local Sim = {}
Sim.__index = Sim

export type Enemy = {
	id: number, x: number, z: number, hp: number, max: number, bite: number, role: string, speed: number, drift: number,
	radius: number, boss: boolean, skull: boolean, offset: number, top: number,
	state: string, clock: number, attacks: number, slams: number, hits: number, chain: number, lanes: { number }, half: number, tell: number, raged: boolean,
	kind: string, zones: { any }, queue: { any }, struck: boolean, post: number,
}
export type Event = { kind: string, [string]: any }

local HALF = Rules.ROAD_HALF

-- setup: { layout, army, ratio, weapon, tank }
function Sim.new(setup: any, dt: number?)
	local layout = setup.layout
	local self = setmetatable({}, Sim)
	self.layout = layout
	self.weapon = Rules.WEAPONS[setup.weapon]
	self.dt = dt or Rules.TICK
	self.time = 0
	self.x = 0
	self.z = 0
	self.army = setup.army
	self.peak = setup.army
	self.ratio = setup.ratio
	self.boost = 1
	self.status = "run" -- run, boss, win, lose
	self.kills = 0
	self.loot = 0 -- destroyed share of all enemies
	self.reload = 0.3
	self.bossTime = 0
	self.bossEntity = nil :: Enemy?
	self.enemies = {} :: { Enemy }
	self.nextEnemy = 1
	self.nextEscort = 1
	self.nextRow = 1
	self.crates = {} :: { any }
	for i, c in layout.crates do
		-- hit: half width that stops a shot; half: half width that hurts to touch; wall: number of the block wall it belongs to
		self.crates[i] = {
			id = i, x = c.x, z = c.z, hp = c.hp, max = c.hp, reward = c.reward, value = c.value, bite = c.bite, state = "up",
			wall = c.wall, half = if c.wall then c.half else 1.9, hit = if c.wall then c.half else 2.6,
		}
	end
	self.rows = {} :: { any } -- a copy: some gates grow while they are shot at
	for i, r in layout.rows do
		local gates = {}
		for g, gate in r.gates do
			gates[g] = table.clone(gate)
			gates[g].charge = 0
		end
		self.rows[i] = { z = r.z, gates = gates }
	end
	self.nextRoad, self.side = 1, 0
	self.nextTrain, self.train = 1, nil :: any
	self.hazards = {} :: { any }
	for i, h in layout.hazards do
		self.hazards[i] = { id = i, x = h.x, z = h.z, half = h.half, bite = h.bite, hit = false }
	end
	self.support = setup.tank == true -- owns a tank; it arrives at layout.tankAt
	self.tank = nil :: any
	self.shell = nil :: any
	self.mark = 1
	self.bullets = {} :: { any }
	self.shot = 0
	self.rng = Rng.new(layout.seed, 77)
	self.events = nil :: { Event }? -- set to a table to receive events
	return self
end

function Sim.emit(self: any, event: Event)
	local events = self.events
	if events then
		table.insert(events, event)
	end
end

function Sim.halfWidth(self: any): number
	return Rules.halfWidth(self.army, self.tank ~= nil)
end

-- Progress for the bar and for partial rewards. The boss is the last tenth.
function Sim.progress(self: any): number
	if self.status == "win" then
		return 1
	end
	local road = 0.9 * math.min(1, self.z / self.layout.length)
	local boss = self.bossEntity
	if boss and self.status ~= "run" then
		return 0.9 + 0.1 * (1 - math.max(0, boss.hp) / boss.max)
	end
	return road
end

local function lose(self: any, count: number, x: number, z: number, cause: string)
	local lost = math.min(self.army, count)
	self.army -= lost
	self:emit({ kind = "loss", count = lost, x = x, z = z, cause = cause })
	if self.army <= 0 then
		self.army = 0
		self.status = "lose"
		self:emit({ kind = "lose" })
	end
end

local function addEnemy(self: any, spec: any, z: number)
	local role = Rules.ENEMIES[spec.role] or Rules.ENEMIES.grunt
	local enemy: Enemy = {
		role = if spec.boss then "boss" else spec.role, speed = role.speed, drift = role.drift,
		id = spec.id, x = spec.x, z = z, hp = spec.hp, max = spec.hp, bite = spec.bite,
		radius = spec.radius, boss = spec.boss == true, skull = spec.skull == true, offset = spec.offset or 0, top = z,
		state = "walk", clock = 0, attacks = 0, slams = 0, hits = 0, chain = 0, lanes = {}, half = 0, tell = 0, raged = false, -- only the boss uses these
		kind = spec.kind or "", zones = {}, queue = {}, struck = false, post = 0,
	}
	table.insert(self.enemies, enemy)
	return enemy
end

-- armor and push belong to whatever hit: the squad's weapon or the tank's shell.
local function damage(self: any, enemy: Enemy, amount: number, x: number, z: number, armor: number, push: number)
	if enemy.boss then
		amount *= armor * (if enemy.state == "stun" then Rules.BOSSES[enemy.kind].exposed else 1)
	elseif enemy.role == "heavy" then
		amount *= armor
	elseif push > 0 then
		enemy.z = math.min(enemy.top, enemy.z + push)
	end
	enemy.hp -= amount
	self:emit({ kind = "hit", id = enemy.id, x = x, z = z, boss = enemy.boss, role = enemy.role })
	if enemy.hp <= 1e-9 then
		self.kills += 1
		if not enemy.boss then
			self.loot = math.min(1, self.loot + enemy.max / self.layout.loot)
		end
		self:emit({ kind = "kill", id = enemy.id, x = enemy.x, z = enemy.z, boss = enemy.boss, role = enemy.role })
		if enemy.boss then
			self.status = "win"
			-- His helpers wind down with him. Nothing is left standing after a victory.
			for _, e in self.enemies do
				if e.hp > 0 then
					e.hp = 0
					self:emit({ kind = "kill", id = e.id, x = e.x, z = e.z, boss = false, role = e.role, idle = true })
				end
			end
			self:emit({ kind = "win" })
		end
	end
end

local function damageCrate(self: any, crate: any, amount: number, x: number)
	crate.hp -= amount
	self:emit({ kind = "crateHit", id = crate.id, x = x, z = crate.z - 1.8 })
	if crate.hp <= 1e-9 then
		crate.state = "broken"
		if crate.reward == "army" then
			self.army = math.min(Rules.MAX_ARMY, self.army + crate.value)
			self.peak = math.max(self.peak, self.army)
		elseif crate.reward == "fire" then
			self.boost += crate.value
		elseif crate.reward == "coins" then
			self.loot = math.min(1, self.loot + crate.value)
		end
		self:emit({ kind = "crate", id = crate.id, x = crate.x, z = crate.z, reward = crate.reward, value = crate.value })
	end
end

-- Some gates count up while they are shot at. Returns whether the gate stopped the shot.
local function chargeGate(self: any, row: number, x: number, amount: number): boolean
	for g, gate in self.rows[row].gates do
		if gate.grow and math.abs(x - gate.x) <= gate.half then
			local signed = if gate.op == "-" then -gate.value else gate.value
			if signed >= gate.grow.max then
				return false -- full: shots pass again
			end
			gate.charge += amount
			-- One projectile counts it up by one at most, so a few rockets cannot fill it from afar.
			local steps = math.min(1, math.floor(gate.charge / gate.grow.per))
			if steps > 0 then
				gate.charge = math.min(gate.charge - gate.grow.per, gate.grow.per * 0.5)
				signed = math.min(gate.grow.max, signed + steps * gate.grow.step)
				gate.op, gate.value = if signed < 0 then "-" else "+", math.abs(signed)
			end
			self:emit({ kind = "gateHit", row = row, gate = g, x = x, z = self.rows[row].z, stepped = steps > 0, full = signed >= gate.grow.max })
			return true
		end
	end
	return false
end

-- Hits every enemy and crate that touches the circle, each with the full amount.
local function blast(self: any, x: number, z: number, radius: number, amount: number, armor: number, crates: boolean)
	for _, e in self.enemies do
		if e.hp > 0 then
			local dx, dz, reach = e.x - x, e.z - z, radius + e.radius * 0.5
			if dx * dx + dz * dz <= reach * reach then
				damage(self, e, amount, e.x, e.z - e.radius * 0.6, armor, 0)
				if self.status == "win" then
					return
				end
			end
		end
	end
	if crates then
		for c = self.firstCrate or 1, #self.crates do
			local crate = self.crates[c]
			if crate.z - 2 > z + radius then
				break
			end
			if crate.state == "up" and math.abs(crate.x - x) <= radius + crate.half - 0.4 and math.abs(crate.z - z) <= radius + 1.5 then
				damageCrate(self, crate, amount * armor, x)
			end
		end
	end
end

local function fire(self: any)
	local weapon = self.weapon
	local barrels = Rules.barrels(weapon, self.army)
	local width = self:halfWidth() * 0.72
	local total = weapon.dps * weapon.interval * self.ratio * self.boost * Rules.firepower(self.army)
	local each = total / (barrels * weapon.pellets)
	self.shot += 1
	for b = 1, barrels do
		local offset = if barrels == 1 then 0 else (b - 1) / (barrels - 1) * 2 - 1
		local jitter = if weapon.jitter > 0 then self.rng:range(-weapon.jitter, weapon.jitter) else 0
		for p = 1, weapon.pellets do
			local fan = if weapon.pellets == 1 then 0 else ((p - 1) / (weapon.pellets - 1) * 2 - 1) * weapon.spread
			table.insert(self.bullets, {
				x = self.x + offset * width, z = self.z + 1.5, vx = fan + jitter,
				left = weapon.range, damage = each, pierce = weapon.pierce, last = 0, past = -math.huge,
			})
		end
	end
	self:emit({ kind = "shoot", barrels = barrels })
end

local function moveBullets(self: any, dt: number)
	local bullets, enemies, crates, weapon = self.bullets, self.enemies, self.crates, self.weapon
	local travel = weapon.speed * dt
	local count = #bullets
	local kept = 0
	local row, median = self.rows[self.nextRow], nil
	for r = self.nextRoad, #self.layout.roads do
		local road = self.layout.roads[r]
		if road.kind == "split" then
			median = road
			break
		end
	end
	for i = 1, count do
		local b = bullets[i]
		local from = b.z
		b.z += travel
		b.x += b.vx * dt
		b.left -= travel
		local alive = b.left > 0 and math.abs(b.x) < HALF + 1
		if alive and median and b.z > median.from and b.z < median.to and math.abs(b.x) < median.half then
			alive = false -- the divider stops it
		end
		if alive and row and from < row.z and b.z >= row.z and chargeGate(self, self.nextRow, b.x, b.damage) then
			alive = false
			if weapon.splash > 0 then
				self:emit({ kind = "blast", x = b.x, z = row.z - 0.5 })
			end
		end
		local again = alive
		while again do
			again = false
			-- Nearest thing crossed this step. past keeps a piercing shot from turning back.
			local best, bestZ, isCrate = nil, math.huge, false
			local x, to, past = b.x, b.z, b.past
			for _, e in enemies do
				local r = e.radius
				if e.hp > 0 and e.z < bestZ and e.id ~= b.last and e.z > past and e.z + r >= from and e.z - r <= to and math.abs(e.x - x) <= r + 0.35 then
					best, bestZ = e, e.z
				end
			end
			for c = self.firstCrate or 1, #crates do
				local crate = crates[c]
				if crate.z - 2 > to then
					break
				end
				if crate.state == "up" and crate.z + 2 >= from and math.abs(crate.x - x) <= crate.hit and crate.z < bestZ then
					best, bestZ, isCrate = crate, crate.z, true
				end
			end
			if best then
				if weapon.splash > 0 then
					local z = bestZ - (if isCrate then 1.8 else best.radius * 0.6)
					self:emit({ kind = "blast", x = x, z = z })
					blast(self, x, z, weapon.splash, b.damage, weapon.armor, true)
					alive = false
				elseif isCrate then
					damageCrate(self, best, b.damage * weapon.armor, x)
					alive = false
				else
					b.last, b.past = best.id, bestZ
					damage(self, best, b.damage, x, bestZ - best.radius * 0.6, weapon.armor, weapon.push)
					if b.pierce > 0 then
						b.pierce -= 1
						again = true
					else
						alive = false
					end
				end
				if self.status == "win" then
					return
				end
			end
		end
		if alive then
			kept += 1
			bullets[kept] = b
		end
	end
	for i = count, kept + 1, -1 do
		bullets[i] = nil
	end
end

-- The tank keeps the squad's x. It aims where a shell does the most good.
local function moveTank(self: any, dt: number)
	local T, layout = Rules.TANK, self.layout
	if not self.tank then
		if self.support and self.z >= layout.tankAt then
			self.tank = { reload = 1.2 }
			self:emit({ kind = "tank" })
		end
		return
	end
	local shell = self.shell
	if shell then
		shell.time -= dt
		if shell.target.hp > 0 then
			shell.x, shell.z = shell.target.x, shell.target.z
		end
		if shell.time <= 0 then
			self.shell = nil
			self:emit({ kind = "tankHit", x = shell.x, z = shell.z })
			blast(self, shell.x, shell.z, T.splash, shell.damage, T.armor, false)
			if self.status == "win" then
				return
			end
		end
	end
	self.tank.reload -= dt
	if self.tank.reload <= 0 then
		while layout.marks[self.mark + 1] and layout.marks[self.mark + 1].z <= self.z do
			self.mark += 1
		end
		local amount = T.dps * T.interval * self.ratio * layout.marks[self.mark].power
		local target, most = nil, 0
		for _, e in self.enemies do
			local ahead = e.z - self.z
			if e.hp > 0 and ahead > 9 and ahead < T.range then
				local good = 0
				for _, o in self.enemies do
					local dx, dz = o.x - e.x, o.z - e.z
					if o.hp > 0 and dx * dx + dz * dz <= T.splash * T.splash then
						good += math.min(o.hp, amount)
					end
				end
				if good > most then
					target, most = e, good
				end
			end
		end
		if target then
			self.tank.reload = T.interval
			self.shell = { time = T.flight, damage = amount, target = target, x = target.x, z = target.z }
			local walk = if target.boss then 0 else target.speed * T.flight
			self:emit({ kind = "tankFire", x = target.x, z = target.z - walk })
		else
			self.tank.reload = 0.25
		end
	end
end

-- One attack of the Destroyer or the Automaton: which places are painted when, and when they are hit.
-- lane: the place reaches from the boss to the squad. from and to: something rolls across it.
local function compose(self: any, move: string, tell: number): { any }
	local S = Rules.STRIKES
	local spec = (S :: any)[move]
	local x, slot, out = self.x, S.slot, {}
	local mine = math.clamp(math.floor((x + HALF) / slot), 0, 2) - 1 -- -1, 0 or 1
	if move == "shell" or move == "hunt" or move == "chase" then
		for i = 1, spec.count do
			local at = (i - 1) * (spec.every or 0)
			table.insert(out, { show = at, land = at + (if i == 1 then tell else math.min(tell, spec.tell)), share = spec.share }) -- aimed when it is painted
		end
	elseif move == "bracket" then
		local other = (mine + 2 + self.rng:int(0, 1)) % 3 - 1
		for i, place in { mine, other } do
			table.insert(out, { show = 0, land = tell + (i - 1) * 0.12, x = place * slot, share = spec.share })
		end
	elseif move == "creep" then
		local side = if x > 0.5 then 1 elseif x < -0.5 then -1 else self.rng:sign()
		for i = 0, 2 do
			table.insert(out, { show = i * 0.12, land = tell + i * spec.every, x = side * (1 - i) * slot, share = spec.share })
		end
	elseif move == "beat" or move == "beats" then
		local middle = mine == 0
		for i = 1, spec.count do
			local at = (i - 1) * (spec.every or 0)
			for _, place in if middle then { 0 } else { -1, 1 } do
				table.insert(out, { show = at, land = at + tell, x = place * slot, share = spec.share, lane = true })
			end
			middle = not middle
		end
	else
		local side = if x > 0.5 then 1 elseif x < -0.5 then -1 else self.rng:sign()
		for i = 1, spec.count do
			local at = (i - 1) * (spec.every or 0)
			local from, to = side * HALF, -side * S.past
			table.insert(out, { show = at, land = at + tell, x = (from + to) / 2, half = math.abs(from - to) / 2, from = from, to = to, share = spec.share })
			side = -side
		end
	end
	return out
end

local function strike(self: any, e: Enemy, zone: any)
	if not e.struck then
		e.struck = true
		e.hits += 1
	end
	zone.caught = true
	local B = Rules.BOSS
	lose(self, math.max(1, math.floor(e.bite * zone.share * B.fury[math.min(e.hits, #B.fury)] + 0.5)), self.x, self.z + 1, "boss")
end

-- The Destroyer and the Automaton. What is painted is exactly what hits, at the moment its fill is complete.
local function moveMachine(self: any, e: Enemy, dt: number)
	local K, S, plan = Rules.BOSSES[e.kind], Rules.STRIKES, self.layout.boss
	e.clock += dt
	local function enter(state: string)
		e.state, e.clock = state, 0
	end
	if e.state == "walk" then
		if self.status == "run" then
			return
		end
		local stop = self.z + Rules.BOSS.stand
		e.z = math.max(stop, e.z - Rules.BOSS.walk * dt)
		if e.z <= stop then
			enter("idle")
			self:emit({ kind = "bossReady", x = e.x, z = e.z })
		end
	elseif e.state == "idle" then
		local goal = if K.post > 0 then e.post else self.x * 0.3
		e.x += math.clamp(goal - e.x, -K.drift * dt, K.drift * dt)
		if e.clock >= K.pause or e.slams == 0 then
			if plan.rage and not e.raged and e.hp < e.max * 0.5 then
				e.raged = true
				enter("roar")
				self:emit({ kind = "bossRage", x = e.x, z = e.z })
				return
			end
			local moves = if e.raged then plan.rage else plan.moves
			local move = moves[e.attacks % #moves + 1]
			local tell = math.max(K.quick, (K.tell - 0.04 * e.attacks) * plan.pace)
			e.attacks += 1
			e.slams += 1
			e.chain += 1
			e.zones, e.queue = {}, compose(self, move, tell)
			enter("attack")
			self:emit({ kind = "bossMove", move = move, x = e.x, z = e.z })
		end
	elseif e.state == "attack" then
		while e.queue[1] and e.clock >= e.queue[1].show do
			local zone = table.remove(e.queue, 1) :: any
			zone.half = zone.half or S.half
			zone.x = zone.x or math.clamp(self.x, S.half - HALF, HALF - S.half)
			table.insert(e.zones, zone)
			self:emit({ kind = "bossZone", boss = e.kind, x = zone.x, half = zone.half, time = zone.land - e.clock, lane = zone.lane, from = zone.from, to = zone.to, z = e.z })
		end
		local open = #e.queue
		for _, zone in e.zones do
			if zone.done or e.clock < zone.land then
				open += if zone.done then 0 else 1
				continue
			end
			local reach = self:halfWidth() * 0.45
			if zone.from then
				-- The wheel hits whoever it passes on its way, once.
				local k = math.min(1, (e.clock - zone.land) / S.roll)
				local at = zone.from + (zone.to - zone.from) * k
				if not zone.caught and math.abs(at - self.x) < 1.5 + reach and math.abs(self.x - zone.x) < zone.half + reach then
					strike(self, e, zone)
					self:emit({ kind = "bossLand", boss = e.kind, x = self.x, half = zone.half, caught = true, wheel = true, z = e.z })
				end
				if k < 1 then
					open += 1
				else
					zone.done = true
					self:emit({ kind = "bossRolled", x = zone.to, caught = zone.caught == true })
				end
			else
				zone.done = true
				if math.abs(self.x - zone.x) < zone.half + reach then
					strike(self, e, zone)
				end
				self:emit({ kind = "bossLand", boss = e.kind, x = zone.x, half = zone.half, lane = zone.lane, caught = zone.caught == true, z = e.z })
				for _, c in self.crates do
					if zone.lane and c.state == "up" and c.z > self.layout.length and math.abs(c.x - zone.x) < zone.half + c.half * 0.4 then
						c.state = "crashed"
						self:emit({ kind = "crateCrash", id = c.id, x = c.x, z = c.z })
					end
				end
			end
			if self.army <= 0 then
				return
			end
		end
		if open == 0 then
			e.zones = {}
			if e.chain < K.round then
				enter("idle")
			else
				e.tell = if e.struck then K.open else K.clean
				enter("stun")
				self:emit({ kind = "bossOpen", boss = e.kind, clean = not e.struck, time = e.tell, x = e.x, z = e.z })
				e.chain, e.struck = 0, false
			end
		end
	elseif e.state == "roar" then
		if e.clock >= Rules.BOSS.roar then
			enter("idle")
			e.clock = K.pause
		end
	elseif e.clock >= e.tell then
		-- Open for long enough. The Destroyer drives to another place for the next volley.
		e.post = if e.post > 0 then -K.post elseif e.post < 0 then K.post else (if self.x > 0 then -K.post else K.post)
		enter("idle")
	end
end

local function moveBoss(self: any, e: Enemy, dt: number)
	local B = Rules.BOSS
	e.clock += dt
	local function enter(state: string)
		e.state, e.clock = state, 0
	end
	local function warn(move: string, tell: number)
		-- Aim at where the squad stands now. Standing still is always wrong.
		local x = self.x
		if move == "twin" then
			local mine = math.clamp(math.floor((x + HALF) / 8), 0, 2)
			local other = (mine + 1 + self.rng:int(0, 1)) % 3
			e.lanes, e.half = { mine * 8 - 8, other * 8 - 8 }, B.twin
		elseif move == "wide" then
			local side = if x > 0.5 then 1 elseif x < -0.5 then -1 else self.rng:sign()
			e.lanes, e.half = { side * (HALF - B.wide) }, B.wide
		else
			e.lanes, e.half = { math.clamp(x, -HALF + B.lane, HALF - B.lane) }, B.lane
		end
		e.tell = tell
		e.slams += 1
		enter("warn")
		self:emit({ kind = "bossWarn", lanes = e.lanes, half = e.half, time = tell, z = e.z })
	end
	if e.state == "walk" then
		if self.status == "run" then
			return -- he waits at the end of the road
		end
		local stop = self.z + B.stand
		e.z = math.max(stop, e.z - B.walk * dt)
		if e.z <= stop then
			enter("idle")
			self:emit({ kind = "bossReady", x = e.x, z = e.z })
		end
	elseif e.state == "idle" then
		e.x += math.clamp(self.x * 0.6 - e.x, -B.drift * dt, B.drift * dt)
		if e.clock >= B.pause or e.attacks == 0 then
			local plan = self.layout.boss
			if plan.rage and not e.raged and e.hp < e.max * 0.5 then
				e.raged = true
				enter("roar")
				self:emit({ kind = "bossRage", x = e.x, z = e.z })
				return
			end
			local moves = if e.raged then plan.rage else plan.moves
			local move = if e.attacks >= B.patience then "twin" else moves[e.attacks % #moves + 1]
			e.chain = if move == "double" then 1 else 0
			warn(move, math.max(B.quick, (B.tell - 0.06 * e.attacks) * self.layout.boss.pace))
			e.attacks += 1
		end
	elseif e.state == "warn" then
		if e.clock >= e.tell then
			local caught = false
			for _, lane in e.lanes do
				if math.abs(self.x - lane) < e.half + self:halfWidth() * 0.45 then
					caught = true
				end
			end
			local more = e.chain > 0 and not caught -- being hit ends the series
			self:emit({ kind = "bossSlam", lanes = e.lanes, half = e.half, z = e.z, caught = caught, more = more })
			enter(if caught then "rest" elseif more then "again" else "stun")
			-- His fists also break whatever lies in the arena.
			for _, c in self.crates do
				if c.state == "up" and c.z > self.layout.length then
					for _, lane in e.lanes do
						if c.state == "up" and math.abs(c.x - lane) < e.half + c.half * 0.4 then
							c.state = "crashed"
							self:emit({ kind = "crateCrash", id = c.id, x = c.x, z = c.z })
						end
					end
				end
			end
			if caught then
				e.hits += 1
				lose(self, math.floor(e.bite * B.fury[math.min(e.hits, #B.fury)] + 0.5), self.x, self.z + 1, "boss")
			end
		end
	elseif e.state == "again" then
		if e.clock >= B.again then
			e.chain -= 1
			warn("single", math.max(B.brisk, e.tell * B.second))
		end
	elseif e.state == "roar" then
		if e.clock >= B.roar then
			enter("idle")
			e.clock = B.pause
		end
	elseif e.clock >= (if e.state == "stun" then B.stun else B.rest) then
		enter("idle")
	end
end

-- Keeps a wind-up on the road: off the divider, and on the bridge.
local function contain(self: any, e: Enemy)
	for r = self.nextRoad, #self.layout.roads do
		local road = self.layout.roads[r]
		if e.z < road.from - 1 then
			break
		end
		if e.z < road.to + 12 then
			local k = math.clamp((road.to + 12 - e.z) / 12, 0, 1)
			if road.kind == "split" then
				local out = (road.half + e.radius) * k
				if math.abs(e.x) < out then
					e.x = if e.x < 0 then -out else out
				end
			else
				local edge = HALF + (road.half - HALF) * k - e.radius
				e.x = math.clamp(e.x, -edge, edge)
			end
		end
	end
end

local function moveEnemies(self: any, dt: number)
	local enemies = self.enemies
	local width = self:halfWidth()
	local count, kept = #enemies, 0
	for i = 1, count do
		local e = enemies[i]
		local alive = e.hp > 0
		if alive and self.army > 0 then
			local ahead = e.z - self.z
			if e.boss then
				if e.kind == "brute" then moveBoss(self, e, dt) else moveMachine(self, e, dt) end
			else
				if ahead < Rules.AGGRO then
					local before = e.z
					e.z -= e.speed * (if ahead < Rules.CHARGE then Rules.HURRY else 1) * dt
					local drift = e.drift * dt
					local goal = math.clamp(self.x + e.offset * (width + 0.5), -HALF + 1, HALF - 1)
					e.x += math.clamp(goal - e.x, -drift, drift)
					contain(self, e)
					for c = self.firstCrate or 1, #self.crates do
						local wall = self.crates[c]
						if wall.z > before then
							break
						end
						if wall.wall and wall.state == "up" and e.z < wall.z + 2 and math.abs(e.x - wall.x) <= wall.half + 0.3 then
							e.z = math.min(before, wall.z + 2) -- they pile up behind a block wall
						end
					end
				end
				if ahead < width * 0.7 + 0.8 and ahead > -width and math.abs(e.x - self.x) < width + e.radius * 0.6 then
					alive = false
					self:emit({ kind = "crash", id = e.id, x = e.x, z = e.z })
					lose(self, e.bite, e.x, e.z, "enemy")
				elseif ahead < -12 then
					alive = false
					self:emit({ kind = "gone", id = e.id })
				end
			end
		end
		if alive then
			kept += 1
			enemies[kept] = e
		end
	end
	for i = count, kept + 1, -1 do
		enemies[i] = nil
	end
end

-- One train at a time. Whoever stands on its rails is run over: wind-ups pay as if shot.
local function moveTrain(self: any)
	local T = Rules.TRAIN
	local spec = self.layout.trains[self.nextTrain]
	if not spec then
		return
	end
	local left = spec.z - self.z
	if left > T.notice then
		return
	end
	local train = self.train
	if not train then
		train = { x = spec.x, head = 0, hit = false }
		self.train = train
		self:emit({ kind = "train", x = spec.x, half = T.half, z = spec.z, time = left / Rules.ADVANCE })
	end
	train.head = spec.z + left * T.speed / Rules.ADVANCE
	local tail, reach = train.head + T.length, Rules.lead(self.army, self.tank ~= nil)
	for _, e in self.enemies do
		if e.hp > 0 and not e.boss and e.z > train.head - 2 and e.z < tail and math.abs(e.x - spec.x) < T.half + e.radius * 0.5 then
			e.hp = 0
			self.kills += 1
			self.loot = math.min(1, self.loot + e.max / self.layout.loot)
			self:emit({ kind = "kill", id = e.id, x = e.x, z = e.z, boss = false, role = e.role, cause = "train" })
		end
	end
	if not train.hit and train.head < self.z + reach and tail > self.z - reach and math.abs(self.x - spec.x) < T.half + self:halfWidth() * 0.7 then
		train.hit = true
		lose(self, spec.bite, spec.x, self.z + 1, "train")
	end
	if tail < self.z - 16 then
		self.train = nil
		self.nextTrain += 1
	end
end

local function crossRoad(self: any)
	local layout = self.layout
	-- Each row resolves exactly once, when the player's avatar runs through it.
	local row = self.rows[self.nextRow]
	if row and self.z + Rules.lead(self.army, self.tank ~= nil) >= row.z then
		local index = self.nextRow
		self.nextRow += 1
		for g, gate in row.gates do
			if math.abs(self.x - gate.x) <= gate.half then
				local before = self.army
				self.army = Rules.applyGate(before, gate.op, gate.value)
				self.peak = math.max(self.peak, self.army)
				self:emit({ kind = "gate", row = index, gate = g, before = before, after = self.army, op = gate.op, value = gate.value })
				break
			end
		end
		self:emit({ kind = "row", row = index })
	end
	local width = self:halfWidth()
	local first = self.firstCrate or 1
	for c = first, #self.crates do
		local crate = self.crates[c]
		if crate.z - self.z > width * 0.7 + 2 then
			break
		end
		if crate.state == "up" then
			if math.abs(crate.x - self.x) < width * (if crate.wall then 0.45 else 0.8) + crate.half and crate.z > self.z - 1 then
				crate.state = "crashed"
				if not crate.wall and crate.hp < crate.max * 0.5 then
					-- Nearly open: it bursts as they run into it and still pays half.
					crate.hp, crate.value = 0, if crate.reward == "army" then math.max(1, math.floor(crate.value / 2)) else crate.value / 2
					damageCrate(self, crate, 0, crate.x)
					continue
				end
				for _, other in self.crates do -- a wall hurts once, however much of it is touched
					if crate.wall and other.wall == crate.wall and other.state == "up" then
						other.state = "missed"
					end
				end
				self:emit({ kind = "crateCrash", id = crate.id, x = crate.x, z = crate.z })
				lose(self, crate.bite, if crate.wall then self.x else crate.x, crate.z, if crate.wall then "wall" else "crate")
			elseif crate.z < self.z - 6 then
				crate.state = "missed"
			end
		end
		if crate.state ~= "up" and c == (self.firstCrate or 1) then
			self.firstCrate = c + 1
		end
	end
	for _, h in self.hazards do
		if not h.hit and self.army > 0 and h.z - self.z < width * 0.6 + 1 and h.z > self.z - 2 and math.abs(h.x - self.x) < h.half + width * 0.8 then
			h.hit = true
			self:emit({ kind = "hazard", id = h.id, x = self.x, z = h.z })
			lose(self, h.bite, self.x, h.z, "hazard")
		end
	end
end

-- How far left and right the squad can go here.
function Sim.limits(self: any): (number, number)
	local R = Rules.ROADS
	local room = math.min(self:halfWidth() * 0.8, 3.6)
	local low, high = -HALF + room, HALF - room
	local road = self.layout.roads[self.nextRoad]
	if road then
		local k = math.clamp((self.z - (road.from - math.max(R.nose, Rules.lead(self.army, self.tank ~= nil) - 2) - R.funnel)) / R.funnel, 0, 1)
		if self.z > road.to + R.tail then
			self.nextRoad += 1
			self.side = 0
		elseif k > 0 then
			if road.kind == "split" then
				if self.side == 0 then
					self.side = if self.x < 0 then -1 else 1
					self:emit({ kind = "side", side = self.side, road = self.nextRoad })
				end
				local inner = (road.half + R.hold) * k
				if self.side < 0 then
					high = math.min(high, -inner)
				else
					low = math.max(low, inner)
				end
			else
				local edge = math.max(0.4, road.half - room)
				high += (edge - high) * k
				low = -high
			end
		end
	end
	return low, high
end

-- Advance one step, steering toward goalX.
function Sim.step(self: any, goalX: number)
	if self.status == "win" or self.status == "lose" then
		return
	end
	local dt, layout = self.dt, self.layout
	self.time += dt

	local low, high = self:limits()
	local reach = Rules.STEER * dt
	self.x += math.clamp(math.clamp(goalX, low, high) - self.x, -reach, reach)
	self.x = math.clamp(self.x, low, high)

	if self.status == "run" then
		self.z += Rules.ADVANCE * dt
		if not self.bossEntity and self.z >= layout.length - Rules.BOSS.early then
			self.bossEntity = addEnemy(self, layout.boss, layout.length + Rules.BOSS.wait)
			self:emit({ kind = "boss" })
		end
		if self.z >= layout.length then
			self.z = layout.length
			self.status = "boss"
		end
	else
		self.bossTime += dt
		local escort = layout.escorts[self.nextEscort]
		while escort and self.bossTime >= escort.at do
			addEnemy(self, escort, layout.length + (escort.ahead or 76))
			self.nextEscort += 1
			escort = layout.escorts[self.nextEscort]
		end
	end

	local spec = layout.enemies[self.nextEnemy]
	while spec and spec.z - self.z < Rules.SIGHT and #self.enemies < Rules.MAX_ENEMIES do
		addEnemy(self, spec, spec.z)
		self.nextEnemy += 1
		spec = layout.enemies[self.nextEnemy]
	end

	self.reload -= dt
	if self.reload <= 0 then
		self.reload += self.weapon.interval
		fire(self)
	end
	moveBullets(self, dt)
	if self.status ~= "win" then
		moveTank(self, dt)
	end
	if self.status == "win" then
		return
	end
	moveTrain(self)
	moveEnemies(self, dt)
	if self.army > 0 then
		crossRoad(self)
	end
	if self.time > Rules.MAX_SECONDS and self.army > 0 then
		self.status = "lose"
		self:emit({ kind = "lose" })
	end
end

return Sim
