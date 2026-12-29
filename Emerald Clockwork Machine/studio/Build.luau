-- Builds EmeraldClockworkMachine from bevelled solid-modelled pieces. Run once in Edit: require(this)(parent, cframe, scale)
-- Local space: watch axis is Z (front = +Z), angles run clockwise from the top. Gear positions come from gear_check.py.
local Geo = game:GetService("GeometryService")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, tan, pi = math.rad, math.sin, math.cos, math.tan, math.pi
local rng = Random.new(56)
local WHOLE = { SplitApart = false } -- otherwise a cut can return a gear as several loose pieces

local rgb = Color3.fromRGB
local EMERALD, FOREST, DEEP, BRIGHT, MINT = rgb(14, 126, 72), rgb(9, 92, 54), rgb(8, 74, 46), rgb(28, 166, 96), rgb(92, 240, 160)
local GOLD, BRASS, COPPER, BRONZE, RUBY, STEEL = rgb(238, 172, 72), rgb(212, 150, 66), rgb(214, 118, 60), rgb(112, 74, 34), rgb(205, 22, 62), rgb(214, 190, 140)
local SP, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal
local FINISH = { enamel = { SP, 0.015 }, recess = { SP, 0 }, polished = { SP, 0.08 }, brushed = { METAL, 0.02 }, gem = { Enum.Material.Glass, 0.15 }, light = { Enum.Material.Neon, 0 } }

local function vary(c, k)
	local f = 1 + rng:NextNumber(-k, k)
	return Color3.new(math.min(c.R * f, 1), math.min(c.G * f, 1), math.min(c.B * f, 1))
end
local function polar(deg, r, z) return A(0, 0, -rad(deg)) * C(0, r, z) end -- Y points outward, X clockwise

