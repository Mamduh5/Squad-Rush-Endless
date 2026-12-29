-- V0.3 art sample: one section of the Toy Army headquarters (Edit). It stands apart from the
-- working lobby and does nothing; the real lobby follows once the style is approved.
local T = game.ReplicatedStorage.Toy
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local O = V(0, 0, 2600)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK, CREAM = rgb(24, 44, 36), rgb(255, 246, 222)
local old = workspace:FindFirstChild("ToyHQ") if old then old:Destroy() end
local hq = Instance.new("Model") hq.Name = "ToyHQ"
local function part(size, cf, color, o)
	local p = Instance.new("Part")
	if o and o.shape then p.Shape = Enum.PartType[o.shape] end
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, color, Enum.Material[o and o.material or "SmoothPlastic"]
	p.TopSurface, p.BottomSurface, p.CanTouch = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, false
	p.CastShadow, p.CanCollide = not (o and o.flat), not (o and o.ghost)
	p.Parent = hq
	return p
end
local function toy(name, at, s)
	local p = T[name]:Clone()
	local rest = p:GetAttribute("Rest")
	s = s or 1
	p.Size *= s
	p.CFrame = at * (rest.Rotation + rest.Position * s)
	p.CanCollide = false
	p.Parent = hq
	return p
end
local function words(p, face, text, color, o)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId[face], Enum.SurfaceGuiSizingMode.PixelsPerStud, o and o.pixels or 40, 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Size, t.Position, t.TextScaled, t.FontFace, t.Text, t.TextColor3, t.RichText = 1, UDim2.fromScale(0.9, 0.84), UDim2.fromScale(0.05, 0.08), true, FONT, text, color, true
	t.Parent = g
	return t
end
local function disc(at, r, h, color, o) o = o or {} o.shape = "Cylinder" return part(V(h, r * 2, r * 2), C(at) * A(0, 0, math.pi / 2), color, o) end
local F = C(O) -- the open side of the section faces +Z, toward the player

-- Floorboards, a round rug with the army star, the room around it.
for i = -7, 7 do for k = -2, 2 do
	part(V(13.8, 1, 59.8), F * C(i * 14, -0.62, k * 60 + (i % 3) * 14), rgb(226, 188, 140):Lerp(rgb(120, 70, 40), ((i * 3 + k * 2) % 4) * 0.07), { flat = true })
end end
part(V(230, 0.6, 330), F * C(0, -0.8, 0), rgb(120, 78, 48), { flat = true })
disc(O + V(0, -0.4, 6), 41, 1, rgb(72, 176, 96), { flat = true })
disc(O + V(0, -0.34, 6), 38, 1, rgb(126, 214, 130), { flat = true })
disc(O + V(0, -0.28, 6), 17, 1, CREAM, { flat = true })
disc(O + V(0, -0.22, 6), 15.6, 1, rgb(72, 176, 96), { flat = true })
toy("FloorStar", F * C(0, 0.24, 8) * A(0, math.pi, 0), 0.8)
part(V(230, 120, 3), F * C(0, 59, -76), rgb(142, 198, 236))
for i = -5, 5 do part(V(9, 120, 0.6), F * C(i * 21, 59, -74.4), rgb(168, 212, 242), { flat = true }) end
part(V(230, 11, 4), F * C(0, 5, -73.6), CREAM)
part(V(230, 1.4, 5.4), F * C(0, 11, -73.6), rgb(236, 222, 196))

-- Armoury: every weapon is on show, owned or not.
local B = F * C(0, 0, -20) * A(0, math.pi, 0)
toy("Booth", B, 1.4).CastShadow = true
for i, l in { "A", "R", "M", "Y" } do toy("ThingBlock" .. l, B * C(11.4 - (i - 1) * 7.6, 20.2, 0) * A(0, ({ 0.12, -0.1, 0.07, -0.14 })[i], 0), 1.35).CastShadow = true end
for _, x in { -11, 0, 11 } do
	local lamp = part(V(1, 1, 1), B * C(x, 15, -7), CREAM, { ghost = true, flat = true }) lamp.Transparency = 1
	local light = Instance.new("PointLight") light.Range, light.Brightness, light.Color, light.Shadows, light.Parent = 24, 1.5, rgb(255, 240, 214), false, lamp
