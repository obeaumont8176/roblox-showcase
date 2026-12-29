--!optimize 2
-- mode is "wide" or "tall" (its own cameras for an upright screen). show(seconds, zoom) draws one moment and uses no live physics, so any frame can be repeated.
-- Builds the planets, fragments, blast and sky, and returns show(seconds): the whole scene at that moment of the film.
-- gap = space between the two surfaces, te = seconds since they touched (the cores go at te = DET). One stud = one Blender unit.
local Lighting = game:GetService("Lighting")
local Load = require(script.Parent.Load)
local Index = game:GetService("HttpService"):JSONDecode(script.Parent.Data.Index.Value)
local DET, STEP, TAU = 1.5, 30, 2 * math.pi
local v3, rgb, exp, clamp = Vector3.new, Color3.fromRGB, math.exp, math.clamp
local AXIS = { A = v3(0.18, 1, 0.30).Unit, B = v3(-0.38, 1, 0.22).Unit }
local RADIUS, SIDE = { A = 10, B = 8 }, { A = -1, B = 1 }
local VIEW = v3(0.55, 0.28, 0.785).Unit
local SUN = v3(-0.62, 0.56, 0.55).Unit

local function spin(who: string, t: number) return CFrame.fromAxisAngle(AXIS[who], if who == "A" then t * 0.045 + 0.5 else 2.2 - t * 0.055) end
local function turn(v: Vector3, a: number) return if v.Magnitude > 0 then CFrame.fromAxisAngle(v.Unit, a) else CFrame.identity end
local function make(class: string, parent: Instance?, props)
	local o = Instance.new(class)
	if class == "Part" then o.Locked = true end
	for k, x in props do (o :: any)[k] = x end
	o.Parent = parent
	return o
end

@native
local function blend(src: buffer, a: number, b: number, out: buffer, bytes: number, m: number)
	local k = 64 - m
	for i = 0, bytes - 4, 4 do
		local p, q = buffer.readu32(src, a + i), buffer.readu32(src, b + i)
		if p == 0 and q == 0 then
			buffer.writeu32(out, i, 0)
		else -- two colour channels at a time
			local rb = bit32.band(bit32.rshift(bit32.band(p, 0xFF00FF) * k + bit32.band(q, 0xFF00FF) * m, 6), 0xFF00FF)
			local ga = bit32.band(bit32.rshift(bit32.band(bit32.rshift(p, 8), 0xFF00FF) * k + bit32.band(bit32.rshift(q, 8), 0xFF00FF) * m, 6), 0xFF00FF)
			buffer.writeu32(out, i, rb + ga * 256)
		end
	end
end

