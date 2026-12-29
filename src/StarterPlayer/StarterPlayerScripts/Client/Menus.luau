--!strict
-- The lobby's interface: currency, shortcuts, the battle button and the four shops.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game.ReplicatedStorage.Shared
local Products = require(Shared.Products)
local Rules = require(Shared.Rules)
local Ui = require(script.Parent.Ui)

local Menus = {}
Menus.on = {} :: { [string]: any } -- start, buy, boost, select, gems, mute, opened, closed
Menus.current = nil :: string?
local make, F = Ui.make, Rules.format
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
-- Everything the armory sells, cheapest first. The tank is on the same shelf.
local SHELF: { string } = { "tank" }
for name in Rules.WEAPONS do
	table.insert(SHELF, name)
end
local function item(name: string): any
	return if name == "tank" then Rules.TANK else Rules.WEAPONS[name]
end
table.sort(SHELF, function(a, b) return item(a).price < item(b).price end)

local gui: ScreenGui
local ui: { [string]: any } = { panels = {} }
local profile: any
local board: any = { state = "loading", list = {} }

local function fire(name: string, ...: any)
	if Menus.on[name] then
		Menus.on[name](...)
	end
end

----------------------------------------------------------------------- panels
local function panel(kind: string, title: string, color: Color3): Frame
	local p = make("Frame", { Name = title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 22), Size = UDim2.fromOffset(660, 408), Visible = false, ZIndex = 5 }, gui)
	Ui.round(p, 22)
	Ui.border(p, 4)
	local head = make("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = color }, p)
	Ui.round(head, 22)
	Ui.shade(head)
	make("Frame", { Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = color:Lerp(Color3.new(0.6, 0.64, 0.74), 0.2) }, head)
	Ui.text(head, title, 32, { Size = UDim2.fromScale(1, 1), ZIndex = 2 }, 3)
	local close = Ui.button(p, { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 12, 0, -10), Size = UDim2.fromOffset(56, 58), ZIndex = 6 }, Ui.RED, function()
		Menus.close()
	end)
	close.Face.Text = "X"
	local body = make("Frame", { Name = "Body", Position = UDim2.fromOffset(14, 64), Size = UDim2.new(1, -28, 1, -76), BackgroundTransparency = 1 }, p)
	ui.panels[kind] = p
	return body
end

local function card(parent: Instance, index: number, count: number, top: number, height: number): Frame
	local gap = 10
	local c = make("Frame", {
		Position = UDim2.new((index - 1) / count, if index > 1 then (index - 1) * gap / count else 0, 0, top),
		Size = UDim2.new(1 / count, -gap * (count - 1) / count, 0, height), BackgroundColor3 = Ui.CARD,
	}, parent)
	Ui.round(c, 16)
	Ui.border(c, 3)
	return c
end

-- A buy button with the currency's icon. Grey when it cannot be afforded, never hidden.
local function priceButton(parent: Instance, icon: string, props: { [string]: any }, action: () -> ()): any
	local b, face = Ui.button(parent, props, Ui.GREEN, action)
	local pic = Ui.icon(face, icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(38, 38) })
	return { button = b, face = face, icon = pic, set = function(self: any, price: number?, have: number, done: string?)
		pic.Visible = price ~= nil
		face.Text = if price then "     " .. F(price) else done or ""
		Ui.paint(b, if not price then Ui.GREY elseif have >= price then Ui.GREEN else Ui.GREY)
		face.TextColor3 = if price and have < price then Ui.WHITE:Lerp(Ui.RED, 0.45) else Ui.WHITE
	end }
end

-- A shelf of everything at the top, the chosen piece below with its one button.
local function picture(name: string): string
	return if name == "tank" then "Tank" else "Gun" .. Rules.WEAPONS[name].model
