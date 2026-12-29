--!strict
-- Where things stand. The battlefield runs from the world origin toward -Z and exists only
-- on each player's own client. The headquarters is shared and lies far behind it.
local Places = {}
local O = Vector3.new(0, 0, 1600)
Places.LOBBY = O
Places.PARK = CFrame.new(O + Vector3.new(0, -70, 0)) -- where an avatar waits while its player fights
Places.SPAWN = CFrame.new(O + Vector3.new(0, 3.2, 26))
Places.RETURN = CFrame.new(O + Vector3.new(0, 3.2, -20)) * CFrame.Angles(0, math.pi, 0) -- back from battle

-- Walking onto a pad opens its place. kind matches the menus on the client.
-- They form an arc in front of the arrival point, so everything is in view and close by.
Places.PADS = {
	{ kind = "battle", at = O + Vector3.new(0, 0, -34), radius = 6, color = Color3.fromRGB(255, 92, 72), title = "BATTLE" },
	{ kind = "top", at = O + Vector3.new(-19.5, 0, -26), radius = 5, color = Color3.fromRGB(64, 168, 255), title = "TOP 100" },
	{ kind = "weapons", at = O + Vector3.new(-25.5, 0, -6), radius = 5, color = Color3.fromRGB(255, 168, 48), title = "ARMORY" },
	{ kind = "tank", at = O + Vector3.new(18.5, 0, -22), radius = 5, color = Color3.fromRGB(255, 206, 60), title = "TANK BAY" },
	{ kind = "gems", at = O + Vector3.new(29, 0, -8.5), radius = 5, color = Color3.fromRGB(190, 104, 255), title = "GEM SHOP" },
	{ kind = "upgrades", at = O + Vector3.new(27.5, 0, 9), radius = 5, color = Color3.fromRGB(70, 200, 104), title = "ARMY CAMP" },
}
return Places