return function(parent, pivotCF, scale)
	local cache, count = {}, 0
	local machine = Instance.new("Model")
	machine.Name = "EmeraldClockworkMachine"
	local function group(name, p)
		local g = Instance.new("Model")
		g.Name, g.Parent = name, p
		return g
	end
	local main = group("MainAssembly", machine)
	local base, frame, supports = group("Base", main), group("OuterFramework", main), group("StructuralSupports", main)
	local circ = group("CircularMechanisms", machine)
	local clock = group("CentralClockwork", machine)
	local large, small, axles, hands, links = group("LargeGears", clock), group("SmallGears", clock), group("Axles", clock), group("ClockHands", clock), group("MechanicalConnectors", clock)
	local deco = group("DecorativeDetails", machine)

	local function finish(p, par, cf, color, fin, pivot)
		local f = FINISH[fin or "enamel"]
		p.Color, p.Material, p.Reflectance = color, f[1], f[2]
		p.CFrame, p.Anchored = cf, pivot == nil
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CastShadow = math.max(p.Size.X, p.Size.Y, p.Size.Z) > 1.2 and fin ~= "light"
		p.Parent = par
		if pivot then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = pivot, p, p
		end
		count += 1
		if count % 150 == 0 then task.wait() end
		return p
	end
	local function raw(size, cf, shape)
		local p = Instance.new("Part")
		p.Shape = shape or Enum.PartType.Block
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame = size, cf or C()
		return p
	end
	local function rawCyl(r, h, cf) return raw(V(h, 2 * r, 2 * r), (cf or C()) * A(0, pi / 2, 0), Enum.PartType.Cylinder) end
	local function box(par, cf, size, color, fin, pivot) return finish(raw(size), par, cf, color, fin, pivot) end
	local function cyl(par, cf, r, h, color, fin, pivot) return finish(rawCyl(r, h), par, cf * A(0, pi / 2, 0), color, fin, pivot) end

	-- Block with everything beyond each {point, normal} plane cut away.
	local function carve(size, planes)
		local cuts, s = {}, size.Magnitude * 2
		for _, pl in planes do
			local n = pl[2].Unit
			local mid = pl[1] + n * s / 2
			cuts[#cuts + 1] = raw(V(s, s, s), CFrame.lookAlong(mid, n, math.abs(n.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)))
		end
		return Geo:SubtractAsync(raw(size), cuts, WHOLE)[1]
	end
	local function stamp(key, make, par, cf, color, fin, pivot)
		local t = cache[key]
		if not t then
			local part = make()
			assert(part, "solid modelling failed: " .. key)
			part.UsePartColor, part.CollisionFidelity = true, Enum.CollisionFidelity.Box
			-- Solid modelling recentres each piece, so remember where its own origin was.
			t = { part = part, at = part.CFrame }
			cache[key] = t
		end
		return finish(t.part:Clone(), par, cf * t.at, color, fin, pivot)
	end
	local function bevel(par, cf, size, b, color, fin, pivot)
		return stamp(("b%.2f,%.2f,%.2f,%.2f"):format(size.X, size.Y, size.Z, b), function()
			local h, pl = size / 2, {}
			for _, s in { V(1, 1, 0), V(1, -1, 0), V(-1, 1, 0), V(-1, -1, 0), V(1, 0, 1), V(1, 0, -1), V(-1, 0, 1), V(-1, 0, -1), V(0, 1, 1), V(0, 1, -1), V(0, -1, 1), V(0, -1, -1) } do
				pl[#pl + 1] = { h * s - s * b / 2, s }
			end
			return carve(size, pl)
		end, par, cf, color, fin, pivot)
	end
	local function segShape(r0, r1, n, h, b)
		local a, size = pi / n, V(2 * r1 * tan(pi / n) + 0.02, r1 - r0, h)
		local y0, pl = (r0 + r1) / 2, {}
		for _, s in { -1, 1 } do
			local nrm = V(s * cos(a), -sin(a), 0)
			local on = nrm * (y0 * sin(a)) -- nearest point of the side plane, which passes through the ring centre
			pl[#pl + 1] = { on, nrm }
			if b > 0 then
				pl[#pl + 1] = { on - nrm * b / 2 + V(0, 0, h / 2 - b / 2), nrm + V(0, 0, 1) }
				pl[#pl + 1] = { V(0, s * (r1 - r0 - b) / 2, (h - b) / 2), V(0, s, 1) }
				pl[#pl + 1] = { V(0, s * (r1 - r0 - b) / 2, -(h - b) / 2), V(0, s, -1) }
			end
		end
		local p = carve(size, pl)
		p.CFrame = C(0, y0, 0) * p.CFrame
		return p
	end
	-- Mitred ring, z = middle. pick(i) returns colour and finish, or nil to leave a gap.
	local function ring(par, r0, r1, n, z, h, b, pick, pivot, at)
		for i = 0, n - 1 do
			local c, f = pick(i)
			if c then
				stamp(("s%.2f,%.2f,%d,%.2f,%.2f"):format(r0, r1, n, h, b), function() return segShape(r0, r1, n, h, b) end,
					par, (at or C()) * A(0, 0, -2 * pi * i / n) * C(0, 0, z), c, f, pivot)
			end
		end
	end
	local function all(c, f) return function() return c, f end end
	local function flute(a, b) return function(i) return vary(i % 2 == 0 and a or b, 0.07), "enamel" end end

	local function toothShape(n, m, k, h, inward)
		local r, p = n * m / 2, pi * m
		local y0, y1 = (inward and -0.9 or -1.15) * m, (inward and 1.15 or 0.9) * m
		local wide, tip = 0.31 * p, 0.115 * p
		local d = inward and -1 or 1
		local mid, slope = (y0 + y1) / 2, (wide - tip) / (y1 - y0)
		local pl = {}
		for _, s in { -1, 1 } do
			pl[#pl + 1] = { V(s * (wide + tip) / 2, 0, 0), V(s, d * slope, 0) }
			pl[#pl + 1] = { V(0, d * ((y1 - y0) / 2 - 0.05), s * (h / 2 - 0.05)), V(0, d, s) }
		end
		local t = carve(V(2 * wide, y1 - y0, h), pl)
		t.CFrame = A(0, 0, -2 * pi * k / n) * C(0, r + mid, 0) * t.CFrame
		return t
	end
	-- n = 0 makes a plain spoked rim of radius m
	local function gearShape(n, m, h, spokes, bore)
		local r = if n == 0 then m else n * m / 2 - 0.97 * m
		local rim = r - math.max(0.5, r * 0.17)
		local bits = {}
		if spokes > 0 then
			bits[1] = Geo:SubtractAsync(rawCyl(r, h), { rawCyl(rim, h + 1) }, WHOLE)[1]
			bits[2] = rawCyl(math.max(bore + 0.35, r * 0.24), h)
			for i = 1, spokes do
				bits[#bits + 1] = raw(V(math.max(0.36, r * 0.12), rim, h * 0.7), A(0, 0, 2 * pi * i / spokes) * C(0, rim / 2 + 0.06, 0))
			end
		else
			bits[1] = rawCyl(r, h)
		end
		for k = 0, n - 1 do bits[#bits + 1] = toothShape(n, m, k, h) end
		local first = table.remove(bits, 1)
		local whole = Geo:UnionAsync(first, bits, WHOLE)[1]
		local g = Geo:SubtractAsync(whole, { rawCyl(bore, h + 1) }, WHOLE)[1]
		g.SmoothingAngle = 25
		return g
	end
	local function gear(par, pivot, z, n, m, h, spokes, bore, phase, color, fin)
		return stamp(("g%d,%.3f,%.2f,%d,%.2f"):format(n, m, h, spokes, bore), function() return gearShape(n, m, h, spokes, bore) end,
			par, pivot.CFrame * C(0, 0, z - pivot.Position.Z) * A(0, 0, -phase), color, fin, pivot)
	end

	-- A moving assembly. Rate is degrees a second clockwise, Lift is how far it slides out when the watch opens.
	local function moving(name, par, cf, speedName, rate, lift)
		local m = group(name, par)
		local p = raw(V(0.4, 0.4, 0.4), cf)
		p.Name, p.Transparency, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Pivot", 1, true, false, false, false, false
		p:SetAttribute("Speed", speedName)
		p:SetAttribute("Rate", rate)
		p:SetAttribute("Lift", lift or 0)
		p.Parent = m
		m.PrimaryPart = p
		return m, p
	end
	local function screw(par, cf, r, pivot)
		cyl(par, cf, r, 0.24, GOLD, "polished", pivot)
		box(par, cf * A(0, 0, rng:NextNumber(0, pi)) * C(0, 0, 0.1), V(r * 1.5, r * 0.3, 0.1), BRONZE, "recess", pivot)
	end

	------------------------------------------------------------------ static case
	local function nearLug(d) return d % 180 < 24 or d % 180 > 156 end
	ring(frame, 17, 22, 48, -2.5, 9, 0.22, flute(EMERALD, DEEP))
	ring(frame, 14.2, 17, 48, -3.35, 7.3, 0.12, flute(FOREST, EMERALD))
	ring(frame, 21.7, 22.4, 96, 1.7, 0.7, 0.12, all(GOLD, "polished"))
	ring(frame, 21.7, 22.4, 96, -6.7, 0.7, 0.12, all(BRASS, "brushed"))
	ring(frame, 17.05, 17.5, 96, 2.08, 0.24, 0, all(COPPER, "brushed"))
	ring(frame, 14.2, 14.55, 96, 0.36, 0.2, 0, all(GOLD, "polished"))
	cyl(frame, C(0, 0, -6.7), 17, 0.6, DEEP)
	cyl(frame, C(0, 0, -6.38), 13.2, 0.12, FOREST)
	ring(frame, 9.9, 10.2, 48, -6.28, 0.14, 0, all(BRASS, "brushed"))
	for i = 0, 47 do
		local d = i * 7.5
		if not nearLug(d) then
			bevel(frame, polar(d, 22.2, -3.6), V(2.1, 0.9, 3.4), 0.18, vary(i % 3 == 0 and BRIGHT or EMERALD, 0.1))
			box(frame, polar(d, 22.66, -3.6), V(1.3, 0.1, 2.4), vary(FOREST, 0.1), "recess")
			bevel(frame, polar(d, 22.15, 0.1), V(2.1, 0.8, 1.9), 0.16, vary(FOREST, 0.12))
			if i % 4 == 2 then bevel(deco, polar(d, 22.7, 0.1), V(0.8, 0.5, 0.8), 0.1, GOLD, "polished") end
			if i % 4 == 0 then bevel(deco, polar(d, 22.75, -3.6), V(0.5, 0.4, 1.4), 0.08, GOLD, "brushed") end
		end
		if i % 2 == 1 then screw(deco, polar(d, 19.2, 2.08), 0.3) end
	end
	for _, d in { 15, 60, 105, 150, 195, 240 } do -- copper brackets that clamp the movement into the case
		bevel(supports, polar(d, 13.3, -4.4), V(5.6, 1.9, 3), 0.2, vary(COPPER, 0.08), "brushed")
		for _, x in { -2, 2 } do screw(deco, polar(d, 13.2, -2.85) * C(x, 0, 0), 0.32) end
	end

	------------------------------------------------------------------ strap loop, lugs, crown guards
	for _, s in { 1, -1 } do
		for _, x in { -6.6, 6.6 } do
			bevel(supports, C(x, s * 21.8, -3.6) * A(s * rad(-10), 0, 0), V(3.4, 6.6, 8.2), 0.4, vary(EMERALD, 0.05))
			bevel(supports, C(x, s * 23.9, -6) * A(s * rad(-38), 0, 0), V(3, 2.4, 4.4), 0.3, vary(BRIGHT, 0.05))
			cyl(deco, C(x + math.sign(x) * 1.75, s * 22.6, -4.4) * A(0, pi / 2, 0), 0.75, 0.5, GOLD, "polished")
			box(deco, C(x + math.sign(x) * 2, s * 22.6, -4.4), V(0.1, 1, 0.2), BRONZE, "recess")
		end
		bevel(supports, C(0, s * 23, -3.4), V(9.6, 3.2, 6.6), 0.35, vary(FOREST, 0.05))
		bevel(deco, C(0, s * 24.55, -3.4), V(7.4, 0.5, 4.2), 0.12, EMERALD)
		for _, z in { -5.8, -1 } do box(deco, C(0, s * 24.7, z), V(7.4, 0.22, 0.24), GOLD, "polished") end
		bevel(deco, C(0, s * 22.9, 0), V(6.5, 1.1, 0.4), 0.12, GOLD, "brushed")
	end
	local ay, bz, z0, n = 23.6, 24, -5, 31
	local pts, len = {}, { 0 }
	for i = 0, 400 do pts[i] = V(0, ay * cos(pi * i / 400), z0 - bz * sin(pi * i / 400)) end
	for i = 1, 400 do len[i + 1] = len[i] + (pts[i] - pts[i - 1]).Magnitude end
	local step, at = len[401] / n, 0
	for k = 0, n - 1 do
		local want = step * (k + 0.5)
		while len[at + 2] < want do at += 1 end
		local mid = (pts[at] + pts[at + 1]) / 2
		local cf = CFrame.lookAlong(mid, pts[at + 1] - pts[at], V(0, mid.Y, mid.Z - z0)) -- Y outward, Z along the strap
		local L = step - 0.12
		if k > 0 and k < n - 1 then
			bevel(frame, cf * C(0, 0.15, 0), V(6.2, 2, L), 0.22, vary(k % 2 == 0 and EMERALD or FOREST, 0.12))
			bevel(frame, cf * C(0, 1.1, 0), V(4.2, 0.4, L - 0.9), 0.12, vary(k % 2 == 0 and BRIGHT or EMERALD, 0.1))
			for _, s in { -1, 1 } do
				bevel(frame, cf * C(s * 5.3, 0, 0), V(4.2, 1.7, L), 0.22, vary(k % 2 == 0 and FOREST or EMERALD, 0.14))
				bevel(deco, cf * C(s * 7.3, 0.35, 0), V(0.8, 0.8, 0.8), 0.12, GOLD, "polished")
				box(deco, cf * C(s * 3.15, 0.88, 0), V(0.16, 0.3, L), BRASS, "brushed")
			end
		end
		cyl(axles, cf * C(0, 0, step / 2) * A(0, pi / 2, 0), 0.34, 14.6, BRONZE, "brushed")
	end

	------------------------------------------------------------------ pedestal
	local top, pz = -26.2, -9.5
	local up = C(0, 0, pz) * A(-pi / 2, 0, 0) -- Z becomes height, angle 0 faces the back
	cyl(base, up * C(0, 0, top - 5.1), 24.6, 1, DEEP)
	ring(base, 21, 24, 60, top - 3.5, 2.3, 0.2, flute(FOREST, EMERALD), nil, up)
	ring(base, 22.2, 23.1, 60, top - 2.2, 0.4, 0.1, all(GOLD, "polished"), nil, up)
	ring(base, 24, 24.5, 60, top - 4.55, 0.35, 0.08, all(BRASS, "brushed"), nil, up)
	cyl(base, up * C(0, 0, top - 2.5), 21.4, 2.6, DEEP)
	ring(base, 19.4, 21.6, 60, top - 1.35, 1.5, 0.2, flute(EMERALD, FOREST), nil, up)
	cyl(base, up * C(0, 0, top - 0.9), 19.3, 1.8, BRIGHT)
	ring(base, 18.4, 18.8, 60, top + 0.04, 0.14, 0, all(GOLD, "polished"), nil, up)
	ring(base, 14.6, 17.8, 24, top + 0.05, 0.16, 0.05, function(i) return i % 2 == 0 and EMERALD or nil end, nil, up)
	for i = 0, 59 do
		local cf = up * polar(i * 6, 24.02, top - 3.4)
		local lit = i % 5 == 0
		bevel(base, cf, V(1.3, 0.4, 0.9), 0.1, lit and GOLD or vary(BRIGHT, 0.12), lit and "polished" or "enamel")
		if lit then
			local g = bevel(deco, cf * C(0, 0.18, 0), V(0.6, 0.3, 0.4), 0.06, MINT, "light")
			g.Name = "Indicator"
			g:SetAttribute("Beat", i / 60)
		end
		if i % 2 == 0 then bevel(deco, up * polar(i * 6, 20.6, top - 0.5), V(0.8, 0.8, 0.5), 0.1, GOLD, "polished") end
	end
	bevel(supports, C(0, top + 0.6, -5), V(13, 1.4, 11), 0.35, FOREST)
	bevel(supports, C(0, top + 0.45, -5), V(14.2, 0.5, 12.2), 0.15, GOLD, "brushed")
	for _, x in { -4.6, 4.6 } do -- posts under the back of the strap
		cyl(supports, C(x, top + 2.2, -19) * A(-pi / 2, 0, 0), 0.8, 5.6, BRASS, "brushed")
		cyl(supports, C(x, top + 0.3, -19) * A(-pi / 2, 0, 0), 1.7, 0.7, FOREST)
		cyl(supports, C(x, top + 0.75, -19) * A(-pi / 2, 0, 0), 1.2, 0.3, GOLD, "polished")
		bevel(supports, C(x, top + 4.9, -19) * A(rad(35), 0, 0), V(2.6, 0.9, 3), 0.2, GOLD, "brushed")
	end

	------------------------------------------------------------------ crown
	local cm, cp = moving("Crown", circ, C(24.6, 0, -2.5) * A(0, pi / 2, 0), "CrownSpeed", 12)
	cyl(cm, cp.CFrame * C(0, 0, -1.6), 1.1, 1.6, GOLD, "polished", cp)
	cyl(cm, cp.CFrame, 2, 2.4, EMERALD, "enamel", cp)
	cyl(cm, cp.CFrame * C(0, 0, 1.3), 1.6, 0.4, GOLD, "polished", cp)
	cyl(cm, cp.CFrame * C(0, 0, 1.55), 0.9, 0.3, EMERALD, "enamel", cp)
	for i = 0, 17 do bevel(cm, cp.CFrame * polar(i * 20, 2.05, 0), V(0.42, 0.5, 2.2), 0.1, vary(BRIGHT, 0.1), "enamel", cp) end
	for _, y in { -3.3, 3.3 } do bevel(frame, C(23, y, -2.5), V(3.2, 2, 4.4), 0.35, vary(EMERALD, 0.06)) end

	------------------------------------------------------------------ rotating rings
	local om, op = moving("OuterRing", circ, C(0, 0, 3.7), "OuterRingSpeed", 6, 8)
	ring(om, 17.6, 21, 60, 3.6, 2, 0.12, flute(EMERALD, FOREST), op)
	ring(om, 16.6, 17.6, 60, 3.8, 2.2, 0.2, all(GOLD, "polished"), op)
	ring(om, 20.55, 20.85, 60, 4.66, 0.2, 0, all(BRASS, "brushed"), op)
	for i = 0, 59 do
		bevel(om, polar(i * 6 + 3, 21.4, 3.5), V(1.35, 1.2, 1.7), 0.16, vary(i % 2 == 0 and BRIGHT or EMERALD, 0.1), "enamel", op)
		if i == 0 then
			bevel(om, polar(0, 19.1, 4.7) * A(0, 0, pi / 4), V(1.5, 1.5, 0.6), 0.14, GOLD, "polished", op)
		elseif i % 5 == 0 then
			bevel(om, polar(i * 6, 19.1, 4.7), V(0.7, 1.9, 0.5), 0.12, GOLD, "polished", op)
		else
			box(om, polar(i * 6, 19.3, 4.62), V(0.22, 0.95, 0.16), MINT, "enamel", op)
		end
		if i % 5 == 2 then screw(om, polar(i * 6 + 3, 18.1, 4.64), 0.24, op) end
	end
	local mm, mp = moving("MiddleRing", circ, C(0, 0, 1.2), "MiddleRingSpeed", -9, 5.5)
	ring(mm, 14.3, 16.3, 60, 1.15, 1.1, 0.12, flute(FOREST, DEEP), mp)
	ring(mm, 13.8, 14.3, 60, 1.25, 1.3, 0.12, all(GOLD, "polished"), mp)
	for i = 0, 59 do
		if i % 5 == 0 then
			local wide = i == 0 and 1.5 or 0.95
			bevel(mm, polar(i * 6, 13.2, 2.05), V(wide, 3.5, 0.9), 0.16, GOLD, "polished", mp)
			box(mm, polar(i * 6, 13.2, 2.5), V(wide * 0.4, 2.5, 0.1), EMERALD, "enamel", mp)
		else
			box(mm, polar(i * 6, 15.6, 1.72), V(0.24, 0.8, 0.14), MINT, "enamel", mp)
		end
	end
	local im, ip = moving("InnerRing", circ, C(0, 0, -0.1), "InnerRingSpeed", 7.5)
	for i = 0, 47 do
		stamp("ringgear", function()
			return Geo:UnionAsync(segShape(12.28, 13.5, 48, 0.9, 0.08), { toothShape(96, 0.25, 0.5, 0.9, true), toothShape(96, 0.25, -0.5, 0.9, true) }, WHOLE)[1]
		end, im, A(0, 0, -2 * pi * i / 48) * C(0, 0, -0.1), vary(i % 2 == 0 and GOLD or BRASS, 0.05), "brushed", ip)
		if i % 4 == 0 then
			screw(im, polar(i * 7.5, 12.9, 0.4), 0.24, ip)
		else
			box(im, polar(i * 7.5, 12.9, 0.36), V(1.2, 0.5, 0.14), vary(EMERALD, 0.1), "enamel", ip)
		end
	end
	-- Fixed carriers: the rings turn on these and slide out on their rods.
	local function carrier(name, z, lift, r0, r1, rodR, rodLen, angles, rodW)
		local m, p = moving(name, links, C(0, 0, z), "None", 0, lift)
		ring(m, r0, r1, 60, z, 0.2, 0, all(BRASS, "brushed"), p)
		for _, d in angles do
			cyl(m, polar(d, rodR, z - rodLen / 2), rodW, rodLen, GOLD, "polished", p)
			cyl(m, polar(d, rodR, z - 0.2), rodW * 1.7, 0.3, BRASS, "brushed", p)
			cyl(links, polar(d, rodR, rodR > 17 and 2.06 or 0.36), rodW * 1.9, 0.2, COPPER, "brushed")
		end
	end
	carrier("OuterCarrier", 2.5, 8, 18, 20.2, 19.2, 9, { 45, 135, 225, 315 }, 0.42)
	carrier("MiddleCarrier", 0.52, 5.5, 14.9, 15.8, 15.35, 7, { 30, 150, 270 }, 0.3)

	------------------------------------------------------------------ gear train
	local Z = { [0] = -4.6, [1] = -3.3, [2] = -2 }
	local S = { C = V(0, 0), A = V(-6.4952, 3.75), D = V(4.5963, 3.8567), G = V(-4.5805, -5.5551), E = V(5.5849, -3.3256), K = V(1.5054, -8.0606), H = V(-8.2694, -1.4755), I = V(-7.4097, 3.9568), J = V(-3.5994, 6.3509) }
	-- wheel: shaft, teeth, layer, spokes, colour, finish, which wheel drives it
	local W = {
		{ "C", 16, 0, 0, BRASS, "brushed" }, { "C", 30, 1, 5, GOLD, "brushed" },
		{ "A", 44, 0, 6, GOLD, "polished", 1 }, { "G", 32, 0, 5, COPPER, "brushed", 3 },
		{ "D", 18, 1, 0, BRASS, "brushed", 2 }, { "D", 32, 2, 5, GOLD, "polished" },
		{ "E", 26, 2, 4, COPPER, "brushed", 6 }, { "K", 24, 2, 5, GOLD, "brushed", 7 },
		{ "G", 20, 2, 4, GOLD, "polished" }, { "H", 24, 2, 5, BRASS, "brushed", 9 },
		{ "I", 20, 2, 4, GOLD, "polished", 10 }, { "J", 16, 2, 4, COPPER, "brushed", 11 },
	}
	local biggest, rate, pivots = {}, { C = 20 }, {}
	for _, w in W do biggest[w[1]] = math.max(biggest[w[1]] or 0, w[2]) end
	local function clockAngle(v) return math.atan2(v.X, v.Y) end
	-- Turns the driven wheel so its gap faces the driver's tooth.
	local function meshPhase(na, a0, nb, dir, internal)
		local pa = (dir - a0) * na / (2 * pi) % 1
		if internal then return dir - ((pa + 0.5) % 1) * 2 * pi / nb end
		return dir + pi - ((0.5 - pa) % 1) * 2 * pi / nb
	end
	for _, w in W do
		local s, teeth, z = w[1], w[2], Z[w[3]]
		local by = w[7] and W[w[7]]
		w.phase = 0
		if by then
			rate[s] = -rate[by[1]] * by[2] / teeth
			w.phase = meshPhase(by[2], by.phase, teeth, clockAngle(S[s] - S[by[1]]))
		end
		local p = pivots[s]
		if not p then
			local m
			m, p = moving("Arbor" .. s, biggest[s] >= 24 and large or small, C(S[s].X, S[s].Y, -3), "GearTrainSpeed", rate[s])
			pivots[s] = p
			local back = (s == "H" or s == "I" or s == "J") and -2.9 or -6.3
			local front = s == "A" and -3.9 or -1.2
			cyl(axles, C(S[s].X, S[s].Y, (back + front) / 2), 0.34, front - back, STEEL, "polished", p)
			if back < -5 then cyl(supports, C(S[s].X, S[s].Y, -6.1), 1, 0.5, GOLD, "polished") end
			if s == "A" then cyl(m, C(S.A.X, S.A.Y, -3.9), 0.5, 0.5, RUBY, "gem", p) end
		end
		gear(p.Parent, p, z, teeth, 0.25, 0.8, w[4], 0.3, w.phase, w[5], w[6]).Name = "Gear" .. teeth
		if w[4] > 0 then
			cyl(p.Parent, C(S[s].X, S[s].Y, z + 0.42), teeth * 0.025 + 0.1, 0.2, EMERALD, "enamel", p)
			if teeth >= 30 then
				for k = 1, w[4] do screw(p.Parent, p.CFrame * A(0, 0, -w.phase) * polar((k + 0.5) * 360 / w[4], teeth * 0.125 - 0.75, z + 3.36), 0.17, p) end
			end
		end
	end
	-- Pinions that carry the inner ring gear
	for k, d in { 34, 154, 274 } do
		local cf = C(polar(d, 10.5, -0.1).Position)
		local m, p = moving("RingPinion" .. k, small, cf, "InnerRingSpeed", 7.5 * 96 / 12)
		gear(m, p, -0.1, 12, 0.25, 0.9, 0, 0.25, meshPhase(96, pi / 96, 12, rad(d), true), COPPER, "brushed").Name = "Gear12"
		cyl(axles, cf * C(0, 0, -0.35), 0.28, 1.7, STEEL, "polished", p)
		cyl(m, cf * C(0, 0, 0.5), 0.36, 0.24, RUBY, "gem", p)
	end

	-- Skeleton bridge holding the front ends of the shafts
	local balanceAt, mw = V(-6.3, -5.2), V(4.924, -0.8682)
	local arms = { S.D, S.E, S.K, S.G, S.H, S.I, S.J, mw, balanceAt }
	for _, d in { 34, 154, 274 } do arms[#arms + 1] = polar(d, 10.5, 0).Position end
	for i, s in arms do
		local d, r = math.deg(clockAngle(s)), V(s.X, s.Y).Magnitude
		local l = 14.8 - r
		bevel(links, polar(d, r + l / 2, -1.08), V(1.15, l, 0.42), 0.1, i % 2 == 0 and GOLD or BRASS, "brushed")
		box(links, polar(d, r + l / 2 + 0.2, -0.86), V(0.45, math.max(l - 2.6, 0.5), 0.08), EMERALD)
		cyl(links, C(s.X, s.Y, -1.05), 0.85, 0.52, GOLD, "polished")
		if i <= 7 then
			cyl(links, C(s.X, s.Y, -0.78), 0.55, 0.12, BRONZE, "recess")
			cyl(links, C(s.X, s.Y, -0.72), 0.38, 0.24, RUBY, "gem")
		end
	end
	for _, s in { S.J, S.K } do -- struts to the centre bearing
		bevel(links, C(s / 2 + V(0, 0, -1.08)) * A(0, 0, -clockAngle(s)), V(1, s.Magnitude, 0.42), 0.1, BRASS, "brushed")
	end
	cyl(links, C(0, 0, -1.05), 1.3, 0.56, GOLD, "polished")

	-- Motion works: 12:36 then 10:40, so the hour hand really is geared twelve to one from the minute hand
	local dir = rad(100)
	local m1, p1 = moving("CannonPinion", small, C(0, 0, 0.8), "HandsSpeed", 6)
	gear(m1, p1, 0.8, 12, 5 / 24, 0.55, 0, 0.7, 0, BRASS, "brushed")
	cyl(m1, C(0, 0, -0.1), 0.95, 1.2, COPPER, "brushed", p1)
	local m2, p2 = moving("MinuteWheel", large, C(mw.X, mw.Y, 0.8), "HandsSpeed", -2)
	gear(m2, p2, 0.8, 36, 5 / 24, 0.5, 5, 0.3, meshPhase(12, 0, 36, dir), GOLD, "polished")
	gear(m2, p2, 1.42, 10, 0.2, 0.75, 0, 0.3, 0, COPPER, "brushed")
	cyl(axles, C(mw.X, mw.Y, 0.45), 0.3, 2.9, STEEL, "polished", p2)
	cyl(m2, C(mw.X, mw.Y, 1.85), 0.42, 0.24, RUBY, "gem", p2)
	local m3, p3 = moving("HourWheel", large, C(0, 0, 1.5), "HandsSpeed", 0.5)
	gear(m3, p3, 1.5, 40, 0.2, 0.5, 6, 0.85, meshPhase(10, 0, 40, dir + pi), COPPER, "brushed")
	cyl(m3, C(0, 0, 1.75), 1.35, 0.2, EMERALD, "enamel", p3)

	-- Balance wheel: swings back and forth
	local bm, bp = moving("BalanceWheel", small, C(balanceAt.X, balanceAt.Y, 0.9), "BalanceSpeed", 0)
	bp:SetAttribute("Swing", 75)
	gear(bm, bp, 0.9, 0, 2.7, 0.45, 3, 0.2, 0, GOLD, "polished")
	cyl(axles, bp.CFrame * C(0, 0, -0.75), 0.26, 2.5, STEEL, "polished", bp)
	cyl(bm, bp.CFrame * C(0, 0, 0.5), 0.36, 0.3, RUBY, "gem", bp)

	------------------------------------------------------------------ hands
	local function hand(name, z, rateDeg, length, width, tube, start)
		local m, p = moving(name, hands, C(0, 0, z) * A(0, 0, -rad(start)), "HandsSpeed", rateDeg, 5.5)
		local at0 = p.CFrame
		cyl(axles, at0 * C(0, 0, -2.9), tube, 5.8, tube > 0.5 and BRASS or GOLD, "polished", p)
		if name == "SecondHand" then
			bevel(m, at0 * C(0, 3.6, 0), V(0.28, 7.2, 0.24), 0.06, RUBY, "enamel", p)
			for i = 0, 15 do box(m, at0 * C(0, 8, 0) * polar(i * 22.5, 0.75, 0), V(0.36, 0.24, 0.24), RUBY, "enamel", p) end
			bevel(m, at0 * C(0, 9.9, 0), V(0.2, 2.4, 0.2), 0.05, RUBY, "enamel", p)
			bevel(m, at0 * C(0, -2.4, 0), V(0.75, 2.8, 0.34), 0.1, RUBY, "enamel", p)
			cyl(m, at0 * C(0, 0, 0.1), 0.75, 0.5, RUBY, "polished", p)
			cyl(m, at0 * C(0, 0, 0.4), 0.42, 0.24, GOLD, "polished", p)
		else
			local body = length - 1.2
			bevel(m, at0 * C(0, body / 2, 0), V(width, body, 0.34), 0.1, GOLD, "polished", p)
			bevel(m, at0 * C(0, body, 0) * A(0, 0, pi / 4), V(width, width, 0.34), 0.1, GOLD, "polished", p)
			box(m, at0 * C(0, body / 2 + 0.6, 0.15), V(width * 0.42, body - 2.6, 0.1), MINT, "enamel", p)
			cyl(m, at0, width * 0.95, 0.36, BRASS, "brushed", p)
		end
	end
	hand("HourHand", 2.85, 0.5, 7.6, 1.25, 0.8, 52)
	hand("MinuteHand", 3.4, 6, 11, 0.95, 0.6, 215)
	hand("SecondHand", 3.95, 20, 11, 0.3, 0.32, 168)

	-- Invisible colliders, so players bump into the big shapes and not two thousand small ones
	local function solid(name, p)
		p.Name, p.Transparency, p.Anchored, p.CastShadow, p.CanTouch, p.Parent = name, 1, true, false, false, supports
	end
	solid("PedestalCollider", rawCyl(24.5, 5.6, up * C(0, 0, top - 2.8)))
	solid("StrapCollider", raw(V(18, 50, 32), C(0, -1, -13)))
	solid("CaseCollider", rawCyl(22, 12, C(0, 0, -1)))

	local anchor = raw(V(1, 1, 1), C(0, top - 5.6, pz) * A(0, pi, 0))
	anchor.Name, anchor.Transparency, anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = "Root", 1, true, false, false, false
	anchor.Parent = machine
	machine.PrimaryPart = anchor
	for _, t in cache do t.part:Destroy() end
	machine:PivotTo(pivotCF)
	if scale then machine:ScaleTo(scale) end
	machine.Parent = parent
	return machine, count
end