end
local function buildWeapons()
	local body = panel("weapons", "ARMORY", Ui.ORANGE)
	ui.weapons = {}
	for _, name in SHELF do
		local b = make("TextButton", { Name = "Tile_" .. name, BackgroundTransparency = 0, BackgroundColor3 = Ui.CARD }, body)
		Ui.round(b, 14)
		local border = Ui.border(b, 3)
		Ui.icon(b, picture(name), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(92, 58) }, if name == "tank" then 1.1 else 1.5)
		local title = Ui.text(b, item(name).name, 16, { Position = UDim2.new(0, 5, 0, 57), Size = UDim2.new(1, -10, 0, 20), TextScaled = true }, 2)
		make("UITextSizeConstraint", { MaxTextSize = 16 }, title)
		local state = make("TextLabel", { Position = UDim2.new(0, 0, 0, 78), Size = UDim2.new(1, 0, 0, 19), TextSize = 16 }, b)
		b.Activated:Connect(function()
			Menus.pick(name)
			fire("picked")
		end)
		ui.weapons[name] = { card = b, border = border, state = state }
	end
	local d = make("Frame", { Name = "Detail", BackgroundColor3 = Ui.CARD }, body)
	Ui.round(d, 16)
	Ui.border(d, 3)
	local well = make("Frame", { Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Ui.WELL }, d)
	Ui.round(well, 12)
	local big = {}
	for _, name in SHELF do
		big[name] = Ui.icon(well, picture(name), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false }, if name == "tank" then 1 else 0.82)
		make("UIAspectRatioConstraint", {}, big[name]) -- square, so a narrow frame never cuts the picture
	end
	local right = make("Frame", { BackgroundTransparency = 1 }, d)
	local title = Ui.text(right, "", 27, { Size = UDim2.new(1, 0, 0, 28), TextXAlignment = LEFT }, 2)
	local words = make("TextLabel", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 40), TextScaled = true, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP }, right)
	make("UITextSizeConstraint", { MaxTextSize = 18 }, words)
	local bars = {}
	for i, s in { { "Damage", Ui.RED }, { "Crowds", Ui.ORANGE }, { "Range", Ui.BLUE }, { "Speed", Ui.GOLD } } do
		local line = make("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 }, right)
		make("TextLabel", { Size = UDim2.fromOffset(66, 16), Text = s[1], TextSize = 16, TextXAlignment = LEFT, TextColor3 = Ui.SOFT }, line)
		local _, fill = Ui.bar(line, { Position = UDim2.fromOffset(68, 3), Size = UDim2.new(1, -72, 0, 10) }, s[2] :: Color3)
		bars[i] = { line = line, fill = fill }
	end
	local get = priceButton(right, "Coin", { Name = "Get", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 52) }, function()
		local name = ui.picked
		if name ~= "tank" and profile.weapons[name] then
			fire("select", name)
		elseif name ~= "tank" or not profile.tank then
			fire("buy", name)
		end
	end)
	ui.detail = { frame = d, well = well, big = big, right = right, title = title, words = words, bars = bars, get = get }
end

-- Bars compare the shelf with itself; nothing here is a number the simulation uses.
local function stats(name: string): { number }
	if name == "tank" then
		local T = Rules.TANK
		return { T.dps / 2.3, 1, T.range / 98, 0.25 + 0.0625 / T.interval }
	end
	local w = Rules.WEAPONS[name]
	return { w.dps / 2.3, if w.splash > 0 then 1 else 0.15 + 0.15 * w.pierce + 0.05 * w.pellets, w.range / 98, math.min(1, 0.25 + 0.0625 / w.interval) }
end

function Menus.pick(name: string)
	ui.picked = name
	local d, it = ui.detail, item(name)
	d.title.Text, d.words.Text = it.name, it.detail
	for other, icon in d.big do
		icon.Visible = other == name
	end
	for i, share in stats(name) do
		TweenService:Create(d.bars[i].fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(share, 1) }):Play()
	end
	if profile then
		Menus.shelf()
	end
end

-- States of the shelf: equipped is gold, owned is blue, affordable is green, the rest shows its price.
function Menus.shelf()
	local p = profile
	for name, view in ui.weapons do
		local owned = if name == "tank" then p.tank == true else p.weapons[name] == true
		local chosen, price = p.weapon == name, item(name).price
		local ready = not owned and p.coins >= price
		view.border.Color = if ui.picked == name then Ui.WHITE elseif chosen then Ui.GOLD else Ui.INK
		view.card.BackgroundColor3 = if chosen then Ui.CARD:Lerp(Ui.GOLD, 0.3) elseif owned then Ui.CARD:Lerp(Ui.BLUE, 0.25) else Ui.CARD
		view.state.Text = if chosen then "Equipped" elseif owned then "Owned" else F(price) .. " coins"
		view.state.TextColor3 = if chosen then Ui.GOLD elseif owned then Ui.WHITE elseif ready then Color3.fromRGB(150, 255, 140) else Ui.SOFT
	end
	local name = ui.picked
	local get = ui.detail.get
	if name == "tank" then
		get:set(if p.tank then nil else Rules.TANK.price, p.coins, "JOINS EVERY STAGE")
	else
		local owned = p.weapons[name]
		get:set(if owned then nil else Rules.WEAPONS[name].price, p.coins, if p.weapon == name then "EQUIPPED" else "EQUIP")
		if owned and p.weapon ~= name then
			Ui.paint(get.button, Ui.BLUE)
		end
	end
