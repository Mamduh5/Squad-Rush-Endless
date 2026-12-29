--!strict
-- The global Top 100 by highest completed stage. Only the server writes, only from saved
-- profiles, and a score can only rise. Studio uses a private in-memory board.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Board = {}
Board.__index = Board
Board.STORE = "SquadRushBestStage"
Board.SIZE = 100
Board.REFRESH = 90 -- seconds between reads, once per server

function Board.memoryStore(): any
	local data: { [string]: number } = {}
	return {
		data = data,
		raise = function(_, id: number, value: number)
			data[tostring(id)] = math.max(data[tostring(id)] or 0, value)
		end,
		top = function(_, count: number)
			local list = {}
			for key, value in data do
				table.insert(list, { key = key, value = value })
			end
			table.sort(list, function(a, b)
				return if a.value == b.value then a.key < b.key else a.value > b.value
			end)
			return table.move(list, 1, math.min(count, #list), 1, {})
		end,
	}
end

function Board.liveStore(): any
	local store: OrderedDataStore
	local function get(): OrderedDataStore
		store = store or DataStoreService:GetOrderedDataStore(Board.STORE)
		return store
	end
	return {
		raise = function(_, id: number, value: number)
			get():UpdateAsync(tostring(id), function(old)
				-- Returning nil cancels the write, so an outdated server cannot lower a score.
				return if type(old) == "number" and old >= value then nil else value
			end)
		end,
		top = function(_, count: number)
			return get():GetSortedAsync(false, count):GetCurrentPage()
		end,
	}
end

function Board.new(store: any?, names: ((ids: { number }) -> { [number]: string })?)
	return setmetatable({
		store = store or if RunService:IsStudio() then Board.memoryStore() else Board.liveStore(),
		names = names, known = {} :: { [number]: string }, sent = {} :: { [number]: number },
		waiting = {} :: { [number]: number }, list = {} :: { any }, state = "loading", version = 0,
	}, Board)
end

-- Queue a score. Repeats and lower values cost nothing.
function Board.submit(self: any, userId: number, best: number)
	if userId > 0 or RunService:IsStudio() then
		if best >= 1 and best > (self.sent[userId] or 0) then
			self.waiting[userId] = math.max(best, self.waiting[userId] or 0)
		end
	end
end

function Board.flush(self: any, only: number?)
	for userId, best in table.clone(self.waiting) do
		if not only or only == userId then
			self.waiting[userId] = nil
			local ok, problem = pcall(function()
				self.store:raise(userId, best)
			end)
			if ok then
				self.sent[userId] = math.max(best, self.sent[userId] or 0)
			else
				self.waiting[userId] = math.max(best, self.waiting[userId] or 0) -- try again later
				warn(`[SquadRush] Leaderboard write failed: {problem}`)
			end
		end
	end
end

function Board.forget(self: any, userId: number)
	self:flush(userId)
	self.sent[userId], self.waiting[userId] = nil, nil
end

local function lookUp(ids: { number }): { [number]: string }
	local out = {}
	for _, info in UserService:GetUserInfosByUserIdsAsync(ids) do
		out[info.Id] = info.DisplayName
	end
	return out
end

function Board.refresh(self: any): boolean
	local ok, page = pcall(function()
		return self.store:top(Board.SIZE)
	end)
	if not ok then
		-- Keep showing the last good list.
		self.state = if #self.list > 0 then "old" else "down"
		self.version += 1
		return false
	end
	local list, missing = {}, {}
	for _, row in page do
		local id = tonumber(row.key)
		if id and type(row.value) == "number" and row.value >= 1 then
			table.insert(list, { id = id, stage = row.value })
			if not self.known[id] then
				table.insert(missing, id)
			end
		end
	end
	if #missing > 0 then
		local named, found = pcall(self.names or lookUp, missing)
		if named then
			for id, name in found do
				self.known[id] = name
			end
		end
	end
	for _, row in list do
		row.name = self.known[row.id] or "Player"
	end
	self.list, self.state = list, "ready"
	self.version += 1
	return true
end

return Board
