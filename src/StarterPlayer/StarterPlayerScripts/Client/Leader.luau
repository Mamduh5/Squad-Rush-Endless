--!strict
-- The player's own avatar, leading the squad on the battlefield. It is a local copy: the
-- real one waits in the lobby. It is decoration only and never affects the simulation.
local Players = game:GetService("Players")
local Toy = game.ReplicatedStorage:WaitForChild("Toy")

local Leader = {}
local player = Players.LocalPlayer
local Rules = require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules"))
local CLIPS = {
	R15 = { run = 507767714, aim = 507766388, cheer = 507770677, hold = 507768375 },
	R6 = { run = 180426354, aim = 180435571, cheer = 129423030, hold = 182393478 },
}
local SIZE = 0.78
local HELD = 1.05

local model: Model?
local root: BasePart
local grip: Attachment?
local gun: BasePart?
local hold = CFrame.new()
local height = 0
local tracks: { [string]: AnimationTrack } = {}
local playing = ""

function Leader.remove()
	if model then
		model:Destroy()
	end
	model, grip, gun, playing = nil, nil, nil, ""
	table.clear(tracks)
end

-- Makes a fresh copy, so new clothes or a reset character always show.
function Leader.build(weapon: string)
	Leader.remove()
	local character = player.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local base = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not human or not base then
		return
	end
	character.Archivable = true
	local copy = character:Clone()
	local humanoid = copy:FindFirstChildOfClass("Humanoid") :: Humanoid
	root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	if not root then
		copy:Destroy()
		return
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Tool") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery, d.Anchored, d.CastShadow = false, false, false, false, false
		end
	end
	copy.Name = "Leader"
	humanoid.EvaluateStateMachine = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local r15 = human.RigType == Enum.HumanoidRigType.R15
	height = ((if r15 then human.HipHeight else 2 + human.HipHeight) + base.Size.Y / 2) * SIZE
	copy:ScaleTo(copy:GetScale() * SIZE)
	root.Anchored = true
	copy.Parent = workspace
	model = copy
	grip = copy:FindFirstChild("RightGripAttachment", true) :: Attachment?
	local held = Toy["Gun" .. Rules.WEAPONS[weapon].model]:Clone()
	local rest: CFrame = held:GetAttribute("Rest")
	held.Size *= HELD
	hold = rest.Rotation + rest.Position * HELD
	held.CanCollide, held.CastShadow = false, false
	held.Anchored = true
	held.Parent = copy
	gun = held
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	for name, id in (if r15 then CLIPS.R15 else CLIPS.R6) :: any do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local track = (animator :: Animator):LoadAnimation(a)
		track.Looped = true
		track.Priority = if name == "hold" then Enum.AnimationPriority.Action else Enum.AnimationPriority.Movement
		tracks[name] = track
	end
end

-- stance: "run", "aim", "cheer" or "down"
function Leader.draw(at: CFrame, stance: string, fallen: number?)
	if not model then
		return
	end
	if stance ~= playing then
		playing = stance
		for name, track in tracks do
			local on = name == stance or (name == "hold" and stance ~= "cheer" and stance ~= "down")
			if on and not track.IsPlaying then
				track:Play(0.12)
			elseif not on and track.IsPlaying then
				track:Stop(0.12)
			end
		end
		if tracks.run then
			tracks.run:AdjustSpeed(1.25)
		end
	end
	local drop = math.min(1, (fallen or 0) * 3)
	root.CFrame = at * CFrame.new(0, height * (1 - drop) + 0.6 * drop, 0) * CFrame.Angles(drop * math.pi / 2, 0, 0)
	if gun and grip then
		gun.CFrame = grip.WorldCFrame * hold
	end
end

return Leader
