--!strict
--!native
-- Deterministic endless stage generator. Same stage + version + relief = same layout.
-- Strength is measured in "reference seconds": the time a player with the expected
-- upgrades and an average gate history needs to shoot something down with a rifle.
local Rules = require(script.Parent.Rules)
local Rng = require(script.Parent.Rng)
local Sim = require(script.Parent.Sim)
local Bot = require(script.Parent.Bot)

local Stage = {}
Stage.VERSION = 5
local SEED = 4 -- battlefields are unchanged since V0.4; version 5 brought two more bosses
Stage.MAX_RELIEF = 5 -- bounded repair attempts; relief 6 is the fallback layout
Stage.FALLBACK = 6
Stage.POLITE = true -- spread validation over many frames; headless checks turn this off

-- An enemy placed here is reached when the squad's centre arrives at z: it marches from
-- AGGRO to CHARGE and runs the rest.
local LEAD = {}
for name, role in Rules.ENEMIES do
	local run = role.speed * Rules.HURRY
	LEAD[name] = role.speed * (Rules.AGGRO - Rules.CHARGE) / (Rules.ADVANCE + role.speed) + run * Rules.CHARGE / (Rules.ADVANCE + run)
end

-- The battlefield changes every five stages, right after an elite. After the third it starts
-- over at another time of day. Each place has its own set pieces.
Stage.THEMES = { "bedroom", "desk", "railway" }
Stage.TITLES = { bedroom = "Bedroom Floor", desk = "Study Desk", railway = "Toy Railway" }
Stage.CHAPTER = 5
function Stage.theme(stage: number): (string, number)
	local chapter = math.floor((stage - 1) / Stage.CHAPTER)
	return Stage.THEMES[chapter % #Stage.THEMES + 1], math.floor(chapter / #Stage.THEMES)
end
-- New enemies arrive one at a time, each with a stage that shows them alone first.
Stage.RUNNERS, Stage.HEAVIES = 4, 7

-- Who waits at the end. The first meetings are fixed, each new boss with an easy attack first;
-- later all three take turns, and the order of the elites shifts.
local MEET = { [9] = "destroyer", [12] = "destroyer", [14] = "automaton", [15] = "destroyer", [17] = "automaton" }
local TURN = { "automaton", "brute", "destroyer" }
function Stage.boss(stage: number): string
	if stage < 18 then
		return MEET[stage] or "brute"
	end
	return TURN[(stage + math.floor(stage / 15)) % 3 + 1]
end

local SHAPES = {
	line = function(rng, n)
		local out, rows = {}, math.ceil(n / 8)
		local per = math.ceil(n / rows)
		for i = 0, n - 1 do
			local column, row = i % per, math.floor(i / per)
			table.insert(out, { (column + 0.5) / per * 20 - 10 + row, row * 5 })
		end
		return out
	end,
	column = function(rng, n)
		local out, x, files = {}, rng:sign() * rng:range(3, 7), if n > 10 then 3 else 2
		for i = 0, n - 1 do
			table.insert(out, { x + (i % files) * 2.6 - 1.3 * (files - 1), math.floor(i / files) * 3.2 })
		end
		return out
	end,
	wedge = function(rng, n)
		local out, x = {}, rng:range(-4, 4)
		for i = 0, n - 1 do
			local arm, layer = math.floor((i % 9 + 1) / 2), math.floor(i / 9)
			table.insert(out, { x + (if i % 9 % 2 == 0 then 1 else -1) * arm * 1.9, arm * 2.6 + layer * 4.5 })
		end
		return out
	end,
	flanks = function(rng, n)
		local out = {}
		for i = 0, n - 1 do
			table.insert(out, { (if i % 2 == 0 then 1 else -1) * (7.5 + (math.floor(i / 2) % 2) * 2.4), math.floor(i / 4) * 3.6 + (i % 2) * 6 })
		end
		return out
	end,
	cluster = function(rng, n)
		local out, x, files = {}, rng:range(-5.5, 5.5), if n > 10 then 4 else 3
		for i = 0, n - 1 do
			table.insert(out, { x + (i % files) * 2.7 - 1.35 * (files - 1) + rng:range(-0.5, 0.5), math.floor(i / files) * 2.9 + rng:range(-0.5, 0.5) })
		end
		return out
	end,
	scatter = function(rng, n)
		local out = {}
		for i = 0, n - 1 do
			table.insert(out, { rng:range(-10, 10), i / n * 24 })
		end
		return out
	end,
}
local EARLY_SHAPES = { "line", "cluster", "wedge" }
local ALL_SHAPES = { "line", "cluster", "wedge", "column", "flanks", "scatter" }

-- How hard a stage presses a player who is exactly on par. Rises quickly over the first
-- stages and then levels off. Every fifth stage is an elite; the one after it is calmer.
function Stage.difficulty(stage: number): number
	local base = 0.59 + 0.6 * (1 - 1 / (1 + (stage - 1) / 11))
	return base * ({ 0.94, 1, 1.05, 1, 1.14 })[(stage - 1) % 5 + 1]
end

-- Relief 0 and 1 share a layout, as do 2 and 3, and 4 and 5: the second of each pair is
-- easier. A layout that is unfair by its shape is replaced, not only weakened.
local EASE = { 1, 0.86, 0.86, 0.72, 0.72, 0.58, 0.4 }

local function newContext(stage: number, relief: number, rng: any)
	local ease = EASE[relief + 1]
	local theme, tour = Stage.theme(stage)
	return {
		-- What one Grunt is worth, the same in the whole stage: the size of a pack is its strength.
		each = math.max(0.12, 2.7 / math.max(8, Rules.armySize(Rules.expectedArmyLevel(stage)))),
		stage = stage, rng = rng, z = 32, weapon = Rules.expectedWeapon(stage), expected = Rules.armySize(Rules.expectedArmyLevel(stage)),
		boost = 1, difficulty = Stage.difficulty(stage) * ease, nextId = 0, theme = theme, tour = tour, walls = 0, coins = 0, deadly = 0,
		enemies = {}, rows = {}, crates = {}, hazards = {}, roads = {}, trains = {}, beats = {}, marks = {},
	}
end

local function unit(c: any): number
	return Rules.firepower(c.expected) * c.boost * c.weapon
end

-- What an ordinary pack is made of at this stage.
local function mixed(c: any, seconds: number): any
	local mix = { runners = 0, heavies = 0 }
	if c.stage > Stage.RUNNERS and c.rng:chance(0.4) then
		mix.runners = c.rng:range(0.2, 0.45)
	end
	if c.stage > Stage.HEAVIES and seconds >= 1.5 and c.rng:chance(0.35) then
		mix.heavies = 1
	end
	return mix
end

-- mix: runners as a share of the pack, heavies as a number at its front.
local function wave(c: any, z: number, seconds: number, count: number, shape: string, x: number?, mix: any?, fierce: number?)
	local rng = c.rng
	local mix = mix or mixed(c, seconds)
	-- A pack's strength decides its size, so a big crowd is always a dangerous one.
	if count > mix.heavies then
		local light = 1 - mix.runners * (1 - Rules.ENEMIES.runner.hp)
		count = mix.heavies + math.floor((seconds / c.each - mix.heavies * Rules.ENEMIES.heavy.hp * 0.6) / light + 0.5)
		count = math.clamp(count, mix.heavies + 2, 30)
	end
	local spots = SHAPES[shape](rng, count)
	local roles, hps, bites = {}, 0, 0
	for i = 1, count do
		local role = if i <= mix.heavies then "heavy" elseif rng:chance(mix.runners) then "runner" else "grunt"
		roles[i] = role
		hps += Rules.ENEMIES[role].hp
		bites += Rules.ENEMIES[role].bite
	end
	local hp = seconds * c.difficulty * unit(c) / hps
	local bite = c.expected * 0.55 * (fierce or 1) * c.difficulty / bites
	local shift = 0
	if x then
		local sum = 0
		for _, s in spots do
			sum += s[1]
		end
		shift = x - sum / #spots
	end
	for i, s in spots do
		local name = roles[i]
		local role = Rules.ENEMIES[name]
		c.nextId += 1
		table.insert(c.enemies, {
			id = c.nextId, role = name, x = math.clamp(s[1] + shift, -10.8, 10.8), z = z + LEAD[name] + s[2],
			hp = hp * role.hp * rng:range(0.85, 1.15), bite = math.max(1, math.floor(bite * role.bite + 0.5)),
			radius = role.radius, offset = rng:range(-1, 1), skull = i == 1 and (fierce or 1) > 2 or nil,
		})
	end
	c.expected = math.max(1, c.expected * 0.97)
end

-- Weak stragglers between the fights keep the guns busy.
local function strays(c: any, from: number, to: number)
	local rng = c.rng
	local gap = if c.expected < 12 then 10 else 7
	local z = from + rng:range(0, gap)
	while z < to do
		c.nextId += 1
		table.insert(c.enemies, {
			id = c.nextId, role = "grunt", x = rng:range(-9.5, 9.5), z = z + LEAD.grunt, hp = 0.07 * c.difficulty * unit(c),
			bite = math.max(1, math.floor(c.expected * 0.02 + 0.5)), radius = 1.15, offset = rng:range(-1, 1),
		})
		z += gap * rng:range(0.7, 1.3)
	end
end

-- Who guards the bigger reward. Sometimes a few that are easily shot, sometimes a crowd led by
-- Heavies that costs more than the reward is worth: the size of the pack tells the player.
local function guards(c: any, z: number, x: number)
	local rng = c.rng
	local roll = if c.stage < 3 then 0.3 else rng:unit()
	if roll < 0.42 then
		wave(c, z, 1.3, rng:int(4, 5), "cluster", x, { runners = 0, heavies = 0 }, 0.8)
	elseif roll < 0.5 or c.deadly >= 2 then
		wave(c, z, 2.6, rng:int(8, 9), "cluster", x, { runners = 0, heavies = 0 })
	else
		c.deadly += 1 -- at most two of these in a stage
		wave(c, z, 5.4, rng:int(13, 15), "cluster", x, { runners = 0, heavies = if c.stage >= Stage.HEAVIES then 2 else 0 }, 2.1)
	end
end

local function shape(c: any): string
	return c.rng:pick(if c.stage < 4 then EARLY_SHAPES else ALL_SHAPES)
end

-- share: soldiers as a share of the expected army, or coins as a share of the stage's loot.
local function crate(c: any, x: number, z: number, seconds: number, reward: string, share: number?)
	local value = if reward == "army" then Rules.nice(c.expected * (share or c.rng:range(0.3, 0.5))) elseif reward == "coins" then share or 0.12 else share or 0.25
	table.insert(c.crates, {
		x = x, z = z, hp = seconds * (0.75 + 0.25 * c.difficulty) * unit(c), reward = reward, value = value,
		bite = math.max(1, math.floor(c.expected * 0.1 + 0.5)),
	})
	-- The reference player is assumed to collect about half of these.
	if reward == "army" then
		c.expected += value * 0.5
	elseif reward == "fire" then
		c.boost += value * 0.4
	else
		c.coins += value
	end
end

-- A wall of building blocks across the road. pieces: { { x, half width, seconds }, ... }. Shoot one
-- piece down before arriving, or lose soldiers climbing over it.
local function wall(c: any, z: number, pieces: { any })
	c.walls += 1
	for _, p in pieces do
		table.insert(c.crates, {
			x = p[1], z = z, half = p[2], hp = p[3] * (0.75 + 0.25 * c.difficulty) * unit(c), reward = "none", value = 0, wall = c.walls, thick = p[3] > 1,
			bite = math.max(1, math.floor(c.expected * 0.13 + 0.5)),
		})
	end
end

local function hazard(c: any, x: number, z: number, half: number)
	table.insert(c.hazards, { x = x, z = z, half = half, bite = math.max(1, math.floor(c.expected * 0.14 + 0.5)) })
end

local function split(c: any, from: number, to: number)
	table.insert(c.roads, { kind = "split", from = from, to = to, half = 0.8 })
end

local function train(c: any, x: number, z: number)
	table.insert(c.trains, { x = x, z = z, bite = math.max(1, math.floor(c.expected * 0.24 + 0.5)) })
end

-- Gates are built from shares of the expected army.
local function plus(c: any, low: number, high: number): any
	return { op = "+", value = Rules.nice(math.max(2, c.expected * c.rng:range(low, high))) }
end
local function minus(c: any, low: number, high: number): any
	return { op = "-", value = Rules.nice(math.max(1, c.expected * c.rng:range(low, high))) }
end
-- Counts up while it is shot at: from a share to a share, in so many seconds of fire.
local function growing(c: any, from: number, to: number, seconds: number): any
	local e = c.expected
	local low = math.floor(e * from + 0.5)
	low = if low == 0 then 1 else low
	local high = math.max(low + 4, math.floor(e * to + 0.5))
	local step = math.max(1, math.floor((high - low) / 12))
	high = low + math.floor((high - low) / step) * step
	return {
		op = if low < 0 then "-" else "+", value = math.abs(low),
		grow = { step = step, max = high, per = seconds * unit(c) * step / (high - low) },
	}
end

-- Places a row and moves the expected army three quarters of the way to the best gate.
-- Returns the x of the best and worst gates.
local function row(c: any, z: number, gates: { any }, keep: boolean?): (number, number)
	local rng = c.rng
	if not keep and rng:chance(0.5) then
		local n = #gates
		for i = 1, math.floor(n / 2) do
			gates[i], gates[n + 1 - i] = gates[n + 1 - i], gates[i]
		end
	end
	local half = Rules.ROAD_HALF / #gates
	local best, worst, bestX, worstX = -math.huge, math.huge, 0, 0
	for i, g in gates do
		-- Two gates of one kind always differ clearly: +7 or +6 is not a decision.
		for k = 1, i - 1 do
			local other = gates[k]
			if other.op == g.op and not g.grow and not other.grow and math.max(other.value, g.value) < 1.4 * math.min(other.value, g.value) then
				g.value = Rules.nice(math.max(other.value, g.value) * 1.5 + 1)
			end
		end
		g.x = -Rules.ROAD_HALF + half * (2 * i - 1)
		g.half = half
		local result = Rules.applyGate(c.expected, g.op, g.value)
		if g.grow then
			local signed = if g.op == "-" then -g.value else g.value
			result = c.expected + signed + 0.6 * (g.grow.max - signed)
		end
		if result > best then
			best, bestX = result, g.x
		end
		if result < worst then
			worst, worstX = result, g.x
		end
	end
	table.insert(c.rows, { z = z, gates = gates })
	c.expected = math.max(1, worst + (best - worst) * 0.75)
	return bestX, worstX
end

-- Times two or a sum around the same size: which is better depends on the army that arrives.
local function pair(c: any): { any }
	local rng = c.rng
	if rng:chance(0.5) then
		return { { op = "x", value = 2 }, plus(c, 0.75, 1.25) }
	elseif c.stage > 5 and rng:chance(0.2) then
		return { { op = "x", value = 3 }, plus(c, 1.2, 1.7) }
	end
	return { plus(c, 0.7, 1), plus(c, 0.25, 0.4) }
end

local function mice(share: number): any
	return { runners = share, heavies = 0 }
end
local PLAIN = { runners = 0, heavies = 0 }
local ONE, TWO = { runners = 0, heavies = 1 }, { runners = 0, heavies = 2 }

-- Each beat is one question to the player. It returns the road it used.
local BEATS: { [string]: (any) -> number } = {
	-- Tests: can the squad shoot this down?
	horde = function(c)
		wave(c, c.z + 22, 2.7, c.rng:int(8, 11), shape(c))
		return 52
	end,
	rush = function(c)
		wave(c, c.z + 18, 1.7, c.rng:int(7, 9), "line")
		wave(c, c.z + 44, 2, c.rng:int(7, 9), shape(c))
		return 74
	end,
	-- Runners overtake everything: shoot them first or step aside.
	stampede = function(c)
		wave(c, c.z + 22, 1.6, c.rng:int(6, 8), "cluster", nil, mice(1))
		wave(c, c.z + 46, 2.1, c.rng:int(7, 9), "scatter", nil, mice(0.6))
		return 68
	end,
	-- Heavies shield the pack that walks behind them.
	phalanx = function(c)
		wave(c, c.z + 28, 3.2, c.rng:int(8, 10), if c.rng:chance(0.5) then "column" else "cluster", nil, { runners = 0, heavies = if c.stage > 14 then 3 else 2 })
		return 66
	end,
	-- A full block wall with a crowd piling up behind it. Pick the hole they pour out of.
	siege = function(c)
		wave(c, c.z + 20, 0.6, 4, "line", nil, PLAIN)
		local thick = c.rng:int(-1, 1) * 8
		local pieces = {}
		for x = -8, 8, 8 do
			table.insert(pieces, { x, 4, if x == thick then 1.7 else 0.8 })
		end
		wall(c, c.z + 56, pieces)
		wave(c, c.z + 66, 1.9, c.rng:int(8, 11), "line", nil, PLAIN)
		return 92
	end,

	-- Growth: more soldiers, but which way?
	gates = function(c)
		local best, other = row(c, c.z + 26, pair(c))
		wave(c, c.z + 42, 1.7, c.rng:int(6, 8), "cluster", best)
		wave(c, c.z + 48, 0.45, 3, "cluster", other, PLAIN)
		return 68
	end,
	-- One gate counts up while it is shot; the pack comes down the other side meanwhile.
	charge = function(c)
		local side = c.rng:sign()
		local slow = if c.stage > 3 and c.rng:chance(0.5) then growing(c, -0.35, 0.95, 2) else growing(c, 0.12, 1, 1.8)
		local gates = if side < 0 then { slow, plus(c, 0.35, 0.5) } else { plus(c, 0.35, 0.5), slow }
		wave(c, c.z + 34, 1, c.rng:int(4, 6), "cluster", -side * 6, PLAIN)
		row(c, c.z + 54, gates, true)
		wave(c, c.z + 70, 0.7, c.rng:int(4, 5), shape(c))
		return 82
	end,
	-- Both gates hurt, but one can be shot clean.
	toll = function(c)
		row(c, c.z + 52, { growing(c, -0.5, 0.2, 2.1), { op = "/", value = 2 } })
		wave(c, c.z + 38, 0.7, 4, "scatter", nil, PLAIN)
		return 72
	end,
	recovery = function(c)
		-- A little, never a second start: the Brute meets the army that was earned on the road.
		row(c, c.z + 50, { plus(c, 0.15, 0.22), growing(c, 0.05, 0.38, 1.9) })
		crate(c, c.rng:sign() * c.rng:range(3, 6.5), c.z + 74, 0.6, "army", 0.1)
		return 86
	end,

	-- Commitments: a divider holds the squad to the side it picked.
	-- A big crate behind a guard, or a small one in peace.
	divided = function(c)
		local side = c.rng:sign()
		split(c, c.z + 30, c.z + 92)
		guards(c, c.z + 56, side * 6.4)
		wave(c, c.z + 56, 0.45, 3, "cluster", -side * 6.4, PLAIN)
		crate(c, side * 6.4, c.z + 84, 0.6, "army", 0.6)
		crate(c, -side * 6.4, c.z + 84, 0.6, "army", 0.18)
		return 102
	end,
	-- The better gate and the pack behind it, or the smaller one and an open road.
	guarded = function(c)
		local best, other = row(c, c.z + 38, pair(c))
		split(c, c.z + 27, c.z + 82)
		guards(c, c.z + 60, best / 6 * 6.4)
		wave(c, c.z + 62, 0.4, 3, "cluster", other / 6 * 6.2, PLAIN)
		return 92
	end,
	-- One Heavy or a crowd, equally strong. Every weapon has its favourite.
	duel = function(c)
		local side = c.rng:sign()
		split(c, c.z + 28, c.z + 88)
		wave(c, c.z + 56, 2.3, 1, "cluster", side * 6.4, ONE)
		wave(c, c.z + 54, 2.3, c.rng:int(9, 11), "cluster", -side * 6.4, PLAIN)
		crate(c, side * 6.4, c.z + 80, 0.4, "army", 0.3)
		crate(c, -side * 6.4, c.z + 80, 0.4, "army", 0.3)
		return 98
	end,
	-- Power for the rest of the stage costs soldiers now.
	detour = function(c)
		local side = c.rng:sign()
		local lose, win = minus(c, 0.2, 0.26), plus(c, 0.16, 0.24)
		lose.note = 0.5 -- the gate says what lies behind it
		row(c, c.z + 36, if side < 0 then { lose, win } else { win, lose }, true)
		split(c, c.z + 27, c.z + 80)
		crate(c, side * 6.4, c.z + 70, 0.6, "fire", 0.5)
		wave(c, c.z + 60, 0.7, 4, "cluster", -side * 6.4)
		return 90
	end,
	-- Coins for the shop or soldiers for the fight.
	coins = function(c)
		local side = c.rng:sign()
		split(c, c.z + 28, c.z + 86)
		crate(c, side * 6.4, c.z + 76, 0.9, "coins", 0.2)
		guards(c, c.z + 54, side * 6.4)
		crate(c, -side * 6.4, c.z + 76, 0.8, "army", 0.35)
		wave(c, c.z + 54, 0.5, 3, "cluster", -side * 6.4)
		return 96
	end,
	-- A thick wall with a reward behind it, or a thin one with nothing.
	walls = function(c)
		local side = c.rng:sign()
		wave(c, c.z + 22, 0.5, 4, "line", nil, PLAIN)
		wall(c, c.z + 54, { { side * 6, 6, 1.7 }, { -side * 6, 6, 0.6 } })
		split(c, c.z + 56, c.z + 92)
		crate(c, side * 6.4, c.z + 82, 0.4, if c.rng:chance(0.5) then "army" else "fire", 0.45)
		wave(c, c.z + 78, 0.6, 4, "cluster", -side * 6.4)
		return 102
	end,
	-- The road narrows. Everything on the bridge comes straight at the squad.
	bridge = function(c)
		local side = c.rng:sign()
		crate(c, side * 8, c.z + 34, 0.9, "army", 0.35)
		table.insert(c.roads, { kind = "bridge", from = c.z + 52, to = c.z + 108, half = 6.6 })
		wave(c, c.z + 56, 1.7, c.rng:int(8, 10), "column", 0)
		wave(c, c.z + 84, 1, c.rng:int(5, 6), "column", 0)
		return 120
	end,
	-- The train clears its lane, wind-ups included. The crate lies on the rails.
	crossing = function(c)
		local side = c.rng:sign()
		wave(c, c.z + 40, 1.9, c.rng:int(8, 10), "column", side * 6.2, PLAIN)
		train(c, side * 6.2, c.z + 62)
		crate(c, side * 0.5, c.z + 94, 1.1, "army", 0.45) -- close to the rails, not on them
		wave(c, c.z + 92, 0.6, 4, "cluster", -side * 6)
		return 106
	end,

	-- Greed: how much can be carried away?
	greedy = function(c)
		local side = c.rng:sign()
		crate(c, side * 6.4, c.z + 50, 1.1, "army", 0.45)
		crate(c, -side * 6.4, c.z + 50, 1.1, "fire")
		wave(c, c.z + 66, 0.9, c.rng:int(4, 6), shape(c))
		return 80
	end,
	-- A Heavy stands before the crate, or two with company; the other side is nearly free.
	guard = function(c)
		local side = c.rng:sign()
		if c.rng:chance(0.5) then
			wave(c, c.z + 34, 1.2, 1, "cluster", side * 7, ONE, 0.7)
		else
			wave(c, c.z + 34, 4.4, 5, "cluster", side * 7, TWO, 1.7)
		end
		crate(c, side * 6.4, c.z + 58, 0.8, "army", 0.45)
		wave(c, c.z + 50, 0.4, 3, "cluster", -side * 6, PLAIN)
		return 74
	end,
	mice = function(c)
		local side = c.rng:sign()
		wave(c, c.z + 32, 1.2, c.rng:int(6, 8), "cluster", -side * 5, mice(1))
		crate(c, side * 6.4, c.z + 52, 1.2, "fire")
		return 66
	end,
	zipper = function(c)
		local side = c.rng:sign()
		for i = 0, 2 do
			crate(c, side * 6.6, c.z + 36 + i * 22, 0.5, if i == 2 then "coins" else "army", if i == 2 then 0.14 else 0.26)
			side = -side
		end
		wave(c, c.z + 52, 1.5, c.rng:int(7, 9), "column", 0)
		return 92
	end,
	-- Barricades left, right, left; what pays lies in the pockets behind them.
	slalom = function(c)
		local side = c.rng:sign()
		for i = 0, 2 do
			hazard(c, side * c.rng:range(6.2, 7.4), c.z + 22 + i * 24, c.rng:range(4, 4.6))
			if i < 2 then
				crate(c, side * 6.4, c.z + 38 + i * 24, 0.3, "army", 0.2)
			end
			side = -side
		end
		wave(c, c.z + 84, 1.2, c.rng:int(5, 7), "wedge")
		return 98
	end,
}
Stage.BEATS = BEATS

-- What a beat is for, from which stage it appears, and in which places it is at home.
local POOL = {
	grow = { { "gates", 1 }, { "charge", 1 }, { "charge", 3 }, { "toll", 7 } },
	commit = {
		{ "guarded", 2 }, { "divided", 2 }, { "walls", 3 }, { "coins", 4 }, { "bridge", 6, "desk" }, { "bridge", 12, "railway" }, { "bridge", 21 },
		{ "duel", 8 }, { "detour", 7 }, { "crossing", 11, "railway" }, { "crossing", 11, "railway" }, { "walls", 16, "bedroom" }, { "bridge", 6, "desk" },
	},
	test = { { "horde", 1 }, { "rush", 2 }, { "stampede", 4 }, { "siege", 5 }, { "phalanx", 7 }, { "siege", 16, "bedroom" } },
	greed = { { "greedy", 1 }, { "slalom", 4 }, { "zipper", 5 }, { "mice", 5 }, { "guard", 8 }, { "slalom", 6, "desk" } },
}
local SHAPE = { "grow", "commit", "test", "greed", "commit", "grow", "commit", "greed" }
-- The first stages teach one thing at a time; later ones show a new thing for certain.
local FIRST = {
	{ "horde", "gates", "greedy", "charge", "horde" },
	{ "gates", "horde", "divided", "charge", "rush" },
	{ "horde", "charge", "walls", "greedy", "guarded", "rush" },
}
local SHOWN = { [4] = "stampede", [5] = "siege", [6] = "bridge", [7] = "phalanx", [8] = "duel", [9] = "detour", [11] = "crossing", [12] = "crossing" }

-- Before the big packs, and in front of rich crates, the road is empty: a breath, then the peak.
local BREATH = { horde = 26, rush = 22, stampede = 24, phalanx = 32, siege = 22, greedy = 50, recovery = 30 }

local function plan(c: any): { string }
	local stage, rng = c.stage, c.rng
	if FIRST[stage] then
		return FIRST[stage]
	end
	local count = math.min(8, 6 + math.floor(stage / 8))
	local shown, out, used = SHOWN[stage], {}, {}
	local function draw(kind: string): string
		local bag = {}
		for _, item in POOL[kind] do
			local fits = stage >= item[2] and (not item[3] or item[3] == c.theme)
			if fits and out[#out] ~= item[1] and (used[item[1]] or 0) < (if kind == "commit" then 1 else 2) then
				table.insert(bag, item[1])
			end
		end
		return if #bag > 0 then rng:pick(bag) else "horde"
	end
	local function add(name: string)
		used[name] = (used[name] or 0) + 1
		table.insert(out, name)
	end
	add(if rng:chance(0.6) then "horde" else draw("test"))
	for i = 1, count - 2 do
		local kind = SHAPE[i]
		if shown and kind == (if POOL.test[1] and (shown == "stampede" or shown == "siege" or shown == "phalanx") then "test" else "commit") then
			add(shown)
			shown = nil
		else
			add(draw(kind))
		end
	end
	-- Right before the Brute there is always something to gain.
	add(if out[#out] == "recovery" then "horde" else "recovery")
	return out
end

function Stage.generate(stage: number, relief: number): any
	stage = math.clamp(math.floor(stage), 1, Rules.MAX_STAGE)
	local rng = Rng.new(stage, SEED, 20261229 + math.floor(relief / 2) * 7919)
	local seed = rng:int(1, 2147483646)
	local c = newContext(stage, relief, rng)
	c.beats = plan(c)
	local full = c.difficulty
	for i, name in c.beats do
		-- The opening is milder: a squad that is behind should lose late, not at once.
		c.difficulty = full * (if i == 1 then 0.7 elseif i == 2 then 0.88 else 1)
		table.insert(c.marks, { z = c.z, power = unit(c) / c.weapon })
		local used = BEATS[name](c)
		strays(c, c.z + (BREATH[name] or 0), c.z + used)
		c.z += used
	end

	local elite = Rules.isElite(stage)
	local boss: any = {
		id = 100000, x = 0, boss = true, radius = Rules.BOSSES[Stage.boss(stage)].radius or 3.1, kind = Stage.boss(stage),
		role = "boss", hp = (if elite then 19 else 17) * math.clamp(c.difficulty, 0.8, 1.2) * unit(c), -- long enough to attack
		-- One slam costs about a quarter of the squad.
		bite = math.max(1, math.floor(c.expected * (0.14 + 0.12 * c.difficulty) + 0.5)),
	}
	-- The newest routine right when it appears, afterwards any that is known. Below half his
	-- health he gets angry and uses a harder one.
	local known = {}
	for _, r in if elite then Rules.ELITE_ROUTINES else Rules.ROUTINES do
		if stage >= r.from then
			table.insert(known, r)
		end
	end
	local pickFrom = if stage < 20 and rng:chance(0.7) then #known else rng:int(1, #known)
	local routine = known[pickFrom]
	boss.moves, boss.tip, boss.pace = routine.moves, routine.tip, if stage < 6 then 1 else rng:range(0.88, 1.08)
	boss.rage = if stage > 2 then Rules.RAGE[rng:int(1, math.min(#Rules.RAGE, 1 + math.floor(stage / 4)))] else nil
	if boss.kind ~= "brute" then
		local own = Rng.new(stage, 5150 + relief)
		local programmes, furies = {}, Rules.FURIES[boss.kind]
		for _, p in Rules.PROGRAMMES[boss.kind] do
			if stage >= p.from then
				table.insert(programmes, p)
			end
		end
		local p = programmes[if stage < 30 then #programmes else own:int(1, #programmes)]
		boss.moves, boss.tip = p.moves, p.tip
		boss.pace = if stage == Rules.BOSSES[boss.kind].from then 1.15 else own:range(0.92, 1.08)
		boss.rage = if stage == Rules.BOSSES[boss.kind].from then nil else furies[own:int(1, math.min(#furies, 1 + math.floor(stage / 12)))]
		boss.hp *= Rules.BOSSES[boss.kind].hp
	end
	table.insert(c.marks, { z = c.z, power = unit(c) / c.weapon })
	-- Every arena is set up differently: open, supplies to fight over, a fort of blocks around him,
	-- or a pair of guards at his side.
	local length = c.z + 12
	local arenas = { "open" }
	if stage >= 2 then table.insert(arenas, "supply") end
	if stage >= 4 then table.insert(arenas, "fort") end
	if stage >= 7 then table.insert(arenas, "guards") end
	local arena = if stage < 3 then arenas[#arenas] else arenas[(stage + math.floor(stage / 5)) % #arenas + 1]
	if boss.kind ~= "brute" and stage == Rules.BOSSES[boss.kind].from then
		arena = "open" -- the first meeting is only about him
	elseif boss.kind == "destroyer" and (arena == "supply" or arena == "fort") then
		arena = if stage % 2 == 0 then "open" else "guards" -- he is as wide as the road: blocks and crates would stand inside him
	end
	local calm = c.expected
	if arena == "supply" then
		local side = rng:sign()
		crate(c, side * 7.4, length + 25, 1.3, "army", 0.35)
		crate(c, -side * 7.4, length + 25, 1.3, "fire")
	elseif arena == "fort" then
		local thick = rng:int(-1, 1) * 8
		wall(c, length + 22, { { -8, 4, if thick == -8 then 1.6 else 0.8 }, { 0, 4, if thick == 0 then 1.6 else 0.8 }, { 8, 4, if thick == 8 then 1.6 else 0.8 } })
	end
	c.expected = calm
	local escorts, at = {}, 1.4
	if arena == "guards" then
		for _, side in { -1, 1 } do
			table.insert(escorts, {
				id = 100000 + #escorts + 1, role = "heavy", at = 0.6, ahead = 46, x = side * 7, radius = Rules.ENEMIES.heavy.radius, offset = side * 0.5,
				hp = 1.1 * c.difficulty * unit(c), bite = math.max(1, math.floor(c.expected * 0.13 + 0.5)),
			})
		end
		at = 4.5
	end
	for group = 1, if elite then 4 else 3 do
		local side, count = rng:sign(), rng:int(3, 5)
		-- Later his helpers are not always Grunts: a pair of Runners, or one Heavy.
		local name = if stage > 8 and rng:chance(0.3) then "runner" elseif stage > 11 and arena ~= "guards" and rng:chance(0.25) then "heavy" else "grunt"
		count = if name == "heavy" then 1 else count
		for i = 1, count do
			table.insert(escorts, {
				id = 100000 + #escorts + 1, role = name, at = at + (i - 1) * 0.28, ahead = 58, x = side * rng:range(5, 10), radius = Rules.ENEMIES[name].radius,
				hp = 0.8 * (if name == "runner" then 0.6 else 1) * c.difficulty * unit(c) / count, offset = rng:range(-1, 1),
				bite = math.max(1, math.floor(c.expected * 0.14 / count + 0.5)),
			})
		end
		at += rng:range(3.4, 4.4)
	end
	table.sort(c.enemies, function(a, b)
		return if a.z == b.z then a.id < b.id else a.z < b.z
	end)
	table.sort(c.crates, function(a, b)
		return if a.z == b.z then a.x < b.x else a.z < b.z
	end)
	-- Coin crates are part of the stage's loot, never on top of it.
	local loot = 0
	for _, e in c.enemies do
		loot += e.hp
	end
	return {
		loot = loot / math.max(0.4, 1 - c.coins), theme = c.theme, tour = c.tour, arena = arena,
		stage = stage, version = Stage.VERSION, relief = relief, seed = seed, elite = elite,
		length = length, tankAt = math.floor(length * Rules.TANK.at), marks = c.marks, beats = c.beats, enemies = c.enemies, rows = c.rows, crates = c.crates,
		hazards = c.hazards, roads = c.roads, trains = c.trains, boss = boss, escorts = escorts, expected = c.expected,
	}
end

-- Geometry rules that must hold for every layout. Returns nil or the first problem.
function Stage.check(layout: any): string?
	local lastRow = -math.huge
	for i, r in layout.rows do
		if r.z - lastRow < 40 then
			return `rows {i - 1} and {i} are too close`
		end
		lastRow = r.z
		local covered = 0
		for _, g in r.gates do
			covered += g.half * 2
			if g.value ~= math.floor(g.value) or g.value < 1 then
				return `row {i} has a bad value`
			end
		end
		if math.abs(covered - Rules.ROAD_HALF * 2) > 0.01 then
			return `row {i} does not cover the road`
		end
	end
	-- The widest formation must fit past every obstacle.
	local need = 2 * 0.8 * Rules.halfWidth(Rules.MAX_VISIBLE)
	for i, h in layout.hazards do
		local gap = math.max(h.x - h.half + Rules.ROAD_HALF, Rules.ROAD_HALF - h.x - h.half)
		if gap < need + 1 then
			return `hazard {i} blocks the road`
		end
		for j = i + 1, #layout.hazards do
			local other = layout.hazards[j]
			if math.abs(other.z - h.z) < 20 then
				return `hazards {i} and {j} are too close`
			end
		end
	end
	-- Dividers and bridges leave open road between them, and nothing solid stands in their mouth.
	local last = -math.huge
	for i, r in layout.roads do
		if r.from - Rules.ROADS.nose - Rules.ROADS.funnel < last or r.to <= r.from then
			return `road {i} starts too early`
		end
		last = r.to + Rules.ROADS.tail
		for _, h in layout.hazards do
			if h.z > r.from - 20 and h.z < r.to + 8 then
				return `road {i} has a barricade in it`
			end
		end
	end
	for i, t in layout.trains do
		if math.abs(t.x) < Rules.TRAIN.half + 3 then
			return `train {i} leaves no safe side`
		end
		for _, r in layout.roads do
			if t.z > r.from - 24 and t.z - Rules.TRAIN.notice < r.to + 4 then
				return `train {i} meets a divider or bridge`
			end
		end
	end
	for i, c in layout.crates do
		if not (c.hp > 0 and c.hp < math.huge) or math.abs(c.x) > Rules.ROAD_HALF then
			return `crate {i} is invalid`
		end
	end
	for i, e in layout.enemies do
		if not Rules.ENEMIES[e.role] or e.hp ~= e.hp or e.hp <= 0 or e.hp == math.huge or e.bite < 1 or math.abs(e.x) > Rules.ROAD_HALF then
			return `enemy {i} is invalid`
		end
	end
	if layout.length > 1300 or #layout.enemies > 420 then
		return "stage is over budget"
	end
	return nil
end

-- Plays a layout with the reference bot and exactly the strength the stage expects.
function Stage.simulate(layout: any, options: any?): any
	local o = options or {}
	local sim: any = Sim.new({
		layout = layout, weapon = o.weapon or "rifle", tank = o.tank, ratio = (o.ratio or Rules.expectedWeapon(layout.stage)) / Rules.WEAPONS.rifle.dps,
		army = o.army or Rules.armySize(Rules.expectedArmyLevel(layout.stage)),
	}, o.dt or 1 / 20)
	local bot = Bot.new(sim, o.seed or layout.seed, o.skill or 0.7, o.manner)
	local steps = 0
	while sim.status == "run" or sim.status == "boss" do
		sim:step(bot:goal())
		steps += 1
		if o.polite and steps % 100 == 0 then
			task.wait() -- about 5 ms of work per frame, so a live server never hitches
		end
	end
	return sim
end

local cache: { [number]: number } = {}

-- Finds the lowest relief whose layout is sound and fair, always at exactly the strength
-- the stage expects. An ordinary stage must fall to a good player and to an average one
-- in at least one of two tries, to the good one in two of three. An elite must fall to good
-- play every time.
-- At most MAX_RELIEF + 1 attempts, then the fallback, so this always ends.
function Stage.validate(stage: number): number
	local known = cache[stage]
	if known then
		return known
	end
	local answer = Stage.FALLBACK
	for relief = 0, Stage.MAX_RELIEF do
		local layout = Stage.generate(stage, relief)
		if Stage.check(layout) == nil then
			local function wins(skill: number, tries: number, need: number): boolean
				for t = 1, tries do
					local sim = Stage.simulate(layout, { seed = layout.seed + t * 10, skill = skill, polite = Stage.POLITE })
					if sim.status == "win" and sim.army >= layout.expected * 0.05 then
						need -= 1
					end
					if need <= 0 then
						return true
					elseif need > tries - t then
						return false
					end
				end
				return false
			end
			local fair = if layout.elite then wins(0.95, 2, 2) else wins(0.95, 3, 2) and wins(0.7, 2, 1)
			if fair then
				answer = relief
				break
			end
		end
		task.wait()
	end
	cache[stage] = answer
	return answer
end

return Stage
