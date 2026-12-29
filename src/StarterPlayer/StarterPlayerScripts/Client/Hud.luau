--!strict
-- One interface for the whole loop. Between stages a single sheet shows the result,
-- upgrades, weapons and one big button. During a stage only the essentials remain.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Rules = require(game.ReplicatedStorage.Shared.Rules)

local Hud = {}
local rgb = Color3.fromRGB
local INK, PANEL, CARD = rgb(20, 25, 42), rgb(30, 37, 60), rgb(46, 56, 88)
local WHITE, SOFT = rgb(255, 255, 255), rgb(176, 188, 218)
local BLUE, GREEN, GOLD, RED = rgb(56, 142, 255), rgb(66, 200, 96), rgb(255, 204, 64), rgb(240, 82, 82)
local TITLE = Font.new("rbxasset://fonts/families/FredokaOne.json")
local BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

Hud.onStart = nil :: any
Hud.onBuy = nil :: any
Hud.onSelect = nil :: any
Hud.onRetreat = nil :: any
Hud.onMute = nil :: any

local gui: ScreenGui
local scale: UIScale
local ui: { [string]: any } = {}

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		o.BackgroundColor3 = PANEL
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		o.BackgroundTransparency = 1
		o.FontFace = BODY
		o.TextColor3 = WHITE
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

local function round(o: Instance, px: number)
	make("UICorner", { CornerRadius = UDim.new(0, px) }, o)
end

local function outline(o: Instance, thickness: number, color: Color3?)
	return make("UIStroke", { Thickness = thickness, Color = color or INK }, o)
end

local function pressable(button: GuiButton, action: () -> ())
	local s = make("UIScale", {}, button)
	local function to(value: number)
		TweenService:Create(s, TweenInfo.new(0.08), { Scale = value }):Play()
	end
	button.MouseButton1Down:Connect(function() to(0.95) end)
	button.MouseButton1Up:Connect(function() to(1) end)
	button.MouseLeave:Connect(function() to(1) end)
	button.Activated:Connect(action)
end

local function pop(o: GuiObject)
	local s = o:FindFirstChildOfClass("UIScale") or make("UIScale", {}, o)
	s.Scale = 1.18
	TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

--------------------------------------------------------------------- building
local function buildPlay()
	local play = make("Frame", { Name = "Play", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)
	ui.play = play

	local top = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(440, 52), BackgroundTransparency = 1 }, play)
	ui.top = top
	ui.stageText = make("TextLabel", { Size = UDim2.new(1, 0, 0, 24), FontFace = TITLE, TextSize = 24 }, top)
	outline(ui.stageText, 2.5)
	local bar = make("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = INK }, top)
	round(bar, 8)
	outline(bar, 2)
	ui.progress = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = BLUE }, bar)
	round(ui.progress, 8)
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.9, 0.5), Size = UDim2.fromOffset(4, 16), BackgroundColor3 = RED }, bar)

	ui.boss = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(560, 40), BackgroundTransparency = 1, Visible = false }, play)
	ui.bossName = make("TextLabel", { Size = UDim2.new(1, 0, 0, 20), FontFace = TITLE, TextSize = 20, Text = "BRUTE", TextColor3 = rgb(255, 214, 206) }, ui.boss)
	outline(ui.bossName, 2)
	local bb = make("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = INK }, ui.boss)
	round(bb, 9)
	outline(bb, 2)
	ui.bossBar = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = RED }, bb)
	round(ui.bossBar, 9)

	ui.power = make("TextLabel", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -18), Size = UDim2.fromOffset(230, 38), BackgroundTransparency = 0.2,
		BackgroundColor3 = INK, TextSize = 19, RichText = true,
	}, play)
	round(ui.power, 12)

	ui.retreat = make("TextButton", {
		Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(104, 44), BackgroundTransparency = 0.2, BackgroundColor3 = INK, Text = "Retreat", TextSize = 19,
	}, play)
	round(ui.retreat, 12)
	pressable(ui.retreat, function() Hud.onRetreat() end)

	ui.hint = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(620, 40), BackgroundTransparency = 0.15,
		BackgroundColor3 = INK, TextScaled = true, Visible = false,
	}, play)
	make("UITextSizeConstraint", { MaxTextSize = 24 }, ui.hint)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, ui.hint)
	round(ui.hint, 16)
