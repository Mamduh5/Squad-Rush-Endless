-- Poses the game's own toys for store pictures (Edit). Run it the way the sync script is run,
-- with "icon", "coins1" ... "gems3" (product icons) or nil to remove everything.
-- Then take a screen capture on the "hd_1080" device: camera (0, 1003, 1030) looking at (0, 1003, 1000), and cut out the middle.
local what = ...
local Toy = game.ReplicatedStorage.Toy
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local old = workspace:FindFirstChild("Poster")
if old then old:Destroy() end
if not what then workspace.CurrentCamera.FieldOfView = 70 return "removed" end
local folder = Instance.new("Folder")
folder.Name = "Poster"
local O = C(0, 1000, 1000)

local function put(name, at, scale)
	local p = Toy[name]:Clone()
	local rest = p:GetAttribute("Rest") or CFrame.identity
	p.Size *= scale
	p.CFrame = at * (rest.Rotation + rest.Position * scale)
	p.CastShadow = true
	p.Parent = folder
	return p
end
-- limbs: { [part name] = { pivot, rotation } }, as in Units.luau
local function figure(root, scale, limbs)
	for name, limb in limbs do
		local pivot = limb[1] * scale
		put(limb[3] or name, root * C(pivot) * limb[2] * C(-pivot), scale)
	end
end
local function flat(size, at, color, material)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, at, color, material or Enum.Material.SmoothPlastic
	p.CastShadow = false
	p.Parent = folder
	return p
end
local function rays(a, b, z, middle)
	flat(V(90, 90, 0.2), O * C(0, 0, z - 0.4), a)
	for i = 0, 11 do -- a sunburst of wedges
		for _, side in { 1, -1 } do
			local w = Instance.new("WedgePart")
			w.Anchored, w.Color, w.Material, w.CastShadow = true, b, Enum.Material.SmoothPlastic, false
			w.Size = V(0.2, 45 * math.tan(math.rad(7.5)), 45)
			w.CFrame = O * C(middle) * C(0, 0, z) * A(0, 0, math.rad(i * 30)) * A(0, 0, side > 0 and 0 or math.pi) * A(0, math.rad(90), 0) * C(0, w.Size.Y / 2, 22.5) * A(0, 0, 0)
			w.Parent = folder
		end
	end
end
local I = CFrame.identity
local BACK = A(0, math.pi, 0)
if what == "icon" then
	rays(Color3.fromRGB(28, 132, 232), Color3.fromRGB(64, 176, 255), -14, V(0, 3, 0))
	-- The wind-up robot, both mallets up.
	figure(O * C(2.2, -7.9, -6) * BACK * A(0, 0.12, 0), 3.3, {
		AutomatonBody = { V(0, 0, 0), I }, AutomatonHead = { V(0, 3.5, 0), A(-0.12, 0.1, 0) },
		AutomatonArmL = { V(-1.5, 2.96, 0), A(2.75, 0, -0.42) }, AutomatonArmR = { V(1.5, 2.96, 0), A(2.75, 0, 0.36) },
		AutomatonLegL = { V(-0.56, 1, 0), I }, AutomatonLegR = { V(0.56, 1, 0), I },
		Cog = { V(0, 0, 0), C(0, 2.5 * 3.3, -0.86 * 3.3) },
	})
	-- The hero: a cheering soldier, blaster in the air, two comrades behind.
	local function soldier(x, y, z, turn, scale, lift)
		figure(O * C(x, y, z) * BACK * A(0, turn, 0), scale, {
			SoldierBody = { V(0, 0, 0), I }, SoldierArmsRifle = { V(0, 1.8, 0), A(lift, 0, 0) },
			SoldierLegL = { V(-0.29, 1.05, 0), I }, SoldierLegR = { V(0.29, 1.05, 0), I },
		})
	end
	soldier(-1.5, -6.7, 9, -0.7, 3.3, 0.42)
	soldier(3, -4.9, 8, -0.7, 1.6, 0.5)
	soldier(5.3, -5.3, 7, -0.7, 1.6, 0.6)
else
	local gems = what:sub(1, 4) == "gems"
	rays(if gems then Color3.fromRGB(98, 52, 190) else Color3.fromRGB(20, 120, 130), if gems then Color3.fromRGB(132, 78, 226) else Color3.fromRGB(34, 158, 160), -8, V(0, 3, 0))
	local name = (if gems then "PackGem" else "PackCoin") .. what:sub(-1)
	local toy = Toy[name]
	local rest = toy:GetAttribute("Rest")
	local scale = 7.2 / math.max(toy.Size.X, toy.Size.Y)
	put(name, O * C(0, 3, 4) * A(0.25, 0, 0) * A(0, math.rad(188), 0) * C(-rest.Position * scale), scale)
end
folder.Parent = workspace
workspace.CurrentCamera.FieldOfView = 35 -- a longer lens; 70 is Studio's own
return "posed " .. what
