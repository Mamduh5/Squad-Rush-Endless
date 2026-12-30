-- Builds Workspace.Lobby, the Toy Army headquarters on a bedroom floor (Edit). Re-run any
-- time; it replaces the whole lobby. Pads and spawn come from Shared/Places, so the server,
-- the client and this agree. Names under "Live" are what the client animates or fills in.
local Places = require(game.ReplicatedStorage.Shared.Places:Clone())
local T = game.ReplicatedStorage.Toy
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local O = Places.LOBBY + V(0, 0.5, 0) -- the top of the floorboards
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK, CREAM, GREEN, LEAF = rgb(24, 44, 36), rgb(255, 246, 222), rgb(72, 176, 96), rgb(126, 214, 130)

for _, name in { "Lobby", "ToyHQ" } do
	local old = workspace:FindFirstChild(name)
	if old then old:Destroy() end
end
local lobby = Instance.new("Model")
lobby.Name = "Lobby"
local live = Instance.new("Folder")
live.Name = "Live"
live.Parent = lobby

-- o: shape, material, clear, flat (no shadow), ghost (no collision), live, name
local function part(size, cf, color, o)
	o = o or {}
	local p = Instance.new("Part")
	if o.shape then p.Shape = Enum.PartType[o.shape] end
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, color, Enum.Material[o.material or "SmoothPlastic"]
	p.TopSurface, p.BottomSurface, p.CanTouch, p.Transparency = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, false, o.clear or 0
	p.CastShadow, p.CanCollide, p.CanQuery = not o.flat, not o.ghost, not o.ghost
	p.Name = o.name or "Part"
	p.Parent = o.parent or if o.live then live else lobby
	return p
end
-- height is where the disc's top ends up above the floorboards
local function disc(at, radius, height, color, o)
	o = o or {}
	o.shape, o.flat = "Cylinder", true
	return part(V(1, radius * 2, radius * 2), C(at.X, O.Y + height - 0.5, at.Z) * A(0, 0, math.pi / 2), color, o)
end
local function toy(name, at, scale, solid)
	local p = T[name]:Clone()
	local rest = p:GetAttribute("Rest")
	scale = scale or 1
	p.Size *= scale
	p.CFrame = at * (rest.Rotation + rest.Position * scale)
	p.CastShadow, p.CanCollide, p.CanQuery = true, solid == true, solid == true
	p.Parent = lobby
	return p
end
local function sign(cf, w, h, words, color)
	part(V(w + 1, h + 1, 0.5), cf * C(0, 0, 0.35), CREAM, { ghost = true })
	local p = part(V(w, h, 0.7), cf, color, { ghost = true })
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Size, t.Position, t.TextScaled, t.FontFace, t.Text, t.TextColor3 = 1, UDim2.fromScale(0.92, 0.84), UDim2.fromScale(0.04, 0.08), true, FONT, words, CREAM
	t.Parent = g
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = 4, color:Lerp(INK, 0.6), t
	for _, x in { -1, 1 } do part(V(0.5, 0.5, 0.4), cf * C(x * (w / 2 - 0.4), h / 2 - 0.4, -0.45), rgb(255, 206, 52), { shape = "Ball", ghost = true, flat = true }) end -- pins
end
-- A sign on two poles, for reading across the whole room.
local function high(cf, w, h, words, color, foot)
	for _, x in { -1, 1 } do part(V(0.7, cf.Y - O.Y - foot, 0.7), CFrame.new(0, -(cf.Y - O.Y - foot) / 2, 0) * cf * C(x * (w / 2 - 1), 0, 0.7), rgb(238, 206, 156), { ghost = true }) end
	sign(cf, w, h, words, color)
end
-- A price tag: the client writes the player's own state on it.
local function tag(name, w, h, cf)
	part(V(w + 0.4, h + 0.4, 0.15), cf * C(0, 0, 0.15), rgb(232, 196, 140), { ghost = true, flat = true })
	part(V(w, h, 0.2), cf, CREAM, { ghost = true, flat = true, live = true, name = "Tag_" .. name })
end
-- A place on the ring around the middle, looking inward. Its front is local -Z.
local function site(degrees, radius)
	local a = math.rad(degrees)
	local at = O + V(math.sin(a) * radius, 0, -math.cos(a) * radius)
	return CFrame.lookAt(at, O)
end
local function soldier(gun, at, scale)
	for _, n in { "SoldierBody", "SoldierArms" .. gun, "SoldierLegL", "SoldierLegR" } do toy(n, at, scale) end
end

--------------------------------------------------------------------- the room
local F = C(O)
for i = -7, 7 do for k = -2, 2 do
	part(V(15.8, 1, 59.8), F * C(i * 16, -0.5, k * 60 + (i % 3) * 14), rgb(226, 188, 140):Lerp(rgb(120, 70, 40), ((i * 3 + k * 2) % 4) * 0.07), { flat = true })
