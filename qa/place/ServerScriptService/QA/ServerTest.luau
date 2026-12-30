-- Isolated server tests: own memory stores, own sessions, never the live ones.
-- Run in a playtest on the Server: require(game.ServerScriptService.QA.ServerTest)(args)
local Shared = game.ReplicatedStorage.Shared
local Server = game.ServerScriptService.Server
local Rules, Stage, Sim, Bot = require(Shared.Rules), require(Shared.Stage), require(Shared.Sim), require(Shared.Bot)
local Profiles, Session = require(Server.Profiles), require(Server.Session)
local Purchases, Board = require(Server.Purchases), require(Server.Board)

local T = {}
function T.fast(on) Stage.POLITE = not on end -- shared with the running game; use only while idle

-- Plays a session's current run the way a client does. Returns the client's own sim.
function T.play(session, setup, clock, skill, seed)
	local layout = Stage.generate(setup.stage, setup.relief)
	local sim = Sim.new({ layout = layout, army = setup.army, ratio = setup.ratio, weapon = setup.weapon, tank = setup.tank })
	local bot = Bot.new(sim, seed, skill)
	local bytes, n = buffer.create(12), 0
	while sim.status == "run" or sim.status == "boss" do
		local byte = math.clamp(math.round(bot:goal() * 10), -127, 127)
		sim:step(byte / 10)
		buffer.writei8(bytes, n, byte)
		n += 1
		if n == 12 or sim.status == "win" or sim.status == "lose" then
			clock.now += n / 60
			local out = buffer.create(n)
			buffer.copy(out, 0, bytes, 0, n)
			if not session:steer(setup.id, out) then
				error("honest steering was refused")
			end
			n = 0
		end
	end
	return sim, layout
end

