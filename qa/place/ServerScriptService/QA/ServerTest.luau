-- Isolated server tests: own memory stores, own sessions, never the live ones.
-- Run in a playtest on the Server: require(game.ServerScriptService.QA.ServerTest)(args)
local Shared = game.ReplicatedStorage.Shared
local Server = game.ServerScriptService.Server
local Rules, Stage, Sim, Bot = require(Shared.Rules), require(Shared.Stage), require(Shared.Sim), require(Shared.Bot)
local Profiles, Session = require(Server.Profiles), require(Server.Session)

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
	check("win advances the stage and pays", r.win and entry.profile.stage == 2 and entry.profile.best == 1 and entry.profile.coins == r.coins and r.coins >= 100, r.coins)
	local coins = entry.profile.coins
	check("the same win cannot pay twice", not session:steer(setup.id, buffer.create(12)) and session:finish() == nil and session:abandon() == nil and entry.profile.coins == coins and #results == 2)

	-- Purchases use server prices.
	check("army upgrade costs the server price", session:buy("army") and entry.profile.coins == coins - 40 and entry.profile.army == 1)
	local before = Rules.damageRatio(entry.profile.damage, 2)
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
	for name, bad in { ["future schema"] = '{"v":99,"stage":5}', ["corrupt numbers"] = '{"v":1,"stage":-4,"best":0,"coins":0,"army":0,"damage":0,"rev":3}', ["wrong type"] = '"hello"' } do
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
	table.insert(out, `{#out - failed} passed, {failed} failed`)
	return table.concat(out, "\n")
end

-- A whole career with earned coins only. Shows difficulty and economy together.
function T.career(o)
	local clock, out = { now = 0 }, {}
	local entry = Profiles.new(Profiles.memoryBackend()):load(1, 0)
	local session, last = Session.new(entry, function() return clock.now end), nil
	session.onResult = function(r) last = r end
	local p, tries, seconds, buys = entry.profile, 0, 0, 0
	local limit = os.clock() + (o.budget or 50)
	while p.stage <= o.to and os.clock() < limit do
		local stage = p.stage
		local setup = session:start()
		local t = clock.now
		tries += 1
		local sim, layout = T.play(session, setup, clock, o.skill or 0.7, tries * 31 + (o.seed or 0))
		seconds += clock.now - t
		local ratio, coins = setup.ratio, last.coins
		while true do
			local a, d = Rules.armyPrice(p.army), Rules.damagePrice(p.damage, p.stage)
			local unlock = if not p.weapons.shotgun then "shotgun" elseif not p.weapons.machinegun then "machinegun" else nil
			if unlock and p.stage > (if unlock == "shotgun" then 4 else 9) then
				if not session:buy(unlock) then break end
			elseif not session:buy(if a <= d * (o.greed or 1) then "army" else "damage") then
				break
			end
			buys += 1
		end
		if o.weapon and p.weapons[o.weapon] then session:select(o.weapon) end
		if last.win then
			if stage <= 12 or stage % (o.every or 5) == 0 or tries > 3 then
				table.insert(out, string.format("%5d tries %d  %3.0fs  start %s end %s (exp %s)  dmg x%.2f  +%d  buys %d  %s", stage, tries, sim.time,
					Rules.format(setup.army), Rules.format(sim.army), Rules.format(layout.expected), ratio, coins, buys, setup.weapon))
			end
			tries, buys = 0, 0
		end
		if tries >= 40 then table.insert(out, "stuck at " .. stage) break end
		task.wait()
	end
	table.insert(out, string.format("reached stage %d after %.0f minutes of play", p.stage, seconds / 60))
	return table.concat(out, "\n")
end

return T
