-- Headless generator and balance check. Args: { stages = {...} | from,to,step ; weapons ; tries }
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
for _, s in list do
	local t0 = os.clock()
	local relief = Stage.validate(s)
	local ms = (os.clock() - t0) * 1000
	local layout = Stage.generate(s, relief)
	local a, al, at = run(layout, { skill = 0.7 })
	local w, wl = run(layout, { skill = 0.3 })
	local g, gl, gt = run(layout, { skill = 1 })
	local line = string.format("%8d rel%d len%4d e%3d start%6s exp%7s | avg %3d%% %.2f %2ds | weak %3d%% | best %3d%% %.2f | val %dms %s",
		s, relief, layout.length, #layout.enemies, Rules.format(Rules.armySize(Rules.expectedArmyLevel(s))), Rules.format(layout.expected),
		a * 100, al, at, w * 100, g * 100, gl, ms, Stage.check(layout) or "")
	if args.weapons then
		for _, k in { "shotgun", "machinegun" } do
			local p, l = run(layout, { skill = 0.7, weapon = k })
			line ..= string.format(" %s %d%% %.2f", k:sub(1, 2), p * 100, l)
		end
	end
	table.insert(out, line)
	task.wait()
end
shared:Destroy()
table.insert(out, string.format("%.1fs", os.clock() - started))
return table.concat(out, "\n")
