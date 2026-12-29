-- Every number worth tuning lives here. Times are seconds from the button press.
local rgb = Color3.fromRGB

local Config = {}

Config.FloorName = "Baseplate" -- workspace part that gets cracked, lifted and put back

Config.Time = {
	Galaxy = 2.0,
	Tilt = 6.3,
	Awaken = 8.5,
	Implode = 13.3,
	Black = 14.35, -- pitch black until Impact
	Impact = 15.0,
	Nova = 15.13, -- the two impact frames fill the gap between Impact and Nova
	Shatter = 16.0,
	Settle = 17.8,
	Finish = 19.0,
}

Config.Scale = {
	Distance = 620, -- studs from the character to the black hole
	Elevation = 21, -- degrees above the horizon
	HoleRadius = 165,
	GalaxyRadius = 430,
	Incline = 10, -- degrees the disk is seen above edge-on; the lensing is solved for this angle
	Roll = -7, -- degrees the disk leans
	RockCount = 60,
	ShardCount = 120,
	CrackRadius = 130,
}

Config.Color = {
	Ice = rgb(190, 225, 255),
	Cyan = rgb(80, 175, 255),
	Blue = rgb(40, 85, 255),
	Violet = rgb(135, 70, 255),
	Magenta = rgb(255, 70, 235),
	Lavender = rgb(215, 190, 255),
	White = rgb(255, 255, 255),
	NightAmbient = rgb(44, 50, 104),
	Starlight = rgb(120, 165, 255), -- wash over the character so dark avatars stay visible
	Silhouette = rgb(10, 10, 34),
	SilhouetteEdge = rgb(110, 130, 255),
}

-- Multiplies every shake. 0 switches shake off.
Config.Shake = 1

-- Multiplies every sound. 0 mutes.
Config.Volume = 0.8

