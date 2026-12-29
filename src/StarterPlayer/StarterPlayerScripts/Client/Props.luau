--!strict
-- Gates, crates, walls, barricades, dividers, bridges and the train. They appear shortly before they matter and are
-- removed once passed, so a stage of any number holds the same few objects.
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local World = require(script.Parent.World)

local Props = {}
local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local AHEAD, BEHIND = 135, 14
local GLASS = 0.62
local CHOOSE = 62 -- from here on the row shows which gate the squad will take

local folder = Instance.new("Folder")
folder.Name = "Props"
Props.root = folder
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

local GOOD, GOOD_GLASS = rgb(44, 138, 255), rgb(96, 184, 255)
local BAD, BAD_GLASS = rgb(238, 54, 62), rgb(255, 112, 104)
local BOARD_GOOD, BOARD_BAD = rgb(22, 119, 255), rgb(224, 38, 46)
local CREAM = rgb(255, 246, 222)

local live: { [string]: any } = {}
local layout: any
local cursor = { rows = 1, crates = 1, hazards = 1, roads = 1, trains = 1 }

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

local function healthBar(gui: Instance, y: number, height: number, width: number, color: Color3): Frame
	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0.5, 0)
	back.Position, back.Size = UDim2.fromScale(0.5, y), UDim2.fromScale(width, height)
	back.BackgroundColor3, back.BorderSizePixel = rgb(26, 30, 46), 0
	back.Parent = gui
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.5, 0)
	local fill = Instance.new("Frame")
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), color, 0
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)
	return fill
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
		local bars = {}
		local pane = part(V(width - 0.9, height, 0.25), at * C(0, height / 2 + 0.2, 0), glass, Enum.Material.SmoothPlastic, m)
		pane.Transparency = GLASS
		-- The number stands on a solid board above everybody's heads.
		local tallBoard = if g.grow then 4.9 else 3.7
		local board = part(V(width - 1.1, tallBoard, 0.4), at * C(0, height + 0.7 + tallBoard / 2, 0), if good then BOARD_GOOD else BOARD_BAD, Enum.Material.SmoothPlastic, m)
		part(V(width - 0.6, tallBoard + 0.5, 0.3), board.CFrame * C(0, 0, -0.12), CREAM, Enum.Material.SmoothPlastic, m)
		for _, side in { -1, 1 } do
			World.toy(if good then "GatePostGood" else "GatePostBad", at * C(side * (width / 2 - 0.3), 0, 0), 0.92, m)
		end
		bars[1] = part(V(width - 0.5, 0.8, 0.8), at * C(0, height + 0.35, 0), frame, Enum.Material.SmoothPlastic, m)
		part(V(width - 0.5, 0.22, 0.86), at * C(0, height + 0.35, 0), CREAM, Enum.Material.SmoothPlastic, m)
		-- The lit carpet in front grows under the gate the squad is heading for.
		local mat = part(V(width - 0.6, 0.05, 2.6), at * C(0, 0.06, 1.4), frame, Enum.Material.Neon, m)
		mat.Transparency = 0.45
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 24
		gui.LightInfluence = 0
		gui.AlwaysOnTop = false
		gui.Parent = board
		local t = label(gui, Rules.gateText(g.op, g.value), Color3.new(1, 1, 1), if good then rgb(14, 56, 130) else rgb(116, 16, 26), 4)
		t.Size, t.Position = UDim2.fromScale(0.96, 0.96), UDim2.fromScale(0.02, 0.02)
		local gate: any = { gui = gui, board = board, pane = pane, mat = mat, x = g.x, half = g.half, width = width - 0.6, glow = 0, text = t, good = good, bars = bars, kick = 0 }
		if g.grow then
			-- A golden frame and a sign: this one counts up while it is shot.
			t.Size, t.Position = UDim2.fromScale(0.96, 0.7), UDim2.fromScale(0.02, 0.29)
			local tag = label(gui, "SHOOT ME!", rgb(255, 220, 84), rgb(92, 44, 8), 3)
			tag.Size, tag.Position = UDim2.fromScale(0.9, 0.27), UDim2.fromScale(0.05, 0.03)
			gate.tag, gate.max, gate.low = tag, g.grow.max, if g.op == "-" then -g.value else g.value
			-- What it can become stands beside what it is.
			t.Size, t.Position = UDim2.fromScale(0.56, 0.52), UDim2.fromScale(0.02, 0.27)
			local most = label(gui, "→ +" .. Rules.format(g.grow.max), rgb(255, 224, 92), rgb(14, 36, 90), 3)
			most.Size, most.Position = UDim2.fromScale(0.4, 0.34), UDim2.fromScale(0.58, 0.37)
			gate.fill = healthBar(gui, 0.82, 0.13, 0.92, rgb(255, 206, 52))
			gate.fill.Size = UDim2.fromScale(0.02, 1)
			bars[1].Color = rgb(255, 206, 52)
			for _, side in { -1, 1 } do
				part(V(0.5, height, 0.5), at * C(side * (width / 2 - 0.9), height / 2 + 0.2, 0.2), rgb(255, 206, 52), Enum.Material.SmoothPlastic, m)
			end
		end
		if g.note then
			-- A gate that costs soldiers says what they buy.
			t.Size = UDim2.fromScale(0.96, 0.6)
			local note = label(gui, `POWER +{math.floor(g.note * 100 + 0.5)}%`, rgb(255, 214, 84), rgb(92, 24, 8), 3)
			note.Size, note.Position = UDim2.fromScale(0.92, 0.36), UDim2.fromScale(0.04, 0.61)
		end
		view.gates[i] = gate
	end
	m.Parent = folder
	return view
