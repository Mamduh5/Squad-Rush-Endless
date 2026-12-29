--!strict
-- A deliberately imperfect reference player. The generator uses it to reject stages
-- that an ordinary player could not beat, and QA uses it to drive the real client.
local Rules = require(script.Parent.Rules)
local Rng = require(script.Parent.Rng)

local Bot = {}
Bot.__index = Bot

-- skill: chance of choosing the better gate, and how tightly it aims.
function Bot.new(sim: any, seed: number, skill: number)
	return setmetatable({ sim = sim, rng = Rng.new(seed, 991), skill = skill, next = 0, x = 0, row = 0, gate = nil :: any, wobble = 0, seen = 0, dodge = false }, Bot)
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
	if not target or near > 34 then
		local best = nil
		for _, c in sim.crates do
			local d = c.z - z
			if c.state == "up" and d > 9 and d < math.min(range, 75) then
				if not best or math.abs(c.x - x) < math.abs(best.x - x) then
					best = c
				end
			end
		end
		if best then
			goal = best.x
		end
	end

	-- Commit to a gate in time to reach it.
	local r = layout.rows[sim.nextRow]
	if r and r.z - z < 30 then
		if self.row ~= sim.nextRow then
			self.row = sim.nextRow
			local best, value = nil, -1
			for _, g in r.gates do
				local result = Rules.applyGate(sim.army, g.op, g.value)
				if result > value then
					best, value = g, result
				end
			end
			self.gate = if self.rng:chance(self.skill) then best else self.rng:pick(r.gates)
		end
		local g = self.gate
		local margin = math.min(g.half - 0.5, 2)
		goal = math.clamp(goal, g.x - g.half + margin, g.x + g.half - margin)
	end

	-- Leave the lanes the Brute is about to slam, if noticed in time.
	local boss = sim.bossEntity
	if boss and boss.state == "warn" then
		if self.seen ~= boss.attacks then
			self.seen = boss.attacks
			self.dodge = self.rng:chance(math.min(0.98, 0.3 + 0.7 * self.skill))
		end
		if self.dodge and boss.clock > 0.25 + 0.5 * (1 - self.skill) then
			local clear = boss.half + width * 0.45 + 0.4
			local limit = Rules.ROAD_HALF - math.min(width * 0.8, 3.6)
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

	-- Do not walk into solid things.
	local function avoid(cx: number, clear: number)
		if math.abs(goal - cx) < clear then
			local left, right = cx - clear, cx + clear
			local limit = Rules.ROAD_HALF - math.min(width * 0.8, 3.6)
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
		if c.state == "up" and d > -1 and d < 9 then
			avoid(c.x, 1.9 + width * 0.8 + 0.5)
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