end

local function buildUpgrades()
	local body = panel("upgrades", "ARMY CAMP", Ui.GREEN)
	Ui.text(body, "Permanent. You keep these after every stage, win or lose.", 19, { Size = UDim2.new(1, 0, 0, 24), FontFace = Ui.BODY, TextColor3 = Ui.SOFT })
	ui.upgrades = {}
	for i, spec in { { "army", "STARTING SQUAD", "Soldier" }, { "damage", "WEAPON DAMAGE", "GunRifle" } } do
		local c = card(body, i, 2, 32, 292)
		local well = make("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(92, 92), BackgroundColor3 = Ui.WELL }, c)
		Ui.round(well, 14)
		Ui.icon(well, spec[3], { Size = UDim2.fromScale(1, 1) })
		Ui.text(c, spec[2], 21, { Position = UDim2.fromOffset(114, 12), Size = UDim2.new(1, -122, 0, 48), TextXAlignment = LEFT, TextWrapped = true }, 2)
		local level = make("TextLabel", { Position = UDim2.fromOffset(114, 66), Size = UDim2.new(1, -122, 0, 24), TextSize = 18, TextXAlignment = LEFT, TextColor3 = Ui.SOFT }, c)
		local value = Ui.text(c, "", 32, { Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 42), RichText = true }, 2.5)
		local note = make("TextLabel", { Position = UDim2.fromOffset(10, 160), Size = UDim2.new(1, -20, 0, 52), TextSize = 18, TextWrapped = true, RichText = true, TextColor3 = Ui.SOFT }, c)
		local b = priceButton(c, "Coin", { Name = "Upgrade_" .. spec[1], AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 60) }, function() fire("buy", spec[1]) end)
		ui.upgrades[spec[1]] = { level = level, value = value, note = note, price = b }
	end
end

local function buildGems()
	local body = panel("gems", "GEM SHOP", Ui.PURPLE)
	ui.boosts = {}
	for name, boost in Rules.BOOSTS do
		local c = card(body, boost.order, 3, 0, 188)
		Ui.text(c, boost.name, 19, { Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 0, 24) }, 2)
		local value = Ui.text(c, "", 27, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 32), RichText = true, TextColor3 = Ui.GOLD }, 2)
		make("TextLabel", { Position = UDim2.fromOffset(6, 66), Size = UDim2.new(1, -12, 0, 22), TextSize = 16, Text = boost.text, TextColor3 = Ui.SOFT }, c)
		local pips = {}
		for i = 1, #Rules.BOOST_PRICES do
			pips[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (i - 2) * 32, 0, 96), Size = UDim2.fromOffset(26, 11), BackgroundColor3 = Ui.WELL }, c)
			Ui.round(pips[i], 5)
			Ui.border(pips[i], 2)
		end
		local b = priceButton(c, "Gem", { Name = "Boost_" .. name, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -20, 0, 54) }, function() fire("boost", name) end)
		ui.boosts[name] = { value = value, pips = pips, price = b }
	end
	Ui.text(body, "Permanent boosts. Every elite stage also gives 10 free gems.", 17, { Position = UDim2.fromOffset(0, 192), Size = UDim2.new(1, 0, 0, 22), FontFace = Ui.BODY, TextColor3 = Ui.SOFT })
	ui.packs = {}
	for i, product in Products do
		local c = card(body, i, 3, 218, 112)
		Ui.icon(c, "Gem", { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(52, 52) })
		Ui.text(c, F(product.gems), 28, { Position = UDim2.fromOffset(58, 8), Size = UDim2.new(1, -62, 0, 38), TextXAlignment = LEFT }, 2)
		local b, face = Ui.button(c, { Name = "Pack_" .. product.key, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -20, 0, 48) }, Ui.GREY, function() fire("gems", product) end)
		face.TextSize = 20
		face.Text = "Not on sale yet"
		if product.id > 0 then
			face.Text = "..."
			task.spawn(function()
				-- The price is whatever Roblox charges this player; it is never written here.
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(product.id, Enum.InfoType.Product)
				end)
				if ok and info and info.IsForSale and info.PriceInRobux then
					face.Text = utf8.char(0xE002) .. " " .. F(info.PriceInRobux)
					Ui.paint(b, Ui.GREEN)
					ui.packs[product.key] = true
				else
					face.Text = "Unavailable"
				end
			end)
		end
	end
