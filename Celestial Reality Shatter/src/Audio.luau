-- Plays Config.Sounds against the clock. Each sound: AudioPlayer -> optional filters -> master fader -> speakers.
local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local T = Config.Time
local key = Util.key

local Audio = {}
Audio.__index = Audio

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end

function Audio.build()
	local self = setmetatable({ voices = {} }, Audio)
	local folder = Instance.new("Folder")
	folder.Name = "CelestialVFX_Audio"
	local out, master = Instance.new("AudioDeviceOutput"), Instance.new("AudioFader")
	out.Parent, master.Parent = folder, folder
	wire(master, out)
	for i, s in Config.Sounds do
		local player = Instance.new("AudioPlayer")
		player.Name = ("%02d_%.1fs"):format(i, s.At)
		player.AudioContent = Content.fromAssetId(s.Id)
		player.Volume = 0
		player.Parent = folder
		local last: Instance = player
		for kind, hz in { Lowpass24dB = s.Low, Highpass24dB = s.High } do
			local filter = Instance.new("AudioFilter")
			filter.FilterType = Enum.AudioFilterType[kind]
			filter.Frequency = hz
			filter.Parent = folder
			wire(last, filter)
			last = filter
		end
		wire(last, master)
		table.insert(self.voices, { player = player, s = s, on = false })
	end
	self.folder, self.master = folder, master
	return self
end

-- Everything ducks out just before the impact so the hit lands on silence.
local DUCK = { { T.Black - 0.02, 1 }, { T.Black, 0.5, "snap" }, { T.Impact - 0.07, 0.5 }, { T.Impact - 0.06, 0, "snap" }, { T.Impact, 1, "snap" }, { T.Nova - 0.03, 1 }, { T.Nova - 0.02, 0, "snap" }, { T.Nova, 1, "snap" } }

function Audio:update(t: number)
	self.master.Volume = Config.Volume * key(t, DUCK)
	for _, v in self.voices do
		local s = v.s
		local x = t - s.At
		if x >= 0 and x < s.Len then
			if not v.on then
				v.on = true
				v.player.TimePosition = s.From or 0
				v.player:Play()
			end
			local k = x / s.Len
			v.player.PlaybackSpeed = s.Speed[1] + (s.Speed[2] - s.Speed[1]) * k * k
			v.player.Volume = s.Vol * math.min(if s.In > 0 then x / s.In else 1, (s.Len - x) / s.Out, 1)
		elseif v.on then
			v.on = false
			v.player:Stop()
			v.player.Volume = 0
		end
	end
end

function Audio:stop()
	for _, v in self.voices do
		v.on = false
		v.player:Stop()
		v.player.Volume = 0
	end
end

return Audio
