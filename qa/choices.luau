-- Are the decisions in a stage real, and is it ever empty? (Edit) Args: { from, to, step, tries }
-- think: average player who weighs threats. greedy: takes the biggest reward and ignores what guards it.
-- timid: goes where the fewest enemies are.
-- left / right: always that side of every divider. quiet: seconds without a pack, gate, crate, wall,
-- train or barricade within reach; gap: the longest such stretch. near: seconds with a pack within 34 studs.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage, Sim, Bot = require(shared.Rules), require(shared.Stage), require(shared.Sim), require(shared.Bot)
Stage.POLITE = false
local out, sum, n, started = {}, {}, 0, os.clock()
local manners = { { "think", nil }, { "greedy", "greedy" }, { "timid", "timid" }, { "left", -1 }, { "right", 1 } }
local causes = {}
for stage = args.from or 1, args.to or 30, args.step or 1 do
	if os.clock() - started > (args.budget or 50) then break end
	local layout = Stage.generate(stage, Stage.validate(stage))
	local line = { string.format("%4d %-8s", stage, layout.theme) }
	n += 1
	for _, m in manners do
		local wins, left, road, tries = 0, 0, 0, args.tries or 6
		for t = 1, tries do
			local sim: any = Sim.new({ layout = layout, weapon = args.weapon or "rifle", tank = args.tank, ratio = Rules.expectedWeapon(stage) / Rules.WEAPONS.rifle.dps, army = Rules.armySize(Rules.expectedArmyLevel(stage)) }, 1 / 20)
			sim.events = {}
			local bot = Bot.new(sim, layout.seed + t * 13, args.skill or 0.85, m[2])
			local quiet, gap, longest, near = 0, 0, 0, 0
			while sim.status == "run" or sim.status == "boss" do
				if sim.status == "run" then road = sim.z end
				sim:step(bot:goal())
				if m[1] == "think" then
					for _, e in sim.events do
						if e.kind == "loss" then causes[e.cause] = (causes[e.cause] or 0) + e.count / layout.expected end
					end
				end
				table.clear(sim.events)
				if m[1] == "think" and sim.status == "run" then
					local busy, close = sim.train ~= nil, false
					local health = 0
					for _, e in sim.enemies do
						if e.z - sim.z < 60 and e.hp > 0 then health += e.hp end
						if e.z - sim.z < 34 and e.hp > 0 then close = true end
					end
					if health > 0.2 * Rules.firepower(sim.army) * sim.ratio then busy = true end
					local r = sim.rows[sim.nextRow]
					if r and r.z - sim.z < 40 then busy = true end
					for _, c in sim.crates do if c.state == "up" and c.z > sim.z and c.z - sim.z < 56 then busy = true end end
					for _, h in layout.hazards do if h.z > sim.z and h.z - sim.z < 30 then busy = true end end
					if busy then gap = 0 else quiet += 1 / 20 gap += 1 / 20 longest = math.max(longest, gap) end
					if close then near += 1 / 20 end
				end
			end
			if sim.status == "win" then wins += 1 left += sim.army / layout.expected end
			if m[1] == "think" and t == 1 then
				table.insert(line, string.format("road %2.0fs all %2.0fs quiet %4.1f gap %3.1f near %4.1f", layout.length / Rules.ADVANCE, sim.time, quiet, longest, near))
				sum.quiet = (sum.quiet or 0) + quiet sum.gap = math.max(sum.gap or 0, longest) sum.near = (sum.near or 0) + near sum.time = (sum.time or 0) + sim.time
			end
		end
		if args.brief and m[1] == "think" and wins / tries < 0.5 then table.insert(out, `stage {stage} r{layout.relief}: {wins}/{tries}, {layout.arena} {table.concat(layout.beats, " ")}`) end
		sum[m[1]] = (sum[m[1]] or 0) + wins / tries
		sum[m[1] .. "Left"] = (sum[m[1] .. "Left"] or 0) + left / tries
		table.insert(line, string.format("%s %3d%% %.2f", m[1], wins / tries * 100, left / tries))
	end
	table.insert(line, `r{layout.relief} {layout.arena} ` .. table.concat(layout.beats, " "))
	if not args.brief then table.insert(out, table.concat(line, " | ")) end
	task.wait()
end
shared:Destroy()
local total = {}
for _, m in manners do table.insert(total, string.format("%s %.0f%% army left %.2f", m[1], sum[m[1]] / n * 100, sum[m[1] .. "Left"] / n)) end
for k, v in causes do table.insert(total, string.format("lost to %s %.2f", k, v / n / (args.tries or 6))) end
table.insert(out, string.format("%d stages: %s | per stage quiet %.1f s, near %.1f s of %.0f s, longest gap %.1f s | %.0f s", n, table.concat(total, ", "), sum.quiet / n, sum.near / n, sum.time / n, sum.gap, os.clock() - started))
return table.concat(out, "\n")
