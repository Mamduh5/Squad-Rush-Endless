--!strict
-- The interface during a stage and right after it. While fighting, only what matters now
-- is on screen; what belongs to this stage only is orange, what is kept is gold or green.
local TweenService = game:GetService("TweenService")
local Rules = require(game.ReplicatedStorage.Shared.Rules)
local Stage = require(game.ReplicatedStorage.Shared.Stage)
local Ui = require(script.Parent.Ui)

local Hud = {}
Hud.on = {} :: { [string]: any } -- next, lobby, retreat, buy, shop
local make, F = Ui.make, Rules.format
local gui: ScreenGui
local ui: { [string]: any } = {}

local function fire(name: string, ...: any)
	if Hud.on[name] then
		Hud.on[name](...)
	end
end

--------------------------------------------------------------------- building
local function buildPlay()
	local play = make("Frame", { Name = "Play", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)
	ui.play = play
	-- Red edges when soldiers fall.
	ui.hurt = make("Frame", { Name = "Hurt", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = Ui.RED, ZIndex = 0 }, play)

	local top = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(400, 52), BackgroundTransparency = 1 }, play)
	ui.top = top
	ui.stageText = Ui.text(top, "", 25, { Name = "Stage", Size = UDim2.new(1, 0, 0, 26) }, 2.5)
	local bar, fill
	bar, fill = Ui.bar(top, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 15) }, Ui.BLUE)
	ui.progress, ui.road = fill, bar
	-- A soldier marches along the bar toward the boss waiting at its end.
	ui.marcher = Ui.icon(bar, "Helmet", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.03, 0.4), Size = UDim2.fromOffset(40, 40), ZIndex = 3 })
	ui.foes = {}
	for kind, one in Rules.BOSSES do
		ui.foes[kind] = Ui.icon(bar, one.name, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.93, 0.4), Size = UDim2.fromOffset(44, 44), ZIndex = 2, Visible = false })
	end

	-- Where the player's own tank will join: a promise on the road ahead.
	ui.tankMark = Ui.icon(bar, "Tank", { Name = "TankMark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.2, 0.35), Size = UDim2.fromOffset(42, 42), ZIndex = 2, Visible = false })

	ui.boss = make("Frame", { Name = "Boss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(520, 44), BackgroundTransparency = 1, Visible = false }, play)
	ui.bossName = Ui.text(ui.boss, "BRUTE", 22, { Size = UDim2.new(1, 0, 0, 22), TextColor3 = Color3.fromRGB(232, 190, 255) }, 2.5)
	local _, bossFill = Ui.bar(ui.boss, { Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, 0, 0, 19) }, Ui.PURPLE)
	ui.bossBar = bossFill

	-- This stage only: coins shot loose, and power from crates.
	ui.lootPill, ui.loot = Ui.pill(play, "Coin", Ui.GOLD, { Name = "Loot", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(140, 42) })
	ui.power = make("TextLabel", { Name = "Power", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.fromOffset(58, 58), ClipsDescendants = false, BackgroundTransparency = 0.06, BackgroundColor3 = Ui.PANEL, TextSize = 18, TextTransparency = 1, RichText = true, TextXAlignment = Enum.TextXAlignment.Left }, play)
	make("UIPadding", { PaddingLeft = UDim.new(0, 74) }, ui.power)
	ui.guns = {}
	for name, w in Rules.WEAPONS do
		ui.guns[name] = Ui.icon(ui.power, "Gun" .. w.model, { Position = UDim2.fromOffset(-74, -4), Size = UDim2.fromOffset(62, 62), Visible = false }, 1.1)
	end
	Ui.round(ui.power, 14)
	ui.powerEdge = Ui.border(ui.power, 3, Ui.INK)
	ui.badge = Ui.text(ui.power, "", 18, { Position = UDim2.fromOffset(-78, 38), Size = UDim2.fromOffset(66, 20), TextColor3 = Ui.ORANGE, ZIndex = 4 }, 2.5)
	ui.tank = make("TextLabel", { Name = "Tank", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -84), Size = UDim2.fromOffset(58, 50), BackgroundTransparency = 0.06, BackgroundColor3 = Ui.PANEL, TextSize = 17, TextTransparency = 1, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Visible = false }, play)
	make("UIPadding", { PaddingLeft = UDim.new(0, 68) }, ui.tank)
	Ui.icon(ui.tank, "Tank", { Position = UDim2.fromOffset(-68, -4), Size = UDim2.fromOffset(56, 56) }, 1.05)
	Ui.round(ui.tank, 14)
	ui.tankEdge = Ui.border(ui.tank, 3, Ui.INK)

	local out, outFace = Ui.button(play, { Name = "Retreat", Position = UDim2.fromOffset(16, 62), Size = UDim2.fromOffset(104, 44) }, Ui.GREY, function() fire("retreat") end)
	ui.retreat = out
	outFace.Text, outFace.TextSize = "Retreat", 18

	ui.hint = make("TextLabel", { Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(600, 40), BackgroundTransparency = 0, BackgroundColor3 = Ui.PAPER, TextColor3 = Ui.INK, TextScaled = true, Visible = false }, play)
	make("UITextSizeConstraint", { MaxTextSize = 23 }, ui.hint)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, ui.hint)
	Ui.round(ui.hint, 10)
	Ui.border(ui.hint, 3)
	-- Kills in a row, always in the same place.
	ui.streak = Ui.text(play, "", 34, { Name = "Streak", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 60), Size = UDim2.fromOffset(150, 40), TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Right, Visible = false }, 3)
	ui.alarm = Ui.text(play, "", 36, { Name = "Alarm", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88), Size = UDim2.fromOffset(500, 60), RichText = true, Visible = false }, 3.5)
