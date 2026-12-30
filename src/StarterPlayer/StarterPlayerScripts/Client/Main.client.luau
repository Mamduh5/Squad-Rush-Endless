--!strict
-- The game flow: lobby, stage, result. Predicts and draws; the server confirms every outcome.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local toys = ReplicatedStorage:WaitForChild("Toy")
while #toys:GetChildren() < (toys:GetAttribute("Count") or 0) do
	task.wait()
end
-- Fetch the toys early: first those on the lobby's buttons and the squad, then the rest, so
-- none is missing in the first battle.
task.spawn(function()
	local first, rest = {}, {}
	for _, toy in toys:GetChildren() do
		local n = toy.Name
		local soon = n == "Coin" or n == "Gem" or n == "GunMachineGun" or n:find("^Soldier[BL]") or n == "SoldierArmsRifle"
		table.insert(if soon then first else rest, toy)
	end
	local provider = game:GetService("ContentProvider")
	provider:PreloadAsync(first)
	provider:PreloadAsync(rest)
end)
local Places = require(Shared:WaitForChild("Places"))
local Rules = require(Shared:WaitForChild("Rules"))
local Stage = require(Shared:WaitForChild("Stage"))
local Sim = require(Shared:WaitForChild("Sim"))
local folder = script.Parent
local World = require(folder:WaitForChild("World"))
local Units = require(folder:WaitForChild("Units"))
local Effects = require(folder:WaitForChild("Effects"))
local Props = require(folder:WaitForChild("Props"))
local Audio = require(folder:WaitForChild("Audio"))
local Leader = require(folder:WaitForChild("Leader"))
local Ui = require(folder:WaitForChild("Ui"))
local Hud = require(folder:WaitForChild("Hud"))
local Menus = require(folder:WaitForChild("Menus"))
local Lobby = require(folder:WaitForChild("Lobby"))
local Sounds = require(folder:WaitForChild("Sounds"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local request = remotes:WaitForChild("Request") :: RemoteFunction
local steer = remotes:WaitForChild("Steer") :: RemoteEvent
local results = remotes:WaitForChild("Result") :: RemoteEvent
local updates = remotes:WaitForChild("Update") :: RemoteEvent

local TICK = Rules.TICK
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB

local profile: any
local sim: any
local run: any
local mode = "loading" -- loading, lobby, play, over, result
local clock, over, spare = 0, 0, 0
local goal, lean, lastX = 0, 0, 0
local pending = buffer.create(240)
local queued = 0
local outcome: any
local shownWin = false
local busy = false

------------------------------------------------------------------------ input
local inputs = Instance.new("Folder")
inputs.Name = "Inputs"
local context = Instance.new("InputContext")
context.Name = "Play"
context.Parent = inputs
local function action(name: string, kind: Enum.InputActionType, bindings: { { [string]: any } }): InputAction
	local a = Instance.new("InputAction")
	a.Name, a.Type = name, kind
	for _, props in bindings do
		local b = Instance.new("InputBinding")
		for k, v in props do
			(b :: any)[k] = v
		end
		b.Parent = a
	end
	a.Parent = context
	return a
end
local move = action("Move", Enum.InputActionType.Direction2D, {
	{ Left = Enum.KeyCode.A, Right = Enum.KeyCode.D },
	{ Left = Enum.KeyCode.Left, Right = Enum.KeyCode.Right },
	{ Left = Enum.KeyCode.DPadLeft, Right = Enum.KeyCode.DPadRight },
	{ KeyCode = Enum.KeyCode.Thumbstick1 },
})
local confirm = action("Confirm", Enum.InputActionType.Bool, {
	{ KeyCode = Enum.KeyCode.Space }, { KeyCode = Enum.KeyCode.Return }, { KeyCode = Enum.KeyCode.ButtonA },
})
inputs.Parent = ReplicatedStorage

local FOLLOW = 0.5 -- how much of the squad's sideways movement the camera follows
-- Low behind the squad: the soldiers' backs and their fire in front, the road ahead above them.
local CAMERA, AIM, VIEW = V(0, 18, 26), V(0, 1, -24), 46
local depth = 0 -- a deep formation moves the camera back a little
local holding = false

local function tall(): boolean
	return camera.ViewportSize.Y > camera.ViewportSize.X * 1.15
end

-- Road width, in studs, covered by the full screen at the squad.
local function screenWidth(): number
	local far = (CAMERA - V(0, 1, 0)):Dot((CAMERA - AIM).Unit)
	return 2 * far * math.tan(math.rad(camera.FieldOfView) / 2) * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
end

UserInputService.InputChanged:Connect(function(input)
	if mode ~= "play" then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		-- The squad runs under the pointer.
		local share = input.Position.X / camera.ViewportSize.X - 0.5
		goal = share * screenWidth() / (1 - FOLLOW)
		holding = false
	elseif input.UserInputType == Enum.UserInputType.Touch then
		-- Drag anywhere. The squad moves with the thumb, slightly amplified.
		goal += input.Delta.X / camera.ViewportSize.X * screenWidth() / (1 - FOLLOW) * 1.2
		holding = false
	end
end)

local function readKeys(dt: number)
	local x = move:GetState().X
	if math.abs(x) > 0.15 then
		if not holding then
			holding = true
			goal = sim.x
		end
		goal += x * 33 * dt
	end
	goal = math.clamp(goal, -Rules.ROAD_HALF, Rules.ROAD_HALF)
end

----------------------------------------------------------------------- events
local function at(x: number, y: number, z: number): Vector3
	return V(x, y, -z)
end

local tankAim, aimed = 0, -9 -- where the tank last fired
local streak, streakAt = 0, -9 -- kills in quick succession
local function countKill(x: number, z: number)
	streak = if clock - streakAt < 0.5 then streak + 1 else 1
	streakAt = clock
	if streak >= 8 and streak % 8 == 0 then
		Hud.streak(streak)
		Effects.bump(0.25)
		Audio.play("streak", 0.15, 1 + math.min(0.6, streak / 60))
	end
end
local function leaderZ(): number
	-- The same distance as in the rules, but the tank's room opens up gradually.
	local n = #Units.squad
	return Rules.lead(n, false) + (Rules.lead(n, true) - Rules.lead(n, false)) * Units.escort
end

-- MOVE! only when the place that is hit next covers the squad. A later place may be painted over
-- the only safe one, and leaving that too early is what gets a squad hit.
local told: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function alarm()
	local zones = sim.bossEntity.zones or {}
	local soonest = math.huge
	for _, z in zones do
		if not z.done then
			soonest = math.min(soonest, z.land)
		end
	end
	for _, z in zones do
		if not z.done and not told[z] and z.land < soonest + 0.2 and math.abs(sim.x - z.x) < z.half + sim:halfWidth() * 0.45 then
			told[z] = true
			Hud.shout("MOVE!", rgb(255, 92, 80), 0.5)
		end
	end
end

local function handle(e: any, root: CFrame)
	local kind = e.kind
	if kind == "shoot" then
		Units.recoil()
		Effects.muzzle(Units.muzzles(root, math.min(6, e.barrels + 1)))
		Audio.play(run.weapon, 0.02)
	elseif kind == "hit" then
		Units.hitEnemy(e.id)
		Effects.spark(at(e.x, if e.boss then 3 + math.random() * 3 elseif e.role == "heavy" then 1.5 + math.random() * 2 else 1.9, e.z), if e.boss then 1.5 else 1)
		Audio.play("hit", 0.045)
	elseif kind == "kill" then
		Units.killEnemy(e.id, e.x, e.z, e.boss, false, e.idle, if e.cause == "train" then V(16, 26, -6) else Effects.throw())
		Effects.kill(at(e.x, if e.boss then 5 else 1.8, e.z), e.boss)
		if not e.idle then
			countKill(e.x, e.z)
			Audio.play(if e.boss then "bossDown" else "kill", 0.05, (if e.role == "runner" then 1.35 else 1) * (1 + math.min(streak, 16) * 0.02))
		end
		if e.role == "heavy" and not e.idle then -- a money box: it pays out when it breaks
			Audio.play("heavyDown")
			Effects.crash(at(e.x, 2, e.z))
			Effects.bump(0.3)
			for _ = 1, 3 do
				Effects.coin(at(e.x + math.random(-2, 2), 2.5, e.z), true)
			end
		elseif e.boss then
			Effects.bump(1.4)
			local where = at(e.x, 4, e.z)
			task.spawn(function() -- he comes apart in stages and his money rains on the squad
				for i = 1, 5 do
					Effects.crash(where + V(math.random(-5, 5), math.random(-2, 4), math.random(-4, 4)))
					Effects.ring(where * V(1, 0, 1), 5 + i * 2.4, if i % 2 == 0 then rgb(255, 206, 70) else rgb(190, 120, 255))
					for _ = 1, 4 do
						Effects.coin(where + V(math.random(-5, 5), math.random(0, 3), math.random(-4, 4)), true)
					end
					Audio.play("crate", 0.05, 0.8 + i * 0.08)
					task.wait(0.22)
				end
			end)
		else
			Effects.coin(at(e.x, 1.5, e.z))
		end
	elseif kind == "blast" then
		Effects.blast(at(e.x, 0.8, e.z), Rules.WEAPONS[run.weapon].splash)
		Effects.bump(0.22)
		Audio.play("blast", 0.07)
	elseif kind == "tank" then
		Units.setTank(true)
		Effects.join(at(sim.x, 2, sim.z), 40)
		Effects.bump(0.6)
		Hud.tank("here")
		Hud.shout('TANK JOINED!\n<font size="20" color="#FFFFFF">It shells whole packs until the stage ends</font>', rgb(140, 230, 110), 1.6)
		Audio.play("arrive")
		Audio.play("engine")
	elseif kind == "tankFire" then
		Units.fireTank()
		tankAim, aimed = math.atan2(sim.x - e.x, math.max(8, e.z - sim.z)), clock
		Effects.shell(Units.tankMuzzle(root), at(e.x, 1, e.z), Rules.TANK.flight)
		Effects.bump(0.35)
		Audio.play("tank")
	elseif kind == "tankHit" then
		Effects.blast(at(e.x, 0.8, e.z), Rules.TANK.splash, true)
		Effects.bump(0.6)
		Audio.play("shellHit")
	elseif kind == "crash" then
		Units.killEnemy(e.id, e.x, e.z, false, true)
		Effects.kill(at(e.x, 1.5, e.z))
	elseif kind == "loss" then
		if e.count > 0 then
			Units.casualties(e.count, sim.army, e.x - sim.x, root)
			Effects.text("−" .. Rules.format(e.count), rgb(255, 96, 88), at(e.x, 5, e.z + 1), 0.8 + math.min(0.6, e.count / math.max(1, sim.army + e.count) * 3))
			Effects.bump(if e.cause == "boss" or e.cause == "train" then 1.2 elseif e.cause == "wall" then 0.7 else 0.4)
			Audio.play("loss", 0.07)
		end
	elseif kind == "gate" then
		Props.gateTaken(e.row, e.gate)
		local good = e.after >= e.before
		Effects.confetti(at(sim.x, 5, sim.rows[e.row].z), if good then rgb(70, 160, 255) else rgb(255, 80, 80))
		Effects.text(Rules.gateText(e.op, e.value), if good then rgb(120, 220, 255) else rgb(255, 96, 88), at(sim.x, 7, sim.z + 2), 1.5)
		if good then
			Units.setCount(sim.army)
			Units.rally()
			Effects.join(at(sim.x, 2, sim.z))
			Audio.play("gateGood")
		else
			-- First the fallen, so they are seen falling; only then do others step in.
			Units.casualties(math.max(1, e.before - e.after), sim.army, 0, root)
			Audio.play("gateBad")
		end
	elseif kind == "gateHit" then
		Props.gateHit(e.row, e.gate, sim.rows[e.row].gates[e.gate].op, sim.rows[e.row].gates[e.gate].value, e.stepped, e.full)
		Effects.spark(at(e.x, 2.2, e.z - 0.3), 1)
		if e.stepped then
			local grow = sim.rows[e.row].gates[e.gate]
			Audio.play("gateTick", 0.05, 0.8 + 0.7 * math.clamp((if grow.op == "-" then -grow.value else grow.value) / math.max(1, grow.grow.max), 0, 1))
		end
	elseif kind == "crateHit" then
		local c = sim.crates[e.id]
		Props.crateHit(e.id, c.hp / c.max)
		Effects.spark(at(e.x, 2, e.z), 1)
		Audio.play("crateHit", 0.06)
	elseif kind == "crate" then
		Props.remove("crates", e.id)
		Effects.crate(at(e.x, 2, e.z))
		if e.reward == "none" then
			Audio.play("wall")
			Effects.crash(at(e.x - 2, 2, e.z))
			Effects.crash(at(e.x + 2, 2, e.z))
		else
			local color = if e.reward == "army" then rgb(124, 240, 142) elseif e.reward == "coins" then rgb(255, 224, 92) else rgb(255, 190, 80)
			Effects.text(Props.prize(run.stage, e.reward, e.value), color, at(e.x, 5, e.z), 1.3)
			Audio.play("gateGood")
			if e.reward == "army" then
				Units.setCount(sim.army)
				Units.rally()
			elseif e.reward == "fire" then
				Effects.setPower(sim.boost)
			else
				for _ = 1, 8 do
					Effects.coin(at(e.x + math.random(-2, 2), 2.5, e.z), true)
				end
			end
		end
		Effects.bump(0.35)
		Audio.play("crate")
	elseif kind == "crateCrash" then
		Props.remove("crates", e.id)
		Effects.crash(at(e.x, 2, e.z))
		Audio.play("wall")
	elseif kind == "train" then
		Hud.shout("TRAIN!", rgb(255, 92, 80), 1.1)
		Audio.play("whistle")
		for i = 1, 5 do
			task.delay(0.3 + i * 0.32, Audio.play, "train", 0.05)
		end
	elseif kind == "hazard" then
		Effects.crash(at(e.x, 1.5, e.z))
		Audio.play("crate")
	elseif kind == "boss" then
		Audio.play("roar")
		Effects.bump(0.7)
	elseif kind == "bossRage" then
		Hud.shout("HE'S ANGRY!", rgb(255, 120, 60), 1)
		Effects.ring(at(e.x, 0, e.z), 9, rgb(255, 92, 60))
		Effects.bump(0.8)
		Audio.play("roar", 0.1, 1.2)
	elseif kind == "bossWarn" then
		Effects.warn(e.lanes, e.half, e.time, e.z, sim.z)
		Audio.play("warn")
		local mine = false
		for _, lane in e.lanes do
			mine = mine or math.abs(sim.x - lane) < e.half + sim:halfWidth() * 0.45
		end
		if mine then
			Hud.shout("MOVE!", rgb(255, 92, 80), e.time * 0.8)
		end
	elseif kind == "bossSlam" then
		Effects.slam(e.lanes, e.half, e.z, sim.z)
		Effects.bump(1.2)
		Audio.play("stomp")
		if e.caught then
			Hud.shout("HIT!", rgb(255, 92, 80), 0.7)
		elseif e.more then
			Hud.shout("AGAIN!", rgb(255, 170, 60), 0.6)
		else
			Hud.shout('DODGED!\n<font size="21" color="#FFFFFF">Brute stunned: extra damage</font>', rgb(255, 214, 70), 1.3)
			Audio.play("gateGood")
		end
	elseif kind == "bossMove" then
		-- One cue per attack, so the ear learns them: a fired gun, a ratchet, a rolling wheel.
		if e.move:find("^beat") then
			Audio.play("ratchet")
		elseif e.move:find("^cog") then
			Audio.play("wheel")
		end
	elseif kind == "bossZone" then
		local muzzle = if not e.lane and not e.from then Units.bossShot(sim.bossEntity.id) else nil
		Effects.zone(e, sim.z, leaderZ(), muzzle)
		if muzzle then
			Audio.play("cannon", 0.05)
			Effects.bump(0.5)
		else
			Audio.play("warn", 0.1)
		end
		alarm()
	elseif kind == "bossLand" then
		Effects.land(e, sim.z, leaderZ())
		Effects.bump(if e.wheel then 0.6 else 1.1)
		Audio.play(if e.wheel then "wall" elseif e.lane then "mallet" else "shellHit", 0.05)
		if e.caught then
			Hud.shout("HIT!", rgb(255, 92, 80), 0.7)
		else
			alarm()
		end
	elseif kind == "bossRolled" then
		Audio.play("clang")
		alarm()
	elseif kind == "bossOpen" then
		local words = if e.boss == "destroyer" then "Reloading: hit the open engine" else "He is wound down: extra damage"
		Hud.shout((if e.clean then "DODGED!" else "NOW!") .. `\n<font size="21" color="#FFFFFF">{words}</font>`, rgb(255, 214, 70), 1.3)
		Audio.play(if e.boss == "destroyer" then "hatch" else "unwind")
		if e.clean then
			Audio.play("gateGood")
		end
	elseif kind == "win" then
		Effects.calm()
		Audio.play("win")
	elseif kind == "lose" then
		Effects.calm()
		Audio.play("lose")
	end
end

------------------------------------------------------------------- stage flow
local function send()
	if queued > 0 and run then
		local out = buffer.create(queued)
		buffer.copy(out, 0, pending, 0, queued)
		steer:FireServer(run.id, out)
		queued = 0
	end
end

local function ask(what: string, argument: any?): (any, any)
	local ok, reply = pcall(function()
		return request:InvokeServer(what, argument)
	end)
	if ok and reply then
		profile = reply.profile or profile
		return reply.ok, reply
	end
	return false, nil
end

local function playerList(shown: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, shown and not tall())
	end)
end

local function refresh()
	Menus.refresh(profile)
	Lobby.refresh(profile)
	if mode == "result" then
		Hud.refresh(profile)
	end
end

local function clearStage()
	run, sim = nil, nil
	Units.clearEnemies()
	Units.clearSquad()
	Units.setTank(false)
	Effects.clear()
	Props.clear()
end

local function showLobby(first: boolean?)
	mode = "lobby"
	clearStage()
	Leader.remove()
	World.lobby()
	Hud.hideAll()
	Lobby.enter(if first then nil else Places.RETURN)
	refresh()
	Menus.show(true, true)
	Menus.busy(false)
	playerList(true)
	Audio.music("lobby", 0.22)
end

local function toLobby()
	if busy or mode == "lobby" then
		return
	end
	busy = true
	Hud.curtain("LOBBY", function()
		ask("lobby")
		showLobby()
	end)
	busy = false
end

local drawResult: (number) -> ()
-- The squad celebrates (or regroups) on the road while the result is on screen.
local function toResult()
	mode = "result"
	shownWin = outcome.win
	clearStage()
	World.start(outcome.stage)
	Units.setWeapon(profile.weapon)
	Units.setTank(profile.tank == true, true)
	Units.setCount(if outcome.win then outcome.army else Rules.startingArmy(profile), true)
	Leader.build(profile.weapon)
	Hud.showResult(profile, outcome)
	Hud.busy(false)
	Menus.refresh(profile)
	Menus.show(false, true)
	Audio.music("battle", 0.16)
	drawResult(0) -- the scenery just moved: never show one frame of it from the old place
end

local function begin()
	if busy or (mode ~= "lobby" and mode ~= "result") then
		return
	end
	busy = true
	Menus.busy(true)
	Hud.busy(true)
	Audio.play("click")
	Leader.build(profile.weapon) -- copy the avatar before the server moves it away
	local ok, reply = ask("start")
	if not ok or not reply or not reply.run then
		busy = false
		Menus.busy(false)
		Hud.busy(false)
		if mode == "lobby" then
			Leader.remove()
		end
		return
	end
	local layout = Stage.generate(reply.run.stage, reply.run.relief)
	Hud.curtain((if layout.elite then "ELITE " else "") .. `STAGE {Rules.format(reply.run.stage)}\n<font size="34" color="#FFE08A">{Stage.TITLES[layout.theme]}</font>`, function()
		Lobby.exit()
		clearStage()
		run = reply.run
		outcome = nil
		sim = Sim.new({ layout = layout, army = run.army, ratio = run.ratio, weapon = run.weapon, tank = run.tank })
		sim.events = {}
		queued, spare, over = 0, 0, 0
		goal, lean, lastX, holding = 0, 0, 0, false
		World.start(run.stage, layout)
		Props.start(layout)
		Units.elite = layout.elite == true
		Units.setWeapon(run.weapon)
		tankAim, aimed = 0, -9
		Units.setCount(run.army, true)
		Effects.setWeapon(run.weapon)
		streak, depth = 0, 0
		Menus.show(false, false)
		playerList(false)
		Hud.showPlay(run, layout, Rules.boost(profile.boosts, "coins"))
		mode = "play"
		Audio.music("battle", 0.3)
	end)
	busy = false
end

local function buy(kind: string?, gems: boolean?)
	if not kind or busy or (mode ~= "lobby" and mode ~= "result") then
		return
	end
	busy = true
	local ok = ask(if gems then "boost" else "buy", kind)
	busy = false
	if mode ~= "lobby" and mode ~= "result" then
		return
	end
	refresh()
	local screen: any = if mode == "result" then Hud else Menus
	if ok then
		screen.bought(kind, gems)
		Audio.play("buy")
		if mode == "result" then
			Units.setWeapon(profile.weapon)
			Leader.build(profile.weapon)
			if kind == "tank" then
				Units.setTank(true)
				Audio.play("arrive")
			end
			if kind == "army" and not shownWin then
				Units.setCount(Rules.startingArmy(profile))
			end
			Effects.join(V(0, 2, 0))
		end
	else
		screen.denied(kind, gems)
		Audio.play("denied")
	end
end

local muted = false
Menus.on = {
	start = begin,
	buy = buy,
	boost = function(name: string) buy(name, true) end,
	select = function(name: string)
		if busy or profile.weapon == name then
			return
		end
		Audio.play("click")
		ask("select", name)
		refresh()
		Menus.bought(name)
	end,
	-- Only Roblox's own prompt can take Robux, and only a server receipt adds coins or gems.
	pack = function(product: any)
		if Menus.canBuyPack(product) then
			Audio.play("click")
			MarketplaceService:PromptProductPurchase(player, product.id)
		else
			Audio.play("denied")
		end
	end,
	mute = function()
		muted = not muted
		Audio.mute(muted)
		Menus.muted(muted)
	end,
	-- Roblox's player list lies above the game's own interface and would cover the close button.
	opened = function()
		Audio.play("click")
		playerList(false)
	end,
	picked = function() Audio.play("click") end,
	closed = function() playerList(mode == "lobby") end,
}
Hud.on = {
	next = begin,
	lobby = toLobby,
	buy = buy,
	retreat = function()
		if mode == "play" then
			mode = "over"
			over = -1e9
			send()
			toLobby()
		end
	end,
	tick = function() Audio.play("coin") end,
}
Lobby.onPad = function(kind: string?)
	if mode ~= "lobby" then
		return
	end
	if kind == "battle" then
		begin()
	elseif kind then
		-- The tank stands on its own, but it is sold from the same shelf.
		Menus.open(if kind == "tank" then "weapons" else kind, if kind == "tank" then "tank" else nil)
	else
		Menus.close()
	end
end
confirm.Pressed:Connect(function()
	-- In the lobby these keys jump. A focused button already handles its own activation.
	if mode == "result" and not GuiService.SelectedObject then
		begin()
	end
end)

results.OnClientEvent:Connect(function(result)
	profile = result.profile
	if run and result.id == run.id then
		outcome = result
	end
end)
updates.OnClientEvent:Connect(function(new, granted)
	profile = new
	refresh()
	if granted then
		Audio.play("buy")
		Audio.play("gateGood")
		Menus.pack(granted.currency, granted.amount)
	end
end)
-- The prompt closing proves nothing. It only decides what the shop says while the receipt is on its way.
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, _: number, paid: boolean)
	if userId == player.UserId and os.clock() - Menus.granted > 5 then
		Menus.shopSays(if paid then "Roblox is confirming your purchase. It arrives by itself, even if you leave." else nil)
	end
