--!strict
-- Every number that shapes balance lives here. GAME.md explains the formulas.
-- Only + - * / floor and sqrt are used, so client and server agree bit for bit.
local Rules = {}

Rules.TICK = 1 / 60
Rules.ROAD_HALF = 12
Rules.ADVANCE = 17 -- studs per second
Rules.STEER = 46 -- maximum sideways studs per second
Rules.SIGHT = 125 -- enemies enter the simulation this far ahead
Rules.AGGRO = 95 -- and start running at this distance
Rules.ENEMY_SPEED = 8
Rules.ENEMY_DRIFT = 2.4
Rules.MAX_VISIBLE = 45 -- rendered soldiers; the logical army has no such limit
Rules.MAX_ENEMIES = 64 -- active enemies
Rules.MAX_ARMY = 1e15
Rules.MAX_STAGE = 1e12 -- see GAME.md, "Numerical range"
Rules.MAX_SECONDS = 180

-- The Brute stops at a distance and slams lanes of the road. Dodging one stuns him.
Rules.BOSS = {
	walk = 16, stand = 34, drift = 5, -- studs per second, studs, studs per second
	pause = 1.1, tell = 1.25, quick = 0.8, -- seconds before a warning; warning length, first and shortest
	rest = 0.9, stun = 1.8, exposed = 2, -- seconds after a hit; after a dodge; damage taken while stunned
	patience = 7, -- after this many attacks every one covers two lanes
	lane = 4, twin = 3.6, -- half widths of one lane, and of two lanes at once
}

export type Weapon = {
	name: string, blurb: string, detail: string, price: number, order: number,
	interval: number, barrels: number, pellets: number, spread: number, jitter: number,
	range: number, speed: number, dps: number, pierce: number, push: number, armor: number,
}

-- dps is "reference seconds of fire per second" if every pellet lands. push: studs an
-- enemy is knocked back per hit. armor: damage multiplier against crates and the Brute.
Rules.WEAPONS = {
	rifle = {
		name = "Rifle", blurb = "Longest reach", detail = "Accurate at long range. Hits first.", price = 0, order = 1,
		interval = 0.2, barrels = 5, pellets = 1, spread = 0, jitter = 0,
		range = 74, speed = 170, dps = 1, pierce = 0, push = 0, armor = 1,
	},
	shotgun = {
		name = "Shotgun", blurb = "Breaks crowds", detail = "Wide blasts pierce and knock enemies back. Short range.", price = 300, order = 2,
		interval = 0.5, barrels = 4, pellets = 5, spread = 20, jitter = 0,
		range = 46, speed = 150, dps = 1.75, pierce = 1, push = 0.6, armor = 0.9,
	},
	machinegun = {
		name = "Machine Gun", blurb = "Shreds armor", detail = "Rapid fire. +40% damage to crates and the Brute.", price = 1200, order = 3,
		interval = 1 / 12, barrels = 4, pellets = 1, spread = 0, jitter = 4,
		range = 60, speed = 160, dps = 1.6, pierce = 0, push = 0, armor = 1.4,
	},
} :: { [string]: Weapon }

local function power(base: number, exponent: number): number
	if exponent < 0 then
		return 1 / power(base, -exponent)
	end
	local result, factor, left = 1, base, math.floor(exponent)
	while left > 0 do
		if left % 2 == 1 then
			result *= factor
		end
		left = math.floor(left / 2)
		if left > 0 then
			factor *= factor
		end
	end
	return result
end
Rules.power = power

-- Two significant figures, so gates and prices read cleanly.
function Rules.nice(value: number): number
	if value < 20 then
		return math.max(1, math.floor(value + 0.5))
	end
	local step = 1
	while value / step >= 100 do
		step *= 10
	end
	if step == 1 then
		return math.floor(value / 5 + 0.5) * 5
	end
	return math.floor(value / step + 0.5) * step
end

-- Firepower of an army: army^0.75. Growth always helps without snowballing completely.
function Rules.firepower(army: number): number
	local root = math.sqrt(army)
	return root * math.sqrt(root)
end

-- Bigger squads fire wider volleys. The damage of a volley does not depend on this.
function Rules.barrels(weapon: Weapon, army: number): number
	return math.min(army, weapon.barrels + math.floor(math.min(army, Rules.MAX_VISIBLE) / 11))
end

-- Half of the formation's width, from the number of soldiers actually drawn.
function Rules.halfWidth(army: number): number
	return 0.55 + 0.6 * math.sqrt(math.min(army, Rules.MAX_VISIBLE))
end

-------------------------------------------------------------------- progression

function Rules.stageScale(stage: number): number
	return (9 + stage) / 10
end

function Rules.armySize(level: number): number
	local size = 5
	for _ = 1, math.min(level, 400) do
		size = math.min(Rules.MAX_ARMY, math.max(size + 1, math.floor(size * 1.1 + 0.5)))
	end
	return size
end

function Rules.armyPrice(level: number): number
	return Rules.nice(45 * power(1.19, math.min(level, 400)))
end

-- Each damage level multiplies damage by this.
Rules.DAMAGE_STEP = 1.1

