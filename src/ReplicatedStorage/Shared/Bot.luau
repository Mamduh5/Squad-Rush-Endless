--!strict
-- A deliberately imperfect reference player. The generator uses it to reject stages
-- that an ordinary player could not beat, and QA uses it to judge the choices in a stage.
local Rules = require(script.Parent.Rules)
local Rng = require(script.Parent.Rng)

local Bot = {}
Bot.__index = Bot

-- skill: chance of making the better choice, and how tightly it aims.
-- manner: nil thinks about the enemies too; "greedy" only looks at the biggest reward;
-- "timid" goes where the fewest enemies are; -1 or 1 always takes that side of a divided road.
function Bot.new(sim: any, seed: number, skill: number, manner: any?)
	return setmetatable({
		sim = sim, rng = Rng.new(seed, 991), skill = skill, manner = manner, next = 0, x = 0, row = 0, gate = nil :: any,
		road = 0, side = 0, wobble = 0, seen = 0, dodge = false, train = 0, late = 0,
	}, Bot)
end

-- What a part of the road is worth: soldiers gained, minus those expected to be lost there.
-- seconds: how long the squad can shoot into it.
function Bot.appraise(self: any, low: number, high: number, from: number, to: number, seconds: number): number
	local sim, layout = self.sim, self.sim.layout
	local weapon = sim.weapon
	local fire = weapon.dps * sim.ratio * sim.boost * Rules.firepower(sim.army) * seconds
	local health, bites, worth = 0, 0, 0
	local function meet(e: any)
		if e.x >= low and e.x <= high and e.z > from - 25 and e.z < to + 30 then
			health += e.hp / (if e.role == "heavy" then weapon.armor else 1)
			bites += e.bite
		end
	end
	for _, e in sim.enemies do
		if e.hp > 0 and not e.boss then
			meet(e)
		end
	end
	for i = sim.nextEnemy, #layout.enemies do
		if layout.enemies[i].z > to + 30 then
			break
		end
		meet(layout.enemies[i])
	end
	if self.manner ~= "greedy" and health > 0 then
		worth -= bites * math.max(0, 1 - fire / health)
	end
	if self.manner == "timid" then
		return -health
	end
	local left = if self.manner == "greedy" then fire else fire - health
	for _, c in sim.crates do
		if c.state == "up" and c.reward ~= "none" and c.x >= low and c.x <= high and c.z > from and c.z < to then
			local share = math.clamp(left / (c.hp / weapon.armor), 0, 1)
			if share > 0.8 then
				worth += if c.reward == "army" then c.value elseif c.reward == "fire" then sim.army * c.value * 0.9 else sim.army * 0.15
			end
			left -= c.hp / weapon.armor
		end
	end
	for r = sim.nextRow, #sim.rows do
		local row = sim.rows[r]
		if row.z > to then
			break
		elseif row.z > from then
			for _, g in row.gates do
				if g.x > low and g.x < high then
					worth += Rules.applyGate(sim.army, g.op, g.value) - sim.army
				end
			end
		end
	end
	return worth
end

