-- Whole careers on earned coins, headless (Edit). Compares ways to upgrade and skill levels.
-- Args: { to = 40, budget = 50, runs = { { "label", skill, "none"|"army"|"normal"|"greedy" }, ... } }
-- none: never buys. normal: buys the cheaper upgrade and saves for a weapon once its
-- damage is on par. greedy: saves for the next weapon before anything else.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage = require(shared.Rules), require(shared.Stage)
Stage.POLITE = false
local out, started = {}, os.clock()
local share = (args.budget or 50) / #args.runs
for index, run in args.runs do
	local label, skill, plan = run[1], run[2], run[3]
	local p = { stage = 1, coins = 0, army = 0, damage = 0, weapons = { rifle = true }, weapon = "rifle", boosts = run[4] or {} }
	local tries, seconds, line, limit, wins, losses, streak = 0, 0, {}, os.clock() + share, 0, 0, 0
	local firstLoss, worst = nil, 0
	while p.stage <= (args.to or 40) and os.clock() < limit and tries < 25 do
		local stage = p.stage
		local layout = Stage.generate(stage, Stage.validate(stage))
		tries += 1
		local sim = Stage.simulate(layout, { skill = skill, seed = tries * 31 + stage * 7 + index, weapon = p.weapon, army = Rules.startingArmy(p), ratio = Rules.startingRatio(p, stage) })
		seconds += sim.time
		local coins = Rules.lootCoins(stage, sim.loot)
		local win = sim.status == "win"
		if win then coins += Rules.winBonus(stage, sim.army / layout.expected) end
		p.coins += math.floor(coins * Rules.boost(p.boosts, "coins"))
		if win then
			wins += 1
			if tries > 1 or stage % 5 == 0 then table.insert(line, `{stage}:{tries}`) end
			worst = math.max(worst, tries)
			p.stage += 1
			tries = 0
		else
			losses += 1
			firstLoss = firstLoss or stage
		end
		while plan ~= "none" do
			local gun = if not p.weapons.shotgun then "shotgun" elseif not p.weapons.machinegun then "machinegun" else nil
			local a, d = Rules.armyPrice(p.army), Rules.damagePrice(p.damage, p.stage)
			local kind, price
			local due = p.stage >= (if gun == "shotgun" then 5 else 11)
			if gun and (plan == "greedy" or (due and p.damage >= p.stage - 2)) then
				kind, price = gun, Rules.WEAPONS[gun].price
			elseif plan == "army" then
				kind, price = "army", a
			else
				kind = if a <= d then "army" else "damage"
				price = math.min(a, d)
			end
			if p.coins < price then break end
			p.coins -= price
			if kind == gun then p.weapons[gun], p.weapon = true, gun else p[kind] += 1 end
		end
		task.wait()
	end
	table.insert(out, string.format("%-22s stage %d in %.0f min | %d wins %d losses, first loss at %s, most tries %d | army %d damage lv %d (par %d) %s\n    tries %s",
		label, p.stage, seconds / 60, wins, losses, tostring(firstLoss), worst, Rules.startingArmy(p), p.damage, p.stage - 1, p.weapon, table.concat(line, " ")))
end
shared:Destroy()
table.insert(out, string.format("%.0fs", os.clock() - started))
return table.concat(out, "\n")
