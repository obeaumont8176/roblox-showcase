-- Everything that moves, as a pure function of time, so any moment can be shown again exactly. One seamless 20 second loop.
--   local A = require(...Anim)(built); A.pose(seconds)
local LOOP = 20
local V, TAU = Vector3.new, 2 * math.pi
local sin, cos, rad = math.sin, math.cos, math.rad
return function(built)
	local A = { LOOP = LOOP }
	local dragon, island = built.dragon, built.island
	local D, I = dragon.meta, island.meta
	local t = 0
	local function w(k, ph) return sin(TAU * (k * t / LOOP + (ph or 0))) end
	local function v3(a) return V(a[1], a[2], a[3]) end
	local function fold(x) return x - math.floor(x) end
	-- two uneven gusts per loop on top of a steady breeze
	local function gust(ph)
		local x = fold(t / LOOP - (ph or 0) * 0.04)
		return 0.7 + 0.2 * sin(TAU * x) + 0.9 * math.exp(-((x - 0.3) / 0.05) ^ 2) + 0.65 * math.exp(-((x - 0.78) / 0.04) ^ 2)
	end
	local function about(at, r) return CFrame.new(at) * r * CFrame.new(-at) end
	local function swing(a, b)
		a, b = a.Unit, b.Unit
		local x = a:Cross(b)
		return if x.Magnitude < 1e-6 then CFrame.identity else CFrame.fromAxisAngle(x.Unit, math.atan2(x.Magnitude, a:Dot(b)))
	end
	local function apply(rig, S)
		for _, set in rig.sets do
			for _, q in set do
				local at = rig.bones[q[2]].at
				q[1].Transform = CFrame.new(-at) * S[q[2]] * CFrame.new(at)
			end
		end
		local parts, places = {}, {}
		for i, b in rig.bits do parts[i], places[i] = b[1], S[b[3]] * b[2] end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	---------------------------------------------------------------- dragon
	local N, B, ix, ax = D.knots, dragon.bones, dragon.index, {}
	for k, a in D.axes do ax[k] = v3(a) end
	local P, U, W, T = {}, {}, {}, {}
	for i = 1, N do P[i], U[i], W[i] = B[i].at, v3(D.up[i]), v3(D.side[i]) end
	for i = 1, N do T[i] = P[math.min(i + 1, N)] - P[math.max(i - 1, 1)] end
	local BLINKS = { 2.1, 5.6, 9.3, 9.75, 14.2, 18.0 }
	local function shut()
		local s = 0
		for _, b in BLINKS do
			local x = t - b
			if x > 0 and x < 0.34 then s = math.max(s, if x < 0.09 then x / 0.09 elseif x < 0.14 then 1 else 1 - (x - 0.14) / 0.2) end
		end
		return s * s * (3 - 2 * s)
	end
	local function ease(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
	-- a slow glance: 0 -> 1 -> 0 between the given seconds
	local function glance(a, b, soft) return ease((t - a) / soft) * ease((b - t) / soft) end
	local function pose_dragon()
		local S, Q = table.create(#B), {}
		local breath = 0.5 + 0.5 * w(5, -0.25)
		for i = 1, N do
			local u = (i - 1) / (N - 1)
			local neck, tail = math.max(0, 1 - u / 0.1), math.max(0, (u - 0.68) / 0.32)
			local wave = -u * 2.6 -- the ripple starts at the neck and reaches the tail later
			local up = 0.13 + 0.30 * neck + 1.0 * tail ^ 1.6
			local out = 0.06 + 0.32 * neck + 1.5 * tail ^ 1.8
			Q[i] = P[i] + U[i] * up * w(4, wave) + W[i] * out * w(2, wave * 0.8 + 0.2) + V(0, 0.16 * neck * breath, 0)
		end
		for i = 1, N do S[i] = CFrame.new(Q[i]) * swing(T[i], Q[math.min(i + 1, N)] - Q[math.max(i - 1, 1)]) * CFrame.new(-P[i]) end
		-- ribs swell outwards
		for _, r in D.ribs do
			local k = r[1] + 1
			local lag = 0.5 + 0.5 * w(5, -0.25 - (k - 6) * 0.02)
			S[r[3]] = CFrame.new((S[k] * CFrame.new(P[k])):VectorToWorldSpace(W[k]) * r[2] * D.radius[k] * 0.22 * lag) * S[k]
		end
		for i = 1, #B do
			if S[i] then continue end
			local n = B[i].n
			local parent = if B[i].p > 0 then S[B[i].p] elseif n == "TailTuft" then S[N] elseif n == "Pearl" then S[ix.ForeLFoot] else S[1]
			local r = CFrame.identity
			if n == "Head" then
				local down, left, right = glance(6.2, 9.6, 1.3), glance(11.0, 14.6, 1.2), glance(15.6, 18.8, 1.1)
				local yaw = 3 * w(2, 0.1) - 9 * left + 8 * right
				local pitch = 2.2 * w(3, 0.3) + 1.2 * breath + 9 * down
				r = CFrame.fromAxisAngle(ax.HeadUp, rad(yaw)) * CFrame.fromAxisAngle(ax.HeadRight, rad(pitch)) * CFrame.fromAxisAngle(ax.HeadBack, rad(2.5 * w(2, 0.45)))
			elseif n == "Jaw" then
				-- mostly closed; opens a little on the breath, once wider like a sigh
				r = CFrame.fromAxisAngle(ax.HeadRight, rad(A.jaw + 2.5 * breath + 9 * glance(7.0, 9.4, 0.9)))
			elseif string.sub(n, 1, 3) == "Lid" then
				local up = string.sub(n, 4, 4) == "U"
				r = CFrame.fromAxisAngle(ax[n], (if up then 0.22 + 0.62 * shut() else 0.06 + 0.42 * shut()))
			elseif string.sub(n, 1, 3) == "Eye" then
				r = CFrame.fromAxisAngle(ax.HeadUp, rad(-5 * glance(10.8, 14.4, 0.25) + 5 * glance(15.4, 18.6, 0.25)))
			elseif string.sub(n, 1, 3) == "Ear" then
				local s = if string.sub(n, 4) == "L" then 1 else -1
				r = CFrame.fromAxisAngle(ax.HeadBack, rad(s * (4 * w(3, 0.2 * s) + 9 * glance(3.0 + s * 0.2, 3.7 + s * 0.2, 0.2))))
			elseif n == "TailTuft" then
				r = CFrame.fromAxisAngle(U[N], rad(9 * w(4, -0.75))) * CFrame.fromAxisAngle(W[N], rad(6 * w(3, -0.4)))
			end
			S[i] = parent * about(B[i].at, r)
		end
		-- legs: the shoulder rides the body, planted feet stay put, free feet drift
		for name, leg in D.legs do
			local k = math.clamp(math.floor(leg.s / D.length * (N - 1) + 0.5) + 1, 1, N)
			local a, b, c = ix[leg.bones[1]], ix[leg.bones[2]], ix[leg.bones[3]]
			local pa, pb, pc = B[a].at, B[b].at, B[c].at
			local move = S[k] * pa - pa
			local held = name == "ForeR" or name == "HindR"
			local foot = if held then Vector3.zero elseif name == "ForeL" then move * 0.6 + V(0.10 * w(2, 0.3), 0.28 * w(3, 0.1), 0.12 * w(2, 0)) else move + V(0.35 * w(2, 0.15), 0.12 * w(4, 0.3), 0.42 * w(3, 0))
			local qa, qb, qc = pa + move, pb + move * 0.65 + foot * 0.35 + V(0, 0.05 * w(3, 0.4), 0), pc + move * 0.1 + foot * 0.9
			S[a] = CFrame.new(qa) * swing(pb - pa, qb - qa) * CFrame.new(-pa)
			S[b] = CFrame.new(qb) * swing(pc - pb, qc - qb) * CFrame.new(-pb)
			S[c] = CFrame.new(qc) * CFrame.fromAxisAngle(V(1, 0, 0), if held then 0 else rad(5 * w(2, 0.6))) * CFrame.new(-pc)
		end
		S[ix.Pearl] = S[ix.ForeLFoot]
		-- whiskers, mane and beard: each strand has its own beat, and the bend travels root to tip
		for i, s in D.strands do
			local long = string.find(s[1], "Whisker") ~= nil
			local beat, ph = 2 + i % 4, i * 0.377
			local amp = (if long then 4.6 else 3.6) * (0.75 + 0.35 * gust(ph))
			for k, n in s[2] do
				local j = ix[n]
				local lag = ph - k * (if long then 0.13 else 0.1)
				S[j] = S[B[j].p] * about(B[j].at, CFrame.fromAxisAngle(ax.HeadUp, rad(amp * w(beat, lag))) * CFrame.fromAxisAngle(ax.HeadRight, rad(amp * 0.8 * w(beat + 1, lag + 0.3))))
			end
		end
		apply(dragon, S)
	end
	A.jaw = -9

	---------------------------------------------------------------- plants, lanterns, floating rocks, clouds
	local IB = island.bones
	local WIND = V(0.86, 0, -0.42).Unit
	local ACROSS = V(0, 1, 0):Cross(WIND) -- turning about this leans things downwind
	local function pose_island()
		local S = table.create(#IB)
		for i, b in IB do
			local s, at = I.sway[b.n], b.at
			if not s then S[i] = CFrame.identity continue end
			local l, a, g = s.lag, s.amp, gust(s.lag * 0.5)
			local k = s.kind
			local r
			if k == "tree" then r = about(at, CFrame.fromAxisAngle(ACROSS, rad(a * (0.5 * g + 0.8 * g * w(5, l)))) * CFrame.fromAxisAngle(WIND, rad(0.4 * a * w(4, l + 0.3))))
			elseif k == "puff" then r = about(at, CFrame.fromAxisAngle(ACROSS, rad(2.6 * g * w(9, l))) * CFrame.fromAxisAngle(WIND, rad(1.8 * g * w(7, l + 0.4)))) + V(0, 0.05 * g * w(8, l + 0.2), 0)
			elseif k == "grass" then r = CFrame.fromMatrix(Vector3.zero, V(1, 0, 0), V(0, 1, 0)) + V(0.03, 0, -0.015) * g * w(11, l) r = about(at, CFrame.fromAxisAngle(ACROSS, rad(1.6 * g + 2.2 * g * w(11, l)))) 
			elseif k == "vine" then r = about(at, CFrame.fromAxisAngle(ACROSS, rad(4 * a * g * w(7, l) - 2 * g)) * CFrame.fromAxisAngle(WIND, rad(2.5 * a * w(6, l + 0.3))))
			elseif k == "hang" then r = about(at, CFrame.fromAxisAngle(ACROSS, rad(a * (7 * g * w(10, l) - 3 * g))) * CFrame.fromAxisAngle(WIND, rad(5 * a * w(9, l + 0.2))))
			elseif k == "lily" then r = about(at, CFrame.fromAxisAngle(V(0, 1, 0), rad(10 * w(2, l)))) + V(0.08 * w(3, l), 0.04 * w(6, l), 0.08 * w(2, l + 0.25))
			elseif k == "bob" then r = about(at, CFrame.fromAxisAngle(V(0, 1, 0), rad(14 * w(1, l)))) + V(0, a * 1.6 * w(3, l), 0)
			elseif k == "cloud" then r = CFrame.new(1.8 * w(1, l), 0.35 * w(2, l), 1.0 * w(1, l + 0.25))
			else r = CFrame.new(0, 0.5 * a + 1.5 * a * w(14 + math.floor(l * 9), l), 0) end -- foam heaves
			S[i] = (if b.p > 0 then S[b.p] else CFrame.identity) * r
		end
		apply(island, S)
	end

	---------------------------------------------------------------- water, petals, droplets, mist
	local fx = Instance.new("Folder")
	fx.Name, fx.Parent = "Particles", built.root
	local g = Random.new(11)
	local function blob(name, color, size, clear)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Locked, p.Material, p.Color, p.Size, p.Transparency = name, true, false, false, false, false, true, Enum.Material.SmoothPlastic, color, size, clear or 0
		local m = Instance.new("SpecialMesh")
		m.MeshType, m.Parent = Enum.MeshType.Sphere, p
		p.Parent = fx
		return p
	end
	local movers = {}
	local function mover(p, f) table.insert(movers, { p, f }) end
	local PINK = { Color3.fromRGB(250, 170, 198), Color3.fromRGB(255, 205, 222), Color3.fromRGB(238, 140, 178) }
	for i = 1, 170 do -- falling petals
		local src = I.petals[g:NextInteger(1, #I.petals)]
		local from = V(src[1], src[2], src[3]) + g:NextUnitVector() * src[4] * 0.7
		local p = blob("Petal", PINK[i % 3 + 1], V(0.24, 0.05, 0.16) * g:NextNumber(0.8, 1.35))
		local turns, ph, drop, drift, spin = g:NextInteger(1, 3), g:NextNumber(), g:NextNumber(9, 24), g:NextNumber(4, 13), g:NextInteger(3, 9)
		local side = g:NextNumber(0.5, 1.5)
		local full = p.Size
		mover(p, function()
			local u = fold(turns * t / LOOP + ph)
			local pos = from + V(0, -drop * u, 0) + WIND * (drift * (u + 0.35 * u * u)) + V(side * sin(TAU * (u * 3 + ph)), 0.35 * cos(TAU * u * 6), side * cos(TAU * (u * 2 + ph)))
			p.Size = full * math.clamp(math.min(u, 1 - u) * 14, 0.02, 1)
			return CFrame.new(pos.X, math.max(pos.Y, 0.1), pos.Z) * CFrame.Angles(TAU * (u * spin + ph), TAU * u * 2, 1.1 * sin(TAU * u * spin))
		end)
	end
	local FOAM, DROP = Color3.fromRGB(250, 254, 255), Color3.fromRGB(196, 238, 250)
	for _, f in I.falls do -- foam lumps and droplets ride each fall
		local pts, n = f[3], #f[3]
		for i = 1, #pts do if type(pts[i]) == "table" then pts[i] = v3(pts[i]) end end
		local tall = pts[1].Y - pts[n].Y
		local big = tall > 12
		for i = 1, if big then 40 else 9 do
			local wet = i % 3 == 0
			local size = f[2] * g:NextNumber(0.05, 0.11) * (if wet then 0.6 else 1)
			local p = blob(if wet then "Droplet" else "FallFoam", if wet then DROP else FOAM, V(size, size * g:NextNumber(1.6, 4), size))
			local off, ph, turns = g:NextNumber(-0.5, 0.5) * f[2] * (if wet then 1.35 else 0.9), g:NextNumber(), if big then g:NextInteger(11, 14) else g:NextInteger(17, 22)
			mover(p, function()
				local u = fold(turns * t / LOOP + ph)
				local x = 1 + (0.15 * u + 0.85 * u * u) * (n - 1) -- gathers speed
				local k = math.min(math.floor(x), n - 1)
				local a, d = pts[k]:Lerp(pts[k + 1], x - k), (pts[k + 1] - pts[k]).Unit
				local across = d:Cross(V(a.X, 0, a.Z).Unit).Unit
				if across.Magnitude < 0.5 or across ~= across then across = V(1, 0, 0) end
				local front = across:Cross(d).Unit
				if front:Dot(V(a.X, 0, a.Z)) < 0 then front = -front end
				return CFrame.fromMatrix(a + across * off + front * (if wet then 0.45 + 0.5 * u else 0.18), across, -d)
			end)
		end
	end
	local ringMesh = nil
	for _, s in I.splash do -- droplets leap from every landing, rings widen, mist hangs over it
		local at, r, power = V(s[1], s[2], s[3]), s[4], s[5]
		for i = 1, if power > 1 then 34 else 9 do
			local a, out, high, turns, ph = g:NextNumber(0, TAU), g:NextNumber(0.35, 1.15) * r, g:NextNumber(0.6, 1.5) * (0.5 + power) * 0.9, g:NextInteger(16, 26), g:NextNumber()
			local size = g:NextNumber(0.12, 0.3) * (0.45 + 0.4 * power)
			local p = blob("SplashDrop", if i % 2 == 0 then FOAM else DROP, V(size, size, size))
			mover(p, function()
				local u = fold(turns * t / LOOP + ph)
				p.Size = V(size, size * (1.6 - u), size) * (if u > 0.85 then math.max(0.05, (1 - u) / 0.15) else 1)
				return CFrame.new(at + V(cos(a) * out * u, 4 * high * u * (1 - u) + 0.05, sin(a) * out * u))
			end)
		end
		for i = 1, if power > 1 then 9 else 3 do
			local bb = Instance.new("BillboardGui")
			local hold = blob("Mist", FOAM, V(0.05, 0.05, 0.05), 1)
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency, img.Size, img.Image, img.ImageColor3 = 1, UDim2.fromScale(1, 1), "rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(240, 250, 255)
			img.Parent, bb.LightInfluence, bb.Adornee, bb.Parent = bb, 0, hold, hold
			local a, ph, turns, big = g:NextNumber(0, TAU), i / 9 + g:NextNumber(0, 0.1), g:NextInteger(3, 5), r * g:NextNumber(1.5, 2.3)
			mover(hold, function()
				local u = fold(turns * t / LOOP + ph)
				local k = big * (0.6 + 0.7 * u)
				bb.Size, img.ImageTransparency, img.Rotation = UDim2.fromScale(k, k), 1 - (if power > 1 then 0.34 else 0.26) * sin(math.pi * u), 60 * u + i * 40
				return CFrame.new(at + V(cos(a) * r * (0.3 + 0.7 * u), 0.3 + (0.6 + power) * 1.1 * u, sin(a) * r * (0.3 + 0.7 * u)))
			end)
		end
	end
	-- ripple rings: one little mesh, resized
	local function ring()
		if not ringMesh then
			local em = game:GetService("AssetService"):CreateEditableMesh()
			local a, b = {}, {}
			for i = 0, 35 do
				local x, z = cos(TAU * i / 36), sin(TAU * i / 36)
				a[i], b[i] = em:AddVertex(V(x * 0.5, 0, z * 0.5)), em:AddVertex(V(x * 0.455, 0.0, z * 0.455))
			end
			for i = 0, 35 do local j = (i + 1) % 36 em:AddTriangle(a[i], b[i], b[j]) em:AddTriangle(a[i], b[j], a[j]) end
			ringMesh = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
			ringMesh.Anchored, ringMesh.CanCollide, ringMesh.CanQuery, ringMesh.CanTouch, ringMesh.CastShadow, ringMesh.Locked, ringMesh.DoubleSided, ringMesh.Color, ringMesh.Name = true, false, false, false, false, true, true, Color3.new(1, 1, 1), "Ripple"
		end
		return ringMesh:Clone()
	end
	local pools = {}
	for _, p in I.pools do table.insert(pools, { V(p[1], p[2], p[3]), p[4], p[5], 0.75 }) end
	for _, s in I.splash do if s[5] > 1 then table.insert(pools, { V(s[1], 0.24, s[3]), s[4] * 1.2, s[4] * 1.2, 1 }) end end
	for _, q in pools do
		for i = 1, 3 do
			local p = ring()
			p.Parent = fx
			mover(p, function()
				local u = fold(8 * t / LOOP + i / 3)
				p.Size, p.Transparency = V(math.max(0.1, 2 * q[2] * u), 0.02, math.max(0.1, 2 * q[3] * u)), 0.25 + 0.75 * u * u
				return CFrame.new(q[1] + V(0, 0.05 + i * 0.004, 0))
			end)
		end
	end
	local function pose_water()
		for _, m in island.water do
			local em, ids = m.mesh, m.ids
			if m.speed > 0 then
				-- whole tiles per loop, wrapped: Studio smears pictures scrolled more than 16 tiles
				local d = Vector2.new(0, -fold(math.floor(m.speed * LOOP) * t / LOOP))
				for i, id in ids do em:SetUV(id, m.uv[i] + d) end
			else
				for i, id in ids do local q = m.uv[i] em:SetUV(id, q + Vector2.new(0.05 * w(4, q.Y) + 0.1 * w(1), 0.05 * w(5, q.X))) end
			end
		end
	end

	function A.pose(at: number)
		t = at % LOOP
		pose_dragon()
		pose_island()
		pose_water()
		local parts, places = {}, {}
		for i, m in movers do parts[i], places[i] = m[1], m[2]() end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return A
end
