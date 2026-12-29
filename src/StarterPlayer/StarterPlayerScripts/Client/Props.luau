--!strict
-- Gates, crates and barricades. They appear shortly before they matter and are
-- removed once passed, so a stage of any number holds the same few objects.
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local World = require(script.Parent.World)

local Props = {}
local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local AHEAD, BEHIND = 135, 14
local GLASS = 0.42
local CHOOSE = 62 -- from here on the row shows which gate the squad will take

local folder = Instance.new("Folder")
folder.Name = "Props"
Props.root = folder
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

local GOOD, GOOD_GLASS = rgb(44, 138, 255), rgb(96, 184, 255)
local BAD, BAD_GLASS = rgb(238, 54, 62), rgb(255, 112, 104)
local CREAM = rgb(255, 246, 222)

local live: { [string]: any } = {}
local layout: any
local cursor = { rows = 1, crates = 1, hazards = 1 }

local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
	p.Parent = parent
	return p
end

local function label(parent: Instance, text: string, color: Color3, stroke: Color3, thickness: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.FontFace = FONT
	t.Text, t.TextColor3 = text, color
	t.Parent = parent
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = stroke, thickness
	s.Parent = t
	return t
end

local function isGood(gate: any): boolean
	return gate.op == "+" or gate.op == "x"
end

local function buildRow(index: number, row: any)
	local m = Instance.new("Model")
	m.Name = "Row" .. index
	local view = { model = m, z = row.z, gates = {} }
	for i, g in row.gates do
		local good = isGood(g)
		local frame, glass = if good then GOOD else BAD, if good then GOOD_GLASS else BAD_GLASS
		local width, height = g.half * 2 - 0.5, 6.4
		local at = C(g.x, 0, -row.z)
		-- Toy posts, a clear plastic pane and a striped bar across the top.
		local pane = part(V(width - 0.9, height, 0.25), at * C(0, height / 2 + 0.2, 0), glass, Enum.Material.SmoothPlastic, m)
		pane.Transparency = GLASS
		for _, side in { -1, 1 } do
			World.toy(if good then "GatePostGood" else "GatePostBad", at * C(side * (width / 2 - 0.3), 0, 0), 0.92, m)
		end
		part(V(width - 0.5, 0.8, 0.8), at * C(0, height + 0.35, 0), frame, Enum.Material.SmoothPlastic, m)
		part(V(width - 0.5, 0.22, 0.86), at * C(0, height + 0.35, 0), CREAM, Enum.Material.SmoothPlastic, m)
		-- The lit carpet in front grows under the gate the squad is heading for.
		local mat = part(V(width - 0.6, 0.05, 2.6), at * C(0, 0.06, 1.4), frame, Enum.Material.Neon, m)
		mat.Transparency = 0.45
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 15 -- TextScaled stops at 100 px, so fewer pixels mean bigger text
		gui.LightInfluence = 0
		gui.AlwaysOnTop = false
		gui.Parent = pane
		local t = label(gui, Rules.gateText(g.op, g.value), Color3.new(1, 1, 1), if good then rgb(14, 56, 130) else rgb(116, 16, 26), 4)
		t.Size, t.Position = UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.03, 0.07)
		view.gates[i] = { pane = pane, mat = mat, x = g.x, half = g.half, width = width - 0.6, glow = 0, text = t }
	end
	m.Parent = folder
	return view
end

local REWARD = {
	army = { rgb(92, 214, 110), rgb(16, 78, 34) },
	fire = { rgb(255, 176, 60), rgb(112, 52, 8) },
}

