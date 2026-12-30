--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Board = require(script.Parent.Board)
local Places = require(Shared.Places)
local Profiles = require(script.Parent.Profiles)
local Purchases = require(script.Parent.Purchases)
local Rules = require(Shared.Rules)
local Session = require(script.Parent.Session)
local Stage = require(Shared.Stage)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local request = Instance.new("RemoteFunction")
request.Name, request.Parent = "Request", remotes
local steer = Instance.new("RemoteEvent")
steer.Name, steer.Parent = "Steer", remotes
local result = Instance.new("RemoteEvent")
result.Name, result.Parent = "Result", remotes
local update = Instance.new("RemoteEvent") -- a profile changed without the client asking
update.Name, update.Parent = "Update", remotes
remotes.Parent = ReplicatedStorage

local profiles = Profiles.new(Profiles.defaultBackend())
local board = Board.new()
local sessions: { [Player]: any } = {}
local budgets: { [Player]: { left: number, at: number } } = {}

------------------------------------------------------------------------ avatars
-- What everyone may see about a player: progress and gear, never currency.
local function publish(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	local p = session.entry.profile
	player:SetAttribute("Best", p.best)
	player:SetAttribute("Weapon", p.weapon)
	player:SetAttribute("Army", Rules.startingArmy(p))
	player:SetAttribute("Tank", p.tank)
	player:SetAttribute("Fighting", if session.run then session.run.stage else 0)
	local stats = player:FindFirstChild("leaderstats")
	local stage = stats and stats:FindFirstChild("Stage") :: IntValue?
	if stage then
		stage.Value = p.best
	end
end

-- While a player fights on their own client, their avatar waits out of the way.
local function park(player: Player, away: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if character and root then
		root.Anchored = away
		character:PivotTo(if away then Places.PARK else Places.RETURN)
	end
end

local function spawned(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local session = sessions[player]
	if root and session and (session.run or session.away) then
		task.wait() -- after Roblox has placed the character
		park(player, true)
	end
end

----------------------------------------------------------------------- sessions
local function keep(player: Player, session: any)
	local entry = session.entry
	local savable = entry.savable
	local saved = profiles:save(entry)
	if savable and not entry.savable and sessions[player] == session then
		update:FireClient(player, session:view()) -- another server saved since: say so at once
	end
	-- Only progress that is safely saved may appear on the leaderboard.
	if saved and entry.savable and not entry.dirty and sessions[player] == session then
		board:submit(player.UserId, entry.profile.best)
	end
end

local function join(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local best = Instance.new("IntValue")
	best.Name = "Stage"
	best.Parent = stats
	stats.Parent = player
	player.CharacterAdded:Connect(function(character)
		spawned(player, character)
	end)

	-- After a quick rejoin the last session may still be saving here. Loading before it is
	-- done would read old progress and could not be saved later.
	local deadline = os.clock() + 20
	while profiles.entries["User_" .. player.UserId] and os.clock() < deadline do
		task.wait(0.1)
	end
	local entry = profiles:load(player.UserId)
	if player.Parent ~= Players then
		profiles.entries[entry.key] = nil
		return
	end
	local session = Session.new(entry)
	session.onResult = function(outcome)
		result:FireClient(player, outcome)
		publish(player)
		task.spawn(function()
			keep(player, session)
			Stage.validate(entry.profile.stage) -- have the next stage ready
		end)
	end
	sessions[player] = session
	board.known[player.UserId] = player.DisplayName
	publish(player)
	if entry.savable then
		board:submit(player.UserId, entry.profile.best) -- brings V0.1 players onto the board
	end
	Stage.validate(entry.profile.stage)
end

local function leave(player: Player)
	local session = sessions[player]
	if session then
		session.onResult = nil
		session:abandon()
		keep(player, session)
		sessions[player], budgets[player] = nil, nil
		profiles:release(session.entry)
		board:forget(player.UserId)
	end
end

local function allowed(player: Player): boolean
	local now = os.clock()
	local b = budgets[player] or { left = 12, at = now }
	b.left = math.min(12, b.left + (now - b.at) * 6)
	b.at = now
	budgets[player] = b
	if b.left < 1 then
		return false
	end
	b.left -= 1
	return true
end

request.OnServerInvoke = function(player, action, argument)
	local deadline = os.clock() + 25
	while not sessions[player] do
		if player.Parent ~= Players or os.clock() > deadline then
			return nil
		end
		task.wait(0.1)
	end
	local session = sessions[player]
	if not allowed(player) then
		return { profile = session:view() }
	end
	if action == "board" then
		return { ok = true, state = board.state, list = board.list }
	end
	local ok, run = true, nil
	if action == "start" then
		run = session:start()
		ok = run ~= nil
		if ok then
			session.away = true
			park(player, true)
		end
	elseif action == "buy" then
		ok = session.run == nil and session:buy(argument)
		if ok and (argument == "army" or argument == "damage") then
			if not session.soon then -- several levels in a row are one save
				session.soon = true
				task.delay(3, function()
					session.soon = false
					if sessions[player] == session then
						keep(player, session)
					end
				end)
			end
		elseif ok then
			task.spawn(keep, player, session) -- a weapon or the tank was saved up for: keep it at once
		end
	elseif action == "boost" then
		ok = session.run == nil and session:buyBoost(argument)
		if ok then
			task.spawn(keep, player, session) -- spent gems are saved at once
		end
	elseif action == "select" then
		ok = session.run == nil and session:select(argument)
	elseif action == "retreat" then
		session:abandon()
	elseif action == "lobby" then
		session:abandon()
		if session.away then
			session.away = false
			park(player, false)
		end
	elseif action ~= "load" then
		ok = false
	end
	publish(player)
	return { ok = ok, run = run, profile = session:view() }
end

steer.OnServerEvent:Connect(function(player, id, steering)
	local session = sessions[player]
	if session then
		session:steer(id, steering)
	end
end)

MarketplaceService.ProcessReceipt = Purchases.handler(profiles, function(userId)
	-- Roblox repeats an open receipt when the player joins, while the profile is still loading.
	local player = Players:GetPlayerByUserId(userId)
	local deadline = os.clock() + 40
	while player and player.Parent == Players and not sessions[player] and os.clock() < deadline do
		task.wait(0.1)
	end
	local session = player and sessions[player]
	return session and session.entry
end, function(entry, product)
	local player = Players:GetPlayerByUserId(entry.userId)
	if player and sessions[player] then
		update:FireClient(player, sessions[player]:view(), { currency = product.currency, amount = product.amount })
	end
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

----------------------------------------------------------------------- upkeep
task.spawn(function()
	while true do
		task.wait(60)
		for player, session in sessions do
			task.spawn(keep, player, session)
		end
	end
end)
task.spawn(function()
	while true do
		board:refresh()
		remotes:SetAttribute("Board", board.version) -- clients fetch the list when this changes
		for _ = 1, 3 do
			task.wait(Board.REFRESH / 3)
			board:flush()
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for player in table.clone(sessions) do
		pending += 1
		task.spawn(function()
			leave(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait()
	end
end)