end

local function upgradeCard(parent: Instance, x: number, kind: string, title: string)
	local card = make("TextButton", { Position = UDim2.new(x, if x > 0 then 6 else 0, 0, 0), Size = UDim2.new(0.5, -6, 1, 0), BackgroundTransparency = 0, BackgroundColor3 = CARD }, parent)
	round(card, 14)
	make("TextLabel", { Position = UDim2.fromOffset(16, 9), Size = UDim2.new(1, -124, 0, 22), Text = title, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = SOFT }, card)
	local value = make("TextLabel", { Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -124, 0, 34), FontFace = TITLE, TextSize = 28, RichText = true, TextXAlignment = Enum.TextXAlignment.Left }, card)
	local price = make("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(96, 48), BackgroundTransparency = 0, BackgroundColor3 = GREEN, FontFace = TITLE, TextSize = 23 }, card)
	round(price, 12)
	pressable(card, function() Hud.onBuy(kind) end)
	ui[kind] = { card = card, value = value, price = price }
end

local function buildBase()
	local base = make("Frame", { Name = "Base", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	ui.base = base

	ui.coins = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(168, 46), BackgroundTransparency = 0.1, BackgroundColor3 = INK,
		FontFace = TITLE, TextSize = 26, TextColor3 = GOLD,
	}, base)
	round(ui.coins, 14)
	ui.mute = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -196, 0, 14), Size = UDim2.fromOffset(104, 46), BackgroundTransparency = 0.1, BackgroundColor3 = INK, Text = "Sound on", TextSize = 18,
	}, base)
	round(ui.mute, 14)
	pressable(ui.mute, function() Hud.onMute() end)

	ui.head = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(700, 78), FontFace = TITLE, TextSize = 70 }, base)
	ui.headStroke = outline(ui.head, 5)
	ui.sub = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 142), Size = UDim2.fromOffset(700, 64), TextSize = 26, RichText = true, TextYAlignment = Enum.TextYAlignment.Top }, base)
	outline(ui.sub, 2.5)

	local sheet = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(700, 268), BackgroundTransparency = 0.04, BackgroundColor3 = PANEL }, base)
	round(sheet, 22)
	outline(sheet, 3)
	ui.sheet = sheet
	local up = make("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 74), BackgroundTransparency = 1 }, sheet)
	upgradeCard(up, 0, "army", "Starting squad")
	upgradeCard(up, 0.5, "damage", "Damage")

	local row = make("Frame", { Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 66), BackgroundTransparency = 1 }, sheet)
	ui.weapons = {}
	for name, w in Rules.WEAPONS do
		local b = make("TextButton", { Position = UDim2.new((w.order - 1) / 3, (w.order - 1) * 4, 0, 0), Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundTransparency = 0, BackgroundColor3 = CARD }, row)
		round(b, 14)
		local stroke = make("UIStroke", { Thickness = 3, Color = BLUE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		make("TextLabel", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 26), Text = w.name, FontFace = TITLE, TextSize = 22 }, b)
		local info = make("TextLabel", { Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 22), TextSize = 17, TextColor3 = SOFT }, b)
		pressable(b, function() Hud.onSelect(name) end)
		ui.weapons[name] = { button = b, stroke = stroke, info = info }
	end

	ui.start = make("TextButton", { Position = UDim2.fromOffset(14, 180), Size = UDim2.new(1, -28, 0, 74), BackgroundTransparency = 0, BackgroundColor3 = GREEN, FontFace = TITLE, TextSize = 36 }, sheet)
	round(ui.start, 18)
	outline(ui.start, 2.5, rgb(18, 90, 40))
	pressable(ui.start, function() Hud.onStart() end)
	ui.notice = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -290), Size = UDim2.fromOffset(700, 30), TextSize = 20, TextColor3 = rgb(255, 214, 120), Visible = false }, base)
	outline(ui.notice, 2)
end

