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
Stage.VERSION = 3
Stage.MAX_RELIEF = 5 -- bounded repair attempts; relief 6 is the fallback layout
Stage.FALLBACK = 6
Stage.POLITE = true -- spread validation over many frames; headless checks turn this off

-- An enemy placed here is reached when the squad's centre arrives at z: it runs for
-- AGGRO / (ADVANCE + its speed) seconds before contact.
local LEAD = {}
for name, role in Rules.ENEMIES do
	LEAD[name] = role.speed * Rules.AGGRO / (Rules.ADVANCE + role.speed)
end
-- New enemies arrive one at a time, each with a stage that shows them alone first.
Stage.RUNNERS, Stage.HEAVIES = 4, 7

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
	local base = 0.47 + 0.94 * (1 - 1 / (1 + (stage - 1) / 11))
	return base * ({ 0.94, 1, 1.05, 1, 1.14 })[(stage - 1) % 5 + 1]
end

-- Relief 0 and 1 share a layout, as do 2 and 3, and 4 and 5: the second of each pair is
-- easier. A layout that is unfair by its shape is replaced, not only weakened.
local EASE = { 1, 0.86, 0.86, 0.72, 0.72, 0.58, 0.4 }

local function newContext(stage: number, relief: number, rng: any)
	local ease = EASE[relief + 1]
	return {
		stage = stage, rng = rng, z = 44, weapon = Rules.expectedWeapon(stage), expected = Rules.armySize(Rules.expectedArmyLevel(stage)),
		boost = 1, difficulty = Stage.difficulty(stage) * ease, nextId = 0,
		enemies = {}, rows = {}, crates = {}, hazards = {}, beats = {}, marks = {},
	}
end

local function unit(c: any): number
	return Rules.firepower(c.expected) * c.boost * c.weapon
end

-- What an ordinary pack is made of at this stage.
local function mixed(c: any): any
	local mix = { runners = 0, heavies = 0 }
	if c.stage > Stage.RUNNERS and c.rng:chance(0.4) then
		mix.runners = c.rng:range(0.2, 0.45)
	end
	if c.stage > Stage.HEAVIES and c.rng:chance(0.3) then
		mix.heavies = 1
	end
	return mix
end

-- mix: runners as a share of the pack, heavies as a number at its front.
local function wave(c: any, z: number, seconds: number, count: number, shape: string, x: number?, mix: any?)
	local rng = c.rng
	local mix = mix or mixed(c)
	-- Crowds grow with the squad and over the first stages. Total strength does not
	-- depend on the count; small squads meet small crowds because each bite costs one.
	local crowd = math.floor(count * math.min(2.2, 1.3 + c.stage * 0.1) + 0.5)
	count = math.max(count, math.min(crowd, math.floor(c.expected)))
	local spots = SHAPES[shape](rng, count)
	local roles, hps, bites = {}, 0, 0
	for i = 1, count do
		local role = if i <= mix.heavies then "heavy" elseif rng:chance(mix.runners) then "runner" else "grunt"
		roles[i] = role
		hps += Rules.ENEMIES[role].hp
		bites += Rules.ENEMIES[role].bite
	end
	local hp = seconds * c.difficulty * unit(c) / hps
	local bite = c.expected * 0.55 * c.difficulty / bites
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
			radius = role.radius, offset = rng:range(-1, 1),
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

local function shape(c: any): string
	return c.rng:pick(if c.stage < 4 then EARLY_SHAPES else ALL_SHAPES)
end

local function crate(c: any, x: number, z: number, seconds: number, reward: string)
	local value = if reward == "army" then Rules.nice(c.expected * c.rng:range(0.3, 0.5)) else 0.25
	table.insert(c.crates, {
		x = x, z = z, hp = seconds * (0.75 + 0.25 * c.difficulty) * unit(c), reward = reward, value = value,
		bite = math.max(1, math.floor(c.expected * 0.1 + 0.5)),
	})
	-- The reference player is assumed to collect about half of these.
	if reward == "army" then
		c.expected += value * 0.5
	else
		c.boost += value * 0.4
	end
end

local function hazard(c: any, x: number, z: number, half: number)
	table.insert(c.hazards, { x = x, z = z, half = half, bite = math.max(1, math.floor(c.expected * 0.14 + 0.5)) })
