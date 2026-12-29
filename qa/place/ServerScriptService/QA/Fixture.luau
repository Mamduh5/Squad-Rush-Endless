-- FIXTURE, not earned progress. Studio only: puts the live playtest session at a stage with
-- the upgrades that stage expects. The next request from the client (any click) applies it.
local Server = game.ServerScriptService.Server
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local Session = require(Server.Session)
return function(stage, weapon)
	assert(game:GetService("RunService"):IsStudio())
	local view = Session.view
	Session.view = function(self)
		Session.view = view
		local p = self.entry.profile
		p.stage, p.best, p.damage = stage, stage - 1, Rules.expectedDamageLevel(stage)
		p.army, p.coins = Rules.expectedArmyLevel(stage), math.floor(400 * Rules.stageScale(stage))
		p.weapons = { rifle = true, shotgun = true, machinegun = true }
		p.weapon = weapon or "rifle"
		return view(self)
	end
end