local function buildCount(anchor: BasePart)
	local a = anchor
	local b = make("BillboardGui", { Size = UDim2.fromScale(4.8, 1.9), AlwaysOnTop = false, LightInfluence = 0, Adornee = a, ResetOnSpawn = false, StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0), Enabled = false }, gui.Parent)
	local pill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLUE }, b)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	make("UIStroke", { Thickness = 3, Color = WHITE }, pill)
	local t = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.8), TextScaled = true, FontFace = TITLE }, pill)
	ui.count = { spot = a, gui = b, pill = pill, text = t }
end

function Hud.init(anchor: BasePart)
	gui = make("ScreenGui", { Name = "SquadRush", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	scale = make("UIScale", {}, gui)
	buildPlay()
	buildBase()
	buildCount(anchor)
	local camera = workspace.CurrentCamera
	local function fit()
		local v = camera.ViewportSize
		-- Upright phones get a narrower layout, so everything on it is larger.
		local tall = v.Y > v.X * 1.15
		scale.Scale = if tall then math.clamp(math.min(v.X / 540, v.Y / 860), 0.45, 1.7) else math.clamp(math.min(v.X / 760, v.Y / 640), 0.45, 1.7)
		ui.top.Size = UDim2.fromOffset(if tall then 370 else 440, 52)
		ui.top.Position = UDim2.new(0.5, if tall then 66 else 0, 0, 12)
		ui.boss.Size = UDim2.fromOffset(if tall then 490 else 560, 40)
		ui.hint.Size = UDim2.fromOffset(if tall then 510 else 620, 40)
		ui.sheet.Size = UDim2.fromOffset(if tall then 516 else 700, 268)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	ui.base.Visible = false
end

---------------------------------------------------------------------- playing
local lastArmy, lastPower = -1, ""

function Hud.showPlay(stage: number, elite: boolean, weapon: string)
	ui.base.Visible = false
	ui.play.Visible = true
	ui.stageText.Text = `STAGE {Rules.format(stage)}` .. (if elite then "  ELITE" else "")
	ui.stageText.TextColor3 = if elite then GOLD else WHITE
	ui.boss.Visible = false
	ui.bossName.Text = if elite then "ELITE BRUTE" else "BRUTE"
	ui.count.gui.Enabled = true
	ui.hint.Visible = false
	ui.weapon = Rules.WEAPONS[weapon].name
	lastArmy, lastPower = -1, ""
end

function Hud.update(sim: any, position: Vector3)
	ui.count.spot.Position = position
	if sim.army ~= lastArmy then
		if lastArmy >= 0 then
			ui.count.pill.BackgroundColor3 = if sim.army > lastArmy then GREEN else RED
			pop(ui.count.pill)
			TweenService:Create(ui.count.pill, TweenInfo.new(0.45), { BackgroundColor3 = BLUE }):Play()
		end
		lastArmy = sim.army
		ui.count.text.Text = Rules.format(sim.army)
	end
	ui.progress.Size = UDim2.fromScale(math.clamp(sim:progress(), 0.02, 1), 1)
	local power = if sim.boost > 1.001 then `{ui.weapon}  <font color="#FFB43C">+{math.floor((sim.boost - 1) * 100 + 0.5)}% power</font>` else ui.weapon
	if power ~= lastPower then
		if lastPower ~= "" then
			pop(ui.power)
		end
		lastPower = power
		ui.power.Text = power
	end
	local boss = sim.bossEntity
	if boss then
		ui.boss.Visible = true
		ui.bossBar.Size = UDim2.fromScale(math.clamp(boss.hp / boss.max, 0, 1), 1)
	end
end

function Hud.hideCount()
	ui.count.gui.Enabled = false
end

function Hud.hint(text: string?)
	if text and ui.hint.Text ~= text then
		ui.hint.Text = text
		pop(ui.hint)
	end
	ui.hint.Visible = text ~= nil
	ui.hint.Position = UDim2.new(0.5, 0, 0, if ui.boss.Visible then 124 else 66)
end

----------------------------------------------------------------- between stages
local function setPrice(card: any, price: number, coins: number)
	local can = coins >= price
	card.price.Text = Rules.format(price)
	card.price.BackgroundColor3 = if can then GREEN else rgb(84, 94, 126)
	card.price.TextColor3 = if can then WHITE else SOFT
end

function Hud.refresh(p: any)
	ui.coins.Text = `{Rules.format(p.coins)} coins`
	ui.army.value.Text = `{Rules.format(Rules.armySize(p.army))} <font color="#7CF08E">→ {Rules.format(Rules.armySize(p.army + 1))}</font>`
	setPrice(ui.army, Rules.armyPrice(p.army), p.coins)
	ui.damage.value.Text = `Lv {Rules.format(p.damage + 1)} <font color="#7CF08E">+8%</font>`
	setPrice(ui.damage, Rules.damagePrice(p.damage, p.stage), p.coins)
	for name, w in Rules.WEAPONS do
		local view = ui.weapons[name]
		local owned, chosen = p.weapons[name], p.weapon == name
		view.stroke.Enabled = chosen
		view.button.BackgroundColor3 = if chosen then rgb(44, 82, 148) else CARD
		if owned then
			view.info.Text = if chosen then "Equipped" else w.blurb
			view.info.TextColor3 = if chosen then WHITE else SOFT
		else
			view.info.Text = `Unlock: {Rules.format(w.price)} coins`
			view.info.TextColor3 = if p.coins >= w.price then rgb(124, 240, 142) else SOFT
		end
	end
	ui.notice.Visible = not p.saving
	ui.notice.Text = "Your save could not be loaded. Progress in this session will not be kept."
end

-- outcome: nil on arrival, otherwise the server's result.
function Hud.showBase(p: any, outcome: any?)
	Hud.hideCount()
	ui.play.Visible = false
	ui.base.Visible = true
	Hud.refresh(p)
	local elite = Rules.isElite(p.stage)
	local suffix = Rules.format(p.stage) .. (if elite then " ELITE" else "")
	if not outcome then
		ui.head.Text, ui.head.TextColor3 = "SQUAD RUSH", WHITE
		ui.headStroke.Color = rgb(24, 74, 170)
		ui.sub.Text = if p.best > 0 then `Best stage cleared: {Rules.format(p.best)}` else "Grow your squad. Beat the Brute."
		ui.start.Text = `START STAGE {suffix}`
	elseif outcome.win then
		ui.head.Text, ui.head.TextColor3 = "VICTORY!", GOLD
		ui.headStroke.Color = rgb(120, 64, 8)
		ui.sub.Text = `<font color="#FFCC40">+{Rules.format(outcome.coins)} coins</font>   {Rules.format(outcome.army)} soldiers survived`
		ui.start.Text = `NEXT STAGE {suffix}`
	else
		ui.head.Text, ui.head.TextColor3 = "DEFEATED", rgb(255, 128, 120)
		ui.headStroke.Color = rgb(96, 14, 22)
		local percent = math.floor(outcome.progress * 100)
		local afford = p.coins >= math.min(Rules.armyPrice(p.army), Rules.damagePrice(p.damage, p.stage))
		ui.sub.Text = `Reached {percent}% of stage {Rules.format(outcome.stage)}` .. (if outcome.coins > 0 then `   <font color="#FFCC40">+{Rules.format(outcome.coins)} coins</font>` else "") .. (if afford then "\nUpgrade and try again!" else "")
		ui.start.Text = `RETRY STAGE {suffix}`
	end
	pop(ui.head)
	ui.sheet.Position = UDim2.new(0.5, 0, 1, 300)
	TweenService:Create(ui.sheet, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 1, -14) }):Play()
end

function Hud.busy(value: boolean)
	ui.start.BackgroundColor3 = if value then rgb(84, 94, 126) else GREEN
	ui.start.Active = not value
end

function Hud.bought(kind: string)
	if ui[kind] then
		pop(ui[kind].value)
	end
	pop(ui.coins)
end

function Hud.denied(kind: string)
	local card = if ui[kind] then ui[kind].price elseif ui.weapons[kind] then ui.weapons[kind].info else nil
	if card then
		local old = card.TextColor3
		card.TextColor3 = RED
		task.delay(0.25, function() card.TextColor3 = old end)
	end
end

function Hud.muted(muted: boolean)
	ui.mute.Text = if muted then "Sound off" else "Sound on"
end

return Hud
