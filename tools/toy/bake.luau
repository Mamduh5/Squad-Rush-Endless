-- Builds the Toy Army models into ReplicatedStorage.Toy (Edit). Args: list of names, or nil for all.
local want, look = ...
local Http = game:GetService("HttpService")
local function load(name) return loadstring(Http:GetAsync("http://localhost/file/tools/toy/" .. name .. ".luau"), name)() end
local Kit, Guns = load("kit"), load("guns")
local U = load("units")(Kit, Guns)
local toy = game.ReplicatedStorage:FindFirstChild("Toy") or Instance.new("Folder")
toy.Name = "Toy"
toy.Parent = game.ReplicatedStorage
local jobs = {}
local function job(name, build, o) table.insert(jobs, { name, build, o }) end
local SHINE = { reflect = 0.03 }
job("SoldierBody", U.SoldierBody, SHINE)
for _, g in Guns.NAMES do
	job("SoldierArms" .. g, function(b) U.arms(b, g) end, SHINE)
	job("Gun" .. g, Guns[g], SHINE)
end
for _, s in { -1, 1 } do
	local S = if s < 0 then "L" else "R"
	job("SoldierLeg" .. S, function(b) U.SoldierLeg(b, s) end, SHINE)
	job("RunnerLeg" .. S, function(b) U.RunnerLeg(b, s) end, SHINE)
	for _, k in { "Grunt", "Brute", "Heavy" } do for _, l in { "Arm", "Leg" } do
		job(k .. l .. S, function(b) U[k .. l](b, s) end, SHINE)
	end end
end
for _, n in { "GruntBody", "RunnerBody", "HeavyBody", "BruteBody", "BruteKey", "BruteCrown", "TankHull", "TankTurret", "TankGun" } do job(n, U[n], SHINE) end
local M = load("bosses")(Kit)
for _, n in { "DestroyerHull", "DestroyerJaw", "DestroyerTurret", "DestroyerGun", "Shell", "AutomatonBody", "AutomatonHead" } do job(n, M[n], SHINE) end
for _, l in { "Arm", "Leg" } do
	job("Automaton" .. l .. "L", function(b) M["Automaton" .. l](b, -1) end, SHINE)
	job("Automaton" .. l .. "R", function(b) M["Automaton" .. l](b, 1) end, SHINE)
end
job("Cog", M.Cog, { reach = 0.3, dark = 0.5, reflect = 0.05 })
local T = load("things")(Kit, Guns)
local K = T.COLORS
local SOFT = { reach = 2.6, dark = 0.6, reflect = 0.02 }
job("ThingPencil", function(b) T.Pencil(b, K.Yellow) end, SOFT) job("ThingPencilBlue", function(b) T.Pencil(b, K.Blue) end, SOFT)
for _, c in { "Red", "Purple", "Green" } do job("ThingCrayon" .. c, function(b) T.Crayon(b, K[c]) end, SOFT) end
for l, c in { A = K.Red, B = K.Blue, T = K.Green, Y = K.Orange, O = K.Purple, S = K.Pink, R = K.Red, M = K.Blue } do job("ThingBlock" .. l, function(b) T.Block(b, l, c) end, SOFT) end
job("ThingHouse", function(b) T.House(b, K.Red, K.Blue) end, SOFT) job("ThingHouseTeal", function(b) T.House(b, Color3.fromRGB(46, 190, 178), K.Orange) end, SOFT)
job("ThingTree", function(b) T.Tree(b, Color3.fromRGB(70, 186, 92)) end, SOFT) job("ThingTreePink", function(b) T.Tree(b, K.Pink) end, SOFT)
job("ThingCar", function(b) T.Car(b, K.Red) end, SOFT) job("ThingCarBlue", function(b) T.Car(b, K.Blue) end, SOFT)
job("ThingSpool", function(b) T.Spool(b, K.Purple) end, SOFT)
for _, n in { "Books", "Dominoes", "Fort", "Tower", "Duck", "Dice", "Marbles" } do job("Thing" .. n, T[n], { reach = 3.6, dark = 0.6, reflect = 0.02 }) end
for _, n in { "Ruler", "Barricade", "CrateArmy", "CrateFire" } do job(n, T[n], { reach = 1.6, dark = 0.55, reflect = 0.03 }) end
job("GatePostGood", function(b) T.GatePost(b, Color3.fromRGB(44, 138, 255)) end, SHINE) job("GatePostBad", function(b) T.GatePost(b, Color3.fromRGB(238, 54, 62)) end, SHINE)
for _, n in { "Booth", "Turntable", "FloorStar", "Tent", "Chest", "Board" } do job(n, T[n], { reach = 4, dark = 0.6, reflect = 0.02 }) end
job("Coin", T.Coin, { reach = 0.3, dark = 0.4, reflect = 0.12 })
job("Gem", T.Gem, { reach = 0.6, dark = 0.5, reflect = 0.18 })
local S = load("shops")(Kit)
for _, n in { "Store", "Lab" } do job(n, S[n], { reach = 4, dark = 0.6, reflect = 0.02 }) end
for i = 1, 3 do for _, n in { "PackCoin", "PackGem" } do job(n .. i, S[n .. i], { reach = 1.2, dark = 0.55, reflect = 0.06 }) end end
local P = load("places")(Kit)
local LARGE = { DeskLamp = true, Globe = true, BookRow = true, Station = true, Windmill = true, Tunnel = true, WaterTower = true }
for name, build in P do
	job(name, build, if LARGE[name] then { reach = 6, dark = 0.55, reflect = 0.02 } else { reach = 2.4, dark = 0.55, reflect = 0.02 })
end
_G.toyMeshes = _G.toyMeshes or {}
local out = {}
for _, j in jobs do
	if not want or table.find(want, j[1]) or table.find(want, j[1]:match("^%u%l+")) then
		local b = Kit.new()
		j[2](b)
		local ok, tris, mesh = pcall(b.finish, b, j[1], toy, j[3])
		table.insert(out, `{j[1]} {tris}`)
		if ok then _G.toyMeshes[j[1]] = mesh end
		task.wait()
	end
end
return table.concat(out, ", ")
