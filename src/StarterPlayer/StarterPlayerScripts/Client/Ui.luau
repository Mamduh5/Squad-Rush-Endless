--!strict
-- The look of every screen: chunky outlined panels and buttons, 3D icons, one type scale.
local TweenService = game:GetService("TweenService")
local Toy = game.ReplicatedStorage:WaitForChild("Toy")

local Ui = {}
local rgb = Color3.fromRGB
-- Army-green moulded trays with cream labels: the colours of the box the toys came in.
Ui.INK, Ui.PANEL, Ui.CARD, Ui.WELL = rgb(24, 44, 36), rgb(52, 116, 66), rgb(74, 150, 82), rgb(34, 82, 52)
Ui.WHITE, Ui.SOFT, Ui.PAPER = rgb(255, 255, 255), rgb(214, 240, 200), rgb(255, 244, 214)
Ui.BLUE, Ui.GREEN, Ui.GOLD = rgb(48, 146, 255), rgb(104, 212, 66), rgb(255, 204, 56)
Ui.RED, Ui.PURPLE, Ui.ORANGE, Ui.GREY = rgb(244, 78, 78), rgb(168, 98, 246), rgb(255, 142, 40), rgb(112, 132, 122)
Ui.TITLE = Font.new("rbxasset://fonts/families/FredokaOne.json")
Ui.BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)

function Ui.make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		o.BackgroundColor3 = Ui.PANEL
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		o.BackgroundTransparency = 1
		o.FontFace = Ui.BODY
		o.TextColor3 = Ui.WHITE
		o.Text = ""
	end
	if o:IsA("GuiButton") then
		o.AutoButtonColor = false
	end
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local make = Ui.make

function Ui.round(o: Instance, px: number)
	make("UICorner", { CornerRadius = UDim.new(0, px) }, o)
end

-- On text this outlines the letters; on a frame it draws a border.
function Ui.outline(o: Instance, thickness: number, color: Color3?): UIStroke
	return make("UIStroke", { Thickness = thickness, Color = color or Ui.INK }, o)
end

function Ui.border(o: Instance, thickness: number, color: Color3?): UIStroke
	return make("UIStroke", { Thickness = thickness, Color = color or Ui.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

function Ui.shade(o: Instance)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(206, 210, 226)) }, o)
end

function Ui.text(parent: Instance, words: string, size: number, props: { [string]: any }?, stroke: number?): TextLabel
	local t = make("TextLabel", { Text = words, TextSize = size, FontFace = Ui.TITLE }, nil)
	for k, v in props or {} do
		t[k] = v
	end
	if stroke then
		Ui.outline(t, stroke)
	end
	t.Parent = parent
	return t
end

function Ui.pop(o: GuiObject, from: number?)
	local s = o:FindFirstChild("Pop") :: any or make("UIScale", { Name = "Pop" }, o)
	s.Scale = from or 1.2
	TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- A raised button: a dark lip below, a lighter face that sinks when pressed.
-- Returns the button and its face; put content on the face.
function Ui.button(parent: Instance, props: { [string]: any }, color: Color3, action: () -> ()): (TextButton, TextLabel)
	local b = make("TextButton", { BackgroundTransparency = 0, BackgroundColor3 = color:Lerp(Ui.INK, 0.45) }, nil)
	for k, v in props do
		b[k] = v
	end
	Ui.round(b, 14)
	Ui.border(b, 3)
	local face = make("TextLabel", { Name = "Face", Size = UDim2.new(1, 0, 1, -6), BackgroundTransparency = 0, BackgroundColor3 = color, FontFace = Ui.TITLE, TextSize = 24, RichText = true }, b)
	Ui.round(face, 14)
	Ui.shade(face)
	Ui.outline(face, 2.5)
	local function press(down: boolean)
		face.Position = UDim2.fromOffset(0, if down then 5 else 0)
	end
	b.MouseButton1Down:Connect(function() press(true) end)
	b.MouseButton1Up:Connect(function() press(false) end)
	b.MouseLeave:Connect(function() press(false) end)
	b.Activated:Connect(action)
	b.Parent = parent
	return b, face
end

function Ui.paint(b: any, color: Color3)
	b.BackgroundColor3 = color:Lerp(Ui.INK, 0.45)
	b.Face.BackgroundColor3 = color
end

local VIEWS: { [string]: { CFrame } } = {
	Coin = { CFrame.Angles(0, math.rad(152), 0) }, Gem = { CFrame.Angles(math.rad(-14), math.rad(20), 0) },
	GunRifle = { CFrame.Angles(math.rad(10), math.rad(-68), 0) }, GunShotgun = { CFrame.Angles(math.rad(10), math.rad(-68), 0) },
	GunMachineGun = { CFrame.Angles(math.rad(10), math.rad(-62), 0) }, GunSniper = { CFrame.Angles(math.rad(10), math.rad(-68), 0) },
	GunRocket = { CFrame.Angles(math.rad(10), math.rad(-62), 0) },
}