end end
part(V(250, 0.6, 340), F * C(0, -0.7, 0), rgb(120, 78, 48), { flat = true })
for side = 0, 3 do
	local W = F * A(0, side * math.pi / 2, 0) * C(0, 0, -112)
	part(V(228, 120, 3), W * C(0, 58, 0), rgb(142, 198, 236), { flat = true })
	for i = -5, 5 do part(V(9, 120, 0.6), W * C(i * 21, 58, 1.6), rgb(168, 212, 242), { flat = true }) end
	part(V(228, 13, 4), W * C(0, 6, 2.4), CREAM, { flat = true })
	part(V(228, 1.5, 5.6), W * C(0, 13, 2.4), rgb(236, 222, 196), { flat = true })
end
disc(O, 37, 0.02, GREEN) disc(O, 34.4, 0.04, LEAF) disc(O + V(0, 0, 3), 13.6, 0.05, CREAM) disc(O + V(0, 0, 3), 12.4, 0.06, GREEN)
toy("FloorStar", F * C(0, 0.0, 3) * A(0, math.pi, 0), 0.72)
for i = 0, 23 do -- nobody leaves the play area
	part(V(16.4, 60, 1), F * A(0, i / 24 * math.pi * 2, 0) * C(0, 29, 61), CREAM, { clear = 1, flat = true })
end

--------------------------------------------------------------------- pads
for _, pad in Places.PADS do
	local m = Instance.new("Model")
	m.Name = pad.kind
	m.Parent = live
	disc(pad.at, pad.radius, 0.07, pad.color, { material = "Neon", ghost = true, parent = m, name = "Ring" })
	disc(pad.at, pad.radius - 0.55, 0.1, pad.color:Lerp(INK, 0.6), { ghost = true, parent = m, name = "Floor" })
end

------------------------------------------------------------------- armory
do
	local B = site(-73, 49)
	toy("Booth", B, 1.4, true)
	for i, l in { "A", "R", "M", "O", "R", "Y" } do toy("ThingBlock" .. l, B * C(16.4 - (i - 1) * 6.56, 20.2, 0) * A(0, ({ 0.12, -0.1, 0.07, -0.14, 0.09, -0.06 })[i], 0), 1.2) end
	for _, x in { -11, 0, 11 } do
		local lamp = part(V(1, 1, 1), B * C(x, 15, -7), CREAM, { ghost = true, flat = true, clear = 1 })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color, light.Shadows, light.Parent = 24, 1.5, rgb(255, 240, 214), false, lamp
	end
	local show = { { "rifle", "Rifle", 2.3, 0.6 }, { "shotgun", "Shotgun", 2.5, 0.5 }, { "machinegun", "MachineGun", 2.3, 0.7 }, { "sniper", "Sniper", 1.8, 0.9 }, { "rocket", "Rocket", 2.3, 0 } }
	for i, g in show do
		local at = B * C(15.2 - (i - 1) * 7.6, 1, -7.4)
		toy("ThingSpool", at, 0.6)
		local gun = toy("Gun" .. g[2], at * C(0, 7.2 + (i % 2) * 1.2, 0.4) * A(0, math.pi / 2, 0) * A(0.16, 0, 0) * C(0, 0, g[4]), g[3])
		gun:SetAttribute("Home", gun.CFrame)
		gun.Name, gun.Parent = "Shown_" .. g[1], live
		tag(g[1], 6.8, 2.5, at * C(0, 1.9, -2.2) * A(0.25, 0, 0))
	end
end

------------------------------------------------------------------ tank bay
do
	local K = site(40, 45)
	toy("Turntable", K, 1.7, true)
	for _, n in { "TankHull", "TankTurret", "TankGun" } do
		local p = toy(n, K * C(0, 1.5, 0) * A(0, 0.6, 0), 2)
		p:SetAttribute("Home", p.CFrame)
		p:SetAttribute("Axis", K.Position)
		p.Parent = live
	end
	tag("tank", 13, 3.8, K * C(0, 1.9, -11) * A(0.3, 0, 0))
	for _, s in { -1, 1 } do soldier(if s < 0 then "Rifle" else "MachineGun", K * C(s * 9.4, 0, -8) * A(0, s * -0.3, 0), 1.35) end
end

------------------------------------------------------------------ top 100
do
	local B = site(-35, 51)
	toy("Board", B, 1.12, true)
	part(V(21.6, 13.6, 0.2), B * C(0, 9.9, -0.62), rgb(34, 62, 56), { ghost = true, flat = true, live = true, name = "Screen" })
	sign(B * C(0, 18.9, -1.2), 13, 3.4, "TOP 100", rgb(48, 146, 255))
end