--[[ SOUND: swap any Id for your own asset.
	All of these are licensed Pro Sound Effects recordings from the Roblox library.
	At = when it starts, Len = how long it is heard, Speed = {start, end} playback speed,
	In/Out = fade seconds, Low/High = cut frequencies above/below this many Hz,
	From = seconds skipped at the start of the recording.
]]
Config.Sounds = {
	-- 1 ignition: wind body, vacuum drop, shimmer swell, tether arcs
	{ Id = 9113200353, At = 0.0, Len = 2.4, Vol = 2.0, Speed = { 0.9, 0.6 }, In = 0.5, Out = 0.9 },
	{ Id = 9113200353, At = 2.1, Len = 4.4, Vol = 0.8, Speed = { 0.7, 0.6 }, In = 0.6, Out = 2.0, From = 2.8 },
	{ Id = 9125484349, At = 0.15, Len = 2.0, Vol = 1.3, Speed = { 0.7, 0.5 }, In = 0.1, Out = 0.6 },
	{ Id = 9116420445, At = 0.7, Len = 4.2, Vol = 0.7, Speed = { 0.8, 1.2 }, In = 0.8, Out = 1.6, High = 900 },
	{ Id = 9114237487, At = 1.35, Len = 1.1, Vol = 0.7, Speed = { 1.1, 1.3 }, In = 0, Out = 0.5, High = 500 },
	-- 2 galaxy: whoosh, voice-like pad, stardust rising with the spin
	{ Id = 9125357108, At = 1.9, Len = 4.6, Vol = 0.9, Speed = { 0.8, 1.15 }, In = 0.4, Out = 1.2 },
	{ Id = 9119437169, At = 2.0, Len = 6.4, Vol = 1.1, Speed = { 0.7, 0.95 }, In = 0.7, Out = 1.6 },
	{ Id = 9116420334, At = 2.4, Len = 4.8, Vol = 0.7, Speed = { 0.8, 1.6 }, In = 0.7, Out = 1.2, High = 1200 },
	-- 3 tilt: tectonic rumble, crystalline cracks, current in the floor
	{ Id = 9113222322, At = 5.7, Len = 3.7, Vol = 0.9, Speed = { 0.7, 0.6 }, In = 0.6, Out = 1.2, Low = 500 },
	{ Id = 9114858767, At = 6.45, Len = 2.4, Vol = 0.8, Speed = { 1.1, 1.0 }, In = 0, Out = 0.6 },
	{ Id = 9114236059, At = 6.7, Len = 2.2, Vol = 0.25, Speed = { 0.9, 0.9 }, In = 0.2, Out = 0.8, High = 700 },
	-- 4 black hole: sub hum, plasma, ring resonance, grit
	{ Id = 9125970753, At = 8.2, Len = 6.0, Vol = 1.0, Speed = { 0.55, 0.42 }, In = 1.0, Out = 0.5, Low = 160 },
	{ Id = 9114316512, At = 8.5, Len = 5.4, Vol = 0.6, Speed = { 0.7, 0.85 }, In = 0.6, Out = 0.6 },
	{ Id = 9126112790, At = 9.0, Len = 4.8, Vol = 0.35, Speed = { 0.8, 0.7 }, In = 1.0, Out = 1.0 },
	{ Id = 9113223786, At = 9.6, Len = 3.6, Vol = 0.3, Speed = { 0.9, 0.8 }, In = 0.8, Out = 1.0, High = 300 },
	-- 5 implosion: two suction risers that stop dead, then a thin whine
	{ Id = 9126102694, At = 13.2, Len = 1.2, Vol = 0.8, Speed = { 1.1, 1.8 }, In = 0.1, Out = 0.03 },
	{ Id = 9125626856, At = 13.2, Len = 1.2, Vol = 0.65, Speed = { 1.0, 1.7 }, In = 0.2, Out = 0.03 },
	{ Id = 9113031080, At = 14.38, Len = 0.55, Vol = 1.5, Speed = { 1.6, 1.7 }, In = 0.12, Out = 0.02, High = 3000, From = 2 },
	-- 6 impact: silence before it, one sharp snap
	{ Id = 9126211237, At = 15.0, Len = 0.14, Vol = 1.0, Speed = { 1.2, 1.2 }, In = 0, Out = 0.04, High = 400 },
	-- 7 nova: sub, blast, thunder, horn swell, wind
	{ Id = 9126009582, At = 15.13, Len = 2.0, Vol = 0.9, Speed = { 0.7, 0.55 }, In = 0, Out = 0.8 },
	{ Id = 9117876706, At = 15.13, Len = 3.6, Vol = 0.75, Speed = { 0.85, 0.75 }, In = 0, Out = 1.6 },
	{ Id = 9120016037, At = 15.15, Len = 3.0, Vol = 0.5, Speed = { 0.9, 0.9 }, In = 0, Out = 1.5 },
	{ Id = 9125544480, At = 15.2, Len = 3.4, Vol = 0.35, Speed = { 0.7, 0.65 }, In = 0.1, Out = 1.8 },
	{ Id = 9120769331, At = 15.2, Len = 2.6, Vol = 0.5, Speed = { 0.9, 0.8 }, In = 0, Out = 1.2 },
	-- 8 shatter: crack, cascade, stone
	{ Id = 9114591515, At = 16.0, Len = 1.6, Vol = 1.1, Speed = { 0.9, 0.9 }, In = 0, Out = 0.5 },
	{ Id = 9114590265, At = 16.28, Len = 1.8, Vol = 1.0, Speed = { 0.75, 0.75 }, In = 0, Out = 0.6 },
	{ Id = 9114601216, At = 16.35, Len = 1.9, Vol = 0.6, Speed = { 1.0, 1.1 }, In = 0, Out = 0.7, High = 1500 },
	{ Id = 9114220835, At = 16.1, Len = 1.9, Vol = 1.0, Speed = { 0.8, 0.8 }, In = 0, Out = 0.5 },
	{ Id = 9125869504, At = 16.3, Len = 1.2, Vol = 0.8, Speed = { 0.7, 0.7 }, In = 0, Out = 0.3 },
	-- 9 settle: airy decay, floor lock
	{ Id = 9120750072, At = 17.3, Len = 2.4, Vol = 0.12, Speed = { 1.1, 1.0 }, In = 0.5, Out = 1.4, High = 1800 },
	{ Id = 9113480915, At = 17.8, Len = 0.6, Vol = 0.6, Speed = { 0.8, 0.8 }, In = 0, Out = 0.2 },
	{ Id = 9125921369, At = 17.84, Len = 0.4, Vol = 0.35, Speed = { 1.0, 1.0 }, In = 0, Out = 0.1 },
}

return Config
