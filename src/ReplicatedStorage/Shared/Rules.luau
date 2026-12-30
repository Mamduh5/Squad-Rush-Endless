--!strict
-- Every number that shapes balance lives here. GAME.md explains the formulas.
-- Only + - * / floor and sqrt are used, so client and server agree bit for bit.
local Rules = {}

Rules.TICK = 1 / 60
Rules.ROAD_HALF = 12
Rules.ADVANCE = 17 -- studs per second
Rules.STEER = 46 -- maximum sideways studs per second
Rules.SIGHT = 125 -- enemies enter the simulation this far ahead
Rules.AGGRO = 82 -- and start marching at this distance
Rules.CHARGE = 32 -- from here they break into a run
Rules.HURRY = 1.5 -- and are this much faster
Rules.MAX_VISIBLE = 60 -- rendered soldiers; the logical army has no such limit
Rules.MAX_ENEMIES = 64 -- active enemies
Rules.MAX_ARMY = 1e15
Rules.MAX_STAGE = 1e12 -- see GAME.md, "Numerical range"
Rules.MAX_SECONDS = 180

-- hp and bite are shares: a pack's total strength is fixed first, then split by these.
Rules.ENEMIES = {
	grunt = { speed = 8, drift = 2.4, radius = 1.15, hp = 1, bite = 1 },
	runner = { speed = 17, drift = 4.4, radius = 1, hp = 0.45, bite = 0.75 }, -- fast and fragile
	heavy = { speed = 5.5, drift = 1.5, radius = 1.9, hp = 5, bite = 3 }, -- slow, soaks up fire
} :: { [string]: { speed: number, drift: number, radius: number, hp: number, bite: number } }

-- Stretches of road. bridge: narrower for a while. split: a divider in the middle, the squad
-- commits to the side it is on. funnel: studs over which the road guides the squad there;
-- nose: that much before its front rank arrives.
Rules.ROADS = { funnel = 7, nose = 3, tail = 3, hold = 3.4 }

-- A toy train runs along one lane towards the squad and flattens whatever stands there, wind-ups
-- included. Its place follows from the squad's own progress, so it is the same in every replay.
Rules.TRAIN = { speed = 30, length = 32, notice = 42, half = 3 } -- notice: studs of road before it meets the squad

-- One support tank. It joins in the first seconds of every stage. Gates never touch it:
-- a shell's strength follows the stage and the player's weapon damage, not the army.
Rules.TANK = {
	name = "Support Tank", blurb = "Joins every stage", detail = "One tank rolls in early in every stage and shells whole packs. Yours forever. Gates never change it.",
	price = 900, at = 0.045, -- coins; share of the road
	interval = 1.7, flight = 0.45, range = 62, splash = 7, dps = 1.7, armor = 0.7, -- like a weapon's numbers, for everything in the splash
}

-- The Brute stops at a distance and slams lanes of the road. Dodging one stuns him.
Rules.BOSS = {
	walk = 16, stand = 28, wait = 40, early = 62, drift = 5, -- wait: how far behind the finish he stands; early: studs before it he shows up
	fury = { 1, 2.2, 3.5 }, -- every slam that hits costs more than the last: dodging must matter
	roar = 0.85, -- seconds he spends on getting angry, at half health
	pause = 0.8, tell = 1.25, quick = 0.8, -- seconds before a warning; warning length, first and shortest
	rest = 0.9, stun = 1.8, exposed = 1.6, -- seconds after a hit; after a dodge; damage taken while stunned
	patience = 7, -- after this many attacks every one covers two lanes
	lane = 4, twin = 3.6, wide = 6.4, -- half widths: one lane, each of two lanes, more than half the road
	again = 0.35, second = 0.72, brisk = 0.75, -- a double slam: gap, share of the first warning, shortest
}
-- What he does in turn. single: one lane at the squad. twin: two lanes. wide: the squad's
-- half of the road. double: a second slam where the squad went. from: first stage.
Rules.ROUTINES = {
	{ from = 1, moves = { "single" }, tip = "Leave the red lane before he slams!" },
	{ from = 6, moves = { "single", "single", "twin" }, tip = "Two red lanes: find the safe one!" },
	{ from = 8, moves = { "single", "wide" }, tip = "Wide slams: cross to the other side!" },
	{ from = 11, moves = { "double", "single" }, tip = "Double slams: keep moving!" },
	{ from = 16, moves = { "wide", "double", "twin" }, tip = "He knows every slam. Watch the red!" },
}
Rules.ELITE_ROUTINES = {
	{ from = 1, moves = { "single", "twin" }, tip = "Two red lanes: find the safe one!" },
	{ from = 10, moves = { "single", "twin", "wide" }, tip = "Wide slams: cross to the other side!" },
	{ from = 15, moves = { "double", "twin", "wide" }, tip = "He knows every slam. Watch the red!" },
}

