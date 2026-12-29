-- Builds Workspace.Lobby (Edit mode). Re-run any time; it replaces the whole lobby.
-- Pads and spawn come from Shared/Places, so the server, the client and this agree.
-- Everything is anchored; names under "Live" are what the client animates or fills in.
local Places = require(game.ReplicatedStorage.Shared.Places:Clone())
local Assets = game.ReplicatedStorage.Assets
local O = Places.LOBBY
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK, STONE, PALE, WOOD, PLANK = rgb(34, 38, 58), rgb(176, 182, 196), rgb(232, 234, 240), rgb(150, 98, 58), rgb(196, 140, 86)
local GRASS, GOLD, WHITE, SAND = rgb(104, 190, 84), rgb(255, 200, 52), rgb(255, 255, 255), rgb(240, 220, 172)

local old = workspace:FindFirstChild("Lobby")
if old then old:Destroy() end
local lobby = Instance.new("Model")
lobby.Name = "Lobby"
local live = Instance.new("Folder")
live.Name = "Live"
live.Parent = lobby
local group: Instance = lobby

local function part(size, cf, color, o)
	o = o or {}
	local p = Instance.new(o.class or "Part")
	if o.shape then p.Shape = Enum.PartType[o.shape] end
	p.Anchored, p.Size, p.CFrame, p.Color = true, size, cf, color
	p.Material = if o.neon then Enum.Material.Neon else Enum.Material[o.material or "SmoothPlastic"]
	p.TopSurface = if o.studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery = o.solid ~= false, false, o.solid ~= false
	p.CastShadow = o.shadow ~= false
	p.Transparency = o.clear or 0
	p.Name = o.name or "Part"
	p.Parent = o.parent or group
	return p
end
local function disc(at, radius, height, color, o)
	o = o or {}
	o.shape = "Cylinder"
	return part(V(height, radius * 2, radius * 2), C(at) * A(0, 0, math.pi / 2), color, o)
end
local function text(p, face, words, color, stroke, o)
	o = o or {}
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId[face], Enum.SurfaceGuiSizingMode.PixelsPerStud, o.pixels or 30, 0.15
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Words"
	t.BackgroundTransparency, t.Size, t.Position = 1, UDim2.fromScale(0.94, 0.8), UDim2.fromScale(0.03, 0.1)
	t.TextScaled, t.FontFace, t.Text, t.TextColor3 = true, FONT, words, color
	t.Parent = g
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color = o.thick or 5, stroke
	s.Parent = t
	return t
end
local function scenery(name, at, turn, scale)
	local m = Assets.Scenery[name]:Clone()
	m:ScaleTo(scale)
	m:PivotTo(A(0, turn, 0))
	local box, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + at + V(0, size.Y / 2 - 0.05, 0) - box.Position)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanTouch, d.CollisionFidelity = true, false, d:IsA("MeshPart") and d.CollisionFidelity or nil end
	end
	m.Parent = group
end
local function rig(names, cf, scale)
	for _, name in names do
		local p = Assets[name]:Clone()
		local rest = p:GetAttribute("Rest")
		p.Size *= scale
		p.CFrame = cf * (rest.Rotation + rest.Position * scale)
		p.Anchored, p.CanCollide = true, false
		p.Parent = group
	end
end

------------------------------------------------------------------- ground
part(V(620, 4, 620), C(O + V(0, -2.6, 0)), GRASS, { shadow = false })
disc(O + V(0, -0.45, 0), 58, 1, rgb(126, 206, 98), { studs = true, shadow = false })
disc(O + V(0, -0.2, 2), 40, 1, STONE, { shadow = false })
disc(O + V(0, -0.12, 2), 37, 1, SAND, { shadow = false })
disc(O + V(0, -0.06, 2), 13, 1, rgb(70, 142, 246), { shadow = false })
disc(O + V(0, -0.02, 2), 11.4, 1, SAND, { shadow = false })
for i = 0, 4 do -- the star every recruit wears, on the plaza floor
	local a = i * math.pi * 2 / 5
	part(V(2.6, 1, 8.4), C(O + V(0, 0, 2)) * A(0, a, 0) * C(0, 0.02 + i * 0.004, -4.4), GOLD, { shadow = false })