function Bot.decide(self: any): number
	local sim = self.sim
	local layout, x, z = sim.layout, sim.x, sim.z
	local range = sim.weapon.range
	local width = sim:halfWidth()
	local goal = x

	-- What to shoot: whatever is about to arrive, then crates, then the rest.
	local target, near = nil, range
	for _, e in sim.enemies do
		local d = e.z - z
		if d > 0 and d < near + (if e.boss then -14 else 0) then
			target, near = e, d
		end
	end
	if target then
		goal = target.x
	end
	local strength = sim.weapon.dps * sim.ratio * sim.boost * Rules.firepower(sim.army) * sim.weapon.armor
	if not target or near > 30 then
		local best, wall = nil, nil
		for _, c in sim.crates do
			local d = c.z - z
			if c.state == "up" and d > 6 and d < range then
				if c.wall then
					-- Break through where something waits behind, if there is time; else at the thinnest place.
					local function weak(w: any): boolean
						return w.hp <= strength * (d - 5) / Rules.ADVANCE * 0.8
					end
					if not wall or (if weak(c) then not weak(wall) or c.max > wall.max else not weak(wall) and c.hp < wall.hp) then
						wall = c
					end
				elseif c.hp < strength * (d - 5) / Rules.ADVANCE * 1.3 and (not best or math.abs(c.x - x) < math.abs(best.x - x)) then
					best = c
				end
			end
		end
		if wall then
			goal = wall.x
		elseif best then
			goal = best.x
		end
	end

	-- Commit to a gate in time to reach it. A gate that grows is worth what it can still become.
	local r = sim.rows[sim.nextRow]
	if r and r.z - z < 46 then
		if self.row ~= sim.nextRow then
			self.row = sim.nextRow
			local best, value = nil, -math.huge
			for _, g in r.gates do
				local result = Rules.applyGate(sim.army, g.op, g.value)
				if g.grow then
					local signed = if g.op == "-" then -g.value else g.value
					local more = strength / sim.weapon.armor * (math.min(46, range) / Rules.ADVANCE) * 0.75 / g.grow.per * g.grow.step
					result = math.max(1, sim.army + math.min(g.grow.max, signed + more))
				end
				if self.manner ~= "greedy" then
					result += math.min(0, self:appraise(g.x - g.half, g.x + g.half, r.z - 20, r.z + 24, 2.4) - (Rules.applyGate(sim.army, g.op, g.value) - sim.army)) * 0.5
				end
				if result > value then
					best, value = g, result
				end
			end
			self.gate = if self.rng:chance(self.skill) then best else self.rng:pick(r.gates)
		end
		local g = self.gate
		local margin = math.min(g.half - 0.5, 2)
		if r.z - z < 30 or g.grow then
			goal = math.clamp(goal, g.x - g.half + margin, g.x + g.half - margin)
		end
	end

	-- A divided road: weigh both sides once, then stay.
	local road = layout.roads[sim.nextRoad]
	if road and road.kind == "split" and road.from - z < 44 then
		if self.road ~= sim.nextRoad then
			self.road = sim.nextRoad
			if type(self.manner) == "number" then
				self.side = self.manner
			elseif not self.rng:chance(self.skill) then
				self.side = self.rng:sign()
			else
				local seconds = range / 21 -- from the first shot until they arrive
				local left = self:appraise(-12, 0, road.from, road.to, seconds)
				local right = self:appraise(0, 12, road.from, road.to, seconds)
				self.side = if left > right then -1 else 1
			end
		end
		if goal * self.side < 4 then
			goal = self.side * (if target and target.x * self.side > 0 then math.max(4.3, math.abs(target.x)) else 6)
		end
	end

	-- Leave the lanes the Brute is about to slam, if noticed in time.
	local limit = Rules.ROAD_HALF - math.min(width * 0.8, 3.6)
	local boss = sim.bossEntity
	if boss and boss.state == "warn" then
		if self.seen ~= boss.slams then
			self.seen = boss.slams
			self.dodge = self.rng:chance(math.min(0.98, 0.3 + 0.7 * self.skill))
		end
		if self.dodge and boss.clock > 0.25 + 0.5 * (1 - self.skill) then
			local clear = boss.half + width * 0.45 + 0.4
			local best = nil
			for i = -9, 9 do
				local spot = i
				local safe = math.abs(spot) <= limit
				for _, lane in boss.lanes do
					safe = safe and math.abs(spot - lane) >= clear
				end
				if safe and (not best or math.abs(spot - x) < math.abs(best - x)) then
					best = spot
				end
			end
			return best or x
		end
	end

	-- The other bosses: first out of the place that is hit next, then on.
	if boss and boss.state == "attack" then
		if self.seen ~= boss.slams then
			self.seen = boss.slams
			self.dodge = self.rng:chance(math.min(0.98, 0.3 + 0.7 * self.skill))
		end
		local soon, reach = math.huge, width * 0.45 + 0.4
		for _, zone in boss.zones do
			if not zone.done and boss.clock > zone.show + 0.2 + 0.4 * (1 - self.skill) then
				soon = math.min(soon, zone.land)
			end
		end
		if self.dodge and soon < math.huge then
			local best, least = x, math.huge
			for i = -9, 9 do
				local cost = math.abs(i - x)
				if math.abs(i) > limit then
					cost = math.huge
				end
				for _, zone in boss.zones do
					if not zone.done and math.abs(i - zone.x) < zone.half + reach then
						cost += if zone.land < soon + 0.3 then 1000 else 6 -- better clear of the later ones too
					end
				end
				if cost < least then
					best, least = i, cost
				end
			end
			return best
		end
	end

	-- Do not walk into solid things.
	local function avoid(cx: number, clear: number)
		if math.abs(goal - cx) < clear then
			local left, right = cx - clear, cx + clear
			local canLeft, canRight = left >= -limit, right <= limit
			goal = if canLeft and (not canRight or math.abs(x - left) < math.abs(x - right)) then left else right
		end
	end
	for _, h in layout.hazards do
		local d = h.z - z
		if d > -2 and d < 22 then
			avoid(h.x, h.half + width * 0.8 + 0.6)
		end
	end
	for _, c in sim.crates do
		local d = c.z - z
		if c.state == "up" and not c.wall and d > -1 and d < 9 then
			avoid(c.x, 1.9 + width * 0.8 + 0.5)
		end
	end
	local train = sim.train
	if train then
		if self.train ~= sim.nextTrain then
			self.train = sim.nextTrain
			self.late = sim.time + 0.2 + 1.3 * (1 - self.skill) * self.rng:unit()
		end
		if sim.time > self.late then
			avoid(train.x, Rules.TRAIN.half + width * 0.7 + 0.5)
		end
	end
	return goal
end

function Bot.goal(self: any): number
	local sim = self.sim
	if sim.time >= self.next then
		self.next = sim.time + 0.14 -- reaction time
		self.wobble = self.rng:range(-1, 1) * (1 - self.skill) * 2.5
		self.x = self:decide() + self.wobble
	end
	return self.x
end

return Bot