-- Below half his health the Brute switches to one of these, the later ones only in later stages.
Rules.RAGE = {
	{ "double", "single" },
	{ "twin", "double" },
	{ "wide", "single", "wide" },
	{ "double", "wide", "twin" },
}

-- Three bosses. The Brute's rules are above. The other two attack in strikes: places painted
-- on the road, each with its own moment. round: attacks in a row before he lies open, whether
-- they hit or not; open: seconds of that, clean: when nothing hit; exposed: damage taken meanwhile.
Rules.BOSSES = {
	brute = { name = "Brute", title = "BRUTE", from = 1, hp = 1, exposed = Rules.BOSS.exposed },
	-- An artillery tank. Its shells come down where the squad stands, so the squad must keep moving.
	destroyer = {
		name = "Destroyer", title = "THE DESTROYER", from = 9, hp = 1.25, exposed = 1.6,
		round = 1, open = 1.7, clean = 2.4, pause = 0.7, drift = 14.5, post = 5, tell = 1.2, quick = 0.85, radius = 6.5,
	},
	-- A giant wind-up robot. He works through a fixed programme until his spring has run down.
	automaton = {
		name = "Automaton", title = "THE AUTOMATON", from = 14, hp = 1.2, exposed = 1.8,
		round = 2, open = 2.6, clean = 3.2, pause = 0.6, drift = 3, post = 0, tell = 1.2, quick = 0.9,
	},
} :: { [string]: any }
-- shell and hunt: aimed at the squad, one after another. bracket: two of three places at once.
-- creep: all three, from the squad's side to the other; follow the craters.
-- beat: the outer lanes and the middle in turn. cog: a cogwheel rolls over most of the road; cogs: and back.
Rules.STRIKES = {
	half = 3.6, slot = 8, -- half width of one place; distance between the three places
	shell = { count = 1, share = 1 }, hunt = { count = 3, share = 0.6, every = 0.72, tell = 0.85 }, chase = { count = 4, share = 0.55, every = 0.66, tell = 0.85 },
	bracket = { share = 1 }, creep = { share = 0.8, every = 0.62 },
	beat = { count = 2, share = 0.7, every = 1 }, beats = { count = 4, share = 0.55, every = 0.9 },
	cog = { count = 1, share = 1 }, cogs = { count = 2, share = 0.7, every = 1.6 },
	roll = 0.8, past = 2.5, -- seconds the wheel rolls; how far beyond the middle it comes
}
Rules.PROGRAMMES = {
	destroyer = {
		{ from = 9, moves = { "shell", "bracket" }, tip = "Shells fall on the red circles. Keep moving!" },
		{ from = 12, moves = { "hunt", "bracket" }, tip = "It fires after you. Never stop in one place!" },
		{ from = 18, moves = { "creep", "hunt", "bracket" }, tip = "Follow the craters: a place is safe once it was hit!" },
	},
	automaton = {
		{ from = 14, moves = { "cog", "beat" }, tip = "Leave the red lanes, then shoot when he stops!" },
		{ from = 17, moves = { "beat", "cog", "cog", "beat" }, tip = "The lanes light up in turn. Move with the beat!" },
		{ from = 20, moves = { "cogs", "beat", "beats", "cog" }, tip = "The cogwheel comes back. Cross behind it!" },
	},
} :: { [string]: { any } }
Rules.FURIES = {
	destroyer = { { "hunt", "bracket" }, { "creep", "hunt" }, { "chase", "creep", "bracket" } },
	automaton = { { "beat", "cogs" }, { "beats", "cog" }, { "cogs", "beats" } },
} :: { [string]: { { string } } }

