--!strict
-- Small explicit generator (xorshift32), so layouts never depend on engine randomness.
local Rng = {}
Rng.__index = Rng

export type Rng = typeof(setmetatable({} :: { state: number }, Rng))

local function mix(h: number): number
	h = bit32.bxor(h, bit32.rshift(h, 15))
	-- 32-bit multiply in two halves keeps every product below 2^53.
	h = ((h % 65536) * 0x2c1b3c6d + ((math.floor(h / 65536) * 0x3c6d) % 65536) * 65536) % 4294967296
	h = bit32.bxor(h, bit32.rshift(h, 13))
	return h
end

function Rng.new(...: number): Rng
	local h = 0x9e3779b9
	for _, value in { ... } do
		h = mix(bit32.bxor(h, value % 4294967296))
		h = mix(bit32.bxor(h, math.floor(value / 4294967296) % 4294967296 + 0x5bd1e995))
	end
	local self = setmetatable({ state = if h == 0 then 1 else h }, Rng)
	for _ = 1, 4 do
		self:unit()
	end
	return self
end

function Rng.unit(self: Rng): number
	local s = self.state
	s = bit32.bxor(s, bit32.lshift(s, 13))
	s = bit32.bxor(s, bit32.rshift(s, 17))
	s = bit32.bxor(s, bit32.lshift(s, 5))
	self.state = s
	return s / 4294967296
end

function Rng.range(self: Rng, low: number, high: number): number
	return low + (high - low) * self:unit()
end

function Rng.int(self: Rng, low: number, high: number): number
	return low + math.floor((high - low + 1) * self:unit())
end

function Rng.chance(self: Rng, probability: number): boolean
	return self:unit() < probability
end

function Rng.sign(self: Rng): number
	return if self:unit() < 0.5 then -1 else 1
end

function Rng.pick<T>(self: Rng, list: { T }): T
	return list[self:int(1, #list)]
end

return Rng