end

local function gate(c: any, kind: string)
	local rng, e = c.rng, c.expected
	if kind == "x" then
		return { op = "x", value = if rng:chance(0.12) and c.stage > 5 then 3 else 2 }
	elseif kind == "+" then
		return { op = "+", value = Rules.nice(math.max(2, e * rng:range(0.45, 1.3))) }
	elseif kind == "small" then
		return { op = "+", value = Rules.nice(math.max(1, e * rng:range(0.2, 0.4))) }
	elseif kind == "-" then
		return { op = "-", value = Rules.nice(math.max(1, e * rng:range(0.15, 0.4))) }
	end
	return { op = "/", value = 2 }
end

-- Places a row and moves the expected army three quarters of the way to the best gate.
-- Returns the x of the best and worst gates.
local function row(c: any, z: number, kinds: { string }): (number, number)
	local rng = c.rng
	if rng:chance(0.5) then
		local n = #kinds
		for i = 1, math.floor(n / 2) do
			kinds[i], kinds[n + 1 - i] = kinds[n + 1 - i], kinds[i]
		end
	end
	local gates, half = {}, Rules.ROAD_HALF / #kinds
	local best, worst, bestX, worstX = -math.huge, math.huge, 0, 0
	for i, kind in kinds do
		local g: any = gate(c, kind)
		-- Two gates of one kind always differ clearly: +7 or +6 is not a decision.
		for _, other in gates do
			if other.op == g.op and math.max(other.value, g.value) < 1.5 * math.min(other.value, g.value) then
				g.value = Rules.nice(math.max(other.value, g.value) * 1.6 + 1)
			end
		end
		g.x = -Rules.ROAD_HALF + half * (2 * i - 1)
		g.half = half
		local result = Rules.applyGate(c.expected, g.op, g.value)
		if result > best then
			best, bestX = result, g.x
		end
		if result < worst then
			worst, worstX = result, g.x
		end
		table.insert(gates, g)
	end
	table.insert(c.rows, { z = z, gates = gates })
	c.expected = math.max(1, worst + (best - worst) * 0.75)
	return bestX, worstX
end

local GOOD_ROWS = { { "x", "+" }, { "+", "small" }, { "x", "-" }, { "+", "/" }, { "+", "+" }, { "small", "x" } }
local WIDE_ROWS = { { "+", "-", "x" }, { "small", "x", "/" }, { "-", "+", "small" } }

