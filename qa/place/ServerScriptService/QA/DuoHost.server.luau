-- Two real clients on one server. Start from Edit:
--   game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "duo")   -- "walk" stops after the lobby part
-- One plays stage 1 well; the other stands still on a hard fixture stage and must lose.
local Service = game:GetService("StudioTestService")
local ok, args = pcall(function() return Service:GetTestArgs() end)
if not ok or (args ~= "duo" and args ~= "walk") then return end
local Players = game:GetService("Players")
local link = Instance.new("RemoteEvent")
link.Name, link.Parent = "QALink", game.ReplicatedStorage
local lines, failed, ready, answers = {}, 0, {}, {}
local function note(line) table.insert(lines, line) workspace:SetAttribute("QADuo", table.concat(lines, "\n")) end
local Places = require(game.ReplicatedStorage.Shared.Places)
local function check(name, good, detail)
	if not good then failed += 1 end
	note((if good then "ok   " else "FAIL ") .. name .. (if detail then "  [" .. tostring(detail) .. "]" else ""))
end
link.OnServerEvent:Connect(function(player, what, data)
	if what == "ready" then ready[player] = true else answers[what .. player.UserId] = data end
end)
local count = 0
local function look(player)
	count += 1
	link:FireClient(player, "look", "q" .. count)
	local key, limit = "q" .. count .. player.UserId, os.clock() + 8
	while not answers[key] and os.clock() < limit do task.wait() end
	return answers[key] or {}
end
local function untilTrue(seconds, f)
	local limit = os.clock() + seconds
	repeat if f() then return true end task.wait(0.25) until os.clock() > limit
	return false
end

task.spawn(function()
	untilTrue(60, function() local n = 0 for _ in ready do n += 1 end return n == 2 end)
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.Name < b.Name end)
	local a, b = list[1], list[2]
	check("two players joined", a and b and ready[a] and ready[b])
	-- Several Studio processes start slowly; wait until both clients draw at a normal pace.
	local smooth = untilTrue(70, function()
		local a0, b0 = look(a).frames or 0, look(b).frames or 0
		task.wait(1)
		return (look(a).frames or 0) - a0 > 15 and (look(b).frames or 0) - b0 > 15
	end)
	note("clients up to speed: " .. tostring(smooth))
	-- 1. The shared lobby.
	link:FireClient(a, "walk", "weapons")
	link:FireClient(b, "walk", "upgrades")
	task.wait(7)
	note(`A {look(a).body} | B {look(b).body}`)
	-- The server's positions decide. A background window runs at a few frames a second, and Roblox may then
	-- leave its avatar some studs short on the other screen until it moves again; that gap is printed.
	local pads = { [a] = Places.PADS[3].at, [b] = Places.PADS[6].at }
	local function gap(p, x, z) return (Vector2.new(x, z) - Vector2.new(pads[p].X, pads[p].Z)).Magnitude end
	local function real(p)
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		return if r then gap(p, r.Position.X, r.Position.Z) else 999
	end
	local function shown(p, at)
		local x, _, z = (at or "999,0,999"):match("(-?%d+),(-?%d+),(-?%d+)")
		return gap(p, tonumber(x), tonumber(z))
	end
	local seen, back
	local arrived = untilTrue(30, function()
		seen, back = look(a), look(b)
		return shown(b, seen.otherAt) < 12 and shown(a, back.otherAt) < 12 and (seen.soldiersByOther or 0) > 0 and (back.soldiersByOther or 0) > 0
	end)
	check("both stand on their pads", real(a) < 3 and real(b) < 3, string.format("%.1f and %.1f studs from the middle", real(a), real(b)))
	check("A sees B's avatar and squad", (seen.soldiersByOther or 0) > 0 and seen.tags:find("+", 1, true), `{seen.tags} at {seen.otherAt}, {seen.soldiersByOther} soldiers`)
	check("B sees A's avatar and squad", (back.soldiersByOther or 0) > 0 and back.tags:find("+", 1, true), `{back.tags} at {back.otherAt}, {back.soldiersByOther} soldiers`)
	check("each sees the other where they stand", arrived, string.format("%.1f and %.1f studs off", shown(a, back.otherAt), shown(b, seen.otherAt)))
	if args == "walk" then return Service:EndTest(table.concat(lines, "\n")) end
	workspace:SetAttribute("QADuoStep", "lobby")
	task.wait(1)
	-- 2. Independent stages. The fixture applies to the next request: B's own click.
	require(script.Parent.Fixture)(12, "shotgun", b.UserId)
	link:FireClient(b, "play", { press = { "Close", "Battle" }, pause = 0.6 })
	check("B entered stage 12", untilTrue(12, function() return b:GetAttribute("Fighting") == 12 end), b:GetAttribute("Fighting"))
	link:FireClient(a, "play", { press = { "Close" } })
	task.wait(1)
	local alone = look(a)
	check("A still in the lobby and sees who is fighting", alone.screen == "lobby" and alone.fighting:find("stage 12"), `{alone.screen}: {alone.fighting}`)
	check("B's fight is invisible to A", alone.enemies == 0, alone.enemies)
	link:FireClient(a, "play", { stages = 1, skill = 1 })
	check("A entered stage 1 meanwhile", untilTrue(12, function() return a:GetAttribute("Fighting") == 1 and b:GetAttribute("Fighting") == 12 end))
	workspace:SetAttribute("QADuoStep", "battle")
	check("B, standing still, was defeated", untilTrue(110, function() return b:GetAttribute("Fighting") == 0 end))
	task.wait(3.5)
	local lost, during = look(b), a:GetAttribute("Fighting")
	check("B sees a defeat", lost.head == "DEFEATED", `{lost.head} {lost.sub} coins {lost.coins}`)
	-- In a slow background window A may already have won or lost their own stage by now.
	local mine = look(a)
	check("B's defeat did not end A's fight", during == 1 or mine.head == "VICTORY!" or (mine.head == "DEFEATED" and mine.sub:find("stage 1%.")), `{during} {mine.screen} {mine.head} {mine.sub}`)
	link:FireClient(b, "play", { press = { "Home" } })
	untilTrue(100, function() return a:GetAttribute("Fighting") == 0 end)
	task.wait(4)
	local won = look(a)
	check("A finished on their own result", won.head == "VICTORY!" or won.head == "DEFEATED", `{won.head} {won.sub} coins {won.coins}`)
	check("A's record is A's own", a:GetAttribute("Best") == (if won.head == "VICTORY!" then 1 else 0), a:GetAttribute("Best"))
	check("B's record is unchanged by either result", b:GetAttribute("Best") == 11, b:GetAttribute("Best"))
	link:FireClient(a, "play", { press = { "Home" } })
	task.wait(4)
	local again, other = look(a), look(b)
	check("both are back in the lobby together", again.screen == "lobby" and other.screen == "lobby" and other.soldiersByOther > 0, `{again.screen} {other.screen} {other.tags}`)
	workspace:SetAttribute("QADuoStep", "again")
	-- 3. The ranking.
	untilTrue(150, function() return (look(a).wall or ""):find("#2") ~= nil end)
	task.wait(1)
	local wall = look(a).wall
	check("the wall ranks B above A", wall:find("#1 .*Stage 11") and (a:GetAttribute("Best") == 0 or wall:find("#2 .*Stage 1$")), wall)
	note(`{failed} failed`)
	workspace:SetAttribute("QADuoStep", "done")
	task.wait(6)
	Service:EndTest(table.concat(lines, "\n"))
end)
