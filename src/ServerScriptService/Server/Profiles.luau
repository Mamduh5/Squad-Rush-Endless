--!strict
-- Versioned player saves. A profile that failed to load is never written back.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local Stage = require(game.ReplicatedStorage.Shared.Stage)

local Profiles = {}
Profiles.__index = Profiles
-- 1: V0.1. 2: adds gems, boosts and receipts. 3: adds the tank and two weapons.
-- Everything from an older record is kept as it was.
Profiles.SCHEMA = 3

function Profiles.default(): any
	return {
		v = Profiles.SCHEMA, rev = 0, stage = 1, best = 0, coins = 0, army = 0, damage = 0,
		weapons = { rifle = true }, weapon = "rifle", gen = Stage.VERSION,
		gems = 0, boosts = {}, receipts = {}, tank = false,
	}
end

local function whole(value: any, low: number, high: number): number?
	if type(value) ~= "number" or value ~= value or value < low or value > high then
		return nil
	end
	return math.floor(value)
end

-- Returns a clean profile, or nil when the stored value cannot be trusted.
function Profiles.sanitize(raw: any): any
	if type(raw) ~= "table" or type(raw.v) ~= "number" or raw.v > Profiles.SCHEMA then
		return nil
	end
	local p = Profiles.default()
	p.stage = whole(raw.stage, 1, Rules.MAX_STAGE)
	p.best = whole(raw.best, 0, Rules.MAX_STAGE)
	p.coins = whole(raw.coins, 0, 2 ^ 53)
	p.army = whole(raw.army, 0, 400)
	p.damage = whole(raw.damage, 0, 2 ^ 53)
	p.rev = whole(raw.rev, 0, 2 ^ 53)
	if not (p.stage and p.best and p.coins and p.army and p.damage and p.rev) then
		return nil
	end
	if type(raw.weapons) == "table" then
		for name in Rules.WEAPONS do
			p.weapons[name] = raw.weapons[name] == true or name == "rifle" or nil
		end
	end
	if p.weapons[raw.weapon] then
		p.weapon = raw.weapon
	end
	p.tank = raw.v >= 3 and raw.tank == true
	if raw.v >= 2 then
		p.gems = whole(raw.gems, 0, 2 ^ 53)
		if not p.gems or type(raw.boosts) ~= "table" or type(raw.receipts) ~= "table" then
			return nil -- paid goods are never guessed at
		end
		for name in Rules.BOOSTS do
			local level = whole(raw.boosts[name] or 0, 0, #Rules.BOOST_PRICES)
			if not level then
				return nil
			end
			p.boosts[name] = if level > 0 then level else nil
		end
		for _, id in raw.receipts do
			table.insert(p.receipts, tostring(id))
		end
	end
	-- Nothing is saved in the middle of a stage, so a new generator can simply take over.
	p.gen = Stage.VERSION
	return p
end

-- backend needs GetAsync(key) and UpdateAsync(key, transform). Tests inject their own.
function Profiles.new(backend: any)
	return setmetatable({ backend = backend, entries = {} :: { [string]: any } }, Profiles)
end

function Profiles.memoryBackend(): any
	local data = {}
	local Http = game:GetService("HttpService")
	return {
		data = data,
		GetAsync = function(_, key)
			return if data[key] then Http:JSONDecode(data[key]) else nil
		end,
		UpdateAsync = function(_, key, transform)
			local new = transform(if data[key] then Http:JSONDecode(data[key]) else nil)
			if new ~= nil then
				data[key] = Http:JSONEncode(new)
			end
			return new
		end,
	}
end

-- Studio sessions never touch live player data.
function Profiles.defaultBackend(): any
	if RunService:IsStudio() then
		return Profiles.memoryBackend()
	end
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore("SquadRush")
	end)
	return if ok then store else { GetAsync = function() error("store unavailable") end }
end

local function attempt(tries: number, wait: number, action: () -> any): (boolean, any)
	local ok, result
	for i = 1, tries do
		ok, result = pcall(action)
		if ok then
			break
		end
		if i < tries then
			task.wait(wait * i)
		end
	end
	return ok, result
end

-- entry.savable is false when loading failed; the player can still play that session.
function Profiles.load(self: any, userId: number, wait: number?): any
	local key = "User_" .. userId
	local ok, raw = attempt(4, wait or 1.5, function()
		return self.backend:GetAsync(key)
	end)
	local profile = if ok and raw ~= nil then Profiles.sanitize(raw) else nil
	local entry = {
		key = key, userId = userId, dirty = false, busy = false,
		savable = ok and (raw == nil or profile ~= nil),
		profile = profile or Profiles.default(),
	}
	if not entry.savable then
		warn(`[SquadRush] Profile {key} did not load; this session will not be saved. {if ok then "Unreadable data" else raw}`)
	end
	self.entries[key] = entry
	return entry
end

-- A newer revision in the store means another server saved since we loaded. Then this
-- copy is stale: stop saving instead of overwriting.
function Profiles.save(self: any, entry: any, wait: number?): boolean
	if not entry.savable or not entry.dirty then
		return entry.savable
	end
	while entry.busy do
		task.wait()
	end
	if not entry.dirty or not entry.savable then
		return entry.savable
	end
	entry.busy = true
	entry.dirty = false
	local conflict = false
	local snapshot = table.clone(entry.profile)
	snapshot.weapons, snapshot.boosts = table.clone(snapshot.weapons), table.clone(snapshot.boosts)
	snapshot.receipts = table.clone(snapshot.receipts)
	local expected = snapshot.rev
	snapshot.rev += 1
	local ok = attempt(3, wait or 2, function()
		conflict = false
		return self.backend:UpdateAsync(entry.key, function(old: any)
			local rev = if type(old) == "table" and type(old.rev) == "number" then old.rev else 0
			-- rev == snapshot.rev happens when a retry follows a write that did land.
			if rev > expected and not (rev == snapshot.rev and old.nonce == entry.nonce and entry.nonce) then
				conflict = true
				return nil
			end
			entry.nonce = entry.nonce or math.random(1, 1e9)
			local new: any = table.clone(snapshot)
			new.nonce = entry.nonce
			return new, { entry.userId }
		end)
	end)
	if conflict then
		entry.savable = false
		warn(`[SquadRush] {entry.key} is open on another server; saving stopped here.`)
	elseif ok then
		entry.profile.rev = snapshot.rev
	else
		entry.dirty = true
	end
	entry.busy = false
	return ok and not conflict
end

function Profiles.release(self: any, entry: any)
	self:save(entry)
	self.entries[entry.key] = nil
end

return Profiles