-- Each beat is one decision or fight. It returns the road it used.
local BEATS: { [string]: (any) -> number } = {
	horde = function(c)
		wave(c, c.z + 20, 2.1, c.rng:int(7, 10), shape(c))
		return 62
	end,
	gates = function(c)
		local wide = c.stage > 6 and c.rng:chance(0.3)
		row(c, c.z + 24, table.clone(c.rng:pick(if wide then WIDE_ROWS else GOOD_ROWS)))
		wave(c, c.z + 50, 1.2, c.rng:int(4, 6), shape(c))
		return 70
	end,
	-- The better gate has a pack waiting behind it.
	guarded = function(c)
		local best = row(c, c.z + 34, table.clone(c.rng:pick(GOOD_ROWS)))
		wave(c, c.z + 42, 2.2, c.rng:int(7, 9), "column", best)
		return 78
	end,
	-- Two rewards, and usually time for only one.
	crates = function(c)
		local side = c.rng:sign()
		crate(c, side * 6.2, c.z + 46, 1.35, "army")
		crate(c, -side * 6.2, c.z + 46, 1.35, "fire")
		wave(c, c.z + 66, 1.2, c.rng:int(4, 6), shape(c))
		return 84
	end,
	-- A crate on one side while enemies arrive on the other.
	bait = function(c)
		local side = c.rng:sign()
		crate(c, side * 7, c.z + 38, 1.2, if c.rng:chance(0.5) then "army" else "fire")
		wave(c, c.z + 32, 1.6, c.rng:int(5, 8), "cluster", -side * 5.5)
		return 66
	end,
	barricades = function(c)
		local side = c.rng:sign()
		for i = 0, c.rng:int(1, 2) do
			hazard(c, side * c.rng:range(6, 7.5), c.z + 24 + i * 25, c.rng:range(3.6, 4.6))
			wave(c, c.z + 32 + i * 25, 0.75, 3, "cluster", -side * 5)
			side = -side
		end
		return 88
	end,
	-- The best gate sits right behind a barricade: cut in late or settle.
	squeeze = function(c)
		local best = row(c, c.z + 50, table.clone(c.rng:pick(GOOD_ROWS)))
		hazard(c, best * 1.1, c.z + 26, 4)
		wave(c, c.z + 64, 1.4, c.rng:int(5, 7), shape(c))
		return 82
	end,
	-- Both gates hurt. Pick the smaller loss.
	toll = function(c)
		row(c, c.z + 22, { "-", "/" })
		wave(c, c.z + 40, 0.9, 4, shape(c))
		return 60
	end,
	rush = function(c)
		wave(c, c.z + 18, 1.7, c.rng:int(7, 9), "line")
		wave(c, c.z + 42, 1.7, c.rng:int(7, 9), shape(c))
		return 82
	end,
	-- Runners overtake everything: shoot them first or step aside.
	stampede = function(c)
		local pure = { runners = 1, heavies = 0 }
		wave(c, c.z + 22, 1.2, c.rng:int(5, 7), "cluster", nil, pure)
		wave(c, c.z + 46, 1.5, c.rng:int(6, 9), "scatter", nil, { runners = 0.6, heavies = 0 })
		return 68
	end,
	-- Heavies shield the pack that walks behind them.
	phalanx = function(c)
		wave(c, c.z + 30, 2.9, c.rng:int(8, 10), if c.rng:chance(0.5) then "column" else "cluster", nil, { runners = 0, heavies = if c.stage > 14 then 3 else 2 })
		return 68
	end,
	-- A Heavy stands before the crate with soldiers; the other side is nearly free.
	vault = function(c)
		local side = c.rng:sign()
		wave(c, c.z + 34, 1.9, 4, "cluster", side * 6, { runners = 0, heavies = 1 })
		crate(c, side * 6.4, c.z + 58, 0.9, "army")
		return 76
	end,
	-- Soldiers now or power for the rest of the stage: the crate is behind the worse gate.
	armory = function(c)
		local _, worst = row(c, c.z + 26, table.clone(c.rng:pick(GOOD_ROWS)))
		crate(c, math.clamp(worst, -6.4, 6.4), c.z + 52, 1.1, "fire")
		wave(c, c.z + 66, 1.1, c.rng:int(4, 6), shape(c))
		return 82
	end,
	-- Barricades left, right, left, with stragglers in the gaps.
	slalom = function(c)
		local side = c.rng:sign()
		for i = 0, 2 do
			hazard(c, side * c.rng:range(6.2, 7.4), c.z + 22 + i * 23, c.rng:range(4, 4.6))
			side = -side
		end
		wave(c, c.z + 80, 1.2, c.rng:int(4, 6), "wedge")
		return 92
	end,
	recovery = function(c)
		row(c, c.z + 22, { "+", "x" })
		if c.rng:chance(0.5) then
			crate(c, c.rng:range(-6, 6), c.z + 58, 0.8, "army")
			return 72
		end
		return 48
	end,
}

local OPENING = { "horde", "gates", "horde", "crates", "guarded", "gates", "horde" }
local ROWS = { gates = true, guarded = true, squeeze = true, recovery = true, toll = true, armory = true }
local MIDDLE = { "horde", "guarded", "crates", "bait", "gates" }
local FULL = { "horde", "guarded", "crates", "bait", "gates", "barricades", "squeeze", "rush", "toll", "guarded", "bait" }
-- Encounters join the draw one after another, so a new stage regularly brings something new.
local LATER = { { 4, "stampede" }, { 5, "slalom" }, { 6, "armory" }, { 6, "armory" }, { 7, "phalanx" }, { 8, "vault" }, { 9, "vault" }, { 10, "stampede" } }
local SHOWN = { [4] = "stampede", [5] = "slalom", [7] = "phalanx", [8] = "vault" } -- certain to appear there

