-- Black-box player for a running playtest (Client). It sees only what is drawn and
-- acts only through real mouse and button input, never through game modules.
-- Usage (Client): require(game.ReplicatedStorage.QA.Player)(args)
-- args: { stages = 3, skill = 0.9, save = 4 (stop upgrading from that stage until every weapon is unlocked), device = "mouse"|"touch"|"keys" }. Progress: workspace attribute QAPlayer.
return function(args)
local UIS = game:GetService("UserInputService")
local virtual = UIS:CreateVirtualInput()
local device = args.device or "mouse" -- mouse, touch or keys
local Run = game:GetService("RunService")
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:WaitForChild("SquadRush")
local play, base = gui:WaitForChild("Play"), gui:WaitForChild("Base")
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
local function find(root, text)
	for _, d in root:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text:find(text) then return d end
	end
end
local function click(o)
	local b = o
	while not b:IsA("GuiButton") do b = b.Parent end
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
end
local function number(text)
	text = text:gsub("<[^>]->", ""):gsub(",", "")
	local n, s = text:match("([%d%.]+)([KMBTQ]?)")
	local m = ({ K = 1e3, M = 1e6, B = 1e9, T = 1e12, Q = 1e15 })[s] or 1
	return n and tonumber(n) * m
end
local units, props = workspace:WaitForChild("Units"), workspace:WaitForChild("Props")
local countGui
for _, g in player.PlayerGui:GetChildren() do if g:IsA("BillboardGui") then countGui = g end end
local countText = countGui:FindFirstChildWhichIsA("TextLabel", true)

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
	local squad = countGui.Adornee.Position
	local size = camera.ViewportSize
	if device == "keys" then
		local d = x - squad.X
		hold(if d > 0.7 then 1 elseif d < -0.7 then -1 else 0)
		return
	end
	local eye = camera.CFrame.Position.X
	local follow = 0.42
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
	local squad = countGui.Adornee.Position
	local z, x = squad.Z, squad.X
	local goal, near = x, 80
	for _, u in units:GetChildren() do
		if (u.Name == "EnemyBody" or u.Name == "BossBody") and u.Position.Y > 0.5 and u.Position.Y < 9 then
			local d = z - u.Position.Z
			if d > 0 and d < near then goal, near = u.Position.X, d end
		end
	end
	local solid = {}
	for _, m in props:GetChildren() do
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
		elseif m.Name:find("^Crate") then
			local d = z - box.Position.Z
			if d > 10 and d < 72 and near > 34 and not state.rowClose then goal = box.Position.X near = 34 end
			if d > -1 and d < 9 then table.insert(solid, { box.Position.X, 2.4 }) end
		elseif m.Name:find("^Barricade") then
			local d = z - box.Position.Z
			if d > -2 and d < 24 then table.insert(solid, { box.Position.X, size.X / 2 }) end
		end
	end
	local width = 0.55 + 0.6 * math.sqrt(math.min(45, number(countText.Text) or 1))
	for _, s in solid do
		local clear = s[2] + width * 0.8 + 0.8
		if math.abs(goal - s[1]) < clear then
			local l, r = s[1] - clear, s[1] + clear
			goal = if l >= -9 and (r > 9 or math.abs(x - l) < math.abs(x - r)) then l else r
		end
	end
	return goal
end

task.spawn(function()
	for i = 1, args.stages or 3 do
		if args.buy ~= false then
			local want = find(base, "Unlock: ")
			local at = number(find(base, "STAGE").Text:gsub("%a", ""))
			for _ = 1, if args.save and want and at >= args.save then 0 else 12 do
				local coins = number(find(base, "coins$").Text) or 0
				local best, cost = nil, coins + 1
				for _, title in { "Starting squad", "^Damage$" } do
					local card = find(base, title).Parent
					local price
					for _, t in card:GetChildren() do if t:IsA("TextLabel") and t.BackgroundTransparency == 0 then price = number(t.Text) end end
					if price < cost then best, cost = card, price end
				end
				if not best then break end
				click(best)
				task.wait(0.45)
			end
			local unlock, least = nil, math.huge
			for _, d in base:GetDescendants() do
				local price = d:IsA("TextLabel") and d.Text:match("Unlock: (.+)")
				if price and number(price) < least then unlock, least = d, number(price) end
			end
			if unlock and number(find(base, "coins$").Text) >= least then click(unlock) task.wait(0.5) end
		end
		local start = find(base, "STAGE")
		local label, t0 = start.Text, os.clock()
		click(start)
		local waited = os.clock()
		while not play.Visible and os.clock() - waited < 8 do task.wait() end
		if not play.Visible then note("start button did not respond: " .. label) return end
		local state, next, peak, frames, worst, hitches = {}, 0, 0, 0, 0, {}
		workspace:SetAttribute("QAStage", label)
		while play.Visible and workspace:GetAttribute("QAToken") == token do
			local dt = Run.RenderStepped:Wait()
			frames += 1
			worst = math.max(worst, dt)
			if os.clock() - t0 > 200 then note("PROBLEM stage never ended: " .. label) return end
			if dt > 0.15 then table.insert(hitches, string.format("%.1fs:%dms", os.clock() - t0, dt * 1000)) end
			peak = math.max(peak, number(countText.Text) or 0)
			if os.clock() > next and countGui.Enabled then
				next = os.clock() + 0.12
				steerTo(decide(state))
			end
		end
		if workspace:GetAttribute("QAToken") ~= token then return end
		letGo()
		task.wait(0.2)
		local seconds = os.clock() - t0
		local head = find(base, "VICTORY") or find(base, "DEFEATED") or find(base, "SQUAD")
		local sub
		for _, d in base:GetChildren() do if d:IsA("TextLabel") and d.RichText then sub = d.Text:gsub("<[^>]->", "") end end
		note(string.format("%s | %s | %s | %.0fs peak %d | %.0f fps worst %.0fms | %d parts %.0f MB %s", label, head.Text, (sub or ""):gsub("\n", " "), seconds, peak, frames / seconds, worst * 1000, #workspace:GetDescendants(), game:GetService("Stats"):GetTotalMemoryUsageMb(), table.concat(hitches, " ")))
		task.wait(args.pause or 0.6)
	end
	note(`done, {problems} problems`)
end)
return "started"
end