end)

local function fetchBoard()
	local ok, reply = pcall(function()
		return request:InvokeServer("board")
	end)
	if ok and reply and reply.list then
		Menus.setBoard(reply)
		Lobby.board(reply)
	end
end

------------------------------------------------------------------------- hints
local MET = { runner = "Runners are fast but weak. Shoot them first!", heavy = "Heavies are slow and tough. Keep shooting!" }
local function hints()
	local text: string? = nil
	local layout, z = sim.layout, sim.z
	if sim.status == "boss" then
		local state = sim.bossEntity and sim.bossEntity.state
		if run.stage <= 2 and state == "warn" then
			text = "Get out of the red zone!"
		elseif sim.bossTime < 4.5 then
			text = if run.stage <= 2 then "Dodge the Brute's slam to stun it" else layout.boss.tip
		end
	elseif run.stage == 1 then
		if z < 42 then
			text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Drag to move. Your squad shoots by itself." else "Move with the mouse or A / D. Your squad shoots by itself."
		else
			local row, crate = layout.rows[sim.nextRow], nil
			for _, c in sim.crates do
				if c.state == "up" and c.z > z then
					crate = c
					break
				end
			end
			if crate and crate.z - z < 80 then
				text = "Shoot a crate open before you reach it."
			elseif row and row.z - z < 60 and sim.nextRow == 1 then
				text = "Run through a gate to recruit soldiers for this stage."
			end
		end
	elseif run.stage == Stage.RUNNERS or run.stage == Stage.HEAVIES then
		-- The first meeting with a new enemy gets one sentence.
		local role = if run.stage == Stage.RUNNERS then "runner" else "heavy"
		for _, e in sim.enemies do
			if e.role == role and e.hp > 0 and e.z - z < Rules.AGGRO then
				text = MET[role]
				break
			end
		end
	end
	Hud.hint(text)
