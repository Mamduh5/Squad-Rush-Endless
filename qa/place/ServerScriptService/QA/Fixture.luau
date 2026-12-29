-- FIXTURE, not earned progress. Studio only: puts a live playtest session at a stage with
-- the upgrades that stage expects. The next request from the client (any click) applies it;
-- with a userId, only that player's next request.
local Server = game.ServerScriptService.Server
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local Session = require(Server.Session)
return function(stage, weapon, userId, tank)
	assert(game:GetService("RunService"):IsStudio())
	local view, start = Session.view, Session.start
	local function apply(self)
		if userId and self.entry.userId ~= userId then return end
		Session.view, Session.start = view, start
		local p = self.entry.profile
		p.stage, p.best, p.damage = stage, stage - 1, Rules.expectedDamageLevel(stage)
		p.army, p.coins, p.gems = Rules.expectedArmyLevel(stage), math.floor(400 * Rules.stageScale(stage)), 130
		p.weapons = { rifle = true }
		for name, w in Rules.WEAPONS do -- everything up to the wanted weapon's price
			p.weapons[name] = w.price <= Rules.WEAPONS[weapon or "rifle"].price or nil
		end
		p.tank = tank == true
		p.weapon = weapon or "rifle"
		self.entry.dirty = true
	end
	Session.view = function(self) apply(self) return view(self) end
	Session.start = function(self) apply(self) return start(self) end
end