end

local function goalCard(parent: Instance, index: number, title: string, icon: string): any
	local c = make("Frame", { Position = UDim2.new((index - 1) / 3, (index - 1) * 4, 0, 0), Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Ui.CARD }, parent)
	Ui.round(c, 14)
	Ui.border(c, 3)
	local pic = Ui.icon(c, icon, { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(46, 46) })
	local name = Ui.text(c, title, 17, { Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -54, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true }, 2)
	make("UITextSizeConstraint", { MaxTextSize = 17 }, name)
	local value = make("TextLabel", { Position = UDim2.fromOffset(50, 27), Size = UDim2.new(1, -54, 0, 20), TextSize = 17, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.SOFT }, c)
	local _, fill = Ui.bar(c, { Position = UDim2.fromOffset(10, 54), Size = UDim2.new(1, -20, 0, 11) }, Ui.GOLD)
	return { card = c, pic = pic, name = name, value = value, fill = fill }
end

local function buildResult()
	local r = make("Frame", { Name = "Result", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)
	ui.result = r
	ui.head = Ui.text(r, "", 54, { Name = "Head", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(640, 56) }, 5)
	ui.record = Ui.text(r, "", 23, { Name = "Sub", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.fromOffset(640, 28), RichText = true }, 2.5)

	local sheet = make("Frame", { Name = "Sheet", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(660, 286) }, r)
	Ui.round(sheet, 22)
	Ui.border(sheet, 4)
	ui.sheet = sheet
	ui.lines = {}
	for i = 1, 4 do -- where the coins came from
		local line = make("Frame", { Position = UDim2.new((i - 1) / 4, 0, 0, 5), Size = UDim2.new(0.25, 0, 0, 46), BackgroundTransparency = 1 }, sheet)
		ui.lines[i] = {
			amount = Ui.text(line, "", 26, { Size = UDim2.new(1, 0, 0, 28), TextColor3 = Ui.GOLD }, 2),
			label = make("TextLabel", { Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, 0, 0, 18), TextSize = 16, TextColor3 = Ui.SOFT }, line),
		}
	end
	local row = make("Frame", { Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 122), BackgroundTransparency = 1 }, sheet)
	ui.goals = { army = goalCard(row, 1, "SQUAD", "Soldier"), damage = goalCard(row, 2, "DAMAGE", "GunRifle"), gun = goalCard(row, 3, "SHOTGUN", "GunShotgun") }
	for kind, g in ui.goals do
		local b, face = Ui.button(g.card, { Name = "Quick_" .. kind, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 46) }, Ui.GREEN, function()
			fire("buy", if kind == "gun" then ui.gunName else kind)
		end)
		g.icon = Ui.icon(face, "Coin", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(32, 32) })
		g.button, g.face = b, face
		face.TextSize = 21
	end
	-- The third goal is whatever comes next in the armory, so it needs every picture.
	local third = ui.goals.gun
	third.pic:Destroy()
	third.pics = { tank = "Tank" }
	for name, w in Rules.WEAPONS do
		third.pics[name] = "Gun" .. w.model
	end
	for name, icon in third.pics do
		third.pics[name] = Ui.icon(third.card, icon, { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(46, 46), Visible = false })
	end
	-- What waits a few stages ahead: a reason to press the green button again.
	ui.ahead = make("TextLabel", { Name = "Ahead", Position = UDim2.fromOffset(14, 184), Size = UDim2.new(1, -28, 0, 26), RichText = true, TextScaled = true, TextColor3 = Ui.SOFT }, sheet)
	make("UITextSizeConstraint", { MaxTextSize = 19 }, ui.ahead)
	ui.home, ui.homeFace = Ui.button(sheet, { Name = "Home", Position = UDim2.fromOffset(14, 217), Size = UDim2.new(0.32, -14, 0, 60) }, Ui.BLUE, function() fire("lobby") end)
	ui.homeFace.Text, ui.homeFace.TextSize = "LOBBY", 28
	ui.next, ui.nextFace = Ui.button(sheet, { Name = "Next", Position = UDim2.new(0.32, 10, 0, 217), Size = UDim2.new(0.68, -24, 0, 60) }, Ui.GREEN, function() fire("next") end)
	ui.nextFace.TextSize = 30
