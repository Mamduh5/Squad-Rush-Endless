-- Black-box player for a running playtest (Client). It sees only what is drawn and
-- acts only through real mouse and button input, never through game modules.
-- Usage (Client): require(game.ReplicatedStorage.QA.Player)(args)
-- args: { stages = 3, skill = 0.9, buy = true, still = false (never steer), lobby = 0 (return to the lobby after every nth stage),
--   device = "mouse"|"touch"|"keys", press = { "Open_weapons", ... } (only press these buttons, one a second), walk = "weapons" (only walk to that pad) }
-- Progress: workspace attribute QAPlayer.
return function(args)
local UIS = game:GetService("UserInputService")
local virtual = UIS:CreateVirtualInput()
local device = args.device or "mouse" -- mouse, touch or keys
local Run = game:GetService("RunService")
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:WaitForChild("SquadRush")
local play, resultUi, lobbyUi = gui:WaitForChild("Play"), gui:WaitForChild("Result"), gui:WaitForChild("Lobby")
local camera = workspace.CurrentCamera
local token = os.clock()
workspace:SetAttribute("QAToken", token)
local log = {}
local function note(line) table.insert(log, line) workspace:SetAttribute("QAPlayer", table.concat(log, "\n")) end
-- Any script error or game warning is part of the result; a stage can look fine without being fine.
local problems = 0
game:GetService("LogService").MessageOut:Connect(function(text, kind)
	if workspace:GetAttribute("QAToken") == token and (kind == Enum.MessageType.MessageError or text:find("SquadRush", 1, true)) then
		problems += 1
		if problems <= 5 then note("PROBLEM " .. text) end
	end
end)
-- Only one Brute may ever be on the road, the falling one included.
task.spawn(function()
	while workspace:GetAttribute("QAToken") == token do
		local brutes = 0
		for _, p in workspace.Units:GetChildren() do
			if (p.Name == "BruteBody" or p.Name == "DestroyerHull" or p.Name == "AutomatonBody") and p.Position.Y > -60 then brutes += 1 end
		end
		if brutes > 1 then problems += 1 note(`PROBLEM {brutes} bosses on the road`) break end
		task.wait(0.2)
	end
end)
local function visible(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	return true
end
local function button(name)
	for _, d in gui:GetDescendants() do
		if d.Name == name and d:IsA("GuiButton") and visible(d) then return d end
	end
end
local function click(name)
	local b = button(name)
	if not b then note("PROBLEM no button " .. name) return false end
	local p = b.AbsolutePosition + b.AbsoluteSize / 2
	virtual.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	if device == "touch" then
		virtual:SendTouch(9, Enum.UserInputState.Begin, p)
		task.wait(0.06)
		virtual:SendTouch(9, Enum.UserInputState.End, p)
	else
		virtual:SendMousePosition(p)
		task.wait(0.05)
		virtual:SendMouseButton(p, Enum.UserInputType.MouseButton1, true)
		task.wait(0.05)
		virtual:SendMouseButton(p, Enum.UserInputType.MouseButton1, false)
	end
	virtual.ScreenInsets = Enum.ScreenInsets.None
	return true
end
local function number(text)
	text = text:gsub("<[^>]->", ""):gsub(",", "")
	local n, s = text:match("([%d%.]+)([KMBTQ]?)")
	local m = ({ K = 1e3, M = 1e6, B = 1e9, T = 1e12, Q = 1e15 })[s] or 1
	return n and tonumber(n) * m
end
if args.press then
	task.spawn(function()
		for _, name in args.press do click(name) task.wait(args.pause or 1) end
	end)
	return "pressing"
end
if args.walk then
	task.spawn(function()
		local pad = workspace.Lobby.Live[args.walk].Ring.Position
		local ended = os.clock() + 12
		local down = {}
		local function key(code, on)
			if down[code] ~= on then down[code] = on virtual:SendKey(on, code) end
		end
		while os.clock() < ended do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local d = pad - root.Position
			if Vector3.new(d.X, 0, d.Z).Magnitude < 2 or not lobbyUi.Visible then break end
			local v = camera.CFrame:VectorToObjectSpace(d)
			local u = Vector3.new(v.X, 0, v.Z + v.Y * 0).Unit
			key(Enum.KeyCode.D, u.X > 0.35) key(Enum.KeyCode.A, u.X < -0.35)
			key(Enum.KeyCode.S, u.Z > 0.35) key(Enum.KeyCode.W, u.Z < -0.35)
			task.wait()
		end
		for code in down do key(code, false) end
		note("walked to " .. args.walk)
	end)
	return "walking"
end
local units, props, effects = workspace:WaitForChild("Units"), workspace:WaitForChild("Props"), workspace:WaitForChild("Effects")
local countPill = play:WaitForChild("Count")
local countText = countPill:FindFirstChildWhichIsA("TextLabel", true)
-- The avatar runs in front of its squad.
local function squadAt() local m = workspace:FindFirstChild("Leader") return if m and m.PrimaryPart then m.PrimaryPart.Position + Vector3.new(0, 0, 6) else Vector3.zero end

local held, finger = 0, nil
local function hold(direction)
	if direction ~= held then
		if held ~= 0 then virtual:SendKey(false, if held > 0 then Enum.KeyCode.D else Enum.KeyCode.A) end
		if direction ~= 0 then virtual:SendKey(true, if direction > 0 then Enum.KeyCode.D else Enum.KeyCode.A) end
		held = direction
	end
end
-- Steers with the chosen device, judging distance from what is on screen.
local function steerTo(x)
	local squad = squadAt()
	local size = camera.ViewportSize
	if device == "keys" then
		local d = x - squad.X
		hold(if d > 0.7 then 1 elseif d < -0.7 then -1 else 0)
		return
	end
	local eye = camera.CFrame.Position.X
	local follow = 0.5
	if device == "mouse" then
		local p = camera:WorldToViewportPoint(Vector3.new(x + (eye - follow * x), 1, squad.Z))
		virtual:SendMousePosition(Vector2.new(p.X, size.Y * 0.6))
		return
	end
	local a = camera:WorldToViewportPoint(Vector3.new(squad.X, 1, squad.Z)).X
	local b = camera:WorldToViewportPoint(Vector3.new(x, 1, squad.Z)).X
	local drag = math.clamp((b - a) * 0.5, -90, 90)
	if not finger then
		finger = Vector2.new(size.X / 2, size.Y * 0.75)
		virtual:SendTouch(1, Enum.UserInputState.Begin, finger)
		return
	end
	local to = finger + Vector2.new(drag, 0)
	if to.X < 60 or to.X > size.X - 60 then -- lift and grab again, like a thumb
		virtual:SendTouch(1, Enum.UserInputState.End, finger)
		finger = nil
	else
		finger = to
		virtual:SendTouch(1, Enum.UserInputState.Change, finger)
	end
end
local function letGo()
	hold(0)
	if finger then virtual:SendTouch(1, Enum.UserInputState.End, finger) finger = nil end
end

local function decide(state)
	local squad = squadAt()
	local z, x = squad.Z - 4, squad.X
	local goal, near = x, 80
	-- A painted danger zone comes before everything else.
	local zones = {}
	for _, d in effects:GetChildren() do
		if d.Name == "Danger" and d.Position.Y > 0 then table.insert(zones, d) end
	end
	if #zones == 0 then
		state.dodge = nil
	else
		if state.dodge == nil then state.dodge = math.random() < (args.skill or 0.9) state.seen = os.clock() end
		if state.dodge and os.clock() - state.seen > 0.25 then
			-- What lands first is avoided first; later places count where there is still a choice.
			local function due(d) return if d:GetAttribute("Seconds") then d:GetAttribute("Since") + d:GetAttribute("Seconds") else 0 end
			table.sort(zones, function(a, b) return due(a) < due(b) end)
			local best, score = x, -math.huge
			for try = -7, 7, 0.5 do
				local value = -math.abs(try - x) * 0.1
				for i, d in zones do
					if math.abs(try - d.Position.X) >= math.max(d.Size.X, if d.Shape == Enum.PartType.Cylinder then d.Size.Y else 0) / 2 + 2.4 then value += 100 / 3 ^ (i - 1) end
				end
				if value > score then best, score = try, value end
			end
			return best
		end
	end
	for _, u in units:GetChildren() do
		if (u.Name:find("Body$") and u.Name ~= "SoldierBody") and u.Position.Y > 0.5 and u.Position.Y < 9 then
			local d = z - u.Position.Z
			if d > 0 and d < near then goal, near = u.Position.X, d end
		end
	end
	local solid = {}
	-- A divider ahead: compare what stands on both sides, then stay with the choice.
	for _, m in props:GetChildren() do
		local fork = m.Name:find("^Divider") and m:FindFirstChild("Fork")
		if fork and z - fork.Position.Z < 40 and z - fork.Position.Z > -62 then
			if state.fork ~= m and z - fork.Position.Z < 34 then
				state.fork = m
				local army = number(countText.Text) or 1
				local score = { [-1] = 0, [1] = 0 }
				for _, u in units:GetChildren() do
					if u.Name:find("Body$") and u.Name ~= "SoldierBody" and u.Position.Y > 0.5 and z - u.Position.Z > 20 and z - u.Position.Z < 125 then
						score[u.Position.X < 0 and -1 or 1] -= army * (if u.Name == "HeavyBody" then 0.12 else 0.035)
					end
				end
				for _, c in props:GetChildren() do
					local d = z - c:GetPivot().Position.Z
					if c.Name:find("^Crate") and d > 0 and d < 110 then
						local t = c:FindFirstChildWhichIsA("TextLabel", true).Text
						score[c.PrimaryPart.Position.X < 0 and -1 or 1] += if t:find("POWER") then army * 0.25 elseif t:find("COIN") then army * 0.2 else number(t)
					end
				end
				state.side = if math.random() > (args.skill or 0.9) then (if math.random() < 0.5 then -1 else 1) elseif score[-1] > score[1] then -1 else 1
			end
			state.lane = state.fork == m and state.side or nil
		end
		if m == state.fork and fork and z - fork.Position.Z <= -62 then state.lane = nil end
	end
	for _, m in props:GetChildren() do
		if not m:IsA("Model") then continue end
		local box, size = m:GetBoundingBox()
		if m.Name:find("^Row") then
			local d = z - m:GetChildren()[1].Position.Z
			if d > 0 and d < 34 then
				if state.row ~= m then
					state.row = m
					local army, best = number(countText.Text), -1
					local panes = {}
					for _, p in m:GetChildren() do
						local t = p:FindFirstChildWhichIsA("TextLabel", true)
						if t then
							local v = number(t.Text)
							local r = if t.Text:find("×") then army * v elseif t.Text:find("÷") then army / v elseif t.Text:find("−") then army - v else army + v
							table.insert(panes, p)
							if r > best then best, state.pane = r, p end
						end
					end
					if math.random() > (args.skill or 0.9) then state.pane = panes[math.random(#panes)] end
				end
				local half = state.pane.Size.X / 2 - 1.2
				goal = math.clamp(goal, state.pane.Position.X - half, state.pane.Position.X + half)
			end
		elseif m.Name:find("^Wall") then
			local d = z - box.Position.Z
			local bar = m:FindFirstChildWhichIsA("BillboardGui", true).Size.X.Scale
			if d > 4 and d < 60 and near > 30 and (not state.bar or bar < state.bar or state.wall == m) then goal, state.bar, state.wall = m:GetPivot().Position.X, bar, m end
			if d < 4 then state.bar = nil end
		elseif m.Name:find("^Train") then
			table.insert(solid, { m.Rail.Position.X, 3.4 })
		elseif m.Name:find("^Crate") then
			local d = z - box.Position.Z
			if d > 10 and d < 72 and near > 34 and not state.rowClose then goal = box.Position.X near = 34 end
			if d > -1 and d < 9 then table.insert(solid, { box.Position.X, 2.4 }) end
		elseif m.Name:find("^Barricade") then
			local d = z - box.Position.Z
			if d > -2 and d < 24 then table.insert(solid, { box.Position.X, size.X / 2 }) end
		end
	end
	local n = number(countText.Text) or 1
	local width = ((if n <= 2 then n elseif n <= 6 then 3 elseif n <= 12 then 4 elseif n <= 20 then 5 else 6) - 1) / 2 * 1.75 + 0.8
	if state.lane then goal = state.lane * math.clamp(goal * state.lane, 4.4, 8) end
	for _, s in solid do
		local clear = s[2] + width * 0.8 + 0.8
		if math.abs(goal - s[1]) < clear then
			local l, r = s[1] - clear, s[1] + clear
			goal = if l >= -9 and (r > 9 or math.abs(x - l) < math.abs(x - r)) then l else r
		end
	end
	return if state.lane then state.lane * math.clamp(goal * state.lane, 4.3, 8.4) else goal
end

local function stageOf(name)
	return number(button(name).Face.Text:gsub("[%a:\n]", ""):gsub('<[^>]->', ""))
end
local function shop()
	-- After a stage: buy the cheapest affordable thing on the result sheet.
	for _ = 1, 12 do
		local coins = number(gui.Wallet.Coins:FindFirstChildWhichIsA("TextLabel").Text) or 0
		local best, cost = nil, coins + 1
		for _, kind in { "Quick_gun", "Quick_damage", "Quick_army" } do
			local price = number(button(kind).Face.Text)
			if price and price < cost then best, cost = kind, price end
			if kind == "Quick_gun" and best then break end
		end
		if not best then break end
		click(best)
		task.wait(0.5)
	end
end

task.spawn(function()
	for i = 1, args.stages or 3 do
		local from = if lobbyUi.Visible then "Battle" else "Next"
		if from == "Next" and args.buy ~= false then shop() end
		local label = button(from).Face.Text:gsub("<[^>]->", ""):gsub("\n", " ")
		click(from)
		local waited = os.clock()
		while not play.Visible and os.clock() - waited < 8 do task.wait() end
		if not play.Visible then note("PROBLEM start button did not respond: " .. label) return end
		local t0 = os.clock()
		local state, next, peak, frames, worst, hitches = {}, 0, 0, 0, 0, {}
		workspace:SetAttribute("QAStage", label)
		while play.Visible and workspace:GetAttribute("QAToken") == token do
			local dt = Run.RenderStepped:Wait()
			frames += 1
			worst = math.max(worst, dt)
			if os.clock() - t0 > 200 then note("PROBLEM stage never ended: " .. label) return end
			if dt > 0.1 then table.insert(hitches, string.format("%.1fs:%dms", os.clock() - t0, dt * 1000)) end
			peak = math.max(peak, number(countText.Text) or 0)
			if not args.still and os.clock() > next and countPill.Visible then
				next = os.clock() + 0.1
				steerTo(decide(state))
			end
		end
		if workspace:GetAttribute("QAToken") ~= token then return end
		letGo()
		local seconds = os.clock() - t0
		task.wait(1.6)
		note(string.format("%s | %s | %s | %.0fs peak %d | %.0f fps worst %.0fms | %d parts %.0f MB %s", label, resultUi.Head.Text, resultUi.Sub.Text:gsub("<[^>]->", ""), seconds, peak, frames / seconds, worst * 1000, #workspace:GetDescendants(), game:GetService("Stats"):GetTotalMemoryUsageMb(), table.concat(hitches, " ")))
		task.wait(args.pause or 0.6)
		if args.lobby and args.lobby > 0 and i % args.lobby == 0 then
			click("Home")
			task.wait(2)
			if not lobbyUi.Visible then note("PROBLEM did not return to the lobby") return end
		end
	end
	note(`done, {problems} problems`)
end)
return "started"
end
