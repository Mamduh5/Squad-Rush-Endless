-- Client half of the two-player test; see ServerScriptService/QA/DuoHost. Does nothing otherwise.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not game:GetService("RunService"):IsStudio() then return end
local link = ReplicatedStorage:WaitForChild("QALink", 20)
if not link then return end
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:WaitForChild("SquadRush")

local frames = 0
game:GetService("RunService").RenderStepped:Connect(function() frames += 1 end)
-- Why an avatar is or is not moving, for the test log.
local function body()
	local c = player.Character
	local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
	return h and r and `at {math.floor(r.Position.X)},{math.floor(r.Position.Z)} anchored {r.Anchored} speed {h.WalkSpeed} state {h:GetState().Name} direction {h.MoveDirection.Magnitude > 0} frames {frames}` or "no character"
end
-- What this player can actually see right now.
local function look()
	local other
	for _, p in game.Players:GetPlayers() do if p ~= player then other = p end end
	local root = other and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
	local soldiers, enemies = 0, 0
	for _, u in workspace.Units:GetChildren() do
		if u.Name == "SoldierBody" and u.Position.Y > -10 and root and (u.Position - root.Position).Magnitude < 16 then soldiers += 1 end
		if (u.Name == "GruntBody" or u.Name == "RunnerBody" or u.Name == "HeavyBody") and u.Position.Y > -10 then enemies += 1 end
	end
	local tags = {}
	for _, t in player.PlayerGui:GetChildren() do if t.Name == "Tag" and t.Enabled then table.insert(tags, (t.TextLabel.Text)) end end
	local rows = {}
	for _, r in player.PlayerGui.Wall.Frame:GetChildren() do
		if r:IsA("Frame") and r.Visible then local line = {} for _, t in r:GetChildren() do if t:IsA("TextLabel") then table.insert(line, t.Text) end end table.insert(rows, table.concat(line, " ")) end
	end
	return {
		screen = if gui.Play.Visible then "battle" elseif gui.Result.Visible then "result" elseif gui.Lobby.Visible then "lobby" else "none",
		otherAt = root and `{math.floor(root.Position.X)},{math.floor(root.Position.Y)},{math.floor(root.Position.Z)}`, soldiersByOther = soldiers, enemies = enemies,
		tags = table.concat(tags, "+"), fighting = player.PlayerGui.Fighting.TextLabel.Text:gsub("\n", " "), coins = gui.Wallet.Coins:FindFirstChildWhichIsA("TextLabel").Text,
		head = gui.Result.Head.Text, sub = gui.Result.Sub.Text:gsub("<[^>]->", ""), wall = table.concat(rows, " / "),
		body = body(), frames = frames,
		play = workspace:GetAttribute("QAPlayer"),
	}
end
link.OnClientEvent:Connect(function(what, args)
	if what == "play" then
		workspace:SetAttribute("QAPlayer", nil)
		require(ReplicatedStorage:WaitForChild("QA").Player)(args)
	elseif what == "walk" then -- unfocused windows ignore held keys
		player.Character.Humanoid:MoveTo(workspace.Lobby.Live[args].Ring.Position)
	elseif what == "look" then
		link:FireServer(args, look())
	end
end)
link:FireServer("ready")