------------------------------------------------------------------- battle
do
	local G = site(0, 57)
	toy("ThingFort", G, 1.75, true)
	part(V(6.8, 6.1, 0.3), G * C(0, 3, -6.9), rgb(255, 170, 60), { material = "Neon", clear = 0.25, ghost = true, flat = true })
	part(V(11, 0.5, 15), G * C(0, -0.19, -15), rgb(104, 116, 146), { flat = true, ghost = true })
	for _, s in { -1, 1 } do part(V(0.6, 0.5, 15), G * C(s * 5, -0.17, -15), CREAM, { flat = true, ghost = true }) end
	sign(G * C(0, 14.4, -7.4), 15, 4.4, "BATTLE", rgb(238, 54, 62))
	for _, s in { -1, 1 } do
		toy("Barricade", G * C(s * 11.5, 0, -11) * A(0, s * 0.25, 0), 1.15, true)
		soldier(if s < 0 then "Rocket" else "Sniper", G * C(s * 6.8, 0, -13), 1.35)
	end
	-- Who is out fighting right now.
	local N = G * C(-17.5, 0, -9.5) * A(0, 0.2, 0)
	for _, x in { -1, 1 } do part(V(0.6, 6, 0.6), N * C(x * 4, 3, 0.2), rgb(238, 206, 156), { ghost = true }) end
	part(V(10.6, 6.6, 0.3), N * C(0, 6, 0.1), rgb(210, 160, 104), { ghost = true })
	part(V(10, 6, 0.2), N * C(0, 6, -0.12), CREAM, { ghost = true, flat = true, live = true, name = "News" })
end

----------------------------------------------------------------- boost lab
do
	local G = site(74, 48)
	toy("Lab", G, 1.3, true)
	local gem = toy("Gem", G * C(0, 9.2, 0.8), 2.3)
	gem:SetAttribute("Home", gem.CFrame)
	gem:SetAttribute("Axis", gem.Position)
	gem.Name, gem.Parent = "BigGem", live
	high(G * C(0, 17.6, 4.4), 17, 4.2, "BOOST LAB", rgb(168, 98, 246), 12)
end

--------------------------------------------------------------- robux shop
do
	local G = site(-114, 47)
	toy("Store", G, 1.16, true)
	sign(G * C(0, 19.2, -2.4), 10.2, 4.2, "ROBUX\nSHOP", rgb(20, 140, 134))
	local pack = { { "PackCoin2", -5 }, { "PackCoin3", 0.4 }, { "PackGem2", -9.6 } }
	for _, q in pack do toy(q[1], G * C(q[2], 4.76, -3.7), 0.56) end
	tag("shop", 9.5, 3, G * C(0, 2.0, -9.6) * A(0.3, 0, 0))
	toy("Chest", site(-136, 47) * A(0, 0.3, 0), 1.0, true)
end

----------------------------------------------------------------- army camp
do
	local G = site(107, 48)
	toy("Tent", G, 1.4, true)
	high(G * C(0, 18.2, 1), 17, 4.2, "ARMY CAMP", rgb(58, 160, 80), 0)
	for i, g in { "Rifle", "Shotgun", "Sniper" } do soldier(g, G * C(-11 - i * 0.6, 0, -11 + i * 4.4) * A(0, -0.5, 0), 1.35) end
end

------------------------------------------------- the rest of the bedroom floor
local function thing(name, degrees, radius, turn, scale) toy(name, site(degrees, radius) * A(0, turn, 0), scale, true) end
do
	local at = site(-152, 55)
	toy("ThingBooks", at, 2.1, true) toy("ThingDuck", at * C(0, 10.7, 0), 1.5)
end
thing("ThingHouse", -172, 57, 0, 1.5) thing("ThingTree", -94, 59, 0, 1.6) thing("ThingTreePink", 176, 56, 0, 1.5)
thing("ThingHouseTeal", 160, 56, 0, 1.5) thing("ThingCar", 146, 53, 1.3, 1.6) thing("ThingPencil", 130, 54, 0.3, 1.8) thing("ThingMarbles", 122, 44, 0, 1.2)
thing("ThingTree", 57, 54, 0, 1.5) thing("ThingTreePink", 90, 57, 0, 1.4) thing("ThingBlockT", -52, 62, 0.4, 1.7) thing("ThingBlockB", 19, 64, -0.3, 1.7)
thing("ThingTree", -17, 63, 0, 1.7)

local spawn = Instance.new("SpawnLocation")
spawn.Anchored, spawn.Size, spawn.CFrame = true, V(12, 1, 8), Places.SPAWN * C(0, -3.6, 0)
spawn.Transparency, spawn.CanCollide, spawn.CanTouch, spawn.CastShadow, spawn.Neutral, spawn.Duration = 1, false, false, false, true, 0
for _, d in spawn:GetChildren() do d:Destroy() end
spawn.Parent = lobby
part(V(40, 1, 40), C(Places.PARK.Position + V(0, -4, 0)), INK, { flat = true }) -- a small closed floor for waiting avatars
lobby.Parent = workspace
return `lobby: {#lobby:GetDescendants()} instances`
