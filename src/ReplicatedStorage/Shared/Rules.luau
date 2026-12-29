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

export type Weapon = {
	name: string, blurb: string, price: number, order: number,
	interval: number, barrels: number, pellets: number, spread: number, jitter: number,
	range: number, speed: number, dps: number, pierce: number,
}

-- dps is "reference seconds of fire per second" if every pellet lands.
Rules.WEAPONS = {
	rifle = {
		name = "Rifle", blurb = "Long range, accurate", price = 0, order = 1,
		interval = 0.2, barrels = 5, pellets = 1, spread = 0, jitter = 0,
		range = 88, speed = 170, dps = 1, pierce = 0,
	},
	shotgun = {
		name = "Shotgun", blurb = "Wide blasts, shreds crowds", price = 250, order = 2,
		interval = 0.5, barrels = 4, pellets = 5, spread = 20, jitter = 0,
		range = 46, speed = 150, dps = 2.1, pierce = 1,
	},
	machinegun = {
		name = "Machine Gun", blurb = "Bullet hose, medium range", price = 900, order = 3,
		interval = 1 / 12, barrels = 4, pellets = 1, spread = 0, jitter = 5,
		range = 66, speed = 160, dps = 1.32, pierce = 0,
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
	return Rules.nice(40 * power(1.19, math.min(level, 400)))
end

-- Relative pricing: a level costs more the further it is ahead of the stage.
function Rules.damagePrice(level: number, stage: number): number
	local ahead = math.clamp(level - (stage - 1), -12, 200)
	return Rules.nice(math.max(10, 45 * power(1.15, ahead)) * Rules.stageScale(stage))
end

function Rules.expectedDamageLevel(stage: number): number
	return stage - 1
end

-- The army level reached by spending 40% of ordinary income on it.
function Rules.expectedArmyLevel(stage: number): number
	local wins = stage - 1
	local budget = 0.4 * 125 * (9 * wins + stage * wins / 2) / 10
	local level, price = 0, 40
	while budget >= price and level < 400 do
		budget -= price
		level += 1
		price *= 1.19
	end
	return level
end

-- The player's bullet damage relative to what this stage expects. Bounded so that
-- extreme fixtures cannot produce zero or infinity.
function Rules.damageRatio(level: number, stage: number): number
	return power(1.08, math.clamp(level - Rules.expectedDamageLevel(stage), -150, 150))
end

function Rules.isElite(stage: number): boolean
	return stage % 5 == 0
end

function Rules.winReward(stage: number, survival: number): number
	local base = 100 * Rules.stageScale(stage) * (Rules.isElite(stage) and 1.5 or 1)
	return math.floor(base * (1 + 0.5 * math.clamp(survival, 0, 1)) + 0.5)
end

function Rules.failReward(stage: number, progress: number): number
	if progress < 0.2 then
		return 0
	end
	return math.floor(35 * Rules.stageScale(stage) * math.min(progress, 1) + 0.5)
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