function T.checks()
	local out, failed = {}, 0
	local function check(name, ok, detail)
		if not ok then failed += 1 end
		table.insert(out, `{if ok then "PASS" else "FAIL"} {name}{if detail then "  (" .. tostring(detail) .. ")" else ""}`)
	end
	local store = Profiles.memoryBackend()
	local first = Profiles.new(store)
	local entry = first:load(1, 0)
	check("new player gets the default profile", entry.savable and entry.profile.stage == 1 and entry.profile.coins == 0)
	local clock = { now = 100 }
	local results = {}
	local session = Session.new(entry, function() return clock.now end)
	session.onResult = function(r) table.insert(results, r) end

	-- Invalid requests before owning anything.
	check("buying without coins is refused", not session:buy("army") and not session:buy("damage") and not session:buy("shotgun"))
	check("unknown or malformed purchases are refused", not session:buy("gems") and not session:buy(nil) and not session:buy({}) and not session:buy(-1) and not session:buy("rifle"))
	check("selecting a locked weapon is refused", not session:select("shotgun") and not session:select(5) and entry.profile.weapon == "rifle")
	check("steering without a run is refused", not session:steer(1, buffer.create(12)))

	-- An honest win, confirmed by replay.
	local setup = session:start()
	check("steering for another run is refused", not session:steer(setup.id + 1, buffer.create(12)))
	check("malformed steering is refused", not session:steer(setup.id, "win") and not session:steer(setup.id, buffer.create(0)) and not session:steer(setup.id, buffer.create(241)))
	local fast = 0
	for _ = 1, 40 do
		if session:steer(setup.id, buffer.create(240)) then fast += 240 end
	end
	check("a sped-up client is refused", fast <= 150, fast .. " ticks accepted")
	setup = session:start()
	check("abandoning pays nothing", #results == 1 and results[1].coins == 0 and entry.profile.coins == 0)
	local sim = T.play(session, setup, clock, 1, 5)
	local r = results[2]
	check("client and server replay agree", r and (r.win == (sim.status == "win")) and r.army == sim.army and r.kills == sim.kills, r and r.army)
	check("win advances the stage and pays", r.win and entry.profile.stage == 2 and entry.profile.best == 1 and entry.profile.coins == r.coins and r.coins >= 80 and r.coins == r.loot + r.bonus, r.coins)
	local coins = entry.profile.coins
	check("the same win cannot pay twice", not session:steer(setup.id, buffer.create(12)) and session:finish() == nil and session:abandon() == nil and entry.profile.coins == coins and #results == 2)

	-- Purchases use server prices.
	check("army upgrade costs the server price", session:buy("army") and entry.profile.coins == coins - Rules.armyPrice(0) and entry.profile.army == 1)
	local before = Rules.damageRatio(entry.profile.damage, 2)
	entry.profile.coins += 200
	check("damage upgrade works", session:buy("damage") and Rules.damageRatio(entry.profile.damage, 2) > before)
	check("upgraded squad starts larger", session:start().army == 6)
	session:abandon()

	-- A loss pays a little and loses nothing.
	local s2 = session:start()
	local lost = T.play(session, { id = s2.id, stage = s2.stage, relief = s2.relief, army = s2.army, ratio = s2.ratio, weapon = s2.weapon }, clock, 0, 3)
	if lost.status == "win" then session.entry.profile.stage = 2 end
	check("stage and upgrades survive the next run", entry.profile.army == 1 and entry.profile.damage == 1 and entry.profile.stage >= 2, lost.status)

	-- Save, then resume on another server.
	entry.profile.weapons.shotgun, entry.profile.weapon = true, "shotgun"
	entry.dirty = true
	check("profile saves", first:save(entry, 0))
	local second = Profiles.new(store)
	local again = second:load(1, 0)
	local same = true
	for _, k in { "stage", "best", "coins", "army", "damage", "weapon" } do same = same and again.profile[k] == entry.profile[k] end
	check("everything is restored on another server", same and again.profile.weapons.shotgun == true and again.savable)

	-- Failed and unreadable loads never overwrite.
	local saved = store.data.User_1
	local broken = Profiles.new({ GetAsync = function() error("outage") end, UpdateAsync = store.UpdateAsync })
	local e3 = broken:load(1, 0)
	e3.profile.coins, e3.dirty = 999, true
	check("a failed load is playable but never saved", e3.savable == false and e3.profile.stage == 1 and not broken:save(e3, 0) and store.data.User_1 == saved)
	for name, bad in { ["future schema"] = '{"v":99,"stage":5}', ["corrupt numbers"] = '{"v":1,"stage":-4,"best":0,"coins":0,"army":0,"damage":0,"rev":3}', ["damaged paid goods"] = '{"v":2,"stage":4,"best":3,"coins":0,"army":0,"damage":0,"rev":3,"gems":-5,"boosts":{},"receipts":[]}', ["wrong type"] = '"hello"' } do
		store.data.User_2 = bad
		local e = Profiles.new(store):load(2, 0)
		e.dirty = true
		Profiles.new(store):save(e, 0)
		check(name .. " is left untouched", not e.savable and store.data.User_2 == bad)
	end

	-- Two servers holding the same player.
	again.profile.coins += 10
	again.dirty = true
	second:save(again, 0)
	local newest = store.data.User_1
	entry.profile.coins, entry.dirty = 1, true
	check("a stale server cannot overwrite newer progress", not first:save(entry, 0) and store.data.User_1 == newest and not entry.savable)

	-- A write that lands but reports failure, and an outage that recovers.
	local flaky, calls = Profiles.memoryBackend(), 0
	local real = flaky.UpdateAsync
	flaky.UpdateAsync = function(self, k, f)
		calls += 1
		local v = real(self, k, f)
		if calls == 1 then error("timed out after writing") end
		return v
	end
	local fp = Profiles.new(flaky)
	local e4 = fp:load(4, 0)
	e4.profile.coins, e4.dirty = 77, true
	check("a retry after a landed write is not a conflict", fp:save(e4, 0) and e4.savable and flaky.data.User_4:find('"coins":77') ~= nil)
	flaky.UpdateAsync = function() error("outage") end
	e4.profile.coins, e4.dirty = 88, true
	local during = fp:save(e4, 0)
	flaky.UpdateAsync = real
	check("a failed save is kept and retried", not during and e4.dirty and fp:save(e4, 0) and flaky.data.User_4:find('"coins":88') ~= nil)
	T.more(check)
	T.toys(check)
	T.release(check)
	table.insert(out, `{#out - failed} passed, {failed} failed`)
	return table.concat(out, "\n")
end

-- V0.2: migration, gems, boosts, receipts, leaderboard, players side by side.
function T.more(check)
	local clock = { now = 100 }
	local function tick() return clock.now end
	-- A real V0.1 record, exactly as that version wrote it.
	local store = Profiles.memoryBackend()
	store.data.User_7 = '{"v":1,"rev":12,"stage":14,"best":13,"coins":820,"army":6,"damage":11,"weapons":{"rifle":true,"shotgun":true},"weapon":"shotgun","gen":1,"nonce":5}'
	local server = Profiles.new(store)
	local entry = server:load(7, 0)
	local p = entry.profile
	check("a V0.1 save loads complete", entry.savable and p.stage == 14 and p.best == 13 and p.coins == 820 and p.army == 6 and p.damage == 11 and p.weapon == "shotgun" and p.weapons.shotgun and not p.weapons.machinegun)
	check("and gains empty new fields", p.v == 3 and p.tank == false and p.gems == 0 and next(p.boosts) == nil and #p.receipts == 0)
	entry.dirty = true
	check("it saves in the new format without loss", server:save(entry, 0) and Profiles.new(store):load(7, 0).profile.coins == 820 and store.data.User_7:find('"v":3') ~= nil)

	-- Receipts. Product 11 exists only in this test.
	local products = { { key = "t", name = "Test", currency = "gems", amount = 80, id = 11 } }
	local online = { [7] = entry }
	local handle = Purchases.handler(server, function(id) return online[id] end, nil, products)
	local G, L = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
	local function receipt(id, product, who) return { PurchaseId = id, ProductId = product or 11, PlayerId = who or 7 } end
	check("a receipt grants its gems once", handle(receipt("a")) == G and p.gems == 80)
	check("the same receipt again grants nothing more", handle(receipt("a")) == G and p.gems == 80)
	check("unknown products and absent players are not granted", handle(receipt("b", 12)) == L and handle(receipt("b", 0)) == L and handle(receipt("b", 11, 8)) == L and p.gems == 80)
	local again = Profiles.new(store)
	local rejoined = again:load(7, 0)
	online[7] = rejoined
	check("after reconnecting the receipt is still known", Purchases.handler(again, function(id) return online[id] end, nil, products)(receipt("a")) == G and rejoined.profile.gems == 80)
	local real = store.UpdateAsync
	store.UpdateAsync = function() error("outage") end
	local quick = { save = function(_, e) return again:save(e, 0) end }
	handle = Purchases.handler(quick, function(id) return online[id] end, nil, products)
	local first = handle(receipt("c"))
	store.UpdateAsync = real
	check("a failed save is not confirmed to Roblox", first == L and rejoined.profile.gems == 160)
	-- The receipt comes again while another save is still running, and that save fails.
	store.UpdateAsync = function() task.wait(0.3) error("outage") end
	rejoined.dirty = true
	task.spawn(function() again:save(rejoined, 0) end)
	check("a running save is waited for before Roblox is told", handle(receipt("c")) == L)
	store.UpdateAsync = real
	check("its retry confirms without doubling", handle(receipt("c")) == G and rejoined.profile.gems == 160 and Profiles.new(store):load(7, 0).profile.gems == 160)
	store.UpdateAsync = function() error("outage") end
	handle(receipt("d"))
	store.UpdateAsync = real
	local crashed = again:load(7, 0) -- the server died with "d" unsaved
	online[7] = crashed
	check("after a crash the open receipt grants exactly once", crashed.profile.gems == 160 and handle(receipt("d")) == G and crashed.profile.gems == 240 and handle(receipt("d")) == G and crashed.profile.gems == 240)
	crashed.savable = false
	check("no grant on a profile that cannot be saved", handle(receipt("e")) == L and crashed.profile.gems == 240)
	crashed.savable = true

	-- Boosts.
	local s = Session.new(crashed, tick)
	local army, ratio = Rules.startingArmy(crashed.profile), Rules.startingRatio(crashed.profile, 14)
	check("boosts cost gems and refuse nonsense", s:buyBoost("army") and s:buyBoost("damage") and crashed.profile.gems == 120 and not s:buyBoost("luck") and not s:buyBoost(nil) and not s:buyBoost({}))
	check("boosts strengthen the squad by the stated amount", Rules.startingArmy(crashed.profile) == math.max(army + 1, math.floor(army * 1.08 + 0.5)) and math.abs(Rules.startingRatio(crashed.profile, 14) / ratio - 1.06) < 1e-9)
	check("a boost without enough gems is refused", s:buyBoost("army") and crashed.profile.gems == 0 and not s:buyBoost("coins") and crashed.profile.boosts.army == 2)
	crashed.profile.gems = 1e6
	s:buyBoost("army")
	check("boosts stop at the last level", crashed.profile.boosts.army == 3 and not s:buyBoost("army"))
	check("coins cannot buy boosts, gems cannot buy weapons", not s:buy("coins") and not s:buyBoost("machinegun"))
	again:save(crashed, 0)
	check("boosts are saved", Profiles.new(store):load(7, 0).profile.boosts.army == 3)

	-- Two players at once: one wins, one stands still until defeated.
	local pair = {}
	for id, stage in { [21] = 5, [22] = 9 } do
		local e = Profiles.new(Profiles.memoryBackend()):load(id, 0)
		e.profile.stage, e.profile.best, e.profile.damage, e.profile.army = stage, stage - 1, if id == 21 then 9 else 0, if id == 21 then 6 else 0
		local one = { entry = e, session = Session.new(e, tick), results = {} }
		one.session.onResult = function(r) table.insert(one.results, r) end
		one.setup = one.session:start()
		one.sim = Sim.new({ layout = Stage.generate(one.setup.stage, one.setup.relief), army = one.setup.army, ratio = one.setup.ratio, weapon = one.setup.weapon, tank = one.setup.tank })
		one.bot = Bot.new(one.sim, 3, 1)
		pair[id] = one
	end
	local open = true
	while open do
		open = false
		clock.now += 0.2
		for id, one in pair do -- interleaved, as on a real server
			local bytes, n = buffer.create(12), 0
			while n < 12 and (one.sim.status == "run" or one.sim.status == "boss") do
				local byte = if id == 21 then math.clamp(math.round(one.bot:goal() * 10), -127, 127) else 0
				one.sim:step(byte / 10)
				buffer.writei8(bytes, n, byte)
				n += 1
			end
			if n > 0 then
				open = true
				local out = buffer.create(n)
				buffer.copy(out, 0, bytes, 0, n)
				one.session:steer(one.setup.id, out)
			end
		end
	end
	local a, b = pair[21], pair[22]
	check("two players fight at once: one wins, one loses", a.results[1].win and not b.results[1].win and a.sim.status == "win" and b.sim.status == "lose", `{a.results[1].coins} and {b.results[1].coins} coins`)
	check("each is paid for their own stage only", a.entry.profile.stage == 6 and a.entry.profile.coins == a.results[1].coins and a.entry.profile.gems == 10 and b.entry.profile.stage == 9 and b.entry.profile.coins == b.results[1].coins and b.entry.profile.gems == 0)
	check("a defeat pays for what was shot down", b.results[1].coins == Rules.lootCoins(9, b.sim.loot) and b.results[1].bonus == 0)
	local before = a.entry.profile.army
	local nextRun = a.session:start()
	check("temporary soldiers and power are gone next stage", nextRun.army == Rules.startingArmy(a.entry.profile) and a.session.run.sim.boost == 1 and a.entry.profile.army == before)

	-- Leaderboard.
	local names = function(ids) local o = {} for _, id in ids do o[id] = "P" .. id end return o end
	local ladder = Board.memoryStore()
	local one, two = Board.new(ladder, names), Board.new(ladder, names)
	one:refresh()
	check("an empty board is fine", one.state == "ready" and #one.list == 0)
	for id = 1, 130 do one:submit(id, id * 2) end
	one:flush()
	one:refresh()
	check("the board holds the best 100 in order", #one.list == 100 and one.list[1].id == 130 and one.list[1].stage == 260 and one.list[100].stage == 62 and one.list[1].name == "P130")
	two:submit(130, 3) -- an outdated server
	two:flush()
	check("an outdated server cannot lower a score", ladder.data["130"] == 260)
	local writes, raise = 0, ladder.raise
	ladder.raise = function(...) writes += 1 return raise(...) end
	one:submit(130, 260) one:submit(130, 12) one:submit(5, 0) one:flush()
	check("unchanged scores cost no request", writes == 0)
	local top = ladder.top
	ladder.top = function() error("outage") end
	one:refresh()
	local fresh = Board.new(ladder, names)
	fresh:refresh()
	check("an outage keeps the last list and says so", one.state == "old" and #one.list == 100 and fresh.state == "down" and #fresh.list == 0)
	ladder.top, ladder.raise = top, function() error("outage") end
	one:submit(9, 500) one:flush()
	ladder.raise = raise
	one:flush()
	check("a failed score write is retried", ladder.data["9"] == 500)
	check("live and Studio boards are separate", Board.new().store.data ~= nil and game:GetService("RunService"):IsStudio())
end

-- V0.3: the tank, new weapons, enemy roles, the Brute's end, and V0.2 saves.
function T.toys(check)
	local clock = { now = 100 }
	local function tick() return clock.now end
	local store = Profiles.memoryBackend()
	-- A real V0.2 record with bought gems, exactly as that version wrote it.
	store.data.User_31 = '{"v":2,"rev":40,"stage":23,"best":22,"coins":5200,"army":12,"damage":21,"weapons":{"rifle":true,"shotgun":true,"machinegun":true},"weapon":"machinegun","gen":2,"gems":70,"boosts":{"army":2,"coins":1},"receipts":["r1","r2"],"nonce":9}'
	local server = Profiles.new(store)
	local entry = server:load(31, 0)
	local p = entry.profile
	check("a V0.2 save loads complete", entry.savable and p.stage == 23 and p.best == 22 and p.coins == 5200 and p.army == 12 and p.damage == 21 and p.weapon == "machinegun" and p.weapons.shotgun and p.gems == 70 and p.boosts.army == 2 and p.boosts.coins == 1 and #p.receipts == 2 and p.tank == false)
	check("it owns neither new weapon", not p.weapons.sniper and not p.weapons.rocket)

	-- Buying the tank and a new weapon.
	local s = Session.new(entry, tick)
	local results = {}
	s.onResult = function(r) table.insert(results, r) end
	p.coins = Rules.TANK.price - 1
	check("the tank is refused one coin short", not s:buy("tank") and p.tank == false and p.coins == Rules.TANK.price - 1)
	p.coins = Rules.TANK.price + Rules.WEAPONS.sniper.price + 5
	check("the tank costs its price once", s:buy("tank") and p.tank == true and p.coins == Rules.WEAPONS.sniper.price + 5 and not s:buy("tank") and p.coins == Rules.WEAPONS.sniper.price + 5)
	check("the tank is no weapon and no boost", not s:select("tank") and not s:buyBoost("tank") and p.weapon == "machinegun")
	check("a new weapon is bought and equipped", s:buy("sniper") and p.weapon == "sniper" and p.coins == 5 and not s:buy("rocket"))
	server:save(entry, 0)
	local again = Profiles.new(store):load(31, 0).profile
	check("tank and weapon are saved, nothing else changed", again.tank == true and again.weapons.sniper and again.weapon == "sniper" and again.stage == 23 and again.gems == 70 and again.boosts.army == 2 and #again.receipts == 2 and again.v == 3)

	-- The tank in a stage: one, at the promised place, gone afterwards.
	local setup = s:start()
	local layout = Stage.generate(setup.stage, setup.relief)
	local sim = Sim.new({ layout = layout, army = setup.army, ratio = setup.ratio * 3, weapon = setup.weapon, tank = setup.tank })
	sim.events = {}
	local bot, seen, before = Bot.new(sim, 4, 1), {}, 0
	local alive = 0
	while sim.status == "run" or sim.status == "boss" do
		sim:step(bot:goal())
		for _, e in sim.events do
			seen[e.kind] = (seen[e.kind] or 0) + 1
			if e.kind == "tank" then before = sim.z end
			if e.kind == "win" then
				for _, o in sim.enemies do if o.hp > 0 then alive += 1 end end
			end
		end
		table.clear(sim.events)
	end
	check("one tank arrives at the promised place and fires", setup.tank == true and seen.tank == 1 and math.abs(before - layout.tankAt) < 1 and (seen.tankFire or 0) >= 5, `{seen.tankFire} shells`)
	check("after the Brute falls nothing is left standing", sim.status == "win" and alive == 0 and sim.bossEntity.hp <= 0)
	local attacks, z = sim.bossEntity.slams, sim.army
	sim.events = {}
	for _ = 1, 300 do sim:step(0) end
	check("and a defeated Brute never attacks again", #sim.events == 0 and sim.bossEntity.slams == attacks and sim.army == z)
	s:abandon()
	local fresh = s:start()
	check("the next stage starts without the tank on the road", s.run.sim.tank == nil and s.run.sim.support == true and fresh.tank == true)
	s:abandon()

	-- Replay of a run with tank and rockets.
	p.weapons.rocket, p.weapon = true, "rocket"
	local count = #results
	local run = s:start()
	local mine = T.play(s, run, clock, 0.9, 8)
	local r = results[count + 1]
	check("client and server agree with tank and rockets", r and r.win == (mine.status == "win") and r.army == mine.army and r.kills == mine.kills, r and `{r.win}, {r.army} left`)

	-- Gates change the army only.
	local power = {}
	for _, army in { 40, 4000 } do
		local t = Sim.new({ layout = layout, army = army, ratio = 1, weapon = "rifle", tank = true })
		t.events = {}
		while not t.shell and t.time < 60 do
			t.army = army
			t:step(0)
		end
		table.insert(power, t.shell and t.shell.damage)
	end
	check("the army's size does not change the tank", power[1] ~= nil and power[1] == power[2])

	-- The avatar runs ahead of the squad. Swerving once it is through a gate must not change the choice.
	local kept = true
	for _, army in { 5, 45, 300 } do
		for _, tank in { false, true } do
			local l = Stage.generate(1, 0)
			l.enemies, l.crates, l.hazards = {}, {}, {}
			l.rows = { { z = 160, gates = { { op = "-", value = 3, x = -6, half = 6 }, { op = "+", value = 6, x = 6, half = 6 } } } }
			local t = Sim.new({ layout = l, army = army, ratio = 1, weapon = "rifle", tank = tank })
			while t.z < 170 do t:step(if t.z + Rules.lead(t.army, t.tank ~= nil) < 160.4 then 2 else -8) end
			kept = kept and t.army == army + 6 and (t.tank ~= nil) == tank
		end
	end
	check("the gate the avatar runs through is the one that counts", kept)

	-- Roles by stage.
	local early, roles = true, {}
	for stage = 1, 30 do
		for _, e in Stage.generate(stage, 0).enemies do
			if (e.role == "runner" and stage < Stage.RUNNERS) or (e.role == "heavy" and stage < Stage.HEAVIES) then early = false end
			roles[e.role] = roles[e.role] or stage
		end
	end
	check("Runners and Heavies appear one after the other", early and roles.grunt == 1 and roles.runner == Stage.RUNNERS and roles.heavy == Stage.HEAVIES)

	-- Every weapon and the tank at extreme stages.
	local finite = true
	for _, stage in { 1000, 1e6, 1e12 } do
		for name in Rules.WEAPONS do
			local big = Stage.simulate(Stage.generate(stage, 5), { weapon = name, tank = true, skill = 0.9, seed = 3 })
			finite = finite and (big.status == "win" or big.status == "lose") and big.army == big.army and big.army < math.huge and big.army <= Rules.MAX_ARMY
		end
		task.wait()
	end
	check("weapons and tank stay finite at stage 10^12", finite)
	local ends = true
	for _, routine in { Rules.ROUTINES, Rules.ELITE_ROUTINES } do
		for _, kind in routine do
			local l = Stage.generate(32, 0) -- a stage of the Brute
			l.enemies, l.rows, l.crates, l.hazards, l.length, l.boss.moves = {}, {}, {}, {}, 1, kind.moves
			local still = Sim.new({ layout = l, army = 40, ratio = 0.001, weapon = "rifle" })
			while still.status == "run" or still.status == "boss" do still:step(0) end
			ends = ends and still.status == "lose" and still.bossTime < 60
			local good = Sim.new({ layout = l, army = math.floor(l.expected), ratio = 1.4, weapon = "rifle" })
			local b, hit = Bot.new(good, 5, 1), 0
			good.events = {}
			while good.status == "run" or good.status == "boss" do good:step(b:goal()) end
			for _, e in good.events do if e.kind == "bossSlam" and e.caught then hit += 1 end end
			ends = ends and good.status == "win" and hit <= 1
		end
	end
	check("every Brute routine punishes standing still and can be dodged", ends)
end

-- V0.5: coin packs, the catalog, V0.4 saves, the Destroyer and the Automaton.
function T.release(check)
	local clock = { now = 100 }
	local function tick() return clock.now end
	local store = Profiles.memoryBackend()
	store.data.User_41 = '{"v":3,"rev":51,"stage":16,"best":15,"coins":1200,"army":9,"damage":14,"weapons":{"rifle":true,"shotgun":true,"sniper":true},"weapon":"sniper","gen":3,"tank":true,"gems":30,"boosts":{"damage":1},"receipts":["r1"],"nonce":4}'
	local server = Profiles.new(store)
	local entry = server:load(41, 0)
	local p = entry.profile
	check("a V0.4 save loads complete", entry.savable and p.stage == 16 and p.best == 15 and p.coins == 1200 and p.army == 9 and p.damage == 14 and p.weapon == "sniper" and p.tank == true and p.gems == 30 and p.boosts.damage == 1 and #p.receipts == 1)

	local products = {
		{ key = "c", currency = "coins", amount = 1000, id = 21 }, { key = "g", currency = "gems", amount = 80, id = 22 },
		{ key = "x", currency = "stage", amount = 50, id = 23 }, { key = "y", currency = "coins", amount = -5, id = 24 },
	}
	local told = {}
	local handle = Purchases.handler(server, function(id) return if id == 41 then entry else nil end, function(_, product) table.insert(told, product.key) end, products)
	local G, L = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
	local function receipt(id, product) return { PurchaseId = id, ProductId = product, PlayerId = 41 } end
	check("a coin pack adds coins only", handle(receipt("k1", 21)) == G and p.coins == 2200 and p.gems == 30)
	check("a gem pack adds gems only", handle(receipt("k2", 22)) == G and p.coins == 2200 and p.gems == 110)
	check("both are granted once and reported once", handle(receipt("k1", 21)) == G and handle(receipt("k2", 22)) == G and p.coins == 2200 and p.gems == 110 and #told == 2)
	check("two purchases of one pack both count", handle(receipt("k3", 21)) == G and p.coins == 3200)
	check("a pack of anything but coins or gems is never granted", handle(receipt("k4", 23)) == L and handle(receipt("k5", 24)) == L and p.stage == 16 and p.coins == 3200)
	do -- thanked only after the save, and still once when the first one failed
		local real, before = store.UpdateAsync, #told
		store.UpdateAsync = function() error("outage") end
		local quick = { save = function(_, e) return server:save(e, 0) end }
		local try = Purchases.handler(quick, function() return entry end, function(_, product) table.insert(told, product.key) end, products)
		local first, early = try(receipt("k6", 21)), #told
		store.UpdateAsync = real
		check("the player is thanked after the save, once", first == L and early == before and try(receipt("k6", 21)) == G and try(receipt("k6", 21)) == G and #told == before + 1 and p.coins == 4200)
	end
	local back = Profiles.new(store):load(41, 0).profile
	check("bought coins and gems are saved with their receipts", back.coins == 4200 and back.gems == 110 and #back.receipts == 5 and back.stage == 16)

	-- The catalog in the game.
	local packs, keys, ids, fine, on = require(Shared.Products), {}, {}, true, 0
	local by = {}
	for _, product in packs do
		by[product.key] = product
		fine = fine and not keys[product.key] and (product.id == 0 or not ids[product.id]) and (product.currency == "coins" or product.currency == "gems") and product.amount > 0
		keys[product.key], ids[product.id] = true, true
		if product.id > 0 then on += 1 else fine = fine and Purchases.find(product.id) == nil end
	end
	check("the catalog is well formed and products without an id cannot be granted", fine and #packs == 6, `{on} of 6 have an id`)
	-- The products that exist on Roblox, written down here a second time on purpose: receipts with
	-- the real ids go through the real catalog, as Main.server does it (no test products).
	do
		local SOLD = {
			{ 3755932253, "coins", 1000 }, { 3755932997, "coins", 3500 }, { 3755933266, "coins", 9000 },
			{ 3755933721, "gems", 80 }, { 3755933972, "gems", 240 }, { 3755934306, "gems", 600 },
		}
		local disk = Profiles.memoryBackend()
		local one = Profiles.new(disk)
		local buyer, thanks = one:load(77, 0), 0
		local real = Purchases.handler(one, function(id) return if id == 77 then buyer else nil end, function() thanks += 1 end)
		local function slip(i, id) return { PurchaseId = `real{i}`, ProductId = id, PlayerId = 77 } end
		local right, coins, gems = true, 0, 0
		for i, sold in SOLD do
			if sold[2] == "coins" then coins += sold[3] else gems += sold[3] end
			right = right and real(slip(i, sold[1])) == G and buyer.profile.coins == coins and buyer.profile.gems == gems
		end
		check("each real product id adds its own amount and currency", right and coins == 13500 and gems == 920 and thanks == 6, `{buyer.profile.coins} coins, {buyer.profile.gems} gems`)
		local again = true
		for i, sold in SOLD do again = again and real(slip(i, sold[1])) == G end
		check("repeated receipts of the real products add nothing", again and buyer.profile.coins == coins and buyer.profile.gems == gems and thanks == 6)
		one:release(buyer)
		local two = Profiles.new(disk)
		local later = two:load(77, 0)
		check("the real products are still there after rejoining on another server", later.savable and later.profile.coins == coins and later.profile.gems == gems and #later.profile.receipts == 6)
		local there, kept = Purchases.handler(two, function() return later end), true
		for i, sold in SOLD do kept = kept and there(slip(i, sold[1])) == G end
		check("and the other server recognises their old receipts", kept and later.profile.coins == coins and later.profile.gems == gems)
		-- Six purchases while saving is down: nothing confirmed, then each counted once.
		local write, down = disk.UpdateAsync, true
		disk.UpdateAsync = function() error("outage") end
		local brief = Purchases.handler({ save = function(_, e) return two:save(e, 0) end }, function() return later end)
		for i, sold in SOLD do down = down and brief(slip(i + 10, sold[1])) == L end
		disk.UpdateAsync = write
		for i, sold in SOLD do down = down and brief(slip(i + 10, sold[1])) == G end
		local last = Profiles.new(disk):load(77, 0).profile
		check("a save outage neither loses nor doubles a real product", down and last.coins == 2 * coins and last.gems == 2 * gems and #last.receipts == 12, `{last.coins} coins, {last.gems} gems`)
	end
	local W, B, all = Rules.WEAPONS, Rules.BOOST_PRICES, Rules.TANK.price
	for _, weapon in W do all += weapon.price end
	check("the shop's notes are true", by.coins1.amount >= W.machinegun.price and by.coins2.amount >= W.sniper.price + Rules.TANK.price and by.coins3.amount >= all and by.gems1.amount >= B[1] and by.gems2.amount >= B[1] + B[2] and by.gems3.amount >= B[1] + B[2] + B[3])

	-- Every programme of the two new bosses, alone in an empty stage.
	for _, kind in { "destroyer", "automaton" } do
		local stage = 24
		while Stage.boss(stage) ~= kind do stage += 1 end
		local still, dodged, clean, worst = true, true, true, 0
		local lists = {}
		for _, one in Rules.PROGRAMMES[kind] do table.insert(lists, one.moves) end
		for _, moves in Rules.FURIES[kind] do table.insert(lists, moves) end
		for _, moves in lists do
			local l = Stage.generate(stage, 0)
			l.enemies, l.rows, l.crates, l.hazards, l.length, l.boss.moves = {}, {}, {}, {}, 1, moves
			local idle = Sim.new({ layout = l, army = 40, ratio = 0.001, weapon = "rifle" })
			while idle.status == "run" or idle.status == "boss" do idle:step(0) end
			still = still and idle.status == "lose" and idle.bossTime < 60
			local good = Sim.new({ layout = l, army = math.floor(l.expected), ratio = 1.4, weapon = "rifle" })
			local bot, hit = Bot.new(good, 5, 1), 0
			good.events = {}
			while good.status == "run" or good.status == "boss" do good:step(bot:goal()) end
			for _, e in good.events do if e.kind == "bossLand" and e.caught then hit += 1 end end
			worst = math.max(worst, hit)
			dodged = dodged and good.status == "win" and hit <= 1
			good.events = {}
			local army = good.army
			for _ = 1, 300 do good:step(0) end
			clean = clean and #good.events == 0 and good.army == army and good.bossEntity.hp <= 0
			task.wait()
		end
		check(`every {kind} programme punishes standing still and can be dodged`, still and dodged, `{#lists} programmes, worst {worst} hits`)
		check(`a defeated {kind} never attacks again`, clean)
	end

	-- Whole stages with the new bosses, replayed by the server.
	local agree, wins, seen = true, 0, {}
	for _, stage in { 9, 12, 14, 15, 17, 20 } do
		local e = Profiles.new(Profiles.memoryBackend()):load(50 + stage, 0)
		e.profile.stage, e.profile.best, e.profile.damage, e.profile.army, e.profile.tank = stage, stage - 1, stage + 3, stage, true
		local s, result = Session.new(e, tick), nil
		s.onResult = function(r) result = r end
		local sim = T.play(s, s:start(), clock, 1, stage)
		agree = agree and result ~= nil and result.win == (sim.status == "win") and result.army == sim.army and result.kills == sim.kills
		if result and result.win then wins += 1 end
		seen[Stage.boss(stage)] = true
		task.wait()
	end
	check("client and server agree on stages with the new bosses", agree and seen.destroyer and seen.automaton, `{wins} of 6 won`)
end

return T