end
-- Paths from the middle to every place.
for i, pad in Places.PADS do
	local from, to = O + V(0, 0, 2), pad.at
	local d = V(to.X - from.X, 0, to.Z - from.Z)
	part(V(9, 1, d.Magnitude), CFrame.lookAt((from + to) / 2 + V(0, -0.1 - i * 0.004, 0), to + V(0, -0.1 - i * 0.004, 0)), PALE, { shadow = false })
end
-- A ring of invisible wall and a low hedge keep everyone near the plaza.
for i = 0, 27 do
	local a = i / 28 * math.pi * 2
	local gate = math.abs(math.atan2(math.sin(a - math.pi), math.cos(a - math.pi))) < 0.24
	local cf = C(O) * A(0, a, 0) * C(0, 0, 55)
	part(V(13, 40, 1), cf * C(0, 18, 0), WHITE, { clear = 1, shadow = false })
	if not gate then
		part(V(11.6, 2.6, 2), cf * C(0, 1.2, 0), if i % 2 == 0 then rgb(70, 158, 70) else rgb(84, 172, 78))
	end
end
local rng = Random.new(11)
for i = 0, 25 do
	local a = i / 26 * math.pi * 2 + rng:NextNumber(-0.08, 0.08)
	if math.abs(math.atan2(math.sin(a - math.pi), math.cos(a - math.pi))) > 0.34 then
		local at = O + V(math.sin(a) * rng:NextNumber(62, 84), 0, math.cos(a) * rng:NextNumber(62, 84))
		scenery(if i % 6 == 0 then "Rocks" elseif i % 4 == 0 then "TreeGold" else "Tree", at, rng:NextNumber(0, 6), rng:NextNumber(1, 1.5))
	end
end
for i = 0, 11 do
	local a = i / 12 * math.pi * 2
	part(V(rng:NextNumber(110, 170), rng:NextNumber(60, 110), rng:NextNumber(110, 170)), C(O + V(math.sin(a) * 260, -14, math.cos(a) * 260)), rgb(124, 196, 116), { shape = "Ball", solid = false, shadow = false })
end

--------------------------------------------------------------------- pads
for _, pad in Places.PADS do
	local m = Instance.new("Model")
	m.Name = pad.kind
	m.Parent = live
	disc(pad.at + V(0, 0.02, 0), pad.radius, 1, pad.color, { neon = true, solid = false, shadow = false, parent = m, name = "Ring" })
	disc(pad.at + V(0, 0.06, 0), pad.radius - 0.55, 1, pad.color:Lerp(INK, 0.55), { solid = false, shadow = false, parent = m, name = "Floor" })
end

-- A place facing the middle of the plaza. Local -Z is the front.
local function site(kind, back)
	local pad
	for _, p in Places.PADS do if p.kind == kind then pad = p end end
	local toward = (O + V(0, 0, 2) - pad.at) * V(1, 0, 1)
	local m = Instance.new("Model")
	m.Name = pad.title
	m.Parent = lobby
	group = m
	return CFrame.lookAt(pad.at - toward.Unit * back, pad.at), pad
end
local function sign(cf, w, h, words, color)
	local board = part(V(w, h, 0.8), cf, color)
	part(V(w + 0.9, h + 0.9, 0.5), cf * C(0, 0, 0.3), WHITE)
	text(board, "Front", words, WHITE, color:Lerp(INK, 0.7))
end
local function stall(F, pad, w, d, h)
	local dark = pad.color:Lerp(INK, 0.35)
	part(V(w + 2, 0.8, d + 2), F * C(0, 0.3, 0), STONE)
	part(V(w, h, 0.8), F * C(0, h / 2, d / 2), PLANK, { material = "WoodPlanks" })
	for _, s in { -1, 1 } do
		part(V(0.8, h, d), F * C(s * w / 2, h / 2, 0), PLANK, { material = "WoodPlanks" })
		part(V(1, h + 0.6, 1), F * C(s * w / 2, h / 2, -d / 2), WOOD)
	end
	part(V(w - 2, 3, 1.8), F * C(0, 1.6, -d / 2 + 1.6), WOOD)
	part(V(w - 1.4, 0.4, 2.4), F * C(0, 3.2, -d / 2 + 1.6), PALE)
	local n = math.floor(w / 2)
	for i = 0, n - 1 do -- striped awning
		part(V(w / n, 0.4, d + 4), F * C(-w / 2 + (i + 0.5) * w / n, h + 0.5, -1) * A(-0.2, 0, 0), if i % 2 == 0 then pad.color else WHITE)
	end
	sign(F * C(0, h + 4.1, -d / 2 + 0.6), w - 1, 3.8, pad.title, dark)