return function(parent: Instance, mode: string?)
	local root = make("Folder", parent, { Name = "Cinematic" })
	-- light: one hard sun, black space
	for _, o in Lighting:GetChildren() do if o:GetAttribute("Cinematic") then o:Destroy() end end
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = rgb(12, 13, 26), rgb(12, 13, 26), 2.7, 0, 0
	Lighting.GlobalShadows, Lighting.ExposureCompensation = false, 0.1
	local best, clock, lat = -2, 12, 0
	for h = 6, 18, 0.25 do
		for l = -80, 80, 5 do
			Lighting.ClockTime, Lighting.GeographicLatitude = h, l
			local d = Lighting:GetSunDirection():Dot(SUN)
			if d > best then best, clock, lat = d, h, l end
		end
	end
	Lighting.ClockTime, Lighting.GeographicLatitude = clock, lat
	local bloom = make("BloomEffect", Lighting, { Name = "Bloom", Intensity = 0.55, Size = 30, Threshold = 1.15 })
	local grade = make("ColorCorrectionEffect", Lighting, { Name = "Grade", Contrast = 0.10, Saturation = 0.04 })
	make("Sky", Lighting, { Name = "Sky", CelestialBodiesShown = false, StarCount = 0 })
	for _, n in { "Bloom", "Grade", "Sky" } do Lighting[n]:SetAttribute("Cinematic", true) end

	local pic = {}
	for _, i in Index.images do if i[1] ~= "blast_preview" and string.sub(i[1], 1, 3) ~= "sky" then pic[i[1]] = Load.picture(i[1], i[2], i[3]) end end
	local blank = buffer.create(8 * 8 * 4)
	buffer.fill(blank, 0, 255)
	local white = Load.canvas(8, 8, blank)

	-- sky: one sphere seen from inside, so there is no edge anywhere for the renderer to catch
	local wide_ = buffer.create(1024 * 1024 * 4)
	for h = 0, 1 do
		local half = Load.raw("sky" .. h)
		for y = 0, 1023 do
			for x = 0, 511 do buffer.writeu32(wide_, (y * 1024 + h * 512 + x) * 4, buffer.readu32(half, (y * 1024 + x * 2) * 4)) end
		end
	end
	local sky = Load.grid("Space", 72, 36, function(u, v)
		local a, b = (u * 2 - 1) * math.pi, math.pi / 2 - v * math.pi
		return v3(math.cos(b) * math.sin(a), math.sin(b), -math.cos(b) * math.cos(a)) * 900
	end, false, -SUN) -- lit as if turned away from the sun, so black stays black
	sky.CFrame, sky.Parent = CFrame.identity, root
	Load.skin(sky, { ColorMap = Load.canvas(1024, 1024, wide_), EmissiveMask = white, RoughnessMap = white, MetalnessMap = white }, 3)
	local origin = make("Part", root, { Name = "Heart", Size = Vector3.one * 0.2, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = CFrame.identity })
	-- a flat picture that always faces the camera, measured in studs
	local function board(host: Instance, name: string, bright: number, count: number, top: boolean?)
		local g = make("BillboardGui", host, { Name = name, LightInfluence = 0, Brightness = bright, AlwaysOnTop = top or false, Size = UDim2.fromScale(1, 1), MaxDistance = math.huge, ClipsDescendants = false })
		local l = {}
		for i = 1, count do l[i] = make("ImageLabel", g, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = i }) end
		return g, l
	end
	local soft = Load.paint(256, 256, function(x, y) local r = math.sqrt(x * x + y * y) return (1 - r) ^ 2.4 * (if r < 1 then 1 else 0) end)
	-- air seen edge-on: thin haze over the limb, glow outside it, bright on the sunny side (up in this picture)
	local rim = Load.paint(512, 512, function(x, y)
		local r = math.sqrt(x * x + y * y)
		if r > 1 then return 0 end
		local k = clamp((0.62 - y / math.max(r, 0.01)) / 1.25, 0, 1)
		return (if r < 0.8 then 0.62 * (r / 0.8) ^ 9 else 0.62 * ((1 - r) / 0.2) ^ 2.8) * (0.10 + 0.90 * k * k * (3 - 2 * k))
	end)
	local hoop = Load.paint(512, 512, function(x, y) local r = math.sqrt(x * x + y * y) local n = clamp(0.55 + 1.5 * math.noise(x / r * 2.2, y / r * 2.2, 3) + 0.5 * math.noise(x / r * 9, y / r * 9, 7), 0, 1) return if r > 1 then 0 else 0.8 * n * exp(-((r - 0.94) / (0.006 + 0.016 * n)) ^ 2) + 0.10 * clamp((r - 0.45) / 0.42, 0, 1) ^ 3 * clamp((0.95 - r) / 0.08, 0, 1) end)

	-- the worlds
	local worlds = {}
	for who, name in { A = "umbra", B = "aurelia" } do
		local R = RADIUS[who]
		local model = make("Model", root, { Name = if who == "A" then "Umbra" else "Aurelia" })
		local hot, air = Load.ball("Molten", R * 1.006, 48, 24), Load.ball("Clouds", R * 1.014, 64, 32)
		local halves = {}
		for h = 0, 1 do
			local p = Load.grid("Surface" .. h, 48, 48, function(u, v)
				local a, b = (h + u) * math.pi, math.pi / 2 - v * math.pi
				return v3(math.cos(b) * math.cos(a), math.sin(b), -math.cos(b) * math.sin(a)) * R
			end)
			Load.skin(p, { ColorMap = pic[name .. "_colour" .. h], NormalMap = pic[name .. "_normal" .. h], EmissiveMask = pic[name .. "_glow" .. h], RoughnessMap = white }, if who == "A" then 3.2 else 1.6)
			p.Parent, halves[h + 1] = model, p
		end
		Load.skin(hot, { ColorMap = pic[name .. "_molten"], EmissiveMask = white, RoughnessMap = white }, 1.7, true)
		Load.skin(air, { ColorMap = pic[name .. "_clouds"], RoughnessMap = white }, 0, true)
		hot.Parent, air.Parent = model, model
		local front = make("Part", model, { Name = "Air", Size = Vector3.one * 0.1, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false })
		local g, l = board(front, "Air", 1.5, 1)
		l[1].ImageContent = rim
		worlds[who] = { model = model, halves = halves, hot = hot, air = air, front = front, board = g, halo = l[1] }
	end
	local tilt = CFrame.Angles(0.42, 0, 0) * CFrame.Angles(0, 0, 0.26)
	local ring = Load.grid("Rings", 120, 3, function(u, v)
		local a, r = u * TAU, (2.24 - 0.90 * v) * 8
		return v3(math.cos(a) * r, 0, -math.sin(a) * r)
	end)
	Load.skin(ring, { ColorMap = pic.rings, RoughnessMap = white, EmissiveMask = white }, 0.12, true)
	ring.Parent = worlds.B.model

	-- the pieces
	local skins = {}
	for who, name in { A = "umbra", B = "aurelia" } do skins[who] = { ColorMap = pic[name .. "_piece"], EmissiveMask = pic[name .. "_pieceglow"], RoughnessMap = white } end
	local molten = { A = { ColorMap = pic.umbra_molten, EmissiveMask = white, RoughnessMap = white, MetalnessMap = white }, B = { ColorMap = pic.umbra_molten, EmissiveMask = white, RoughnessMap = white, MetalnessMap = white } }
	local pieces = make("Folder", nil, { Name = "Fragments" })
	local frags = {}
	for n, set in Load.fragments(Index.fragments, -SUN) do
		local f = Index.fragments[n]
		local p = { who = f.who, c = v3(f.c[1], f.c[2], f.c[3]), v = v3(f.v[1], f.v[2], f.v[3]), a = v3(f.a[1], f.a[2], f.a[3]).Unit, s = f.s, set = set }
		for _, q in set do
			local crust = string.sub(q[1].Name, 1, 5) == "Crust"
			Load.skin(q[1], if crust then skins[f.who] else molten[f.who], if crust then 5 else 0.9).EmissiveTint = if crust then Color3.new(1, 1, 1) else rgb(255, 150, 80)
			q[1].Parent = pieces
		end
		frags[n] = p
	end

	-- loose rock: one shape, many copies
	local rng = Random.new(7)
	local shape = Load.grid("Rock", 10, 6, function(u, v)
		local a, b = (u % 1) * TAU, math.pi / 2 - v * math.pi
		local d = v3(math.cos(b) * math.cos(a), math.sin(b), -math.cos(b) * math.sin(a))
		return d * (0.75 + 0.42 * math.noise(d.X * 1.7 + 4, d.Y * 1.7, d.Z * 1.7))
	end)
	local hotShape = shape:Clone()
	Load.skin(hotShape, molten.A, 1.5).EmissiveTint = rgb(255, 150, 70)
	local drift, ejecta, driftParts, ejectaParts = {}, {}, {}, {}
	local early, late = make("Folder", root, { Name = "Drifting rocks" }), make("Folder", nil, { Name = "Ejecta" })
	for i = 1, 170 do
		local p = shape:Clone()
		p.Size *= 0.10 + 0.62 * rng:NextNumber() ^ 3
		p.Material, p.Color, p.Parent = Enum.Material.Slate, rgb(92, 82, 92), early
		local d = rng:NextUnitVector() * rng:NextNumber(12, 46)
		drift[i], driftParts[i] = { p = v3(d.X * 0.18, d.Y, d.Z), a = rng:NextUnitVector(), s = rng:NextNumber(0.2, 0.9) }, p
	end
	local streaks = {}
	local function streak(width: number, bright: number)
		local a, b = make("Attachment", origin, {}), make("Attachment", origin, {})
		local beam = make("Beam", origin, { Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 1, Width0 = width, Width1 = 0, LightEmission = 1, LightInfluence = 0, Brightness = bright, Color = ColorSequence.new(rgb(255, 176, 84), rgb(255, 60, 6)), Transparency = NumberSequence.new(0, 1), Enabled = false })
		return { a = a, b = b, beam = beam }
	end
	for i = 1, 260 do
		local burning = i <= 80 or i % 3 > 0
		local p = (if burning then hotShape else shape):Clone()
		p.Size *= 0.16 + 0.95 * rng:NextNumber() ^ 3
		local d = rng:NextUnitVector()
		if i % 5 < 2 then d = v3(d.X * 0.09, d.Y, d.Z).Unit end
		if d:Dot(VIEW) > 0.84 then d = -d end
		if not burning then p.Material, p.Color = Enum.Material.Slate, rgb(60, 48, 52) end
		p.Parent = late
		if i <= 80 then
			streaks[i] = streak(p.Size.Y * 0.5, 2.2)
		end
		ejecta[i], ejectaParts[i] = { d = d, v = rng:NextNumber(4, if i <= 80 then 22 else 16), a = rng:NextUnitVector(), s = rng:NextNumber(0.4, 2) }, p
	end

	-- sparks thrown out while the crusts grind
	local sparks = {}
	for i = 1, 150 do
		local a, s = rng:NextNumber(0, TAU), streak(rng:NextNumber(0.08, 0.26), 2.6)
		s.d, s.v, s.born = v3(rng:NextNumber(-0.35, 0.35), math.sin(a), math.cos(a)).Unit, rng:NextNumber(9, 30), 1.6 * rng:NextNumber() ^ 0.8
		sparks[i] = s
	end

	-- lightning: a pool of thin glowing rods
	local bolts, rods = make("Folder", root, { Name = "Lightning" }), {}
	for i = 1, 2 * 9 * 9 do rods[i] = make("Part", bolts, { Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = rgb(170, 190, 255), Size = Vector3.one * 0.1, Transparency = 1 }) end

	-- the sheet thrown out along the plane of contact, and the disc that is left at the end
	local function sheet(name: string, lo: number, hi: number, bend: number, glow: number)
		local mid = (hi * hi + lo * lo) * bend / 2
		local p = Load.grid(name, 144, 10, function(u, v)
			local a, r = u * TAU, hi + (lo - hi) * v
			return v3(r * r * bend - mid, r * math.sin(a), -r * math.cos(a))
		end)
		return { part = p, size = p.Size, mid = mid, skin = Load.skin(p, { ColorMap = pic[name], EmissiveMask = white, RoughnessMap = white }, glow, true) }
	end
	local sheets = { sheet("blast_ring", 0.8, 38, 0.0015, 1.7), sheet("blast_ring", 0.8, 38, -0.0022, 1.4) }
	local disc = sheet("star_disc", 5, 44, 0, 1.5)
	local star = Load.ball("New star", 2.1, 40, 20)
	star.Material, star.Color = Enum.Material.Neon, rgb(255, 226, 178)
	-- the blast: the film's own gas, frame by frame, on a board at the point of impact
	local size, times = Index.blast.size, Index.blast.times
	local film, slice, cells = Load.raw("blast"), buffer.create(size * size * 4), Vector2.new(size, size)
	local gas, layers = board(origin, "Blast", 1.05, 1)
	local canvas = Load.canvas(size, size)
	layers[1].ImageContent, layers[1].ImageColor3 = Content.fromObject(canvas), rgb(246, 226, 204)
	local bytes, shown = size * size * 4, -1
	local function fire(n: number, mix: number) -- picture n melting into n + 1; laying one over the other instead makes the fire pulse
		local m = math.floor(mix * 64)
		if shown == n * 64 + m then return end
		shown = n * 64 + m
		blend(film, (n - 1) * bytes, n * bytes, slice, bytes, m)
		canvas:WritePixelsBuffer(Vector2.zero, cells, slice)
	end	local glow, glowL = board(origin, "Contact glow", 3, 1, true)
	glowL[1].ImageContent = soft
	local wave, waveL = board(origin, "Shock front", 2.4, 1)
	waveL[1].ImageContent, waveL[1].ImageColor3 = hoop, rgb(120, 180, 255)
	local lamp = make("PointLight", origin, { Range = 60, Brightness = 0, Shadows = false, Color = rgb(255, 150, 70) })
	-- stars
	for i = 1, 420 do
		local p, at_ = shape:Clone(), rng:NextUnitVector() * 860
		p.Size = Vector3.one * (1.3 + 3.2 * rng:NextNumber() ^ 5)
		p.Name, p.Material, p.Color, p.CFrame, p.Parent = "Star", Enum.Material.Neon, (rgb(170, 195, 255)):Lerp(rgb(255, 225, 190), rng:NextNumber()), CFrame.new(at_), root
	end
	shape:Destroy()
	hotShape:Destroy()

	-- the film's timeline: camera position, right, up, field of view, gap, te, clock, shot
	local line = Load.raw("timeline_" .. (mode or "wide"))
	local steps = buffer.len(line) // 56
	local function at(i: number, k: number) return buffer.readf32(line, (i * 14 + k) * 4) end
	local function vec(i: number, k: number) return v3(at(i, k), at(i, k + 1), at(i, k + 2)) end
	local buf: { CFrame } = {}
	local before = -1

	local function show(seconds: number, zoom: number?)
		local x = clamp(seconds * STEP, 0, steps - 0.501)
		local i = math.min(math.floor(x), steps - 2)
		local j, k = i + 1, x - i
		if at(j, 13) ~= at(i, 13) then i, j, k = i - 1, i, k + 1 end -- last step before a cut: carry the motion on
		local function num(c) return at(i, c) + (at(j, c) - at(i, c)) * k end
		local gap, te, t = num(10), num(11), num(12)
		local cam = workspace.CurrentCamera
		cam.CFrame = CFrame.fromMatrix(vec(i, 0):Lerp(vec(j, 0), k), vec(i, 3):Lerp(vec(j, 3), k), vec(i, 6):Lerp(vec(j, 6), k)):Orthonormalize()
		cam.FieldOfView = 2 * math.deg(math.atan(math.tan(math.rad(num(9) / 2)) * (zoom or 1)))
		cam.Focus = CFrame.identity
		local toward = cam.CFrame.Position.Unit -- see-through layers share one centre: small steps toward the camera fix which is drawn first
		local d, whole = te - DET, te < DET + 0.06
		local far, near = (1 - exp(-1.5 * d)) * 2.2 + d * 0.45, clamp(1 - gap / 9, 0, 1)
		if whole ~= (worlds.A.model.Parent == root) or before < 0 then
			worlds.A.model.Parent, worlds.B.model.Parent, early.Parent, bolts.Parent = if whole then root else nil, if whole then root else nil, if whole then root else nil, if whole then root else nil
			pieces.Parent, late.Parent = if whole then nil else root, if whole then nil else root
		end
		if whole then
			for who, w in worlds do
				local c = CFrame.new(SIDE[who] * (gap / 2 + RADIUS[who]), 0, 0)
				local turned = c * spin(who, t)
				w.halves[1].CFrame, w.halves[2].CFrame, w.hot.CFrame, w.air.CFrame = turned, turned, turned + toward * 0.02, c * spin(who, t * 1.15)
				-- the air's picture stands just in front of the world, sized to its outline from here
				local R = RADIUS[who]
				local to = cam.CFrame.Position - c.Position
				local near_ = to.Magnitude - R * 1.03
				w.front.CFrame = c + to.Unit * R * 1.03
				local wide_ = 2 * near_ * R / math.sqrt(math.max(to.Magnitude ^ 2 - R * R, 1)) / 0.8
				w.board.Size = UDim2.fromScale(wide_, wide_)
				w.halo.Rotation = math.deg(math.atan2(SUN:Dot(cam.CFrame.RightVector), SUN:Dot(cam.CFrame.UpVector)))
				w.hot.Transparency = 1 - 0.98 * clamp(te / 1.25, 0, 1) ^ 1.3
				w.air.Transparency = 0.02 + 0.98 * clamp(te / 0.9, 0, 1)
				w.halo.ImageColor3 = (if who == "A" then rgb(70, 120, 255) else rgb(255, 196, 110)):Lerp(rgb(255, 120, 50), clamp(te / 1.4, 0, 1))
			end
			ring.CFrame = CFrame.new(gap / 2 + 8, 0, 0) * tilt
			local pull = clamp(1 - gap / 26, 0, 1)
			for n, q in drift do
				local r = math.sqrt(q.p.Y ^ 2 + q.p.Z ^ 2)
				buf[n] = CFrame.new(CFrame.Angles(pull ^ 2 * 26 / (r + 5), 0, 0) * (q.p * (1 - pull ^ 2 * 0.45))) * CFrame.fromAxisAngle(q.a, t * q.s)
			end
			workspace:BulkMoveTo(driftParts, buf, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(buf)
			-- bolts: a fresh crooked path twelve times a second
			local tick_ = math.floor(seconds * 12)
			if tick_ ~= before then
				local g = Random.new(tick_)
				for b = 0, 8 do
					local lit = gap < 8.5 and te < 1.2 and g:NextNumber() < 0.25 + 0.6 * near
					local ph, al = g:NextNumber(0, TAU), g:NextNumber(0.05, 0.22 + 0.3 * near)
					local a = v3(-gap / 2 - 10 + 10 * math.cos(al), 10 * math.sin(al) * math.cos(ph), 10 * math.sin(al) * math.sin(ph))
					local z = v3(gap / 2 + 8 - 8 * math.cos(al * 1.25), 8 * math.sin(al * 1.25) * math.cos(ph), 8 * math.sin(al * 1.25) * math.sin(ph))
					local L, colour = (z - a).Magnitude, if g:NextNumber() < 0.7 then rgb(120, 150, 255) else rgb(255, 180, 110)
					local from, knee, was = a, Vector3.zero, Vector3.zero
					for s = 1, 18 do -- a big bend every three steps, small kinks between
						if s % 3 == 1 then was, knee = knee, g:NextUnitVector() * L * 0.12 * math.sin(math.min(s + 2, 18) / 18 * math.pi) end
						local to = if s == 18 then z else a:Lerp(z, s / 18) + was:Lerp(knee, ((s - 1) % 3 + 1) / 3) + g:NextUnitVector() * L * 0.022
						local rod = rods[b * 18 + s]
						rod.Transparency = if lit then 0 else 1
						if lit then
							local w = 0.035 + 0.05 * math.abs(s / 9 - 1)
							rod.Color, rod.Size, rod.CFrame = colour, v3(w, w, (to - from).Magnitude + w), CFrame.lookAt((from + to) / 2, to)
						end
						from = to
					end
				end				before = tick_
			end
		else
			before = 0
			local ease = clamp((d - 3) / 4, 0, 1)
			for _, f in frags do
				local R, s = RADIUS[f.who], spin(f.who, t)
				local v = s * f.v * far
				local c = s * f.c * R + v
				local along = c:Dot(VIEW)
				local side = c - VIEW * along
				local L = math.max(side.Magnitude, 0.5)
				if along > 0 then c += side * (math.max(14 - L, 0) / L * ease * clamp(along / 6, 0, 1)) end -- keep the last view of the new star clear
				local cf = CFrame.new(c + v3(SIDE[f.who] * (gap / 2 + R), 0, 0)) * turn(f.a, f.s * far * 1.5) * s
				for _, q in f.set do q[1].CFrame = cf * q[2] end
			end
			local reach = (1 - exp(-1.7 * d)) * 2.4 + d * 0.5
			for n, q in ejecta do buf[n] = CFrame.new(q.d * (6 + q.v * reach)) * CFrame.fromAxisAngle(q.a, t * q.s) end
			workspace:BulkMoveTo(ejectaParts, buf, Enum.BulkMoveMode.FireCFrameChanged)
			local was = math.max(d - 0.22 - d * 0.05, 0)
			local reach0 = (1 - exp(-1.7 * was)) * 2.4 + was * 0.5
			for n, s in streaks do s.a.Position, s.b.Position = buf[n].Position, ejecta[n].d * (6 + ejecta[n].v * reach0) end
			table.clear(buf)
		end
		for _, s in streaks do s.beam.Enabled = not whole and d < 6 end
		for _, s in sparks do
			local age = te - s.born
			s.beam.Enabled = age > 0 and age < 1.3
			if s.beam.Enabled then
				local function far_(q) return s.d * (3 + s.born * 5 + s.v * (1 - exp(-1.1 * math.max(q, 0)))) end
				s.a.Position, s.b.Position, s.beam.Width0 = far_(age), far_(age - 0.12), 0.15 * (1 - age / 1.3)
			end
		end
		-- the sheet and the disc
		local span = (if d < 0 then 6 + 9.5 * math.max(te, 0) else 20 + 40 * (1 - exp(-0.8 * d)) + 5 * d) * 1.05 / 38
		for n, q in sheets do
			local k, a = span * (if n == 1 then 1 else 0.8), if te <= 0 then 0 elseif d < 0 then clamp(te * 6, 0, 1) else math.max(exp(-0.40 * d) - 0.1, 0) / 0.9 * (if n == 1 then 1 else 0.75)
			q.part.Parent = if a > 0.03 then root else nil
			q.part.Size, q.part.CFrame, q.part.Transparency = q.size * k, CFrame.new(q.mid * k, 0, 0) * CFrame.Angles(n * 2.1, 0, 0) + toward * (0.8 + n * 0.4), 1 - 0.98 * a
		end
		local settle = clamp((d - 5.2) / 3, 0, 1)
		disc.part.Parent = if settle > 0 then root else nil
		disc.part.CFrame, disc.part.Transparency = CFrame.Angles(t * 0.12, 0, 0) + toward * 0.6, 1 - 0.9 * settle
		star.Parent = if settle > 0 then root else nil
		star.Size = Vector3.one * 4.2 * (0.2 + 0.8 * settle)
		-- fire
		gas.Enabled = d >= 0
		if d >= 0 then
			local n = 1
			while n < #times - 1 and times[n + 1] <= te do n += 1 end
			local mix = clamp((te - times[n]) / (times[n + 1] - times[n]), 0, 1)
			fire(n, mix)
			local halves = Index.blast.half
			local across = 2 * (halves[n] + (halves[n + 1] - halves[n]) * mix)
			gas.Size = UDim2.fromScale(across, across)
		end
		local flash = if d > -0.02 then exp(-math.max(d, 0) * 6) else 0
		local heat = if te < 0 then near ^ 3 * 0.55 elseif d < 0 then 0.65 + 0.35 * te / DET else flash
		if d > 3 then heat = 0.95 * settle end -- the new star's own light
		glow.Brightness = 3 + 12 * flash
		glow.Enabled = heat > 0.02
		glowL[1].ImageTransparency, glowL[1].ImageColor3 = 1 - clamp(heat, 0, 1), rgb(200, 205, 255):Lerp(rgb(255, 226, 180), clamp(te + 0.5, 0, 1)):Lerp(rgb(255, 255, 255), flash)
		local w = if d < 0 then 3 + 9 * near + 14 * clamp(te, 0, 1.5) elseif d > 3 then 30 + 24 * settle else 60 + 70 * flash
		glow.Size = UDim2.fromScale(w, w)
		wave.Enabled = d > 0 and d < 5
		local rs = (10 + 62 * (1 - exp(-d * 0.55)) + 7 * d) * 2 / 0.94
		wave.Size, waveL[1].ImageTransparency = UDim2.fromScale(rs, rs), 1 - clamp(exp(-d * 0.62), 0, 1)
		lamp.Brightness = if te < 0 then near ^ 2 * 3 elseif d < 0 then 4 + 6 * te else 1 + 9 * exp(-d * 5)
		lamp.Color = if te < 0 then rgb(150, 160, 255) else rgb(255, 150, 70)
		bloom.Intensity, grade.Brightness = 0.55 + flash * 2.6, 1.1 * flash ^ 4
		Lighting.ExposureCompensation = 0.1 + 1.6 * flash ^ 1.5
		-- fade in and out of black
		local fade = clamp(math.min(seconds / 0.8, ((steps - 1) / STEP - seconds) / 1.4), 0, 1)
		grade.TintColor = Color3.new(fade, fade, fade)
	end
	return show, (steps - 1) / STEP
end
