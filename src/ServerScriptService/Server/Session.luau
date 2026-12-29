--!strict
-- One player's authority: what they own, and the stage they are playing. The client
-- sends only steering. This replays it and decides victory, survivors and coins.
local Shared = game.ReplicatedStorage.Shared
local Rules = require(Shared.Rules)
local Stage = require(Shared.Stage)
local Sim = require(Shared.Sim)

local Session = {}
Session.__index = Session

local SLACK = 150 -- ticks a client may run ahead of the clock (network bursts)

function Session.new(entry: any, clock: (() -> number)?)
	return setmetatable({ entry = entry, clock = clock or os.clock, run = nil :: any, runs = 0, onResult = nil :: any }, Session)
end

function Session.view(self: any): any
	local p = self.entry.profile
	return {
		stage = p.stage, best = p.best, coins = p.coins, army = p.army, damage = p.damage,
		weapon = p.weapon, weapons = table.clone(p.weapons), saving = self.entry.savable,
		gems = p.gems, boosts = table.clone(p.boosts), tank = p.tank,
	}
end

function Session.start(self: any): any
	if self.starting then
		return nil
	end
	self.starting = true
	self:abandon()
	local p = self.entry.profile
	local stage = p.stage
	local relief = Stage.validate(stage) -- yields between attempts
	self.runs += 1
	local setup = {
		id = self.runs, stage = stage, relief = relief, weapon = p.weapon,
		army = Rules.startingArmy(p), ratio = Rules.startingRatio(p, stage), tank = p.tank,
	}
	local layout = Stage.generate(stage, relief)
	self.run = {
		id = setup.id, stage = stage, ticks = 0, started = self.clock(),
		sim = Sim.new({ layout = layout, army = setup.army, ratio = setup.ratio, weapon = setup.weapon, tank = setup.tank }),
		expected = layout.expected, coinBoost = Rules.boost(p.boosts, "coins"),
	}
	self.starting = false
	return setup
end

-- Pays out exactly once: the run is detached before anything is awarded.
-- An abandoned run pays nothing; only fighting to the end does.
function Session.finish(self: any, abandoned: boolean?): any
	local run = self.run
	if not run then
		return nil
	end
	self.run = nil
	local sim, p = run.sim, self.entry.profile
	local win = sim.status == "win"
	local progress = sim:progress()
	-- Loot is what the squad shot down; the bonus is for beating the Brute.
	local loot = if abandoned then 0 else Rules.lootCoins(run.stage, sim.loot)
	local bonus = if win then Rules.winBonus(run.stage, sim.army / run.expected) else 0
	local coins = math.floor((loot + bonus) * run.coinBoost + 0.5)
	-- A stage can only be won once, so its gems are only ever paid once.
	local gems = if win then Rules.gemReward(run.stage) else 0
	local record = win and run.stage > p.best
	if win then
		p.best = math.max(p.best, run.stage)
		p.stage = math.min(Rules.MAX_STAGE, math.max(p.stage, run.stage + 1))
	end
	p.coins = math.min(2 ^ 53, p.coins + coins)
	p.gems = math.min(2 ^ 53, p.gems + gems)
	if win or coins > 0 then
		self.entry.dirty = true
	end
	return { id = run.id, win = win, stage = run.stage, coins = coins, loot = loot, bonus = bonus, gems = gems, record = record, army = sim.army, kills = sim.kills, progress = progress, profile = self:view() }
end

function Session.abandon(self: any): any
	local result = self:finish(true)
	if result and self.onResult then
		self.onResult(result)
	end
	return result
end

-- steering: one signed byte per tick, in tenths of a stud. Returns false if refused.
function Session.steer(self: any, id: any, steering: any): boolean
	local run = self.run
	if not run or id ~= run.id or typeof(steering) ~= "buffer" then
		return false
	end
	local count = buffer.len(steering)
	if count < 1 or count > 240 then
		return false
	end
	-- Game time cannot run faster than real time.
	if run.ticks + count > (self.clock() - run.started) / Rules.TICK + SLACK then
		return false
	end
	run.ticks += count
	local sim = run.sim
	for i = 0, count - 1 do
		sim:step(buffer.readi8(steering, i) / 10)
		if sim.status == "win" or sim.status == "lose" then
			local result = self:finish()
			if self.onResult then
				self.onResult(result)
			end
			break
		end
	end
	return true
end

function Session.buy(self: any, kind: any): boolean
	local p = self.entry.profile
	local price
	if kind == "army" then
		price = Rules.armyPrice(p.army)
		if p.army >= 400 then
			return false
		end
	elseif kind == "damage" then
		price = Rules.damagePrice(p.damage, p.stage)
	elseif kind == "tank" and not p.tank then
		price = Rules.TANK.price
	elseif type(kind) == "string" and Rules.WEAPONS[kind] and not p.weapons[kind] then
		price = Rules.WEAPONS[kind].price
	else
		return false
	end
	if p.coins < price then
		return false
	end
	p.coins -= price
	if kind == "army" or kind == "damage" then
		p[kind] += 1
	elseif kind == "tank" then
		p.tank = true
	else
		p.weapons[kind] = true
		p.weapon = kind
	end
	self.entry.dirty = true
	return true
end

-- Gems buy the next level of a permanent boost. Levels never expire.
function Session.buyBoost(self: any, name: any): boolean
	local p = self.entry.profile
	if type(name) ~= "string" or not Rules.BOOSTS[name] then
		return false
	end
	local level = p.boosts[name] or 0
	local price = Rules.BOOST_PRICES[level + 1]
	if not price or p.gems < price then
		return false
	end
	p.gems -= price
	p.boosts[name] = level + 1
	self.entry.dirty = true
	return true
end

function Session.select(self: any, weapon: any): boolean
	local p = self.entry.profile
	if type(weapon) ~= "string" or not p.weapons[weapon] then
		return false
	end
	if p.weapon ~= weapon then
		p.weapon = weapon
		self.entry.dirty = true
	end
	return true
end

return Session