end

local function buildTop()
	local body = panel("top", "TOP 100", Ui.BLUE)
	ui.list = make("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 1, -62), BackgroundColor3 = Ui.WELL, ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, body)
	Ui.round(ui.list, 14)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.list)
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 6) }, ui.list)
	ui.empty = Ui.text(body, "", 24, { Position = UDim2.fromScale(0.05, 0.25), Size = UDim2.fromScale(0.9, 0.3), TextWrapped = true, TextColor3 = Ui.SOFT }, 2)
	local mine = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Ui.CARD }, body)
	Ui.round(mine, 14)
	Ui.border(mine, 3, Ui.GOLD)
	ui.mine = Ui.text(mine, "", 21, { Position = UDim2.fromOffset(12, 3), Size = UDim2.new(1, -24, 0, 28), TextXAlignment = LEFT }, 2)
	make("TextLabel", { Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -24, 0, 20), TextSize = 15, TextXAlignment = LEFT, TextColor3 = Ui.SOFT, Text = "Highest stage cleared. Purchased boosts count too. Updates every two minutes." }, mine)
	ui.rows = {}
end

local MEDAL = { Color3.fromRGB(255, 204, 56), Color3.fromRGB(206, 216, 232), Color3.fromRGB(226, 146, 84) }
-- Rows are reused, so a refresh creates nothing after the first time.
function Menus.row(list: Instance, rows: { any }, i: number, height: number): any
	local r = rows[i]
	if not r then
		local f = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = if i % 2 == 0 then Ui.PANEL else Ui.CARD }, list)
		Ui.round(f, 10)
		local s = height / 42
		r = {
			frame = f,
			rank = Ui.text(f, "", 22 * s, { Size = UDim2.fromOffset(58 * s, height), TextColor3 = MEDAL[i] or Ui.WHITE }, 2),
			face = make("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 60 * s, 0.5, 0), Size = UDim2.fromOffset(34 * s, 34 * s), BackgroundColor3 = Ui.WELL }, f),
			name = make("TextLabel", { Position = UDim2.fromOffset(104 * s, 0), Size = UDim2.new(1, -240 * s, 1, 0), TextSize = 21 * s, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, f),
			stage = Ui.text(f, "", 21 * s, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(130 * s, height), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Ui.GOLD }, 2),
		}
		Ui.round(r.face, 17)
		rows[i] = r
	end
	return r
end

function Menus.fill(list: Instance, rows: { any }, count: number, height: number)
	local me = Players.LocalPlayer.UserId
	for i = 1, math.max(count, #rows) do
		local entry = if i <= count then board.list[i] else nil
		if entry then
			local r = Menus.row(list, rows, i, height)
			r.frame.Visible = true
			r.rank.Text = "#" .. i
			r.name.Text = entry.name
			r.name.TextColor3 = if entry.id == me then Ui.GOLD else Ui.WHITE
			r.stage.Text = "Stage " .. F(entry.stage)
			local image = `rbxthumb://type=AvatarHeadShot&id={entry.id}&w=48&h=48`
			if r.face.Image ~= image then
				r.face.Image = image
			end
		elseif rows[i] then
			rows[i].frame.Visible = false
		end
	end
end

-- The one honest sentence about the player's own place.
function Menus.standing(): string
	local best = if profile then profile.best else 0
	if best < 1 then
		return "Beat stage 1 to enter the ranking."
	end
	for i, entry in board.list do
		if entry.id == Players.LocalPlayer.UserId then
			return `You are #{i} with stage {F(math.max(best, entry.stage))}`
		end
	end
	if board.state ~= "ready" and board.state ~= "old" then
		return `Your best: stage {F(best)}`
	end
	if #board.list >= 100 then
		return `Your best: stage {F(best)}. Top 100 starts at stage {F(board.list[100].stage)}.`
	end
	return `Your best: stage {F(best)}. It joins the list at the next update.`
end

function Menus.setBoard(new: any)
	board = new
	local count = math.min(100, #board.list)
	if Menus.current == "top" then
		Menus.fill(ui.list, ui.rows, count, 42)
	end
	ui.empty.Text = if count > 0 then "" elseif board.state == "loading" then "Loading..." elseif board.state == "down" then "The ranking cannot be reached right now. Your progress is safe." else "Nobody is ranked yet. Be the first!"
	ui.mine.Text = Menus.standing()
end

-------------------------------------------------------------------- lobby HUD
local function buildLobby()
	local l = make("Frame", { Name = "Lobby", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)
	ui.lobby = l
	local side = make("Frame", { Name = "Side", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, -46), Size = UDim2.fromOffset(156, 226), BackgroundTransparency = 1 }, l)
	ui.side = side
	for i, spec in { { "weapons", "Armory", "GunMachineGun", Ui.ORANGE }, { "upgrades", "Army", "Soldier", Ui.GREEN }, { "gems", "Gems", "Gem", Ui.PURPLE }, { "top", "Top 100", nil, Ui.BLUE } } do
		local x, y = (i - 1) % 2, math.floor((i - 1) / 2)
		local b, face = Ui.button(side, { Name = "Open_" .. spec[1] :: string, Position = UDim2.fromOffset(x * 80, y * 84), Size = UDim2.fromOffset(74, 78) }, spec[4] :: Color3, function()
			if Menus.current == spec[1] then
				Menus.close()
			else
				Menus.open(spec[1] :: string)
			end
		end)
		if spec[3] then
			Ui.icon(face, spec[3] :: string, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(54, 50) })
		else
			Ui.text(face, "#1", 32, { Size = UDim2.new(1, 0, 0, 50), TextColor3 = Ui.GOLD }, 2.5)
		end
		Ui.text(face, spec[2] :: string, 16, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 20) }, 2)
		local dot = make("Frame", { Name = "Dot", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Ui.RED, Visible = false, ZIndex = 4 }, b)
		Ui.round(dot, 12)
		Ui.border(dot, 2.5, Ui.WHITE)
		Ui.text(dot, "!", 19, { Size = UDim2.fromScale(1, 1), ZIndex = 5 })
		ui["dot_" .. spec[1] :: string] = dot
		ui.shortcuts = ui.shortcuts or {}
		ui.shortcuts[i] = b
	end

	ui.battle, ui.battleFace = Ui.button(l, { Name = "Battle", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(280, 78) }, Ui.RED, function() fire("start") end)
	ui.battleFace.TextSize = 30
	ui.mute = make("TextButton", { Name = "Mute", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 14, 0.5, 12), Size = UDim2.fromOffset(154, 32), BackgroundTransparency = 0.25, BackgroundColor3 = Ui.INK, Text = "Sound on", TextSize = 17 }, l)
	Ui.round(ui.mute, 12)
	ui.mute.Activated:Connect(function() fire("mute") end)
	ui.goal = make("TextLabel", { Name = "Goal", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -104), Size = UDim2.fromOffset(470, 34), BackgroundTransparency = 0.2, BackgroundColor3 = Ui.INK, TextSize = 19, RichText = true }, l)
	Ui.round(ui.goal, 14)