local function plan(c: any): { string }
	local stage, rng = c.stage, c.rng
	if stage == 1 then
		return OPENING
	end
	local count = math.min(9, 6 + math.floor(stage / 3)) + rng:int(0, 1)
	local bag = table.clone(if stage < 3 then MIDDLE else FULL)
	for _, later in LATER do
		if stage >= later[1] then
			table.insert(bag, later[2])
		end
	end
	local shown, showAt = SHOWN[stage], 3
	local out, sinceRow, tolls = { if rng:chance(0.5) then "horde" else "gates" }, 0, 0
	if not ROWS[out[1]] then
		sinceRow = 1
	end
	while #out < count do
		local last, beat = out[#out], nil
		if last == "rush" or last == "toll" then
			beat = "recovery"
		elseif shown and #out >= showAt - 1 then
			beat, shown = shown, nil
		elseif sinceRow >= 2 then
			beat = rng:pick({ "gates", "guarded", if stage < 3 then "gates" else "squeeze" })
		else
			for _ = 1, 6 do
				beat = rng:pick(bag)
				if beat ~= last and not (beat == "toll" and (tolls > 0 or #out < 4)) and not (ROWS[beat] and ROWS[last]) then
					break
				end
				beat = "horde"
			end
		end
		tolls += if beat == "toll" then 1 else 0
		sinceRow = if ROWS[beat :: string] then 0 else sinceRow + 1
		table.insert(out, beat :: string)
	end
	return out
end

function Stage.generate(stage: number, relief: number): any
	stage = math.clamp(math.floor(stage), 1, Rules.MAX_STAGE)
	local rng = Rng.new(stage, Stage.VERSION, 20261229 + math.floor(relief / 2) * 7919)
	local seed = rng:int(1, 2147483646)
	local c = newContext(stage, relief, rng)
	c.beats = plan(c)
	for _, name in c.beats do
		table.insert(c.marks, { z = c.z, power = unit(c) / c.weapon })
		local used = BEATS[name](c)
		strays(c, c.z, c.z + used)
		c.z += used
	end

	local elite = Rules.isElite(stage)
	local boss = {
		id = 100000, x = 0, boss = true, radius = 3.1,
		role = "boss", hp = (if elite then 15 else 12) * math.clamp(c.difficulty, 0.8, 1.2) * unit(c), -- long enough to attack
		-- One slam costs about a quarter of the squad.
		bite = math.max(1, math.floor(c.expected * (0.14 + 0.12 * c.difficulty) + 0.5)),
	}
	-- The newest routine right when it appears, afterwards any that is known.
	local known = {}
	for _, r in if elite then Rules.ELITE_ROUTINES else Rules.ROUTINES do
		if stage >= r.from then
			table.insert(known, r)
		end
	end
	local routine = if stage < 20 and rng:chance(0.7) then known[#known] else rng:pick(known)
	boss.moves, boss.tip, boss.pace = routine.moves, routine.tip, if stage < 6 then 1 else rng:range(0.88, 1.08)
	table.insert(c.marks, { z = c.z, power = unit(c) / c.weapon })
	local escorts, at = {}, 3
	for group = 1, if elite then 4 else 3 do
		local side, count = rng:sign(), rng:int(3, 5)
		-- Later his helpers are not always Grunts: a pair of Runners, or one Heavy.
		local name = if stage > 8 and rng:chance(0.3) then "runner" elseif stage > 11 and rng:chance(0.25) then "heavy" else "grunt"
		count = if name == "heavy" then 1 else count
		for i = 1, count do
			table.insert(escorts, {
				id = 100000 + #escorts + 1, role = name, at = at + (i - 1) * 0.28, x = side * rng:range(5, 10), radius = Rules.ENEMIES[name].radius,
				hp = 0.85 * (if name == "runner" then 0.6 else 1) * c.difficulty * unit(c) / count, offset = rng:range(-1, 1),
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
	local loot, length = 0, c.z + 12
	for _, e in c.enemies do
		loot += e.hp
	end
	return {
		loot = loot,
		stage = stage, version = Stage.VERSION, relief = relief, seed = seed, elite = elite,
		length = length, tankAt = math.floor(length * Rules.TANK.at), marks = c.marks, beats = c.beats, enemies = c.enemies, rows = c.rows, crates = c.crates,
		hazards = c.hazards, boss = boss, escorts = escorts, expected = c.expected,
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
	local bot = Bot.new(sim, o.seed or layout.seed, o.skill or 0.7)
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
