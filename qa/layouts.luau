-- Reproducible layout audit (Edit). Args: { from, to, step } or { stages = {...} }, sims = true to also
-- require that the reference player wins. Reports failures, variety and a hash of every layout.
local args = ... or {}
local shared = game.ReplicatedStorage.Shared:Clone()
local Rules, Stage = require(shared.Rules), require(shared.Stage)
Stage.POLITE = false
local list = args.stages or {}
if #list == 0 then for s = args.from, args.to, args.step or 1 do table.insert(list, s) end end
local t0, budget = os.clock(), args.budget or 50
local function text(v)
	if type(v) == "number" then return string.format("%.17g", v) end
	if type(v) ~= "table" then return tostring(v) end
	local keys, parts = {}, {}
	for k in v do table.insert(keys, k) end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for _, k in keys do table.insert(parts, tostring(k) .. "=" .. text(v[k])) end
	return "{" .. table.concat(parts, ",") .. "}"
end
local function hash(s)
	local a, b = 1, 0
	for i = 1, #s do a = (a + s:byte(i)) % 65521 b = (b + a) % 65521 end
	return b * 65536 + a
end
local bad, seen, plans, beats, relief, total, done = {}, {}, {}, {}, {}, 0, 0
local roles, moves = {}, {}
local low = { len = 1e9, enemies = 1e9, rows = 1e9 }
local high = { len = 0, enemies = 0, rows = 0 }
for _, s in list do
	if os.clock() - t0 > budget then break end
	local r = if args.sims then Stage.validate(s) else 0
	relief[r] = (relief[r] or 0) + 1
	local a = Stage.generate(s, r)
	local ta = text(a)
	if ta ~= text(Stage.generate(s, r)) then table.insert(bad, s .. ": not deterministic") end
	local problem = Stage.check(a)
	if problem then table.insert(bad, s .. ": " .. problem) end
	-- Every row needs an outcome that keeps the squad alive and a real difference between gates.
	for i, row in a.rows do
		local values = {}
		for _, g in row.gates do values[Rules.gateText(g.op, g.value)] = true end
		local n = 0 for _ in values do n += 1 end
		if n < 2 then table.insert(bad, `{s}: row {i} offers no choice`) end
	end
	if args.sims and r == Stage.FALLBACK then table.insert(bad, s .. ": needed the fallback") end
	local h = hash(ta)
	if seen[h] then table.insert(bad, `{s}: same layout as {seen[h]}`) end
	seen[h] = s
	total = (total * 31 + h) % 2 ^ 40
	local plan = table.concat(a.beats, " ")
	plans[plan] = (plans[plan] or 0) + 1
	for _, b in a.beats do beats[b] = (beats[b] or 0) + 1 end
	for _, e in a.enemies do
		roles[e.role] = (roles[e.role] or 0) + 1
		if e.role == "runner" and s < Stage.RUNNERS or e.role == "heavy" and s < Stage.HEAVIES then table.insert(bad, `{s}: {e.role} too early`) end
	end
	moves[table.concat(a.boss.moves, "+")] = (moves[table.concat(a.boss.moves, "+")] or 0) + 1
	if not (a.tankAt > 0 and a.tankAt < a.length * 0.5) then table.insert(bad, s .. ": tank arrives late") end
	for i, m in a.marks do
		if not (m.power > 0 and m.power < math.huge) then table.insert(bad, `{s}: tank mark {i} is invalid`) end
	end
	for k, v in { len = a.length, enemies = #a.enemies, rows = #a.rows } do low[k] = math.min(low[k], v) high[k] = math.max(high[k], v) end
	done += 1
	if done % 20 == 0 then task.wait() end
end
shared:Destroy()
local distinct = 0 for _ in plans do distinct += 1 end
local function show(t) local o = {} for k, v in t do table.insert(o, `{k}:{v}`) end table.sort(o) return table.concat(o, " ") end
return table.concat({
	`{done} of {#list} stages, {list[1]}..{list[done]}, {math.round(os.clock() - t0)} s, combined hash {string.format("%.0f", total)}`,
	`distinct beat orders {distinct}; beats {show(beats)}; relief {show(relief)}`,
	`enemies {show(roles)}; Brute {show(moves)}`,
	`length {low.len}-{high.len}, enemies {low.enemies}-{high.enemies}, gate rows {low.rows}-{high.rows}`,
	`{#bad} problems` .. (if #bad > 0 then "\n" .. table.concat(bad, "\n", 1, math.min(#bad, 25)) else ""),
}, "\n")