end

function Menus.init(screen: ScreenGui)
	gui = screen
	buildLobby()
	-- Shown in the lobby and on the result screen.
	local wallet = make("Frame", { Name = "Wallet", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(330, 44), BackgroundTransparency = 1, Visible = false, ZIndex = 7 }, gui)
	ui.wallet = wallet
	ui.coinPill, ui.coins = Ui.pill(wallet, "Coin", Ui.GOLD, { Name = "Coins", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(164, 44) })
	ui.gemPill, ui.gems = Ui.pill(wallet, "Gem", Color3.fromRGB(232, 170, 255), { Name = "Gems", Position = UDim2.fromOffset(182, 0), Size = UDim2.fromOffset(148, 44) })
	ui.notice = Ui.text(gui, "", 19, { Name = "Notice", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(660, 28), TextColor3 = Ui.GOLD, Visible = false, ZIndex = 8 }, 2.5)
	buildWeapons()
	buildUpgrades()
	buildGems()
	buildTop()
end

function Menus.fit(tall: boolean)
	for kind, p in ui.panels do
		p.Size = UDim2.fromOffset(if tall then 512 else 660, if tall and kind == "weapons" then 552 else 408)
	end
	local across = if tall then 3 else 6
	for i, name in SHELF do
		local column, row = (i - 1) % across, math.floor((i - 1) / across)
		ui.weapons[name].card.Position = UDim2.new(column / across, 0, 0, row * 110)
		ui.weapons[name].card.Size = UDim2.new(1 / across, if column == across - 1 then 0 else -8, 0, 102)
	end
	local d, top, side = ui.detail, if tall then 220 else 112, if tall then 150 else 196
	d.frame.Position, d.frame.Size = UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top)
	d.well.Size = UDim2.new(0, side, 1, -24)
	d.right.Position, d.right.Size = UDim2.fromOffset(side + 26, 10), UDim2.new(1, -side - 38, 1, -22)
	d.words.Size = UDim2.new(1, 0, 0, if tall then 62 else 40)
	for i, bar in d.bars do
		-- Two columns when the sheet is wide and low, one when it is narrow and high.
		bar.line.Position = if tall then UDim2.fromOffset(0, 80 + i * 18) else UDim2.new((i - 1) % 2 * 0.5, 0, 0, 78 + math.floor((i - 1) / 2) * 24)
		bar.line.Size = if tall then UDim2.new(1, 0, 0, 16) else UDim2.new(0.5, -8, 0, 16)
	end
	ui.wallet.Position = UDim2.new(0.5, 0, 0, if tall then 58 else 10)
	ui.goal.Size = UDim2.fromOffset(if tall then 460 else 470, 34)
	-- Upright: one row of shortcuts under the wallet, and the battle button clear of the
	-- thumbstick and jump button.
	for i, b in ui.shortcuts do
		b.Position = if tall then UDim2.fromOffset((i - 1) * 84, 0) else UDim2.fromOffset((i - 1) % 2 * 80, math.floor((i - 1) / 2) * 84)
	end
	ui.side.AnchorPoint = if tall then Vector2.new(0.5, 0) else Vector2.new(0, 0.5)
	ui.side.Position = if tall then UDim2.new(0.5, -88, 0, 116) else UDim2.new(0, 14, 0.5, -46)
	ui.mute.Position = if tall then UDim2.new(0.5, -77, 0, 204) else UDim2.new(0, 14, 0.5, 12)
	ui.battle.Position = UDim2.new(0.5, 0, 1, if tall then -184 else -16)
	ui.goal.Position = UDim2.new(0.5, 0, 1, if tall then -272 else -104)
