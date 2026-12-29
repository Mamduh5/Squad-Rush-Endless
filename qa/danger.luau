-- Is there danger for owners of good equipment, and does steering matter? (Edit)
-- "still" never steers after second 12, at the strength the stage expects; it must lose most
-- stages. Losses are in percent of the army; safe is the longest time without losing anyone.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage, Sim, Bot = require(shared.Rules), require(shared.Stage), require(shared.Sim), require(shared.Bot)
Stage.POLITE = false
local out = {}
for _, l in { { "shotgun", false, 6, 18 }, { "shotgun", true, 9, 24 }, { "machinegun", true, 18, 33 }, { "rocket", true, 36, 60 } } do
	for _, who in { 0.9, 0.6, "still" } do
		local wins, n, lost, safe, boss, seconds = 0, 0, 0, 0, 0, 0
		for stage = l[3], l[4], args.step or 1 do
			local layout = Stage.generate(stage, Stage.validate(stage))
			local sim: any = Sim.new({ layout = layout, weapon = l[1], tank = l[2], ratio = args.ratio or 1, army = Rules.armySize(Rules.expectedArmyLevel(stage)) }, 1 / 20)
			sim.events = {}
			local bot = Bot.new(sim, stage * 31, if who == "still" then 0.9 else who)
			local before, last, longest = sim.army, 0, 0
			while sim.status == "run" or sim.status == "boss" do
				sim:step(if who == "still" and sim.time > 12 then 0 else bot:goal())
				table.clear(sim.events)
				if sim.army < before then
					if sim.status == "run" then
						lost += (before - sim.army) / before
						longest = math.max(longest, sim.time - last)
						last = sim.time
					else
						boss += (before - sim.army) / before
					end
				end
				before = sim.army
			end
			n += 1
			if sim.status == "win" then wins += 1 end
			safe += longest
			seconds += sim.bossTime
		end
		table.insert(out, string.format("%-10s tank %-5s stages %d-%d %-5s: won %3d%% | road losses %3d%% | safe %4.1fs | boss losses %3d%% in %2.0fs", l[1], tostring(l[2]), l[3], l[4], tostring(who), wins / n * 100, lost / n * 100, safe / n, boss / n * 100, seconds / n))
		task.wait()
	end
end
shared:Destroy()
return table.concat(out, "\n")