export type Weapon = {
	model: string, name: string, blurb: string, detail: string, price: number, order: number,
	interval: number, barrels: number, pellets: number, spread: number, jitter: number,
	range: number, speed: number, dps: number, pierce: number, push: number, armor: number,
	grow: number, splash: number,
}

-- dps is "reference seconds of fire per second" if every pellet lands. push: studs an
-- enemy is knocked back per hit. armor: damage multiplier against crates, Heavies and the
-- Brute. grow: extra barrels of a big squad. splash: radius in which every enemy is hit.
Rules.WEAPONS = {
	rifle = {
		model = "Rifle", name = "Rifle", blurb = "Good at everything", detail = "Steady and accurate at every range.", price = 0, order = 1,
		interval = 0.2, barrels = 5, pellets = 1, spread = 0, jitter = 0, grow = 1, splash = 0,
		range = 56, speed = 150, dps = 1, pierce = 0, push = 0, armor = 1,
	},
	shotgun = {
		model = "Shotgun", name = "Shotgun", blurb = "Breaks crowds", detail = "Wide blasts go through two enemies and knock them back. Short range.", price = 300, order = 2,
		interval = 0.5, barrels = 4, pellets = 5, spread = 20, jitter = 0, grow = 0.6, splash = 0,
		range = 38, speed = 125, dps = 1.75, pierce = 1, push = 0.6, armor = 0.9,
	},
	machinegun = {
		model = "MachineGun", name = "Machine Gun", blurb = "Shreds armor", detail = "Never stops firing. +40% damage to crates, Heavies and the Brute.", price = 1000, order = 3,
		interval = 1 / 12, barrels = 4, pellets = 1, spread = 0, jitter = 4, grow = 1, splash = 0,
		range = 50, speed = 140, dps = 1.42, pierce = 0, push = 0, armor = 1.4,
	},
	sniper = {
		model = "Sniper", name = "Sniper", blurb = "Hits a whole line", detail = "Longest range. Each shot goes through five enemies in a row. Slow.", price = 2200, order = 4,
		interval = 0.9, barrels = 4, pellets = 1, spread = 0, jitter = 0, grow = 0.75, splash = 0,
		range = 84, speed = 300, dps = 1.35, pierce = 4, push = 0, armor = 1.2,
	},
	rocket = {
		model = "Rocket", name = "Rocket Launcher", blurb = "Blows up packs", detail = "Every rocket hits all enemies around it. Very slow, weak against one target.", price = 3600, order = 5,
		interval = 0.9, barrels = 3, pellets = 1, spread = 0, jitter = 0, grow = 0.5, splash = 6,
		range = 58, speed = 110, dps = 3.3, pierce = 0, push = 0, armor = 0.65,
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
	return math.min(army, weapon.barrels + math.floor(math.min(army, 90) / 10 * weapon.grow))
end

-- The squad marches in ranks. The client draws exactly this, so what is seen is what collides.
-- The tank drives in the front of the block with a file of soldiers on each side of it.
Rules.FILE, Rules.RANK = 1.75, 2 -- studs between neighbours and between ranks
Rules.TANK_LONG, Rules.TANK_FILE = 6, 4.1 -- length of the ranks beside the tank; how far out its guards walk
function Rules.files(army: number): number
	return if army <= 2 then army elseif army <= 6 then 3 elseif army <= 12 then 4 elseif army <= 20 then 5 elseif army <= 30 then 6 elseif army <= 45 then 7 else 8
end

-- A bigger army is drawn with slightly smaller soldiers, so that it keeps growing and still fits.
function Rules.stature(army: number): number
	return if army <= 30 then 1 elseif army <= 45 then 0.9 else 0.8
end

local function escorts(army: number): number -- ranks beside the tank
	return math.ceil(Rules.TANK_LONG / (Rules.RANK * Rules.stature(army)) - 0.01)
end

local function block(army: number, tank: boolean): (number, number)
	local drawn = math.min(army, Rules.MAX_VISIBLE)
	local rest = if tank then math.max(0, drawn - escorts(army) * 2) else drawn
	local files = if tank then math.max(4, Rules.files(drawn)) else Rules.files(drawn)
	return files, math.ceil(rest / files) + (if tank then escorts(army) else 0)
end

-- Place of soldier i: sideways, and back from the squad's centre.
function Rules.slot(i: number, army: number, tank: boolean): (number, number)
	local files, ranks = block(army, tank)
	local size, beside = Rules.stature(army), escorts(army)
	local step = Rules.RANK * size
	local front = -(ranks - 1) / 2 * step
	if tank then
		if i <= beside * 2 then
			return (if i % 2 == 1 then -1 else 1) * Rules.TANK_FILE, front + math.floor((i - 1) / 2) * step
		end
		i -= beside * 2
		front += beside * step
	end
	local rank = math.floor((i - 1) / files)
	local rest = math.min(army, Rules.MAX_VISIBLE) - (if tank then beside * 2 else 0)
	local here = math.min(files, rest - rank * files) -- the last rank stands in the middle
	return ((i - 1) % files - (here - 1) / 2) * Rules.FILE * size, front + rank * step
end

-- Where the tank's middle is, back from the squad's centre.
function Rules.tankSlot(army: number): number
	local _, ranks = block(army, true)
	return (-(ranks - 1) / 2 + (escorts(army) - 1) / 2) * Rules.RANK * Rules.stature(army)
end

-- How far ahead of the squad's centre the player's avatar runs. Gates count for the avatar.
function Rules.lead(army: number, tank: boolean): number
	local _, ranks = block(army, tank)
	return (ranks - 1) / 2 * Rules.RANK * Rules.stature(army) + (if tank then 4.4 else 2.3)
end

-- Half of the formation's width, from the soldiers actually drawn.
function Rules.halfWidth(army: number, tank: boolean?): number
	local half = (Rules.files(army) - 1) / 2 * Rules.FILE * Rules.stature(army) + 0.6
	return if tank then math.max(half, Rules.TANK_FILE + 0.6) else half
end

-- Armies beyond the drawn ones carry standards: one more for every half that it grows.
function Rules.standards(army: number): number
	local count = 0
	while army > Rules.MAX_VISIBLE and count < 60 do
		army /= 1.5
		count += 1
	end
	return count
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

-- What a stage expects from the weapon itself: nothing at first, then a bought one, and
-- later a strong one with the tank beside it. Without this, owners would meet no danger.
function Rules.expectedWeapon(stage: number): number
	return 1 + 0.4 * math.clamp((stage - 4) / 12, 0, 1) + 0.4 * math.clamp((stage - 16) / 24, 0, 1) + 0.25 * math.clamp((stage - 40) / 20, 0, 1)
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
	local base = 75 * Rules.stageScale(stage) * (Rules.isElite(stage) and 1.6 or 1)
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

-- The cheapest thing in the armory that the player does not own yet.
function Rules.nextUnlock(profile: any): (string?, any)
	local kind, item = nil :: string?, nil :: any
	if not profile.tank then
		kind, item = "tank", Rules.TANK
	end
	for name, weapon in Rules.WEAPONS do
		if not profile.weapons[name] and (not item or weapon.price < item.price) then
			kind, item = name, weapon
		end
	end
	return kind, item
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
