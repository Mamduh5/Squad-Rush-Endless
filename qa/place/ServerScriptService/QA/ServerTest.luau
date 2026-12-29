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
	local sim = Sim.new({ layout = layout, army = setup.army, ratio = setup.ratio, weapon = setup.weapon })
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
	check("and gains empty V0.2 fields", p.v == 2 and p.gems == 0 and next(p.boosts) == nil and #p.receipts == 0)
	entry.dirty = true
	check("it saves as V0.2 without loss", server:save(entry, 0) and Profiles.new(store):load(7, 0).profile.coins == 820 and store.data.User_7:find('"v":2') ~= nil)

	-- Receipts. Product 11 exists only in this test.
	local products = { { key = "t", name = "Test", gems = 80, id = 11 } }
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
		one.sim = Sim.new({ layout = Stage.generate(one.setup.stage, one.setup.relief), army = one.setup.army, ratio = one.setup.ratio, weapon = one.setup.weapon })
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

return T
