-- Headless generator and balance check. Args: { stages = {...} | from,to,step ; weapons ; tries }
-- weapons = true also plays every weapon and the tank, each with the rifle's reference strength
-- divided out, so the columns compare what the weapon itself is worth.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone() -- a clone avoids Studio's require cache
local Rules, Stage = require(shared.Rules), require(shared.Stage)
Stage.POLITE = false
local list = args.stages
if not list then
	list = {}
	for s = args.from or 1, args.to or 40, args.step or 1 do table.insert(list, s) end
end
local started, out = os.clock(), {}
local function run(layout, o)
	local wins, left, time, tries, progress = 0, 0, 0, args.tries or 6, 0
	for t = 1, tries do
		o.seed = 1000 * t + 7
		local sim = Stage.simulate(layout, o)
		if sim.status == "win" then wins += 1; left += sim.army / layout.expected end
		time += sim.time
		progress += sim:progress()
	end
	return wins / tries, if wins > 0 then left / wins else 0, time / tries, progress / tries
end
local totals = {}
for _, s in list do
	if os.clock() - started > (args.budget or 55) then break end
	local t0 = os.clock()
	local relief = Stage.validate(s)
	local ms = (os.clock() - t0) * 1000
	local layout = Stage.generate(s, relief)
	local a, al, at = run(layout, { skill = 0.7 })
	local line
	if args.weapons then
		line = string.format("%4d", s)
		for _, k in { "rifle", "shotgun", "machinegun", "sniper", "rocket", "tank" } do
			local ratio = args.ratio or 1
			local p, l, _, pr = run(layout, { skill = 0.7, weapon = if k == "tank" then "rifle" else k, tank = k == "tank", ratio = ratio })
			line ..= string.format(" | %s %3d%% %.2f %3d%%", k:sub(1, 3), p * 100, l, pr * 100)
			local t = totals[k] or { 0, 0, 0 }
			t[1] += p t[2] += pr t[3] += 1
			totals[k] = t
		end
	else
		local w = run(layout, { skill = 0.3 })
		local g, gl = run(layout, { skill = 1 })
		line = string.format("%8d rel%d len%4d e%3d start%6s exp%7s | avg %3d%% %.2f %2ds | weak %3d%% | best %3d%% %.2f | val %dms %s %s",
			s, relief, layout.length, #layout.enemies, Rules.format(Rules.armySize(Rules.expectedArmyLevel(s))), Rules.format(layout.expected),
			a * 100, al, at, w * 100, g * 100, gl, ms, table.concat(layout.boss.moves, "+"), Stage.check(layout) or "")
	end
	table.insert(out, line)
	task.wait()
end
for k, t in totals do table.insert(out, string.format("%-10s wins %3d%%  progress %3d%%", k, t[1] / t[3] * 100, t[2] / t[3] * 100)) end
shared:Destroy()
table.insert(out, string.format("%.1fs", os.clock() - started))
return table.concat(out, "\n")