end

local function buildCount()
	local pill = make("Frame", { Name = "Count", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(92, 38), BackgroundColor3 = Ui.BLUE, ZIndex = 4 }, ui.play)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	make("UIStroke", { Thickness = 3, Color = Ui.WHITE }, pill)
	local t = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.8), TextScaled = true, FontFace = Ui.TITLE }, pill)
	ui.count = { pill = pill, text = t }
end

function Hud.init(screen: ScreenGui)
	gui = screen
	buildPlay()
	buildResult()
	buildCount()
	ui.curtain = make("Frame", { Name = "Curtain", Size = UDim2.fromScale(1.2, 1.2), Position = UDim2.fromScale(-0.1, -1.3), BackgroundColor3 = Ui.INK, ZIndex = 20 }, gui)
	ui.curtainText = Ui.text(ui.curtain, "", 60, { Size = UDim2.fromScale(1, 1), RichText = true, ZIndex = 21 }, 4)
end

function Hud.fit(tall: boolean)
	ui.top.Size = UDim2.fromOffset(if tall then 250 else 400, 52)
	ui.top.Position = UDim2.new(0.5, if tall then -10 else 0, 0, if tall then 56 else 10)
	ui.lootPill.Position = UDim2.new(1, -16, 0, if tall then 58 else 12)
	ui.lootPill.Size = UDim2.fromOffset(if tall then 126 else 140, 42)
	ui.boss.Size = UDim2.fromOffset(if tall then 440 else 520, 44)
	ui.boss.Position = UDim2.new(0.5, 0, 0, if tall then 96 else 40)
	ui.streak.Position = UDim2.new(1, -16, 0, if tall then 106 else 60)
	ui.retreat.Position = if tall then UDim2.new(1, -120, 1, -66) else UDim2.fromOffset(16, 62)
	ui.hint.Size = UDim2.fromOffset(if tall then 500 else 600, 40)
	ui.alarm.Position = UDim2.new(0.5, 0, 0, if tall then 160 else 88)
	ui.sheet.Size = UDim2.fromOffset(if tall then 516 else 660, 286)
	ui.head.Position = UDim2.new(0.5, 0, 0, if tall then 130 else 58)
	ui.record.Position = UDim2.new(0.5, 0, 0, if tall then 190 else 108)
	ui.tall = tall
end