end

local REWARD = {
	army = { rgb(92, 214, 110), rgb(16, 78, 34) },
	fire = { rgb(255, 176, 60), rgb(112, 52, 8) },
	coins = { rgb(255, 224, 92), rgb(104, 62, 6) },
}
local BOX = { army = "CrateArmy", fire = "CrateFire", coins = "CrateCoin" }

-- One piece of a block wall. The bar is as long as the wall is strong.
local function buildWall(index: number, crate: any): any
	local m = Instance.new("Model")
	m.Name = "Wall" .. index
	local count = math.round(crate.half / 2)
	local meshes = {}
	for i = 1, count do
		local mesh = World.toy(if crate.thick then "WallThick" else "WallThin", C(crate.x - crate.half + i * 4 - 2, 0, -crate.z), if crate.thick then 1.02 else 1.04, m)
		mesh.CastShadow = true
		meshes[i] = mesh
	end
	m.PrimaryPart = meshes[1]
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(crate.half * 1.6, 0.9)
	gui.StudsOffsetWorldSpace = V(0, 6.6, 0)
	gui.LightInfluence = 0
	local anchor = part(V(0.2, 0.2, 0.2), C(crate.x, 0.4, -crate.z), CREAM, Enum.Material.SmoothPlastic, m)
	anchor.Transparency = 1
	gui.Adornee = anchor
	gui.Parent = m
	local fill = healthBar(gui, 0, 1, if crate.thick then 1 else 0.5, if crate.thick then rgb(255, 92, 80) else rgb(255, 206, 80))
	m.Parent = folder
	return { model = m, z = crate.z, fill = fill, mesh = meshes[1], base = m:GetPivot(), kick = 0 }
end

local function buildCrate(index: number, crate: any)
	if crate.wall then
		return buildWall(index, crate)
	end
	local m = Instance.new("Model")
	m.Name = "Crate" .. index
	local mesh = World.toy(BOX[crate.reward], C(crate.x, 0, -crate.z) * CFrame.Angles(0, math.pi, 0), 0.98, m)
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
	local title = label(gui, Props.prize(layout.stage, crate.reward, crate.value), style[1], style[2], 3)
	title.Size = UDim2.fromScale(1, 0.56)
	local fill = healthBar(gui, 0.64, 0.26, 0.8, style[1])
	m.Parent = folder
	return { model = m, z = crate.z, fill = fill, mesh = mesh, base = m:GetPivot(), kick = 0, tag = gui }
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

-- What a crate gives, as text.
function Props.prize(stage: number, reward: string, value: number): string
	return if reward == "army" then "+" .. Rules.format(value)
		elseif reward == "coins" then `COINS +{Rules.format(Rules.lootCoins(stage, value))}`
		else `POWER +{math.floor(value * 100 + 0.5)}%`
end

