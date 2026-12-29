--!strict
-- The game loop: input, prediction, drawing. The server confirms every outcome.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Scenery")
local Rules = require(Shared:WaitForChild("Rules"))
local Stage = require(Shared:WaitForChild("Stage"))
local Sim = require(Shared:WaitForChild("Sim"))
local folder = script.Parent
local World = require(folder:WaitForChild("World"))
local Units = require(folder:WaitForChild("Units"))
local Effects = require(folder:WaitForChild("Effects"))
local Props = require(folder:WaitForChild("Props"))
local Audio = require(folder:WaitForChild("Audio"))
local Hud = require(folder:WaitForChild("Hud"))
local Sounds = require(folder:WaitForChild("Sounds"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local request = remotes:WaitForChild("Request") :: RemoteFunction
local steer = remotes:WaitForChild("Steer") :: RemoteEvent
local results = remotes:WaitForChild("Result") :: RemoteEvent

local TICK = Rules.TICK
local camera = workspace.CurrentCamera
local V, C = Vector3.new, CFrame.new

local profile: any
local sim: any
local run: any
local mode = "base" -- base, play, over
local clock, over, spare = 0, 0, 0
local goal, lean, lastX = 0, 0, 0
local pending = buffer.create(240)
local queued = 0
local outcome: any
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

local FOLLOW = 0.42 -- how much of the squad's sideways movement the camera follows
local CAMERA = V(0, 20.5, 19)
local AIM = V(0, 0, -23)
local holding = false

-- Road width, in studs, covered by the full screen at the squad.
local function screenWidth(): number
	local depth = (CAMERA - V(0, 1, 0)):Dot((CAMERA - AIM).Unit)
	return 2 * depth * math.tan(math.rad(camera.FieldOfView) / 2) * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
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

local function handle(e: any, root: CFrame)
	local kind = e.kind
	if kind == "shoot" then
		Units.recoil()
		Effects.muzzle(Units.muzzles(root, math.min(6, e.barrels + 1)))
		Audio.play(run.weapon, 0.02)
	elseif kind == "hit" then
		Units.hitEnemy(e.id)
		Effects.spark(at(e.x, if e.boss then 3 + math.random() * 3 else 1.9, e.z), if e.boss then 4 else 3)
		Audio.play("hit", 0.045)
	elseif kind == "kill" then
		Units.killEnemy(e.id, e.x, e.z, e.boss)
		Effects.kill(at(e.x, if e.boss then 5 else 1.8, e.z), e.boss)
		Audio.play(if e.boss then "bossDown" else "kill", 0.05)
		if e.boss then
			Effects.bump(1.4)
		end
	elseif kind == "crash" then
		Units.killEnemy(e.id, e.x, e.z, false, true)
		Effects.kill(at(e.x, 1.5, e.z))
	elseif kind == "loss" then
		if e.count > 0 then
			Units.casualties(e.count, sim.army, e.x - sim.x, root)
			Effects.text("−" .. Rules.format(e.count), Color3.fromRGB(255, 96, 88), at(e.x, 5, e.z + 1), 0.8)
			Effects.bump(if e.cause == "boss" then 0.8 else 0.4)
			Audio.play("loss", 0.07)
		end
	elseif kind == "gate" then
		Props.gateTaken(e.row, e.gate)
		local good = e.after >= e.before
		Units.setCount(sim.army)
		Effects.text(Rules.gateText(e.op, e.value), if good then Color3.fromRGB(120, 220, 255) else Color3.fromRGB(255, 96, 88), at(sim.x, 7, sim.z + 2), 1.5)
		if good then
			Effects.join(at(sim.x, 2, sim.z))
		end
		Audio.play(if good then "gateGood" else "gateBad")
		if not good then
			Units.casualties(math.max(1, e.before - e.after), sim.army, 0, root)
		end
	elseif kind == "crateHit" then
		local c = sim.crates[e.id]
		Props.crateHit(e.id, c.hp / c.max)
		Effects.spark(at(e.x, 2, e.z), 3)
		Audio.play("crateHit", 0.06)
	elseif kind == "crate" then
		Props.remove("crates", e.id)
		Effects.crate(at(e.x, 2, e.z))
		if e.reward == "army" then
			Units.setCount(sim.army)
			Effects.text("+" .. Rules.format(e.value), Color3.fromRGB(124, 240, 142), at(e.x, 5, e.z), 1.3)
		else
			Effects.text(`POWER +{math.floor(e.value * 100 + 0.5)}%`, Color3.fromRGB(255, 190, 80), at(e.x, 5, e.z), 1.3)
		end
		Effects.bump(0.3)
		Audio.play("crate")
		Audio.play("gateGood")
	elseif kind == "crateCrash" then
		Props.remove("crates", e.id)
		Effects.crash(at(e.x, 2, e.z))
		Audio.play("crate")
	elseif kind == "hazard" then
		Effects.crash(at(e.x, 1.5, e.z))
		Audio.play("crate")
	elseif kind == "boss" then
		Audio.play("roar")
		Effects.bump(0.7)
	elseif kind == "bossHit" then
		Effects.crash(at(e.x, 1, e.z - 4))
		Audio.play("stomp")
	elseif kind == "win" then
		Audio.play("win")
	elseif kind == "lose" then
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

local function toBase(result: any?)
	mode = "base"
	run, sim = nil, nil
	Units.clearEnemies()
	Effects.clear()
	Props.clear()
	World.start(profile.stage)
	Units.setWeapon(profile.weapon)
	Units.clearSquad()
	Units.setCount(Rules.armySize(profile.army), true)
	Hud.showBase(profile, result)
	Hud.busy(false)
	Audio.music(true, 0.16)
end

local function begin()
	if busy or mode ~= "base" then
		return
	end
	busy = true
	Hud.busy(true)
	Audio.play("click")
	local ok, reply = pcall(function()
		return request:InvokeServer("start")
	end)
	busy = false
	if not ok or not reply or not reply.run then
		Hud.busy(false)
		return
	end
	run = reply.run
	outcome = nil
	local layout = Stage.generate(run.stage, run.relief)
	sim = Sim.new({ layout = layout, army = run.army, ratio = run.ratio, weapon = run.weapon })
	sim.events = {}
	queued, spare, over = 0, 0, 0
	goal, lean, lastX, holding = 0, 0, 0, false
	World.start(run.stage)
	Props.start(layout)
	Units.setWeapon(run.weapon)
	Units.clearSquad()
	Units.setCount(run.army, true)
	Effects.setWeapon(run.weapon)
	Hud.showPlay(run.stage, layout.elite, run.weapon)
	mode = "play"
	Audio.music(true, 0.3)
end

local function ask(what: string, argument: any?): any
	local ok, reply = pcall(function()
		return request:InvokeServer(what, argument)
	end)
	if ok and reply then
		profile = reply.profile
		return reply.ok
	end
	return false
end

Hud.onStart = begin
Hud.onBuy = function(kind: string)
	if busy or mode ~= "base" then
		return
	end
	busy = true
	local ok = ask("buy", kind)
	busy = false
	if mode == "base" then
		Hud.refresh(profile)
		if ok then
			Hud.bought(kind)
			Audio.play("buy")
			Units.setWeapon(profile.weapon)
			Units.setCount(Rules.armySize(profile.army))
			Effects.join(V(0, 2, 0))
		else
			Hud.denied(kind)
			Audio.play("denied")
		end
	end
end
Hud.onSelect = function(name: string)
	if profile.weapons[name] then
		Audio.play("click")
		ask("select", name)
		if mode == "base" then
			Hud.refresh(profile)
			Units.setWeapon(profile.weapon)
		end
	else
		Hud.onBuy(name)
	end
end
Hud.onRetreat = function()
	if mode == "play" then
		mode = "over"
		over = 1.2
		send()
		ask("retreat")
	end
end
local muted = false
Hud.onMute = function()
	muted = not muted
	Audio.mute(muted)
	Hud.muted(muted)
end
confirm.Pressed:Connect(function()
	-- A focused button already handles its own activation.
	if mode == "base" and not GuiService.SelectedObject then
		begin()
	end
end)

results.OnClientEvent:Connect(function(result)
	profile = result.profile
	if run and result.id == run.id then
		outcome = result
	end
end)

------------------------------------------------------------------------- hints
local function hints()
	if run.stage > 1 then
		return
	end
	local layout, z = sim.layout, sim.z
	local text: string? = nil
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
			text = "Run through a gate to change your squad."
		elseif sim.status == "boss" and sim.bossTime < 4 then
			text = "Bring down the Brute before it reaches you!"
		end
	end
	Hud.hint(text)
end

-------------------------------------------------------------------------- frame
local function drawCamera(x: number, z: number, dt: number)
	local shake = Effects.shake ^ 2 * 0.7
	local jolt = V(math.noise(clock * 22, 1) * shake, math.noise(clock * 22, 9) * shake, 0)
	local eye = V(x * FOLLOW, 0, -z) + CAMERA + jolt
	camera.CFrame = CFrame.lookAt(eye, V(x * FOLLOW, 0, -z) + AIM + jolt)
end

local baseAngle = 0
local function drawBase(dt: number)
	-- A slow look at the squad from the front quarter.
	baseAngle += dt
	local size = math.min(#Units.squad, Rules.MAX_VISIBLE)
	local far = 9 + math.sqrt(size) * 1.9
	local a = math.rad(24) + math.sin(baseAngle * 0.35) * 0.16
	local tall = camera.ViewportSize.Y > camera.ViewportSize.X
	if tall then
		far *= 1.6
	end
	local eye = V(math.sin(a) * far, 3.6 + far * 0.3, -math.cos(a) * far)
	camera.CFrame = CFrame.lookAt(eye, V(0, 0.2 - far * 0.1, 0))
	Units.drawSquad(C(), dt, 0, if outcome and outcome.win then "cheer" else "aim", clock)
end

local function frame(dt: number)
	dt = math.min(dt, 0.1)
	clock += dt
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 60
	if mode == "base" then
		if profile then
			drawBase(dt)
		end
	elseif sim then
		if mode == "play" then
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
		local slow = dt
		if mode == "over" then
			over += dt
			if sim.status == "win" and over < 0.7 then
				slow = dt * 0.35 -- savour the Brute going down
			end
		end
		local late = if mode == "play" then TICK - spare else 0
		local z = sim.z - (if sim.status == "run" then Rules.ADVANCE * late else 0)
		local x = sim.x
		local speed = (x - lastX) / math.max(dt, 1e-3)
		lastX = x
		lean += (math.clamp(speed * 0.008, -0.24, 0.24) - lean) * (1 - math.exp(-16 * dt))
		local root = C(x, 0, -z)
		local stance = if sim.status == "run" and mode == "play" then "run" elseif sim.status == "win" then "cheer" else "aim"
		Units.drawSquad(root, slow, lean, stance, clock)
		Units.drawEnemies(sim.enemies, 1 - late / TICK, slow, clock, sim.z)
		Units.drawFalling(slow)
		Effects.drawBullets(if mode == "play" then sim.bullets else {}, sim.weapon.speed * late, late)
		Effects.update(slow)
		Props.update(z, dt)
		World.update(z)
		drawCamera(x, z, dt)
		Hud.update(sim, V(x, 4.6 + sim:halfWidth() * 0.25, -z + 0.5))
		if mode == "over" and over > (if sim.status == "win" then 1.7 else 1.3) then
			Hud.hideCount()
			if outcome then
				toBase(outcome)
			elseif over > 6 then
				-- The server never confirmed this run. Return with its real profile.
				over = -1e9
				task.spawn(function()
					ask("retreat")
					toBase(nil)
				end)
			end
		end
	end
	Units.flush()
end

------------------------------------------------------------------------- start
for _, item in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.PlayerList } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(item, false)
	end)
end
World.init()
Units.root.Parent = workspace
Props.root.Parent = workspace
Effects.init()
Audio.init(Sounds.clips, Sounds.music)
Hud.init(Effects.anchor())
RunService.RenderStepped:Connect(frame)

repeat
	ask("load")
	if not profile then
		task.wait(1)
	end
until profile
toBase(nil)
task.spawn(Units.warm)