-- Covers the screen while the scene behind it changes.
function Hud.curtain(words: string, change: () -> ())
	ui.curtainText.Text = words
	ui.curtain.Position = UDim2.fromScale(-0.1, -1.3)
	TweenService:Create(ui.curtain, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(-0.1, -0.1) }):Play()
	task.wait(0.24)
	change()
	task.wait(0.28)
	TweenService:Create(ui.curtain, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(-0.1, 1.2) }):Play()
end

---------------------------------------------------------------------- playing
local lastArmy, lastPower, lastLoot = -1, "", -1

-- A card is only a picture until it has news; then it opens for a moment.
local opened: { [any]: number } = {}
local function open(card: any, width: number, seconds: number)
	local mine = (opened[card] or 0) + 1
	opened[card] = mine
	local quick = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
	TweenService:Create(card, quick, { Size = UDim2.fromOffset(width, card.Size.Y.Offset), TextTransparency = 0 }):Play()
	task.delay(seconds, function()
		if opened[card] == mine then
			TweenService:Create(card, quick, { Size = UDim2.fromOffset(58, card.Size.Y.Offset), TextTransparency = 1 }):Play()
		end
	end)
end

-- state: nil without a tank, "soon" before it arrives, "here" once it fights
function Hud.tank(state: string?)
	ui.tank.Visible = state ~= nil
	ui.tankMark.Visible = state == "soon"
	ui.tank.Text = if state == "here" then 'Tank\n<font color="#7CF08E">In the fight!</font>' else 'Tank\n<font color="#FFE08A">On its way</font>'
	ui.tankEdge.Color = if state == "here" then Ui.GREEN else Ui.INK
	if state == "here" then
		open(ui.tank, 196, 2)
	end
end

function Hud.showPlay(run: any, layout: any, coinBoost: number)
	local elite = layout.elite == true
	ui.tankMark.Position = UDim2.fromScale(0.9 * layout.tankAt / layout.length, 0.35)
	Hud.tank(if run.tank then "soon" else nil)
	ui.result.Visible = false
	ui.play.Visible = true
	ui.stageText.Text = (if elite then "ELITE " else "") .. `STAGE {F(run.stage)}`
	ui.stageText.TextColor3 = if elite then Ui.GOLD else Ui.WHITE
	ui.streak.Visible = false
	ui.boss.Visible, ui.hint.Visible, ui.alarm.Visible, ui.road.Visible = false, false, false, true
	local boss = Rules.BOSSES[layout.boss.kind]
	ui.bossName.Text = if elite then `ELITE {boss.name:upper()}` else boss.title
	for kind, icon in ui.foes do
		icon.Visible = kind == layout.boss.kind
	end
	ui.count.pill.Visible = true
	for name, icon in ui.guns do
		icon.Visible = name == run.weapon
	end
	ui.weapon, ui.coinBoost = Rules.WEAPONS[run.weapon].name, coinBoost
	ui.powerEdge.Color, ui.badge.Text = Ui.INK, ""
	ui.stage = run.stage
	lastArmy, lastPower, lastLoot = -1, "", -1
end

