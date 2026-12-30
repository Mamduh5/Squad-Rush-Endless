--!strict
-- The headquarters as this client sees it: pads, name tags, squads that follow their
-- owners, the ranking wall and the display models. Nothing here decides anything.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Shared = game.ReplicatedStorage.Shared
local Places = require(Shared.Places)
local Rules = require(Shared.Rules)
local Menus = require(script.Parent.Menus)
local Ui = require(script.Parent.Ui)
local Units = require(script.Parent.Units)

local Lobby = {}
Lobby.onPad = nil :: ((kind: string?) -> ())?
local me = Players.LocalPlayer
local FLOOR = 0.56 -- top of the rug
local OWN, OTHERS, MOST = 8, 4, 40

local place: Instance
local views: { [Player]: any } = {}
local displays: { any } = {}
local rings: { any } = {}
local screenRows: { any } = {}
local wall: any = {}
local tags: { [string]: TextLabel } = {}
local active = false
local standing: string? = nil

local function tag(player: Player, view: any)
	local g = Ui.make("BillboardGui", { Name = "Tag", Size = UDim2.fromScale(6, 1.9), StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0), LightInfluence = 0, MaxDistance = 90, ResetOnSpawn = false }, me:WaitForChild("PlayerGui"))
	view.tag = g
	view.name = Ui.text(g, player.DisplayName, 20, { Size = UDim2.fromScale(1, 0.48), TextScaled = true, TextColor3 = if player == me then Ui.GOLD else Ui.WHITE }, 2)
	view.stage = Ui.text(g, "", 20, { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.42), TextScaled = true, TextColor3 = Color3.fromRGB(140, 222, 255) }, 2)
end

local function see(player: Player)
	local view = { party = Units.newParty(), tag = nil :: any, name = nil :: any, stage = nil :: any, shown = nil :: any }
	views[player] = view
	tag(player, view)
end

local function forget(player: Player)
	local view = views[player]
	if view then
		Units.setParty(view.party, "rifle", 0, Vector3.zero)
		view.tag:Destroy()
		views[player] = nil
	end
end

function Lobby.init()
	place = workspace:WaitForChild("Lobby")
	local live = place:WaitForChild("Live")
	for _, d in live:GetChildren() do
		local home = d:GetAttribute("Home")
		if home then
			table.insert(displays, { part = d, home = home, axis = d:GetAttribute("Axis"), phase = #displays })
		end
	end
	for _, pad in Places.PADS do
		local model = live:WaitForChild(pad.kind)
		table.insert(rings, { pad = pad, ring = model:WaitForChild("Ring") })
	end
	-- The wall shows the best ten; the panel has all one hundred.
	local gui = Ui.make("SurfaceGui", { Name = "Wall", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 34, LightInfluence = 0, Adornee = live:WaitForChild("Screen"), ResetOnSpawn = false }, me:WaitForChild("PlayerGui"))
	local list = Ui.make("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -76), BackgroundTransparency = 1 }, gui)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	wall.list = list
	wall.empty = Ui.text(gui, "", 40, { Position = UDim2.fromScale(0.05, 0.3), Size = UDim2.fromScale(0.9, 0.25), TextWrapped = true, TextColor3 = Ui.SOFT })
	wall.mine = Ui.text(gui, "", 27, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, 0, 0, 52), TextColor3 = Ui.GOLD })
	-- Who is out fighting, on the gate.
	local gate = Ui.make("SurfaceGui", { Name = "Fighting", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, Adornee = live:WaitForChild("News"), ResetOnSpawn = false }, me:WaitForChild("PlayerGui"))
	wall.fighting = Ui.text(gate, "", 40, { Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.92, 0.88), TextScaled = true, TextWrapped = true, TextColor3 = Ui.INK })
	Ui.make("UITextSizeConstraint", { MaxTextSize = 44 }, wall.fighting)
	-- Price tags show this player's own state: what is owned, what is within reach.
	for _, d in live:GetChildren() do
		local name = d.Name:match("^Tag_(%w+)$")
		if name then
			local g = Ui.make("SurfaceGui", { Name = d.Name, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0, Adornee = d, ResetOnSpawn = false }, me:WaitForChild("PlayerGui"))
			tags[name] = Ui.text(g, "", 40, { Position = UDim2.fromScale(0.05, 0.06), Size = UDim2.fromScale(0.9, 0.88), TextScaled = true, RichText = true, TextColor3 = Ui.INK })
		end
	end
	for _, player in Players:GetPlayers() do
		see(player)
	end
	Players.PlayerAdded:Connect(see)
	Players.PlayerRemoving:Connect(forget)
end