end

function Menus.open(kind: string, name: string?)
	if kind == "battle" then
		return
	end
	if kind == "weapons" then
		-- Opens on what the player is saving for, not on what they already have.
		Menus.pick(name or Rules.nextUnlock(profile) or profile.weapon)
	end
	for name, p in ui.panels do
		p.Visible = name == kind
	end
	Menus.current = kind
	if kind == "top" then
		Menus.setBoard(board)
	end
	local p = ui.panels[kind]
	local s = p:FindFirstChild("Pop") or make("UIScale", { Name = "Pop" }, p)
	s.Scale = 0.82
	TweenService:Create(s, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	fire("opened", kind)
end

function Menus.close()
	for _, p in ui.panels do
		p.Visible = false
	end
	if Menus.current then
		Menus.current = nil
		fire("closed")
	end
end

function Menus.show(lobby: boolean, wallet: boolean)
	ui.lobby.Visible = lobby
	ui.wallet.Visible = wallet
	if not lobby then
		Menus.close()
	end
end

function Menus.notice(text: string?)
	ui.notice.Visible = text ~= nil
	ui.notice.Text = text or ""
end

-- What to aim for next, in one sentence. Used in the lobby and after a stage.
function Menus.goalText(): string
	local p = profile
	local par = Rules.expectedDamageLevel(p.stage)
	if p.coins >= Rules.damagePrice(p.damage, p.stage) and p.damage < par then
		return `<font color="#7CF08E">Upgrade ready:</font> damage is below stage {F(p.stage)}'s level`
	end
	local kind, it = Rules.nextUnlock(p)
	if kind then
		return if p.coins >= it.price then `<font color="#7CF08E">You can buy the {it.name}!</font>` else `Next: {it.name}, {F(it.price - p.coins)} coins to go`
	end
	local elite = math.ceil(p.stage / 5) * 5
	return if elite == p.stage then "Elite stage: beat it for 10 gems" else `Elite stage {F(elite)} gives 10 gems`
end

function Menus.refresh(p: any)
	profile = p
	ui.coins.Text, ui.gems.Text = F(p.coins), F(p.gems)
	local elite = Rules.isElite(p.stage)
	ui.battleFace.Text = `BATTLE\n<font size="20">{if elite then "ELITE " else ""}STAGE {F(p.stage)}</font>`
	ui.goal.Text = Menus.goalText()
	if not ui.picked then
		Menus.pick(p.weapon)
	end
	Menus.shelf()
	local _, coming = Rules.nextUnlock(p)
	local extra = p.boosts.army or 0
	local function size(level: number): number
		return Rules.startingArmy({ army = level, boosts = p.boosts })
	end
	local a, d = ui.upgrades.army, ui.upgrades.damage
	a.level.Text = `Level {F(p.army + 1)}`
	a.value.Text = `{F(size(p.army))} <font color="#7CF08E">→ {F(size(p.army + 1))}</font>`
	a.note.Text = "Soldiers you start every stage with." .. (if extra > 0 then ` Includes +{math.round(extra * Rules.BOOSTS.army.step * 100)}% boost.` else "")
	a.price:set(if p.army < 400 then Rules.armyPrice(p.army) else nil, p.coins, "MAX")
	local par = Rules.expectedDamageLevel(p.stage)
	d.level.Text = `Level {F(p.damage + 1)}`
	d.value.Text = `{F(Rules.damageShown(p.damage))} <font color="#7CF08E">→ {F(Rules.damageShown(p.damage + 1))}</font>`
	d.note.Text = `+10% for every weapon.\nStage {F(p.stage)} suits level <font color="{if p.damage >= par then "#7CF08E" else "#FF9A8A"}">{F(par + 1)}</font>`
	local price = Rules.damagePrice(p.damage, p.stage)
	d.price:set(price, p.coins)
	for name, view in ui.boosts do
		local level, step = p.boosts[name] or 0, Rules.BOOSTS[name].step
		local next = Rules.BOOST_PRICES[level + 1]
		view.value.Text = if next then `+{math.round(level * step * 100)}% <font color="#7CF08E">→ +{math.round((level + 1) * step * 100)}%</font>` else `+{math.round(level * step * 100)}%`
		for i, pip in view.pips do
			pip.BackgroundColor3 = if i <= level then Ui.GOLD else Ui.WELL
		end
		view.price:set(next, p.gems, "MAX")
	end
	ui.dot_weapons.Visible = coming ~= nil and p.coins >= coming.price
	ui.dot_upgrades.Visible = p.coins >= math.min(price, Rules.armyPrice(p.army))
	ui.mine.Text = Menus.standing()
	Menus.notice(if p.saving then nil else "Your save could not be loaded. Progress in this session will not be kept.")
end

-- Feedback for a purchase: the changed number jumps, or the refused price turns red.
function Menus.bought(kind: string, gems: boolean?)
	local view = ui.upgrades[kind] or ui.weapons[kind]
	if gems then
		view = ui.boosts[kind]
	end
	if view and view.value then
		Ui.pop(view.value, 1.4)
	elseif view and view.card then
		Ui.pop(view.card, 1.08)
	end
	Ui.pop(if gems then ui.gemPill else ui.coinPill)
end

function Menus.denied(kind: string, gems: boolean?)
	local view = if gems then ui.boosts[kind] else ui.upgrades[kind] or ui.weapons[kind]
	if view then
		Ui.paint(if view.price then view.price.button else ui.detail.get.button, Ui.RED)
		task.delay(0.25, function()
			Menus.refresh(profile)
		end)
	end
	Ui.pop(if gems then ui.gemPill else ui.coinPill)
end

function Menus.canBuyPack(product: any): boolean
	return ui.packs[product.key] == true
end

function Menus.busy(value: boolean)
	Ui.paint(ui.battle, if value then Ui.GREY else Ui.RED)
end

function Menus.muted(muted: boolean)
	ui.mute.Text = if muted then "Sound off" else "Sound on"
end

return Menus