-- across: where the squad is on the screen, from 0 (left) to 1.
function Hud.update(sim: any, across: number)
	ui.count.pill.Position = UDim2.new(math.clamp(across, 0.1, 0.9), 0, 1, if ui.tall then -92 else -8)
	if sim.army ~= lastArmy then
		if lastArmy >= 0 then
			local more = sim.army > lastArmy
			ui.count.pill.BackgroundColor3 = if more then Ui.GREEN else Ui.RED
			Ui.pop(ui.count.pill, if more then 1.35 else 1.15)
			TweenService:Create(ui.count.pill, TweenInfo.new(0.5), { BackgroundColor3 = Ui.BLUE }):Play()
			if not more then
				ui.hurt.BackgroundTransparency = 0.72
				TweenService:Create(ui.hurt, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			end
		end
		lastArmy = sim.army
		ui.count.text.Text = F(sim.army)
	end
	local far = math.clamp(sim:progress(), 0.03, 1)
	ui.progress.Size = UDim2.fromScale(far, 1)
	ui.marcher.Position = UDim2.fromScale(far, 0.4)
	local loot = math.floor(Rules.lootCoins(ui.stage, sim.loot) * ui.coinBoost + 0.5)
	if loot ~= lastLoot then
		lastLoot = loot
		ui.loot.Text = "+" .. F(loot)
	end
	local power = if sim.boost > 1.001 then `{ui.weapon}\n<font color="#FFB43C">+{math.floor((sim.boost - 1) * 100 + 0.5)}% power this stage</font>` else `{ui.weapon}\n<font color="#D6F0C8">No power crates yet</font>`
	if power ~= lastPower then
		if lastPower ~= "" then
			open(ui.power, 262, 2)
			ui.badge.Text = `+{math.floor((sim.boost - 1) * 100 + 0.5)}%`
			ui.powerEdge.Color = Ui.ORANGE
		end
		lastPower = power
		ui.power.Text = power
	end
	local boss = sim.bossEntity
	if boss then
		ui.boss.Visible, ui.road.Visible = true, false -- one bar at a time
		ui.bossBar.Size = UDim2.fromScale(math.clamp(boss.hp / boss.max, 0, 1), 1)
		ui.bossBar.BackgroundColor3 = if boss.state == "stun" then Ui.GOLD else Ui.PURPLE
	end
end

function Hud.hideCount()
	ui.count.pill.Visible = false
end

function Hud.hint(text: string?)
	if text and ui.hint.Text ~= text then
		ui.hint.Text = text
		Ui.pop(ui.hint)
	end
	ui.hint.Visible = text ~= nil and not ui.alarm.Visible -- a shout comes first
	if not text then
		ui.hint.Text = "" -- a label shows its last words for one frame when it comes back
	end
	ui.hint.Size = UDim2.fromOffset(if ui.tall then 500 elseif ui.boss.Visible then 440 else 600, if ui.boss.Visible then 32 else 40)
	ui.hint.Position = UDim2.new(0.5, 0, 0, if ui.tall then (if ui.boss.Visible then 146 else 118) else (if ui.boss.Visible then 88 else 70))
end

local combo = 0
function Hud.streak(count: number)
	combo += 1
	local mine = combo
	ui.streak.Text, ui.streak.Visible = `×{count}!`, true
	Ui.pop(ui.streak, 1.4)
	task.delay(1.1, function()
		if mine == combo then
			ui.streak.Visible = false
		end
	end)
end

-- One short shout below the bar at the top: the road and its gates stay in sight.
local alarm = 0
function Hud.shout(text: string, color: Color3, seconds: number)
	alarm += 1
	local mine = alarm
	ui.alarm.Text, ui.alarm.TextColor3, ui.alarm.Visible = text, color, true
	Ui.pop(ui.alarm, 1.5)
	task.delay(seconds, function()
		if mine == alarm then
			ui.alarm.Visible, ui.alarm.Text = false, "" -- an old text would show for one frame next time
		end
	end)
end

--------------------------------------------------------------------- afterwards
-- Purchases right here use the same prices and server checks as the lobby shops.
function Hud.refresh(p: any)
	local function set(g: any, value: string, price: number?, note: string?)
		g.value.Text = value
		local can = price and p.coins >= price
		g.fill.Size = UDim2.fromScale(if price then math.clamp(p.coins / price, 0.02, 1) else 1, 1)
		g.fill.BackgroundColor3 = if can then Ui.GREEN else Ui.GOLD
		g.icon.Visible = price ~= nil
		g.face.Text = if price then "   " .. F(price) else note or ""
		Ui.paint(g.button, if can then Ui.GREEN else Ui.GREY)
	end
	local function size(level: number): number
		return Rules.startingArmy({ army = level, boosts = p.boosts })
	end
	set(ui.goals.army, `{F(size(p.army))} <font color="#7CF08E">→ {F(size(p.army + 1))}</font>`, if p.army < 400 then Rules.armyPrice(p.army) else nil, "MAX")
	set(ui.goals.damage, `{F(Rules.damageShown(p.damage))} <font color="#7CF08E">→ {F(Rules.damageShown(p.damage + 1))}</font>`, Rules.damagePrice(p.damage, p.stage))
	local kind, item = Rules.nextUnlock(p)
	ui.gunName = kind
	local g = ui.goals.gun
	for name, pic in g.pics do
		pic.Visible = name == (kind or p.weapon)
	end
	if kind then
		g.name.Text = item.name:upper()
		set(g, if p.coins >= item.price then "Buy it now!" else `{F(item.price - p.coins)} to go`, item.price)
	else
		g.name.Text = "ARMORY"
		set(g, "All yours!", nil, "COMPLETE")
	end
end

function Hud.showResult(p: any, outcome: any)
	Hud.hideCount()
	ui.play.Visible = false
	ui.result.Visible = true
	Hud.refresh(p)
	local win = outcome.win
	-- Sideways the sheet would cover the cheering army, so a victory is shown first.
	local moment = if win and not ui.tall then 1.2 else 0
	ui.sheet.Visible = moment == 0
	if moment > 0 then
		task.delay(moment, function()
			ui.sheet.Visible = true
			Ui.pop(ui.sheet, 0.9)
		end)
	end
	ui.head.Text = if win then "VICTORY!" else "DEFEATED"
	ui.head.TextColor3 = if win then Ui.GOLD else Color3.fromRGB(255, 128, 120)
	ui.record.Text = if win
		then (if outcome.record then `<font color="#7CF08E">New best: stage {F(outcome.stage)}!</font>   ` else "") .. `{F(outcome.army)} soldiers made it`
		else `You reached {math.floor(outcome.progress * 100)}% of stage {F(outcome.stage)}. ` .. (if p.damage < Rules.expectedDamageLevel(p.stage) then "More damage would help!" elseif outcome.progress > 0.8 then "So close!" else "Try another route.")
	local lines = {
		{ outcome.loot, "Enemies" }, { outcome.bonus, "Boss bonus" },
		{ outcome.coins - outcome.loot - outcome.bonus, "Coin Magnet" }, { outcome.gems, "Gems" },
	}
	local shown = 0
	for i, line in lines do
		local view = ui.lines[i]
		local on = i <= 1 or (i == 2 and win) or line[1] > 0
		view.amount.Text, view.label.Text = "", if on then line[2] else ""
		view.amount.TextColor3 = if i == 4 then Color3.fromRGB(232, 170, 255) else Ui.GOLD
		if on then
			local wait, target = moment + 0.15 + shown * 0.28, line[1]
			shown += 1
			task.delay(wait, function()
				for step = 1, 8 do -- count up
					view.amount.Text = "+" .. F(math.floor(target * step / 8 + 0.5))
					task.wait(0.03)
				end
				Ui.pop(view.amount, 1.35)
				fire("tick", i)
			end)
		end
	end
	local elite = Rules.isElite(p.stage)
	local nextElite = math.ceil(p.stage / 5) * 5
	local place = Stage.theme(nextElite + 1)
	ui.ahead.Text = (if elite then `<font color="#FFD23C">ELITE stage now: +{Rules.gemReward(p.stage)} gems</font>` else `Stage {F(nextElite)}: <font color="#FFD23C">ELITE, +{Rules.gemReward(nextElite)} gems</font>`)
		.. `    Stage {F(nextElite + 1)}: <font color="#7CF08E">{Stage.TITLES[place]}</font>`
	ui.nextFace.Text = (if win then "NEXT: " else "RETRY ") .. (if elite then "ELITE " else "") .. `STAGE {F(p.stage)}`
	Ui.pop(ui.head, 1.5)
	ui.sheet.Position = UDim2.new(0.5, 0, 1, 280)
	TweenService:Create(ui.sheet, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 1, -12) }):Play()
end

function Hud.hideAll()
	ui.play.Visible, ui.result.Visible = false, false
	Hud.hideCount()
end

function Hud.busy(value: boolean)
	Ui.paint(ui.next, if value then Ui.GREY else Ui.GREEN)
end

function Hud.bought(kind: string)
	local g = ui.goals[kind] or ui.goals.gun
	Ui.pop(g.card, 1.1)
end

function Hud.denied(kind: string)
	local g = ui.goals[kind] or ui.goals.gun
	Ui.paint(g.button, Ui.RED)
	task.delay(0.25, function() Ui.paint(g.button, Ui.GREY) end)
end

return Hud