-- Relative pricing: a level costs more the further it is ahead of the stage.
function Rules.damagePrice(level: number, stage: number): number
	local ahead = math.clamp(level - (stage - 1), -12, 200)
	return Rules.nice(math.max(26, 88 * power(1.18, ahead)) * Rules.stageScale(stage))
end

function Rules.expectedDamageLevel(stage: number): number
	return stage - 1
end

-- The army level reached by spending 35% of ordinary income on it.
function Rules.expectedArmyLevel(stage: number): number
	local wins = stage - 1
	local budget = 0.35 * 110 * (9 * wins + stage * wins / 2) / 10
	local level, price = 0, 45
	while budget >= price and level < 400 do
		budget -= price
		level += 1
		price *= 1.19
	end
	return level
end

-- What a stage expects from the weapon itself: nothing at first, then a bought one.
function Rules.expectedWeapon(stage: number): number
	return 1 + 0.35 * math.clamp((stage - 4) / 14, 0, 1)
end

-- The player's bullet damage relative to what this stage expects. Bounded so that
-- extreme fixtures cannot produce zero or infinity.
function Rules.damageRatio(level: number, stage: number): number
	return power(Rules.DAMAGE_STEP, math.clamp(level - Rules.expectedDamageLevel(stage), -120, 120))
end

-- The damage number shown to the player.
function Rules.damageShown(level: number): number
	return math.floor(10 * power(Rules.DAMAGE_STEP, math.min(level, 330)) + 0.5)
end

function Rules.isElite(stage: number): boolean
	return stage % 5 == 0
end

-- Coins shot loose during a stage. loot is the destroyed share of all enemies, 0 to 1.
-- A defeat keeps them, so it pays for fighting and never for standing still.
function Rules.lootCoins(stage: number, loot: number): number
	return math.floor(60 * Rules.stageScale(stage) * math.clamp(loot, 0, 1) + 0.5)
end

function Rules.winBonus(stage: number, survival: number): number
	local base = 50 * Rules.stageScale(stage) * (Rules.isElite(stage) and 1.6 or 1)
	return math.floor(base * (0.8 + 0.4 * math.clamp(survival, 0, 1)) + 0.5)
end

-- Free gems for the first victory over each elite stage.
function Rules.gemReward(stage: number): number
	return if Rules.isElite(stage) then 10 else 0
end

---------------------------------------------------------------- premium boosts

-- Permanent, bought with gems, one level at a time. Every level adds the same amount;
-- levels of one boost add up and never multiply each other.
Rules.BOOST_PRICES = { 60, 120, 240 }
Rules.BOOSTS = {
	army = { name = "Reinforcements", step = 0.08, order = 1, text = "starting soldiers" },
	damage = { name = "Sharpshooters", step = 0.06, order = 2, text = "weapon damage" },
	coins = { name = "Coin Magnet", step = 0.2, order = 3, text = "coins from every stage" },
} :: { [string]: { name: string, step: number, order: number, text: string } }

function Rules.boost(boosts: { [string]: number }, name: string): number
	return 1 + Rules.BOOSTS[name].step * (boosts[name] or 0)
end

-- What a profile brings into a stage. The only place permanent strength is combined.
function Rules.startingArmy(profile: any): number
	local size = Rules.armySize(profile.army)
	local level = profile.boosts.army or 0
	return math.min(Rules.MAX_ARMY, math.max(size + level, math.floor(size * Rules.boost(profile.boosts, "army") + 0.5)))
end

function Rules.startingRatio(profile: any, stage: number): number
	return Rules.damageRatio(profile.damage, stage) * Rules.boost(profile.boosts, "damage")
end

-------------------------------------------------------------------- arithmetic

-- Division rounds down. A gate can never leave fewer than one soldier.
function Rules.applyGate(army: number, op: string, value: number): number
	local result = army
	if op == "+" then
		result = army + value
	elseif op == "-" then
		result = army - value
	elseif op == "x" then
		result = army * value
	elseif op == "/" then
		result = math.floor(army / value)
	end
	return math.clamp(result, 1, Rules.MAX_ARMY)
end

function Rules.gateText(op: string, value: number): string
	local sign = if op == "x" then "×" elseif op == "/" then "÷" elseif op == "-" then "−" else "+"
	return sign .. Rules.format(value)
end

local SUFFIX = { "K", "M", "B", "T", "Qa" }
function Rules.format(value: number): string
	if value < 10000 then
		local text = tostring(math.floor(value + 0.5))
		if #text == 4 then
			text = text:sub(1, 1) .. "," .. text:sub(2)
		end
		return text
	end
	local tier = 0
	while value >= 1000 and tier < #SUFFIX do
		value /= 1000
		tier += 1
	end
	if value >= 1000 then
		return string.format("%.2e", value * 1e15)
	end
	-- Round down so that a price never looks affordable before it is.
	local digits = if value >= 100 then 0 elseif value >= 10 then 1 else 2
	local scale = 10 ^ digits
	local text = string.format("%." .. digits .. "f", math.floor(value * scale + 1e-6) / scale)
	if digits > 0 then
		text = text:gsub("0+$", ""):gsub("%.$", "")
	end
	return text .. SUFFIX[tier]
end

return Rules
