-- Whole careers on earned coins, headless (Edit). Compares ways to upgrade and skill levels.
-- Args: { to = 40, budget = 50, tank = { dps = 1.2 }, runs = { { "label", skill, plan, boosts }, ... } }
-- plan is a list of what to save for, in order ("shotgun", "machinegun", "sniper", "rocket",
-- "tank"); between those the player buys the cheaper upgrade. "none": never buys. "army": only
-- soldiers. A goal is saved for once damage is within one level of the stage.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage = require(shared.Rules), require(shared.Stage)
Stage.POLITE = false
for k, v in args.tank or {} do (Rules.TANK :: any)[k] = v end -- try other tank numbers
local out, started = {}, os.clock()
local share = (args.budget or 50) / #args.runs
for index, run in args.runs do
	local label, skill, plan = run[1], run[2], run[3]
	local goals = if type(plan) == "table" then plan else {}
	local p = { stage = 1, coins = 0, army = 0, damage = 0, weapons = { rifle = true }, weapon = "rifle", boosts = run[4] or {}, tank = false }
	local tries, seconds, line, limit, wins, losses = 0, 0, {}, os.clock() + share, 0, 0
	local firstLoss, worst, bought, next = nil, 0, {}, 1
	while p.stage <= (args.to or 40) and os.clock() < limit and tries < 25 do
		local stage = p.stage
		local layout = Stage.generate(stage, Stage.validate(stage))
		tries += 1
		local sim = Stage.simulate(layout, { skill = skill, seed = tries * 31 + stage * 7 + index, weapon = p.weapon, tank = p.tank, army = Rules.startingArmy(p), ratio = Rules.startingRatio(p, stage) * Rules.WEAPONS.rifle.dps })
		seconds += sim.time + 8 -- result sheet and curtain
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
			local goal = goals[next]
			local a, d = Rules.armyPrice(p.army), Rules.damagePrice(p.damage, p.stage)
			local kind, price
			if goal and p.damage >= p.stage - 2 and p.stage > 3 and tries < 2 then -- after two defeats: upgrade
				kind, price = goal, if goal == "tank" then Rules.TANK.price else Rules.WEAPONS[goal].price
			elseif plan == "army" then
				kind, price = "army", a
			else
				kind = if a <= d then "army" else "damage"
				price = math.min(a, d)
			end
			if p.coins < price then break end
			p.coins -= price
			if kind == goal then
				if goal == "tank" then p.tank = true else p.weapons[goal], p.weapon = true, goal end
				table.insert(bought, string.format("%s @%d (%dmin)", goal, p.stage, seconds / 60))
				next += 1
			else
				p[kind] += 1
			end
		end
		task.wait()
	end
	table.insert(out, string.format("%-20s stage %d in %.0f min | %d wins %d losses, first at %s, most tries %d | army %d damage lv %d\n    tries %s\n    bought %s",
		label, p.stage, seconds / 60, wins, losses, tostring(firstLoss), worst, Rules.startingArmy(p), p.damage, table.concat(line, " "), table.concat(bought, ", ")))
end
shared:Destroy()
table.insert(out, string.format("%.0fs", os.clock() - started))
return table.concat(out, "\n")