-- A divider: a kerb of blocks with an arrow sign at its nose. A bridge: rulers laid over the gap,
-- with bright posts where the road narrows.
local function buildRoad(index: number, road: any)
	local m = Instance.new("Model")
	m.Name = (if road.kind == "split" then "Divider" else "Bridge") .. index
	local long = road.to - road.from
	if road.kind == "split" then
		World.toy("Fork", C(0, 0, -road.from), 0.8, m).CastShadow = true
		local count = math.floor((long - 1.5) / 5.5)
		for i = 1, count do
			World.toy("Divider", C(0, 0, -(road.from + 1.6 + (i - 0.5) * 5.5)), 1, m)
		end
		-- Two painted arrows part in front of it: here the squad has to pick its side.
		for _, side in { -1, 1 } do
			for k = 0, 2 do
				local spot = C(side * (3 + k * 2.6), 0.07, -(road.from - 11 + k * 1.1))
				part(V(0.7, 0.05, 2.6), spot * CFrame.Angles(0, side * -0.5, 0) * C(0, 0, 0.95), rgb(255, 206, 52), Enum.Material.Neon, m)
				part(V(0.7, 0.05, 2.6), spot * CFrame.Angles(0, side * -2.1, 0) * C(0, 0, 0.95), rgb(255, 206, 52), Enum.Material.Neon, m)
			end
		end
	else
		local count = math.max(1, math.round(long / 22))
		for i = 1, count do
			local plank = World.toy(if layout.theme == "railway" then "PlankBridge" else "RulerBridge", C(0, 0, -(road.from + (i - 0.5) * long / count)), 1, m)
			plank.Size = V(plank.Size.X, plank.Size.Y, long / count + 0.1)
		end
		for _, side in { -1, 1 } do
			for _, z in { road.from - 0.5, road.to + 0.5 } do
				World.toy("GatePostBad", C(side * (road.half + 0.8), 0, -z), 0.62, m)
			end
			-- Low rails guide the squad into the mouth.
			local from, to = V(side * (Rules.ROAD_HALF + 0.4), 0.6, -(road.from - 13)), V(side * (road.half + 0.8), 0.6, -(road.from - 0.5))
			part(V(0.7, 0.7, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), rgb(255, 92, 80), Enum.Material.SmoothPlastic, m)
			part(V(0.74, 0.24, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), CREAM, Enum.Material.SmoothPlastic, m)
		end
	end
	m.Parent = folder
	return { model = m, z = road.to, from = road.from }
end

-- Rails across the battlefield, and the train that runs along them. Red light means: not here.
local T = Rules.TRAIN
local cars: { any } = {}
local function buildTrain(index: number, train: any)
	local m = Instance.new("Model")
	m.Name = "Train" .. index
	for i = 0, 10 do
		local rail = World.toy("Track", C(train.x, 0.05, -(train.z - 36 + i * 11)), 1, m)
		rail.Name = "Rail"
	end
	local warn = part(V(T.half * 2, 0.06, 121), C(train.x, 0.06, -(train.z + 19)), rgb(255, 60, 50), Enum.Material.Neon, m)
	warn.Transparency = 1
	for _, side in { -1, 1 } do
		World.toy("CrossSign", C(side * (Rules.ROAD_HALF + 2.4), 0, -(train.z - 12)) * CFrame.Angles(0, math.pi, 0), 1.1, m)
	end
	m.Parent = folder
	return { model = m, z = train.z + 70, from = train.z, spec = train, warn = warn, time = 0 }
end

-- on: the train is on its way. z: where the squad is drawn now.
function Props.drawTrain(on: any, index: number, z: number, dt: number)
	local view = live["trains" .. index]
	if not on or not view then
		for _, car in cars do
			car.part.CFrame = C(0, -400, 0)
		end
		return
	end
	if #cars == 0 then
		for i, name in { "TrainEngine", "TrainCoal", "TrainToys" } do
			local p = World.toy(name, C(), 1, folder)
			p.CastShadow = true
			cars[i] = { part = p, rest = p:GetAttribute("Rest"), back = ({ 6.6, 17.8, 27.6 })[i] }
		end
	end
	view.time += dt
	view.warn.Transparency = if view.time % 0.36 < 0.18 then 0.35 else 0.7
	local head = view.spec.z + (view.spec.z - z) * T.speed / Rules.ADVANCE
	for i, car in cars do
		car.part.CFrame = C(view.spec.x, 0.3 + math.abs(math.sin(view.time * 17 + i)) * 0.12, -(head + car.back)) * CFrame.Angles(0, math.pi, math.sin(view.time * 13 + i) * 0.02) * car.rest
	end
	Props.stack = C(view.spec.x, 9, -(head + 3)).Position -- smoke comes out here
