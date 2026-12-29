--!strict
--!native
-- The whole stage as a pure fixed-step simulation. The client runs it for instant
-- response; the server replays the same steering inputs and decides the outcome.
local Rules = require(script.Parent.Rules)
local Rng = require(script.Parent.Rng)

local Sim = {}
Sim.__index = Sim

export type Enemy = {
	id: number, x: number, z: number, hp: number, max: number, bite: number,
	radius: number, boss: boolean, offset: number, attack: number, hitBy: number,
}
export type Event = { kind: string, [string]: any }

local HALF = Rules.ROAD_HALF

-- setup: { layout, army, ratio, weapon }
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
	self.reload = 0.3
	self.bossTime = 0
	self.bossEntity = nil :: Enemy?
	self.enemies = {} :: { Enemy }
	self.nextEnemy = 1
	self.nextEscort = 1
	self.nextRow = 1
	self.crates = {} :: { any }
	for i, c in layout.crates do
		self.crates[i] = { id = i, x = c.x, z = c.z, hp = c.hp, max = c.hp, reward = c.reward, value = c.value, bite = c.bite, state = "up" }
	end
	self.hazards = {} :: { any }
	for i, h in layout.hazards do
		self.hazards[i] = { id = i, x = h.x, z = h.z, half = h.half, bite = h.bite, hit = false }
	end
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
	return Rules.halfWidth(self.army)
end

-- Progress for the bar and for partial rewards. The boss is the last tenth.
function Sim.progress(self: any): number
	if self.status == "win" then
		return 1
	end
	local road = 0.9 * math.min(1, self.z / self.layout.length)
	local boss = self.bossEntity
	if boss then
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
	local enemy: Enemy = {
		id = spec.id, x = spec.x, z = z, hp = spec.hp, max = spec.hp, bite = spec.bite,
		radius = spec.radius, boss = spec.boss == true, offset = spec.offset or 0, attack = 0, hitBy = 0,
	}
	table.insert(self.enemies, enemy)
	return enemy
end

local function damage(self: any, enemy: Enemy, amount: number, x: number, z: number)
	enemy.hp -= amount
	self:emit({ kind = "hit", id = enemy.id, x = x, z = z, boss = enemy.boss })
	if enemy.hp <= 1e-9 then
		self.kills += 1
		self:emit({ kind = "kill", id = enemy.id, x = enemy.x, z = enemy.z, boss = enemy.boss })
		if enemy.boss then
			self.status = "win"
			self:emit({ kind = "win" })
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
				left = weapon.range, damage = each, pierce = weapon.pierce, last = 0,
			})
		end
	end
	self:emit({ kind = "shoot", barrels = barrels })
end

local function moveBullets(self: any, dt: number)
	local bullets, enemies, crates = self.bullets, self.enemies, self.crates
	local travel = self.weapon.speed * dt
	local count = #bullets
	local kept = 0
	for i = 1, count do
		local b = bullets[i]
		local from = b.z
		b.z += travel
		b.x += b.vx * dt
		b.left -= travel
		local alive = b.left > 0 and math.abs(b.x) < HALF + 1
		if alive then
			-- Nearest thing crossed this step.
			local best, bestZ, isCrate = nil, math.huge, false
			local x, to = b.x, b.z
			for _, e in enemies do
				local r = e.radius
				if e.hp > 0 and e.id ~= b.last and e.z + r >= from and e.z - r <= to and math.abs(e.x - x) <= r + 0.35 and e.z < bestZ then
					best, bestZ = e, e.z
				end
			end
			for c = self.firstCrate or 1, #crates do
				local crate = crates[c]
				if crate.z - 2 > to then
					break
				end
				if crate.state == "up" and crate.z + 2 >= from and math.abs(crate.x - x) <= 2.6 and crate.z < bestZ then
					best, bestZ, isCrate = crate, crate.z, true
				end
			end
			if best then
				if isCrate then
					best.hp -= b.damage
					self:emit({ kind = "crateHit", id = best.id, x = x, z = best.z - 1.8 })
					alive = false
					if best.hp <= 1e-9 then
						best.state = "broken"
						if best.reward == "army" then
							self.army = math.min(Rules.MAX_ARMY, self.army + best.value)
							self.peak = math.max(self.peak, self.army)
						else
							self.boost += best.value
						end
						self:emit({ kind = "crate", id = best.id, x = best.x, z = best.z, reward = best.reward, value = best.value })
					end
				else
					damage(self, best, b.damage, x, best.z - best.radius * 0.6)
					if b.pierce > 0 then
						b.pierce -= 1
						b.last = best.id
					else
						alive = false
					end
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
				local reach = width * 0.6 + 4.5
				if ahead > reach then
					e.z = math.max(self.z + reach, e.z - 5.5 * dt)
					e.x += math.clamp(self.x - e.x, -4 * dt, 4 * dt)
				else
					e.attack += dt
					if e.attack >= 0.55 then
						e.attack = 0
						self:emit({ kind = "bossHit", x = e.x, z = e.z })
						lose(self, e.bite, self.x, self.z + 1, "boss")
					end
				end
			else
				if ahead < Rules.AGGRO then
					e.z -= Rules.ENEMY_SPEED * dt
					local drift = Rules.ENEMY_DRIFT * dt
					local goal = math.clamp(self.x + e.offset * (width + 0.5), -HALF + 1, HALF - 1)
					e.x += math.clamp(goal - e.x, -drift, drift)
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

local function crossRoad(self: any)
	local layout = self.layout
	-- Each row resolves exactly once, for the squad's centre.
	local row = layout.rows[self.nextRow]
	if row and self.z >= row.z then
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
			if math.abs(crate.x - self.x) < width * 0.8 + 1.9 and crate.z > self.z - 1 then
				crate.state = "crashed"
				self:emit({ kind = "crateCrash", id = crate.id, x = crate.x, z = crate.z })
				lose(self, crate.bite, crate.x, crate.z, "crate")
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

-- Advance one step, steering toward goalX.
function Sim.step(self: any, goalX: number)
	if self.status == "win" or self.status == "lose" then
		return
	end
	local dt, layout = self.dt, self.layout
	self.time += dt

	local limit = HALF - math.min(self:halfWidth() * 0.8, 3.6)
	local reach = Rules.STEER * dt
	self.x += math.clamp(math.clamp(goalX, -limit, limit) - self.x, -reach, reach)
	self.x = math.clamp(self.x, -limit, limit)

	if self.status == "run" then
		self.z += Rules.ADVANCE * dt
		if self.z >= layout.length then
			self.z = layout.length
			self.status = "boss"
			self.bossEntity = addEnemy(self, layout.boss, layout.length + 82)
			self:emit({ kind = "boss" })
		end
	else
		self.bossTime += dt
		local escort = layout.escorts[self.nextEscort]
		while escort and self.bossTime >= escort.at do
			addEnemy(self, escort, layout.length + 84)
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
	if self.status == "win" then
		return
	end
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