end

-------------------------------------------------------------- weapon shop
do
	local F, pad = site("weapons", 13)
	stall(F, pad, 20, 8, 9)
	rig({ "SoldierRifle", "SoldierLegL", "SoldierLegR" }, F * C(0, 0.7, 1.2), 1.7)
	for i, name in { "Rifle", "Shotgun", "MachineGun" } do
		local at = F * C((i - 2) * 6.2, 0, -7.4)
		part(V(2.6, 2.2, 2.6), at * C(0, 1.1, 0), INK)
		part(V(3, 0.35, 3), at * C(0, 2.3, 0), GOLD)
		local gun = Assets["Gun" .. name]:Clone()
		gun.Size *= 1.7
		gun.CFrame = at * C(0, 3.9, 0)
		gun:SetAttribute("Home", gun.CFrame)
		gun.Anchored, gun.CanCollide = true, false
		gun.Parent = live
	end
	scenery("Crate", (F * C(-13.5, 0, 2)).Position, 0.4, 0.8)
	scenery("Crate", (F * C(13.5, 0, 1)).Position, 1.1, 0.7)
end

---------------------------------------------------------------- army camp
do
	local F, pad = site("upgrades", 14)
	for _, s in { -1, 1 } do
		local T = F * C(s * 7.5, 0, 1.5)
		local color = if s < 0 then rgb(58, 150, 84) else rgb(74, 172, 98)
		for _, k in { -1, 1 } do
			part(V(9, 7, 5), T * C(k * 2.5, 3.5, 0) * A(0, k * math.pi / 2, 0), color, { class = "WedgePart" })
		end
		part(V(3, 4.4, 0.3), T * C(0, 2.1, -4.45), INK)
		part(V(0.4, 8, 0.4), T * C(0, 4, -4.6), WOOD)
	end
	-- Straw targets and a flag.
	for i, x in { -15.5, 15.5 } do
		local at = F * C(x, 0, -3)
		part(V(0.5, 4, 0.5), at * C(0, 2, 0), WOOD)
		for r = 0, 2 do
			part(V(0.5 + r * 0.06, 3.6 - r * 1.2, 3.6 - r * 1.2), at * C(0, 4.4, -0.2) * A(0, math.pi / 2, 0), if r == 1 then WHITE else rgb(232, 66, 60), { shape = "Cylinder" })
		end
	end
	part(V(0.6, 17, 0.6), F * C(0, 8.5, 4), PALE)
	part(V(6.4, 3.8, 0.25), F * C(3.4, 14.6, 4), pad.color)
	part(V(1.7, 1.7, 0.4), F * C(3.4, 14.6, 4) * A(0, 0, math.pi / 4), GOLD)
	sign(F * C(0, 9.4, -4.6), 17, 3.6, pad.title, pad.color:Lerp(INK, 0.35))
	for _, s in { -1, 1 } do part(V(0.9, 9, 0.9), F * C(s * 7.6, 4.5, -4.4), WOOD) end
	scenery("Barricade", (F * C(-12, 0, -8)).Position, 0.3, 0.6)
end

----------------------------------------------------------------- gem shop
do
	local F, pad = site("gems", 12)
	stall(F, pad, 16, 7, 8.5)
	rig({ "SoldierShotgun", "SoldierLegL", "SoldierLegR" }, F * C(0, 0.7, 1), 1.7)
	for _, x in { -5.4, 0, 5.4 } do
		local g = Assets.Gem:Clone()
		local big = if x == 0 then 1.5 else 0.8
		g.Size *= big
		g.CFrame = F * C(x, if x == 0 then 17 else 4.4, if x == 0 then 0 else -2.2)
		g:SetAttribute("Home", g.CFrame)
		g.Anchored, g.CanCollide, g.Material = true, false, Enum.Material.Glass
		g.Transparency, g.Reflectance = 0, 0.12
		g.Parent = live
	end
end