end

local BUILD: { [string]: (number, any) -> any } = { rows = buildRow, crates = buildCrate, hazards = buildHazard, roads = buildRoad, trains = buildTrain }

function Props.start(newLayout: any)
	Props.clear()
	layout = newLayout
	cursor = { rows = 1, crates = 1, hazards = 1, roads = 1, trains = 1 }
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

-- A growing gate was shot: show its new number. It turns blue the moment it stops hurting.
function Props.gateHit(row: number, gate: number, op: string, value: number, stepped: boolean, full: boolean)
	local view = live["rows" .. row]
	local g = view and view.gates[gate]
	if not g then
		return
	end
	g.kick = math.max(g.kick, if stepped then 1 else 0.4)
	if stepped then
		g.text.Text = Rules.gateText(op, value)
		g.fill.Size = UDim2.fromScale(math.clamp(((if op == "-" then -value else value) - g.low) / math.max(1, g.max - g.low), 0.02, 1), 1)
		if not g.good and (op == "+" or value == 0) then
			g.good = true
			g.pane.Color, g.mat.Color, g.board.Color = GOOD_GLASS, GOOD, BOARD_GOOD
			g.text:FindFirstChildOfClass("UIStroke").Color = rgb(14, 56, 130)
		end
	end
	if full and g.tag.Text ~= "MAX!" then
		g.tag.Text = "MAX!"
	end
end

-- The row bursts and is gone before the soldiers reach it: nothing may cover the army now.
function Props.gateTaken(row: number, gate: number)
	local view = live["rows" .. row]
	if view then
		view.taken = gate
		view.time = 0
		for _, g in view.gates do
			g.gui.Enabled = false
		end
	end
end

function Props.update(z: number, dt: number, x: number)
	if layout then
		for kind, build in BUILD do
			local list = layout[kind]
			while list[cursor[kind]] and (list[cursor[kind]].from or list[cursor[kind]].z) - z < AHEAD do
				local id = cursor[kind]
				live[kind .. id] = build(id, list[id])
				cursor[kind] += 1
			end
		end
	end
	-- The next row; what lies behind it keeps its labels to itself until that is passed.
	local first = math.huge
	for _, view in live do
		if view.gates and not view.taken then
			first = math.min(first, view.z)
		end
	end
	for key, view in live do
		if view.kick and view.kick > 0 then
			view.kick = math.max(0, view.kick - dt * 8)
			view.mesh.Material = if view.kick > 0.55 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			view.model:PivotTo(view.base * C(0, view.kick * 0.12, -view.kick * 0.3))
		end
		if view.gates then
			for _, g in view.gates do
				if g.kick > 0 then
					g.kick = math.max(0, g.kick - dt * 7)
					g.text.Rotation = math.sin(g.kick * 9) * g.kick * 4
					g.bars[1].Material = if g.kick > 0.5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				end
			end
		end
		if view.tag then
			view.tag.Enabled = view.z < first or first - z > CHOOSE -- never over the numbers of a gate
		end
		if view.gates and not view.taken and view.z - z < CHOOSE and view.z > z then
			for _, g in view.gates do
				local on = math.abs(x - g.x) <= g.half
				g.glow += ((if on then 1 else 0) - g.glow) * (1 - math.exp(-16 * dt))
				g.pane.Transparency = GLASS + 0.12 - 0.3 * g.glow
				local long = 2.6 + 9 * g.glow
				g.mat.Size = V(g.width, 0.05, long)
				g.mat.CFrame = C(g.x, 0.06, -view.z + 0.1 + long / 2)
				g.mat.Transparency = 0.7 - 0.45 * g.glow
			end
		end
		if view.taken then
			view.time += dt * 6
			for _, p in view.model:GetChildren() do
				if p:IsA("BasePart") then
					p.Transparency = math.max(p.Transparency, math.min(1, view.time))
				end
			end
			if view.time >= 1 then
				view.model:Destroy()
				live[key] = nil
				continue
			end
		end
		if view.z < z - BEHIND then
			view.model:Destroy()
			live[key] = nil
		end
	end
end

return Props