local function buildCrate(index: number, crate: any)
	local m = Instance.new("Model")
	m.Name = "Crate" .. index
	local mesh = World.toy(if crate.reward == "army" then "CrateArmy" else "CrateFire", C(crate.x, 0, -crate.z) * CFrame.Angles(0, math.pi, 0), 0.98, m)
	mesh.CastShadow = true
	m.PrimaryPart = mesh
	local style = REWARD[crate.reward]
	-- A coloured pad and band say what is inside from far away.
	local pad = part(V(5.4, 0.08, 5.4), C(crate.x, 0.05, -crate.z), style[1], Enum.Material.Neon, m)
	pad.Transparency = 0.35
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7.5, 4.4)
	gui.StudsOffsetWorldSpace = V(0, 5.6, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Adornee = mesh
	gui.Parent = m
	local title = label(gui, if crate.reward == "army" then "+" .. Rules.format(crate.value) else `POWER +{math.floor(crate.value * 100 + 0.5)}%`, style[1], style[2], 3)
	title.Size = UDim2.fromScale(1, 0.56)
	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0.5, 0)
	back.Position, back.Size = UDim2.fromScale(0.5, 0.64), UDim2.fromScale(0.8, 0.26)
	back.BackgroundColor3, back.BorderSizePixel = rgb(26, 30, 46), 0
	back.Parent = gui
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.5, 0)
	local fill = Instance.new("Frame")
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), style[1], 0
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)
	m.Parent = folder
	return { model = m, z = crate.z, fill = fill, mesh = mesh, base = m:GetPivot(), kick = 0 }
end

local function buildHazard(index: number, h: any)
	local m = Instance.new("Model")
	m.Name = "Barricade" .. index
	local count = math.max(1, math.round(h.half * 2 / 4.4))
	local scale = h.half * 2 / count / 4.6
	for i = 1, count do
		World.toy("Barricade", C(h.x - h.half + (i - 0.5) * h.half * 2 / count, 0, -h.z) * CFrame.Angles(0, math.pi, 0), scale, m).CastShadow = true
	end
	local warn = part(V(h.half * 2, 0.06, 4.4), C(h.x, 0.05, -h.z + 1), rgb(255, 84, 60), Enum.Material.Neon, m)
	warn.Transparency = 0.55
	m.Parent = folder
	return { model = m, z = h.z }
end

local BUILD = { rows = buildRow, crates = buildCrate, hazards = buildHazard }

function Props.start(newLayout: any)
	Props.clear()
	layout = newLayout
	cursor = { rows = 1, crates = 1, hazards = 1 }
end

function Props.clear()
	for key, view in live do
		view.model:Destroy()
		live[key] = nil
	end
end

function Props.remove(kind: string, id: number)
	local view = live[kind .. id]
	if view then
		view.model:Destroy()
		live[kind .. id] = nil
	end
end

function Props.crateHit(id: number, share: number)
	local view = live["crates" .. id]
	if view then
		view.fill.Size = UDim2.fromScale(math.max(0.04, share), 1)
		view.kick = 1
	end
end

-- The chosen gate shatters upward; the rest of the row fades with it.
function Props.gateTaken(row: number, gate: number)
	local view = live["rows" .. row]
	if view then
		view.taken = gate
		view.time = 0
	end
end

function Props.update(z: number, dt: number, x: number)
	if layout then
		for kind, build in BUILD do
			local list = layout[kind]
			while list[cursor[kind]] and list[cursor[kind]].z - z < AHEAD do
				local id = cursor[kind]
				live[kind .. id] = build(id, list[id])
				cursor[kind] += 1
			end
		end
	end
	for key, view in live do
		if view.kick and view.kick > 0 then
			view.kick = math.max(0, view.kick - dt * 8)
			view.mesh.Material = if view.kick > 0.55 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			view.model:PivotTo(view.base * C(0, view.kick * 0.12, -view.kick * 0.3))
		end
		if view.gates and not view.taken and view.z - z < CHOOSE and view.z > z then
			for _, g in view.gates do
				local on = math.abs(x - g.x) <= g.half
				g.glow += ((if on then 1 else 0) - g.glow) * (1 - math.exp(-16 * dt))
				g.pane.Transparency = GLASS + 0.26 - 0.44 * g.glow
				g.text.TextTransparency = 0.35 * (1 - g.glow)
				local long = 2.6 + 9 * g.glow
				g.mat.Size = V(g.width, 0.05, long)
				g.mat.CFrame = C(g.x, 0.06, -view.z + 0.1 + long / 2)
				g.mat.Transparency = 0.7 - 0.45 * g.glow
			end
		end
		if view.taken then
			view.time += dt * 5
			local pane = view.gates[view.taken].pane
			pane.Transparency = GLASS + 0.58 * math.min(1, view.time)
			pane.Size += V(dt * 8, dt * 8, 0)
			if view.time > 1 then
				pane:ClearAllChildren()
			end
		end
		if view.z < z - BEHIND then
			view.model:Destroy()
			live[key] = nil
		end
	end
end

return Props
