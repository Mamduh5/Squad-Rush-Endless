-- Does the Brute threaten, and does dodging pay? (Edit) Three players fight only the boss
-- at par strength: one never moves, one dodges like the average bot, one dodges perfectly.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage, Sim, Bot = require(shared.Rules), require(shared.Stage), require(shared.Sim), require(shared.Bot)
local out = {}
for _, stage in args.stages or { 1, 3, 5, 10, 15, 25, 50, 1000, 1e6 } do
	local line = { string.format("%7d", stage) }
	for _, who in { "still", 0.7, 1 } do
		local layout = Stage.generate(stage, 0)
		layout.enemies, layout.rows, layout.crates, layout.hazards, layout.length = {}, {}, {}, {}, 1
		local wins, slams, hits, time, left, n = 0, 0, 0, 0, 0, if who == "still" then 1 else 6
		for try = 1, n do
			local sim: any = Sim.new({ layout = layout, weapon = "rifle", ratio = Rules.expectedWeapon(stage) / Rules.WEAPONS.rifle.dps, army = math.floor(layout.expected) }, 1 / 20)
			sim.boost, sim.events = 1.2, {}
			local bot = Bot.new(sim, try * 17, if who == "still" then 0 else who)
			while sim.status == "run" or sim.status == "boss" do
				sim:step(if who == "still" then 0 else bot:goal())
				for _, e in sim.events do
					if e.kind == "bossSlam" then slams += 1 if e.caught then hits += 1 end end
				end
				table.clear(sim.events)
			end
			if sim.status == "win" then wins += 1 left += sim.army / layout.expected end
			time += sim.bossTime
		end
		table.insert(line, string.format("%s: won %d/%d in %.0fs, %.1f attacks, %.1f hit, %.0f%% left", tostring(who), wins, n, time / n, slams / n, hits / n, left / math.max(1, wins) * 100))
	end
	table.insert(out, table.concat(line, " | "))
end
shared:Destroy()
return table.concat(out, "\n")