local SOLDIER = { "SoldierBody", "SoldierArmsRifle", "SoldierLegL", "SoldierLegR" }
local GROUPS: { [string]: any } = {
	Soldier = { pieces = SOLDIER, turn = math.rad(207), middle = 1.75, reach = 1.8 },
	Trophy = { pieces = SOLDIER, turn = math.rad(207), middle = 1.75, reach = 1.8 },
	Helmet = { pieces = { "SoldierBody" }, turn = math.rad(200), middle = 2.72, reach = 0.92 },
	Brute = { pieces = { "BruteBody" }, turn = math.rad(190), middle = 2.86, reach = 0.98 },
	Destroyer = { pieces = { "DestroyerHull", "DestroyerJaw", "DestroyerTurret", "DestroyerGun" }, turn = math.rad(200), middle = 2.2, reach = 3 },
	PackCoin1 = { pieces = { "PackCoin1" }, turn = math.rad(180), tip = 0.28, middle = 1.0, reach = 2.7 },
	PackCoin2 = { pieces = { "PackCoin2" }, turn = math.rad(180), tip = 0.2, middle = 2.6, reach = 3.5 },
	PackCoin3 = { pieces = { "PackCoin3" }, turn = math.rad(172), tip = 0.24, middle = 2.9, reach = 4.6 },
	PackGem1 = { pieces = { "PackGem1" }, turn = math.rad(180), tip = 0.2, middle = 2.2, reach = 2.8 },
	PackGem2 = { pieces = { "PackGem2" }, turn = math.rad(170), tip = 0.3, middle = 2.4, reach = 3.4 },
	PackGem3 = { pieces = { "PackGem3" }, turn = math.rad(168), tip = 0.16, middle = 2.7, reach = 4.2 },
	Automaton = { pieces = { "AutomatonHead" }, turn = math.rad(195), middle = 4.4, reach = 1.25 },
	Tank = { pieces = { "TankHull", "TankTurret", "TankGun" }, turn = math.rad(222), middle = 1.9, reach = 3.4 },
}

-- A picture of a real game model. Drawn once, so it costs nothing per frame.
function Ui.icon(parent: Instance, name: string, props: { [string]: any }, zoom: number?): ViewportFrame
	local v = make("ViewportFrame", { BackgroundTransparency = 1, Ambient = rgb(190, 190, 200), LightColor = rgb(255, 255, 255), LightDirection = Vector3.new(-1, -1.4, -1.2) }, nil)
	for k, value in props do
		v[k] = value
	end
	local reach = 0
	local group = GROUPS[name]
	if group then
		for _, piece in group.pieces do
			local p = Toy:WaitForChild(piece):Clone()
			p.CFrame = CFrame.Angles(group.tip or 0, 0, 0) * CFrame.Angles(0, group.turn, 0) * CFrame.new(0, -group.middle, 0) * p:GetAttribute("Rest")
			p.Parent = v
		end
		reach = group.reach
	else
		local p = Toy:WaitForChild(name):Clone()
		p.CFrame = VIEWS[name][1]
		p.Parent = v
		reach = if name:sub(1, 3) == "Gun" then p.Size.Z * 0.46 else math.max(p.Size.Y, p.Size.Z) * 0.56
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.new(0, 0, reach / (zoom or 1) / math.tan(math.rad(15)) + 0.6)
	camera.Parent = v
	v.CurrentCamera = camera
	v.Parent = parent
	return v
end

-- A dark pill holding an icon and a number.
function Ui.pill(parent: Instance, icon: string, color: Color3, props: { [string]: any }): (GuiObject, TextLabel)
	local pill = make("Frame", { Size = UDim2.fromOffset(150, 44), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.12 }, nil)
	for k, v in props do
		pill[k] = v
	end
	Ui.round(pill, 22)
	Ui.border(pill, 3, color)
	Ui.icon(pill, icon, { Position = UDim2.fromOffset(-10, -6), Size = UDim2.fromOffset(56, 56), ZIndex = 2 })
	local t = Ui.text(pill, "0", 25, { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -56, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color }, 2)
	pill.Parent = parent
	return pill, t
end

function Ui.bar(parent: Instance, props: { [string]: any }, color: Color3): (GuiObject, GuiObject)
	local well = make("Frame", { BackgroundColor3 = Ui.INK }, nil)
	for k, v in props do
		well[k] = v
	end
	Ui.round(well, 9)
	Ui.border(well, 2)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color }, well)
	Ui.round(fill, 9)
	Ui.shade(fill)
	well.Parent = parent
	return well, fill
end

return Ui
