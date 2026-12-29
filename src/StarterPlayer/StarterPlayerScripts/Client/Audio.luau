--!strict
-- A small fixed set of voices. Sounds come from Roblox's licensed library.
local SoundService = game:GetService("SoundService")
local Audio = {}

type Clip = { id: number, volume: number, voices: number, speed: number?, vary: number?, from: number?, to: number? }
local CLIPS: { [string]: Clip } = {}
Audio.CLIPS = CLIPS

local voices: { [string]: { list: { AudioPlayer }, next: number, last: number } } = {}
local music: AudioPlayer?
local master: AudioFader
local musicFader: AudioFader

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end

function Audio.init(clips: { [string]: Clip }, musicId: number?)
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
	if musicId then
		musicFader = Instance.new("AudioFader")
		musicFader.Volume = 0.3
		musicFader.Parent = folder
		wire(musicFader, output)
		local m = Instance.new("AudioPlayer")
		m.Name = "Music"
		m.Asset, m.Looping = "rbxassetid://" .. musicId, true
		m.Parent = folder
		wire(m, musicFader)
		music = m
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
end

function Audio.music(playing: boolean, level: number?)
	if music then
		musicFader.Volume = level or 0.3
		if playing and not music.IsPlaying then
			music:Play()
		elseif not playing then
			music:Stop()
		end
	end
end

function Audio.mute(muted: boolean)
	master.Volume = if muted then 0 else 0.8
	if musicFader then
		musicFader.Volume = if muted then 0 else 0.3
	end
end

return Audio