end
local GUNS = { { "Rifle", "RIFLE", "OWNED" }, { "Shotgun", "SHOTGUN", "300 COINS" }, { "MachineGun", "MACHINE GUN", "1,200 COINS" }, { "Sniper", "SNIPER", "NEW" }, { "Rocket", "ROCKET", "NEW" } }
for i, g in GUNS do
	local at = B * C(15.2 - (i - 1) * 7.6, 1, -7.4)
	toy("ThingSpool", at, 0.6)
	local gun = toy("Gun" .. g[1], at * C(0, 7.2 + (i % 2) * 1.2, 0.4) * A(0, math.pi / 2, 0) * A(0.16, 0, 0) * C(0, 0, ({ 0.6, 0.5, 0.7, 0.9, 0 })[i]), ({ 2.3, 2.5, 2.3, 1.8, 2.3 })[i])
	gun.Name = "Shown" .. g[1]
	local tag = part(V(6.8, 2.5, 0.25), at * C(0, 1.9, -2.2) * A(0.25, 0, 0), CREAM, { ghost = true })
	words(tag, "Front", `{g[2]}\n<font color="{if g[3] == "OWNED" then "#2F9E44" elseif g[3] == "NEW" then "#2B7BE4" else "#C97A00"}">{g[3]}</font>`, INK, { pixels = 50 })
end
local ring = disc((F * C(0, 0.05, -5)).Position, 5, 1, rgb(255, 150, 60), { flat = true, material = "Neon", ghost = true }) ring.Transparency = 0.2
disc((F * C(0, 0.1, -5)).Position, 4.4, 1, rgb(120, 66, 30), { flat = true, ghost = true })

-- The tank bay: the big thing to save for.
local K = F * C(-29, 0, -3)
toy("Turntable", K, 1.7).CastShadow = true
for _, n in { "TankHull", "TankTurret", "TankGun" } do toy(n, K * C(0, 1.5, 0) * A(0, math.pi - 0.6, 0), 2).CastShadow = true end
local board = part(V(13, 3.6, 0.5), K * C(-0.5, 1.6, 11.6) * A(-0.35, 0.35, 0), CREAM)
words(board, "Back", 'SUPPORT TANK\n<font color="#C97A00">Joins your army every stage</font>', INK)
-- The way out to battle: a shoebox fort at the end of a play-mat road.
local G = F * C(44, 0, -14) * A(0, math.pi - 0.75, 0)
toy("ThingFort", G, 1.75).CastShadow = true
part(V(10, 0.5, 42), G * C(0, 0.1, -27), rgb(104, 116, 146), { flat = true })
for _, s in { -1, 1 } do part(V(0.6, 0.5, 42), G * C(s * 4.5, 0.14, -27), CREAM, { flat = true }) end
for i = 0, 4 do part(V(0.6, 0.5, 4), G * C(0, 0.14, -12 - i * 7.6), CREAM, { flat = true }) end
local sign = part(V(15, 4.4, 0.8), G * C(0, 14.4, -7.4), rgb(238, 54, 62)) words(sign, "Front", "BATTLE", CREAM)
part(V(16, 5.4, 0.5), G * C(0, 14.4, -7.1), CREAM)
for _, s in { -1, 1 } do toy("Barricade", G * C(s * 9, 0, -10) * A(0, s * 0.3, 0), 1.3).CastShadow = true end
-- Guards, scale props and a book wall.
local function soldier(gun, at, s) for _, n in { "SoldierBody", "SoldierArms" .. gun, "SoldierLegL", "SoldierLegR" } do toy(n, at, s).CastShadow = true end end
for i, g in { "Rocket", "Shotgun", "Sniper", "Rifle", "MachineGun", "Rifle" } do soldier(g, G * C(if i % 2 == 0 then -2.2 else 2.2, 0.3, -17 - math.floor((i - 1) / 2) * 5.4) * A(0, math.pi, 0), 1.35) end
soldier("Rifle", F * C(-13.5, 0, 0) * A(0, math.pi + 0.5, 0), 1.35)
local function thing(name, at, s) toy(name, at, s).CastShadow = true end
thing("ThingBooks", F * C(-42, 0, -36) * A(0, math.pi + 0.5, 0), 2.1) thing("ThingDuck", F * C(-41, 10.7, -36) * A(0, math.pi + 0.5, 0), 1.5)
thing("ThingPencil", F * C(-52, 0, 8) * A(0, 0.25, 0), 1.8) thing("ThingCrayonRed", F * C(54, 0, 12) * A(0, -0.3, 0), 1.8)
thing("ThingTree", F * C(-25, 0, -27), 1.6) thing("ThingTreePink", F * C(56, 0, -28), 1.7) thing("ThingTree", F * C(-62, 0, -14), 1.5)
thing("ThingDice", F * C(-24, 0, 26) * A(0, 0.4, 0), 1.1) thing("ThingMarbles", F * C(27, 0, 27), 1.3)
thing("ThingBlockB", F * C(66, 0, -12) * A(0, 0.3, 0), 1.6) thing("ThingBlockT", F * C(-68, 0, -34) * A(0, -0.4, 0), 1.8)
hq.Parent = workspace
return `{#hq:GetDescendants()} instances`