end

-------------------------------------------------------------------------- frame
local function drawCamera(x: number, z: number, dt: number)
	depth += (math.max(0, leaderZ() - 6) - depth) * (1 - math.exp(-3 * dt))
	local shake = Effects.shake ^ 2 * 0.5
	local jolt = V(math.noise(clock * 22, 1) * shake, math.noise(clock * 22, 9) * shake, 0)
	local base = V(x * FOLLOW, 0, -z) + jolt
	camera.CFrame = CFrame.lookAt(base + CAMERA + V(0, depth * 0.6, depth * 0.95), base + AIM)
end

-- Slides the drawn block sideways where it would stand over the edge of the road.
local shove = 0
local function hold(x: number, z: number, dt: number): number
	local low, high = -Rules.ROAD_HALF, Rules.ROAD_HALF
	local lead = Rules.lead(sim.army, sim.tank ~= nil)
	for i = sim.nextRoad, #sim.layout.roads do
		local road = sim.layout.roads[i]
		if z + lead > road.from - 6 and z - lead < road.to then
			if road.kind == "bridge" then
				low, high = -road.half, road.half
			elseif x < 0 then
				high = -road.half
			else
				low = road.half
			end
		end
	end
	local half = Rules.halfWidth(#Units.squad, sim.tank ~= nil)
	local want = math.max(0, low + half - x) - math.max(0, x + half - high)
	shove += (want - shove) * (1 - math.exp(-14 * dt))
	return shove
end

local angle = 0
function drawResult(dt: number)
	-- A slow look at the squad from the front quarter, above the result sheet.
	angle += dt
	local size = math.min(#Units.squad, Rules.MAX_VISIBLE)
	local far = 9.5 + math.sqrt(size) * 1.8
	local a = math.rad(20) + math.sin(angle * 0.35) * 0.16
	far *= if tall() then 1.55 else 1.25
	-- Everyone turns around, so the room is behind them in the picture.
	local eye = V(-math.sin(a) * far, 3.4 + far * 0.22, math.cos(a) * far)
	camera.CFrame = CFrame.lookAt(eye, V(0, 0.4 - far * 0.13, 0))
	local back = CFrame.Angles(0, math.pi, 0)
	Units.drawSquad(back, dt, 0, if shownWin then "cheer" else "aim", clock)
	Units.drawTank(back, dt, false, clock, 0)
	Leader.draw(back * C(0, 0, -leaderZ() - 1.6), if shownWin then "cheer" else "aim")
end

local function stepStage(dt: number)
	readKeys(dt)
	spare += dt
	while spare >= TICK and mode == "play" do
		spare -= TICK
		local byte = math.round(goal * 10)
		Units.remember(sim.enemies)
		sim:step(byte / 10)
		buffer.writei8(pending, queued, byte)
		queued += 1
		if queued >= 12 then
			send()
		end
		local root = C(sim.x, 0, -sim.z)
		for _, e in sim.events do
			-- A failed effect must never stop the stage.
			local ok, problem = pcall(handle, e, root)
			if not ok then
				warn(`[SquadRush] {e.kind}: {problem}`)
			end
		end
		table.clear(sim.events)
		if sim.status == "win" or sim.status == "lose" then
			send()
			mode = "over"
			over = 0
			Hud.hint(nil)
		end
	end
	if mode == "play" then
		hints()
	end
end

local function drawStage(dt: number)
	local slow = dt
	if mode == "over" then
		over += dt
		if sim.status == "win" and over < 0.8 then
			slow = dt * 0.3 -- savour the Brute going down
		end
	end
	local late = if mode == "play" then TICK - spare else 0
	local z = sim.z - (if sim.status == "run" then Rules.ADVANCE * late else 0)
	local x = sim.x
	local speed = (x - lastX) / math.max(dt, 1e-3)
	lastX = x
	lean += (math.clamp(speed * 0.008, -0.24, 0.24) - lean) * (1 - math.exp(-16 * dt))
	local root = C(x + hold(x, z, dt), 0, -z)
	local stance = if sim.status == "run" and mode == "play" then "run" elseif sim.status == "win" then "cheer" else "aim"
	debug.profilebegin("SR units")
	Units.drawSquad(root, slow, lean, stance, clock)
	local lost = sim.status == "lose"
	Leader.draw(C(x, 0, -z) * C(0, 0, -leaderZ()) * CFrame.Angles(0, 0, -lean), if lost then "down" else stance, if lost then over else 0)
	Units.drawTank(root, slow, sim.status == "run" and mode == "play", clock, if clock - aimed < 1.4 then tankAim else 0)
	Units.drawEnemies(sim.enemies, 1 - late / TICK, slow, clock, sim.z, x)
	Units.drawFalling(slow)
	debug.profileend()
	debug.profilebegin("SR effects")
	Effects.drawBullets(if mode == "play" then sim.bullets else {}, sim.weapon.speed * late, late, sim.z + math.max(1.5, leaderZ() - 1.2))
	Effects.update(slow, V(x, 0, -z))
	debug.profileend()
	debug.profilebegin("SR props")
	Props.update(z, dt, x)
	Props.drawTrain(sim.train, sim.nextTrain, z, dt)
	if sim.train and math.random() < dt * 24 then
		Effects.smoke(Props.stack)
	end
	World.update(z)
	local brute = sim.bossEntity
	if brute and brute.raged and brute.hp > 0 and math.random() < dt * (if brute.hp < brute.max * 0.25 then 16 else 7) then
		Effects.smoke(at(brute.x + math.random(-2, 2), 8, brute.z))
	end
	debug.profileend()
	drawCamera(x, z, dt)
	debug.profilebegin("SR hud")
	-- The number of soldiers follows the squad sideways, at a fixed height of the screen.
	Hud.update(sim, camera:WorldToViewportPoint(V(x + shove, 1, -z + 4)).X / math.max(1, camera.ViewportSize.X))
	debug.profileend()
	if mode == "over" and over > (if sim.status == "win" then 2.2 else 1.3) then
		Hud.hideCount()
		if outcome then
			toResult()
		elseif over > 6 then
			-- The server never confirmed this run. Return with its real profile.
			over = -1e9
			task.spawn(toLobby)
		end
	end
end

local function frame(dt: number)
	dt = math.min(dt, 0.1)
	clock += dt
	if mode == "lobby" then
		debug.profilebegin("SR lobby")
		Lobby.update(dt, clock)
		debug.profileend()
	elseif mode ~= "loading" then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = VIEW
		if mode == "result" then
			drawResult(dt)
			Effects.update(dt, Vector3.zero)
		elseif sim then
			if mode == "play" then
				debug.profilebegin("SR sim")
				stepStage(dt)
				debug.profileend()
			end
			drawStage(dt)
		end
	end
	Units.flush()
end

------------------------------------------------------------------------- start
local gui = Ui.make("ScreenGui", { Name = "SquadRush", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ClipToDeviceSafeArea = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local scale = Ui.make("UIScale", {}, gui)
for _, item in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(item, false)
	end)
end
World.init()
Units.root.Parent = workspace
Props.root.Parent = workspace
Effects.init()
Effects.onCoin = function() Audio.play("coin", 0.06) end
Audio.init(Sounds.clips, Sounds.music)
Menus.init(gui)
Hud.init(gui)
Lobby.init()
local function fit()
	local v = camera.ViewportSize
	-- Upright phones get a narrower layout, so everything on it is larger.
	local upright = tall()
	scale.Scale = if upright then math.clamp(math.min(v.X / 540, v.Y / 860), 0.45, 1.7) else math.clamp(math.min(v.X / 1000, v.Y / 490), 0.45, 1.25)
	CAMERA = if upright then V(0, 19, 21) else V(0, 18, 26) -- from further back through a longer lens: the fight fills the picture, not the scenery
	AIM = if upright then V(0, 1, -20) else V(0, 1, -24)
	VIEW = if upright then 66 else 46
	Hud.fit(upright)
	Menus.fit(upright)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
RunService.RenderStepped:Connect(frame)

repeat
	ask("load")
	if not profile then
		task.wait(1)
	end
until profile
if not player.Character then
	player.CharacterAdded:Wait()
end
showLobby(true)
player.CharacterAdded:Connect(function(character)
	local human = character:WaitForChild("Humanoid", 10)
	if mode == "lobby" and human then
		camera.CameraSubject = human
	end
end)
remotes:GetAttributeChangedSignal("Board"):Connect(fetchBoard)
task.spawn(fetchBoard)
task.spawn(Units.warm, profile.weapon)
