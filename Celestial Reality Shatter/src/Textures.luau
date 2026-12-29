--!native
--!optimize 2
-- Paints every texture in code once, so nothing has to be uploaded.
local AssetService = game:GetService("AssetService")

local noise, exp, abs, sin, cos, atan2, sqrt, log, clamp, max, min =
	math.noise, math.exp, math.abs, math.sin, math.cos, math.atan2, math.sqrt, math.log, math.clamp, math.max, math.min
local TAU = 2 * math.pi

local Textures = {}
Textures.ArmTwist = 1.9 -- arm angle = ArmTwist * ln(radius); the star streaks use the same number

local lastYield = os.clock()
local function breathe()
	if os.clock() - lastYield > 0.012 then
		task.wait()
		lastYield = os.clock()
	end
end

-- Glowing materials only accept live EditableImages, so the images are kept (once) and reused by every run.
local function keep(image: EditableImage): Content
	return Content.fromObject(image)
end
-- fn(u, v) returns r,g,b,a and optionally a second r,g,b,a for a second image.
local function paint(w: number, h: number, fn, two: boolean?, touch: ((buffer) -> ())?)
	local one = buffer.create(w * h * 4)
	local other = if two then buffer.create(w * h * 4) else one
	local put = buffer.writeu8
	for y = 0, h - 1 do
		local v = (y + 0.5) / h
		for x = 0, w - 1 do
			local r, g, b, a, r2, g2, b2, a2 = fn((x + 0.5) / w, v)
			local o = (y * w + x) * 4
			put(one, o, clamp(r, 0, 1) * 255)
			put(one, o + 1, clamp(g, 0, 1) * 255)
			put(one, o + 2, clamp(b, 0, 1) * 255)
			put(one, o + 3, clamp(a, 0, 1) * 255)
			if two then
				put(other, o, clamp(r2, 0, 1) * 255)
				put(other, o + 1, clamp(g2, 0, 1) * 255)
				put(other, o + 2, clamp(b2, 0, 1) * 255)
				put(other, o + 3, clamp(a2, 0, 1) * 255)
			end
		end
		breathe()
	end
	if touch then touch(one) end
	local size = Vector2.new(w, h)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, one)
	if not two then return keep(image) end
	local image2 = AssetService:CreateEditableImage({ Size = size })
	image2:WritePixelsBuffer(Vector2.zero, size, other)
	return keep(image), keep(image2)
end

local function fbm(x: number, y: number, z: number): number
	return noise(x, y, z) + noise(x * 2.03, y * 2.03, z + 7) * 0.5 + noise(x * 4.1, y * 4.1, z + 13) * 0.25 + noise(x * 8.3, y * 8.3, z + 29) * 0.13
end

local function smooth(a, b, x)
	local k = clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

