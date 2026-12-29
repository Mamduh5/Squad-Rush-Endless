--!strict
-- A small fixed set of voices. Sounds come from Roblox's licensed library.
local SoundService = game:GetService("SoundService")
local Audio = {}

type Clip = { id: number, volume: number, voices: number, speed: number?, vary: number?, from: number?, to: number?, also: { { any } }? }
local CLIPS: { [string]: Clip } = {}
Audio.CLIPS = CLIPS

local voices: { [string]: { list: { AudioPlayer }, next: number, last: number } } = {}
local tracks: { [string]: AudioPlayer } = {}
local level, silent = 0, false
local master: AudioFader
local musicFader: AudioFader

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end

function Audio.init(clips: { [string]: Clip }, music: { [string]: number })
	local folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	master = Instance.new("AudioFader")
	master.Volume = 0.8
	master.Parent = folder
	wire(master, output)
	for name, clip in clips do
		CLIPS[name] = clip
		local set = { list = {}, next = 1, last = 0 }
		for i = 1, clip.voices do
			local p = Instance.new("AudioPlayer")
			p.Name = name
			p.Asset = "rbxassetid://" .. clip.id
			p.Volume = clip.volume
			if clip.to then
				p.PlaybackRegion = NumberRange.new(clip.from or 0, clip.to)
			end
			p.Parent = folder
			wire(p, master)
			set.list[i] = p
		end
		voices[name] = set
	end
	musicFader = Instance.new("AudioFader")
	musicFader.Volume = 0
	musicFader.Parent = folder
	wire(musicFader, output)
	for name, id in music do
		local m = Instance.new("AudioPlayer")
		m.Name = "Music_" .. name
		m.Asset, m.Looping = "rbxassetid://" .. id, true
		m.Parent = folder
		wire(m, musicFader)
		tracks[name] = m
	end
	folder.Parent = SoundService
end

-- gap: ignore calls closer together than this many seconds.
function Audio.play(name: string, gap: number?, pitch: number?)
	local set, clip = voices[name], CLIPS[name]
	if not set then
		return
	end
	local now = os.clock()
	if now - set.last < (gap or 0.03) then
		return
	end
	set.last = now
	local p = set.list[set.next]
	set.next = set.next % #set.list + 1
	local vary = clip.vary or 0.06
	p.PlaybackSpeed = (clip.speed or 1) * (pitch or 1) * (1 + (math.random() * 2 - 1) * vary)
	p.TimePosition = clip.from or 0
	p:Play()
	-- also: { name, seconds later }. Second layers give one library sound several characters.
	for _, layer in clip.also or {} do
		task.delay(layer[2], Audio.play, layer[1])
	end
end

-- One track at a time: "lobby" or "battle".
function Audio.music(name: string, volume: number)
	level = volume
	musicFader.Volume = if silent then 0 else level
	for key, track in tracks do
		if key ~= name then
			track:Stop()
		elseif not track.IsPlaying then
			track:Play()
		end
	end
end

function Audio.mute(muted: boolean)
	silent = muted
	master.Volume = if muted then 0 else 0.8
	musicFader.Volume = if muted then 0 else level
end

return Audio