-------------------------------------------------------------- leaderboard
do
	local F, pad = site("top", 11)
	part(V(20, 1, 5), F * C(0, 0.4, 0), STONE)
	for _, s in { -1, 1 } do part(V(1.4, 17, 1.4), F * C(s * 9, 8.5, 0.2), GOLD) end
	part(V(18, 14.4, 0.8), F * C(0, 8.8, 0.3), INK)
	part(V(16.8, 13.4, 0.4), F * C(0, 8.8, -0.2), rgb(24, 30, 54), { parent = live, name = "Screen" })
	sign(F * C(0, 18, -0.1), 15, 3.4, "TOP 100", pad.color:Lerp(INK, 0.35))
	-- Trophy.
	local T = F * C(0, 20, 0)
	part(V(2.4, 0.6, 2.4), T * C(0, 0.3, 0), INK)
	disc((T * C(0, 1.2, 0)).Position, 0.4, 1.4, GOLD)
	disc((T * C(0, 2.9, 0)).Position, 1.3, 2.2, GOLD)
	for _, s in { -1, 1 } do part(V(0.4, 1.4, 0.4), T * C(s * 1.6, 3, 0), GOLD) end
end

------------------------------------------------------------- battle gate
do
	local F, pad = site("battle", 9)
	for _, s in { -1, 1 } do
		part(V(6, 17, 6), F * C(s * 11.5, 8.5, 0), rgb(92, 98, 122))
		part(V(7, 1.6, 7), F * C(s * 11.5, 17.6, 0), INK)
		for _, a in { -1, 1 } do for _, b in { -1, 1 } do
			part(V(1.8, 1.8, 1.8), F * C(s * 11.5 + a * 2.4, 19.2, b * 2.4), rgb(92, 98, 122))
		end end
		part(V(3.6, 9, 0.3), F * C(s * 11.5, 9.6, -3.2), pad.color)
		part(V(1.7, 1.7, 0.4), F * C(s * 11.5, 11, -3.3) * A(0, 0, math.pi / 4), GOLD)
		scenery("Barricade", (F * C(s * 18.5, 0, -1)).Position, F.Rotation.LookVector.X, 0.8)
	end
	part(V(18, 4, 5), F * C(0, 15.4, 0), rgb(92, 98, 122))
	sign(F * C(0, 16.4, -2.8), 15, 4.6, pad.title, rgb(196, 44, 40))
	part(V(17, 13.4, 0.4), F * C(0, 6.7, 0.6), rgb(255, 150, 60), { neon = true, clear = 0.35, solid = false, shadow = false, parent = live, name = "Portal" })
	-- The road starts here.
	part(V(17, 0.6, 46), F * C(0, 0.05, 24), rgb(98, 99, 108), { shadow = false })
	for i = 0, 4 do part(V(0.5, 0.1, 4.6), F * C(0, 0.4, 6 + i * 8.6), PALE, { shadow = false }) end
end

---------------------------------------------------------------- the rest
group = lobby
for i, a in { 0.8, 2.6, 3.68, 5.48 } do -- lamps
	local at = O + V(math.sin(a) * 38, 0, math.cos(a) * 38)
	disc(at + V(0, 0.6, 0), 0.9, 1.2, INK)
	part(V(0.5, 9, 0.5), C(at + V(0, 4.5, 0)), INK)
	part(V(1.7, 1.9, 1.7), C(at + V(0, 9.6, 0)), rgb(255, 232, 160), { neon = true })
	part(V(2.2, 0.4, 2.2), C(at + V(0, 10.8, 0)), INK)
end
local spawn = Instance.new("SpawnLocation")
spawn.Anchored, spawn.Size, spawn.CFrame = true, V(12, 1, 8), Places.SPAWN * C(0, -3.6, 0)
spawn.Transparency, spawn.CanCollide, spawn.CanTouch, spawn.CastShadow, spawn.Neutral, spawn.Duration = 1, false, false, false, true, 0
for _, d in spawn:GetChildren() do d:Destroy() end
spawn.Parent = lobby
local park = Places.PARK.Position -- a small closed floor for waiting avatars
part(V(40, 1, 40), C(park + V(0, -4, 0)), INK, { shadow = false })
lobby.Parent = workspace
return `lobby: {#lobby:GetDescendants()} instances`