function Textures.build()
	local T = {}
	local rng = Random.new(56)

	T.White = paint(4, 4, function() return 1, 1, 1, 1 end)

	-- Night sky, and the same clouds in violet and pink for the aftermath of the nova.
	T.Nebula, T.Mist = paint(1024, 1024, function(u, v)
		local x, y = (u - 0.5) * 7, (v - 0.5) * 7
		local wx, wy = fbm(x * 0.55, y * 0.55, 3), fbm(x * 0.55 + 9, y * 0.55, 11)
		local n = 0.5 + 0.62 * fbm(x * 0.5 + wx * 1.7, y * 0.75 + wy * 1.7, 5)
		local ridge = 1 - abs(noise(x * 1.1 + wx * 2.6, y * 1.1 + wy * 2.6, 21)) * 2.2
		n = clamp(n, 0, 1)
		ridge = clamp(ridge, 0, 1)
		local cloud = smooth(0.2, 1.05, n)
		local wisp = smooth(0.45, 1, n) * ridge * ridge
		local pink = smooth(0.5, 1, 0.5 + noise(x * 0.35 + 40, y * 0.35, 2))
		local grain = 0.88 + 0.24 * (0.5 + noise(x * 24, y * 24, 1))
		return (0.03 + 0.07 * cloud + 0.05 * wisp + 0.2 * pink * cloud) * grain,
			(0.045 + 0.14 * cloud + 0.3 * wisp) * grain,
			(0.17 + 0.42 * cloud + 0.45 * wisp) * grain,
			1,
			(0.13 + 0.42 * cloud + 0.55 * wisp) * grain,
			(0.02 + 0.07 * cloud + 0.38 * wisp * wisp) * grain,
			(0.3 + 0.42 * cloud + 0.4 * wisp) * grain,
			1
	end, true, function(buf)
		for _ = 1, 5200 do
			local px, py = rng:NextInteger(2, 1021), rng:NextInteger(2, 1021)
			local b = rng:NextNumber() ^ 5
			local function add(dx, dy, k)
				local o = ((py + dy) * 1024 + px + dx) * 4
				for c = 0, 2 do
					buffer.writeu8(buf, o + c, min(255, buffer.readu8(buf, o + c) + 255 * k * (if c == 2 then 1 else 0.82)))
				end
			end
			add(0, 0, 0.18 + b)
			if b > 0.35 then
				add(1, 0, b * 0.35) add(-1, 0, b * 0.35) add(0, 1, b * 0.35) add(0, -1, b * 0.35)
			end
		end
	end)

	-- Spiral arms. Filaments follow the arm because noise is sampled in arm space (angle minus twist).
	T.Galaxy = paint(1024, 1024, function(u, v)
		local x, y = u * 2 - 1, 1 - v * 2
		local r = sqrt(x * x + y * y)
		if r > 1 then return 0.2, 0.4, 1, 0 end
		local lr = log(r + 0.03)
		local a = atan2(y, x) - Textures.ArmTwist * lr
		local ca, sa = cos(a), sin(a)
		local wob = noise(ca * 1.6, sa * 1.6, lr * 1.4) * 0.9
		local arm = 0.5 + 0.5 * cos(2 * a + wob)
		arm = arm * arm * arm
		local fine = clamp(0.5 + noise(ca * 11, sa * 11, lr * 1.6) * 0.9 + noise(ca * 30, sa * 30, lr * 2.4) * 0.65, 0, 1)
		fine = fine * fine
		local fade = (1 - smooth(0.62, 1, r))
		local core = exp(-r * r * 60) * 1.5 + exp(-r * 7.5) * 0.75
		local body = (arm * (0.2 + 1.5 * fine) + 0.1 * fine) * fade
		local hot = clamp(arm * fine * fine * 1.6 * (1 - r * 0.7) + core, 0, 1)
		local lav = smooth(0.1, 0.6, noise(ca * 3, sa * 3, lr + 9)) * arm
		return 0.1 + 0.85 * hot + 0.4 * lav, 0.32 + 0.66 * hot, 1, clamp(body + core, 0, 1)
	end)

	-- Accretion disk, unrolled: u goes round the disk (tiles), v goes from inner edge to outer edge.
	-- First image is soft plasma, second is thin bright filaments.
	T.Plasma, T.Filament = paint(1024, 512, function(u, v)
		local ca, sa = cos(u * TAU), sin(u * TAU)
		local wave = noise(ca * 1.2, sa * 1.2, 4) * 0.05
		local w = v + wave * v
		local n = 0.5 + 0.55 * noise(ca * 1.6, sa * 1.6, w * 12) + 0.4 * noise(ca * 3.2, sa * 3.2, w * 34 + 5) + 0.26 * noise(ca * 6, sa * 6, w * 80 + 9)
		n = clamp(n, 0, 1)
		local heat = exp(-v * 7.5)
		local mag = smooth(0.12, 0.38, v) * (1 - 0.45 * smooth(0.6, 1, v))
		local cy = smooth(0.15, 0.6, noise(ca * 1.3, sa * 1.3, w * 9 + 30)) * (1 - heat)
		local lum = 0.35 + 0.9 * n * n + heat
		local r = (0.62 * heat + 0.30 + 0.62 * mag) * lum * (1 - 0.65 * cy)
		local g = (0.82 * heat + 0.05 + 0.10 * mag * n) * lum + 0.35 * cy * n
		local b = (1.0 * heat + 0.85) * lum
		local edge = smooth(0, 0.035, v) * (1 - smooth(0.62, 1, v))
		local gaps = smooth(0.3, 0.66, n + heat * 0.9)
		local line = 1 - abs(noise(ca * 2.4, sa * 2.4, w * 46 + 60)) * 5.5
		line = max(line, 1 - abs(noise(ca * 1.7, sa * 1.7, w * 95 + 80)) * 5) * smooth(0.36, 0.75, 0.5 + noise(ca * 3.4, sa * 3.4, w * 17 + 90) + heat * 0.35)
		line = clamp(line, 0, 1)
		local hot = clamp(heat * 1.2 + 0.25, 0, 1)
		return r, g, b, edge * gaps * (0.4 + 0.75 * n),
			0.8 + 0.2 * hot, 0.35 + 0.65 * hot, 1, edge * line * line * line
	end, true)

	-- Nova: white core, hot pink body, violet rim, dark veins.
	T.Nova = paint(1024, 1024, function(u, v)
		local x, y = u * 2 - 1, 1 - v * 2
		local r = sqrt(x * x + y * y)
		if r > 1 then return 0.5, 0.1, 0.9, 0 end
		local a = atan2(y, x)
		local ca, sa = cos(a), sin(a)
		local wx, wy = fbm(x * 2.2, y * 2.2, 50), fbm(x * 2.2 + 5, y * 2.2, 60)
		local cl = 0.5 + 0.62 * fbm(x * 2.6 + wx * 1.1, y * 2.6 + wy * 1.1, 70)
		local ray = 0.5 + 0.5 * noise(ca * 9, sa * 9, r * 1.2) + 0.4 * noise(ca * 26, sa * 26, r * 1.6)
		local vein = clamp(abs(noise(x * 5 + wx * 3, y * 5 + wy * 3, 80)) * 4.5, 0, 1)
		local heat = clamp(1.25 - r * 2.1 + (cl - 0.5) * 0.9 + (ray - 0.5) * 0.5, 0, 1)
		local body = clamp(cl * 0.8 + ray * 0.35, 0, 1)
		local dark = 0.35 + 0.65 * vein
		local rim = 0.74 + 0.2 * noise(ca * 3, sa * 3, 5) + 0.16 * noise(ca * 9, sa * 9, 8) + (cl - 0.5) * 0.35
		return (0.42 + 0.62 * body) * dark + heat, (0.03 + 0.28 * body * body) * dark + heat * heat, (0.62 + 0.4 * body) * dark + heat,
			(1 - smooth(rim - 0.22, rim, r)) * clamp(0.55 + body * 0.7 + heat, 0, 1)
	end)

	T.Rays = paint(512, 512, function(u, v)
		local x, y = u * 2 - 1, 1 - v * 2
		local r = sqrt(x * x + y * y)
		local a = atan2(y, x)
		local n = noise(cos(a) * 7, sin(a) * 7, 3) + 0.7 * noise(cos(a) * 24, sin(a) * 24, 6)
		return 0.92, 0.85, 1, smooth(0.12, 0.75, n) * (1 - smooth(0.25, 1, r)) * smooth(0.02, 0.14, r)
	end)

	-- Wide indigo arms behind the silhouette in the black beat.
	T.Swirl = paint(512, 512, function(u, v)
		local x, y = u * 2 - 1, 1 - v * 2
		local r = sqrt(x * x + y * y)
		local lr = log(r + 0.02)
		local a = atan2(y, x) - 1.5 * lr
		local ca, sa = cos(a), sin(a)
		local band = (0.5 + 0.5 * cos(2 * a)) ^ 2
		local fine = clamp(0.5 + noise(ca * 8, sa * 8, lr * 0.5) * 1.3, 0, 1)
		local vio = 0.5 + noise(ca * 3, sa * 3, 4)
		return 0.12 + 0.35 * vio, 0.12 + 0.22 * fine * (1 - vio), 0.95, band * fine * fine * (1 - smooth(0.55, 1, r)) * smooth(0.0, 0.1, r)
	end)

	T.Glow = paint(256, 256, function(u, v)
		local x, y = u * 2 - 1, v * 2 - 1
		local r = sqrt(x * x + y * y)
		return 1, 1, 1, (exp(-r * r * 9) * 0.75 + exp(-r * 6) * 0.35) * (1 - smooth(0.7, 1, r))
	end)

	T.Flare = paint(512, 512, function(u, v)
		local x, y = abs(u * 2 - 1), abs(v * 2 - 1)
		local r = sqrt(x * x + y * y)
		local h = exp(-y * 130) * exp(-x * 3.2)
		local w = exp(-x * 190) * exp(-y * 6.5)
		local d = exp(-abs(x - y) * 90) * exp(-r * 11)
		return 1, 1, 1, clamp((h + w * 0.8 + d * 0.45 + exp(-r * r * 260)) * (1 - smooth(0.8, 1, r)), 0, 1)
	end)

	-- Cross-section used by cracks, rings and webs. Left half: crisp line. Right half: soft halo.
	T.Ribbon = paint(128, 4, function(u)
		if u < 0.5 then
			local d = abs(u * 4 - 1)
			local core = 1 - smooth(0.35, 0.6, d)
			return 0.55 + 0.45 * core, 0.5 + 0.5 * core, 1, 1 - smooth(0.55, 0.95, d)
		end
		local d = abs(u * 4 - 3)
		return 0.36, 0.24, 1, exp(-d * d * 7) * 0.55 * (1 - smooth(0.7, 1, d))
	end)

	-- Star streaks: eight colours side by side, soft at both ends.
	local palette = { { 1, 1, 1 }, { 0.78, 0.9, 1 }, { 0.45, 0.8, 1 }, { 0.25, 0.45, 1 }, { 0.6, 0.35, 1 }, { 0.95, 0.35, 1 }, { 0.85, 0.75, 1 }, { 1, 0.93, 0.8 } }
	T.Streak = paint(64, 32, function(u, v)
		local c = palette[math.floor(u * 8) + 1]
		return c[1], c[2], c[3], smooth(0, 0.35, v) * (1 - smooth(0.7, 1, v))
	end)

	-- Impact frame 1: black field, jagged white burst with a dark heart, white speed lines.
	-- Impact frame 2: the inverse, with a black fracture ring and ink specks.
	T.Impact1, T.Impact2 = paint(1024, 512, function(u, v)
		local x, y = (u - 0.5) * 4.7, (0.5 - v) * 2.35 -- half-height is about 1.17
		local r = sqrt(x * x + y * y)
		local a = atan2(y, x)
		local ca, sa = cos(a), sin(a)
		local jag = noise(ca * 2.2, sa * 2.2, 3) * 0.7 + abs(noise(ca * 6, sa * 6, 5)) * 0.55 + noise(ca * 17, sa * 17, 7) * 0.2
		local crumble = noise(x * 16, y * 16, 2) * 0.12 + noise(x * 40, y * 40, 4) * 0.05
		local ring = 0.55 + jag * 0.5
		local band = r - ring + crumble
		local edge = abs(band)
		local burst = if edge < 0.075 + 0.09 * abs(noise(ca * 5, sa * 5, 12)) then 1 else 0
		local lines = noise(ca * 38, sa * 38, r * 0.25) + 0.6 * noise(ca * 90, sa * 90, 3)
		local streak1 = if band > 0 and lines > 0.55 - 0.2 * min(r, 1.6) then smooth(0.0, 0.7, band) else 0
		local horizon = if abs(y) < 0.012 * exp(-abs(x) * 0.35) + 0.002 then 1 else 0
		local white = max(burst, streak1, horizon)
		local lines2 = noise(ca * 30, sa * 30, r * 0.2 + 20) + 0.55 * noise(ca * 75, sa * 75, 23)
		local black = if r > 0.75 + 0.4 * noise(ca * 14, sa * 14, 31) and lines2 > 0.42 - 0.28 * min(r - 0.6, 1) then 1 else 0
		local crack = if abs(r - 0.62 - jag * 0.35 + crumble * 0.6) < 0.018 + 0.03 * abs(noise(ca * 8, sa * 8, 40)) then 1 else 0
		local speck = if noise(x * 9, y * 9, 77) + 0.4 * noise(x * 26, y * 26, 78) > 0.66 and r > 0.35 then 1 else 0
		local ink = 1 - max(black, crack, speck)
		return white, white, white, 1, ink, ink, ink, 1
	end, true)

	return T
end

return Textures
