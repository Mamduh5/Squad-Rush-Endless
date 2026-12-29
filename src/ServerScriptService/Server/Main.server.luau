--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Profiles = require(script.Parent.Profiles)
local Session = require(script.Parent.Session)
local Stage = require(ReplicatedStorage.Shared.Stage)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local request = Instance.new("RemoteFunction")
request.Name, request.Parent = "Request", remotes
local steer = Instance.new("RemoteEvent")
steer.Name, steer.Parent = "Steer", remotes
local result = Instance.new("RemoteEvent")
result.Name, result.Parent = "Result", remotes
remotes.Parent = ReplicatedStorage

local profiles = Profiles.new(Profiles.defaultBackend())
local sessions: { [Player]: any } = {}
local budgets: { [Player]: { left: number, at: number } } = {}

local function join(player: Player)
	local entry = profiles:load(player.UserId)
	if player.Parent ~= Players then
		profiles.entries[entry.key] = nil
		return
	end
	local session = Session.new(entry)
	session.onResult = function(outcome)
		result:FireClient(player, outcome)
		task.spawn(function()
			profiles:save(entry)
			Stage.validate(entry.profile.stage) -- have the next stage ready
		end)
	end
	sessions[player] = session
	Stage.validate(entry.profile.stage)
end

local function leave(player: Player)
	local session = sessions[player]
	sessions[player], budgets[player] = nil, nil
	if session then
		session.onResult = nil
		session:abandon()
		profiles:release(session.entry)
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
	local ok, run = true, nil
	if action == "start" then
		run = session:start()
		ok = run ~= nil
	elseif action == "buy" then
		ok = session.run == nil and session:buy(argument)
	elseif action == "select" then
		ok = session.run == nil and session:select(argument)
	elseif action == "retreat" then
		session:abandon()
	elseif action ~= "load" then
		ok = false
	end
	return { ok = ok, run = run, profile = session:view() }
end

steer.OnServerEvent:Connect(function(player, id, steering)
	local session = sessions[player]
	if session then
		session:steer(id, steering)
	end
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function()
	while true do
		task.wait(60)
		for _, session in sessions do
			task.spawn(function()
				profiles:save(session.entry)
			end)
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