function Lobby.refresh(p: any)
	for name, label in tags do
		if name == "shop" then
			label.Text = `COINS AND GEMS\n<font color="{if Menus.onSale then "#2F9E44" else "#B86A00"}">{if Menus.onSale then "OPEN" else "OPENS SOON"}</font>`
			continue
		end
		local item = if name == "tank" then Rules.TANK else Rules.WEAPONS[name]
		local owned = if name == "tank" then p.tank else p.weapons[name]
		local state, color = `{Rules.format(item.price)} COINS`, "#B86A00"
		if owned then
			state, color = if p.weapon == name then "EQUIPPED" else "OWNED", if p.weapon == name then "#1F6FD6" else "#2F9E44"
		elseif p.coins >= item.price then
			state, color = "BUY NOW!", "#2F9E44"
		end
		label.Text = `{item.name:upper()}\n<font color="{color}">{state}</font>`
	end
end

function Lobby.board(board: any)
	local count = math.min(10, #board.list)
	Menus.fill(wall.list, screenRows, count, 35)
	wall.empty.Text = if count > 0 then "" elseif board.state == "down" then "Ranking unavailable right now" elseif board.state == "loading" then "Loading..." else "Nobody is ranked yet.\nBe the first!"
	wall.mine.Text = Menus.standing()
end

function Lobby.enter(from: CFrame?)
	active = true
	standing = "battle" -- never restart a stage just because the player returns near the gate
	GuiService.TouchControlsEnabled = true
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local character = me.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if human then
		camera.CameraSubject = human
	end
	local at = from or Places.SPAWN
	-- An upright screen is narrow, so stand further back.
	local back = if camera.ViewportSize.Y > camera.ViewportSize.X then 24 else 15
	camera.CFrame = CFrame.lookAt((at * CFrame.new(0, back * 0.4, back)).Position, at.Position + Vector3.new(0, 1.5, 0))
end

function Lobby.exit()
	active = false
	GuiService.TouchControlsEnabled = false
	for _, view in views do
		Units.setParty(view.party, "rifle", 0, Vector3.zero)
		view.tag.Enabled = false
	end
end

local slowly = 0
function Lobby.update(dt: number, clock: number)
	if not active then
		return
	end
	for _, d in displays do
		-- Weapons float over their spools; the tank and the big gem turn.
		d.part.CFrame = if d.axis then CFrame.new(d.axis) * CFrame.Angles(0, clock * 0.35, 0) * CFrame.new(-d.axis) * d.home else d.home * CFrame.new(0, math.sin(clock * 1.6 + d.phase) * 0.25, 0)
	end
	local mine: Vector3? = nil
	slowly -= dt
	local refresh = slowly <= 0
	if refresh then
		slowly = 0.5
	end
	local drawn = 0
	local fighting = {}
	for player, view in views do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local human = character and character:FindFirstChildOfClass("Humanoid")
		local here = root ~= nil and root.Position.Y > Places.LOBBY.Y - 30
		if refresh then
			local fight = player:GetAttribute("Fighting") or 0
			if fight > 0 and player ~= me then
				table.insert(fighting, `{player.DisplayName}: stage {Rules.format(fight)}`)
			end
			if human then
				human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				if player == me and human.WalkSpeed ~= 22 then
					human.WalkSpeed = 22
				end
			end
			view.tag.Adornee = character and character:FindFirstChild("Head")
			view.tag.Enabled = here
			local best = player:GetAttribute("Best") or 0
			local words = if best > 0 then `Stage {Rules.format(best)}` else "New recruit"
			if view.stage.Text ~= words then
				view.stage.Text = words
			end
		end
		if here and root then
			if player == me then
				mine = root.Position
			end
			local count = math.min(player:GetAttribute("Army") or 0, if player == me then OWN else OTHERS, MOST - drawn)
			drawn += count
			Units.setParty(view.party, player:GetAttribute("Weapon") or "rifle", count, root.Position * Vector3.new(1, 0, 1))
			Units.drawParty(view.party, root.CFrame, FLOOR, dt, clock)
		elseif #view.party.list > 0 then
			Units.setParty(view.party, "rifle", 0, Vector3.zero)
		end
	end
	if refresh then
		local text = if #fighting > 0 then "IN BATTLE\n" .. table.concat(fighting, "\n", 1, math.min(4, #fighting)) else "Nobody is in battle.\nGo first!"
		if wall.fighting.Text ~= text then
			wall.fighting.Text = text
		end
	end
	if mine then
		local inside: string? = nil
		for _, r in rings do
			local d = (mine - r.pad.at) * Vector3.new(1, 0, 1)
			local on = d.Magnitude < r.pad.radius
			if on then
				inside = r.pad.kind
			end
			local pulse = if on then 1.08 else 1 + math.sin(clock * 3) * 0.025
			local width = r.pad.radius * 2 * pulse
			r.ring.Size = Vector3.new(1, width, width)
		end
		if inside ~= standing then
			-- Leaving the arrival area clears the initial hold on the gate.
			standing = inside
			if Lobby.onPad then
				task.spawn(Lobby.onPad, inside) -- starting a stage waits for the server
			end
		end
	end
end

return Lobby
