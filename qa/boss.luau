-- Does the Brute threaten, and does dodging pay? (Edit) Three players fight only the boss
-- at par strength (kind = "destroyer" tries one boss at every stage): one never moves, one dodges like the average bot, one dodges perfectly.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage, Sim, Bot = require(shared.Rules), require(shared.Stage), require(shared.Sim), require(shared.Bot)
local out = {}
if args.kind then Stage.boss = function() return args.kind end end
for _, stage in args.stages or { 1, 3, 5, 9, 12, 14, 15, 17, 18, 19, 20, 25, 34, 50, 1000, 1e6 } do
	local line = { string.format("%7d %s", stage, Stage.boss(stage)) }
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
					if (e.kind == "bossSlam" or e.kind == "bossLand") then slams += 1 if e.caught then hits += 1 end end
				end
				table.clear(sim.events)
			end
			if sim.status == "win" then wins += 1 left += sim.army / layout.expected end
			time += sim.bossTime
		end
		table.insert(line, string.format("%s: won %d/%d in %.0fs, %.1f attacks, %.1f hit, %.0f%% left", tostring(who), wins, n, time / n, slams / n, hits / n, left / math.max(1, wins) * 100))
	end
	table.insert(out, table.concat(line, " | "))
	task.wait()
end
shared:Destroy()
return table.concat(out, "\n")
