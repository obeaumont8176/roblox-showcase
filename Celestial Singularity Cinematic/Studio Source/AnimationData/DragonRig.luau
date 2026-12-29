-- The dragon: 56 armoured rings, head, jaw, horns, four limbs, wings, and a place for every summoned blade.
return function(S, Path)
	local V, C, RGB, mix, step, clamp = S.V, S.C, S.RGB, S.mix, S.step, S.clamp
	local SEG, GAP = 55, 3.4 local at = "Characters/GoldenDragon/" local GOLD, DARK = RGB(214, 154, 50), RGB(156, 98, 26)
	local seg, core = {}, {}
	for i = 0, SEG do seg[i] = S.mesh("DragonSegment", at .. "Body", if i % 2 == 0 then GOLD else RGB(186, 124, 34)) core[i] = S.mesh("DragonCore", at .. "MoltenCore", RGB(255, 96, 10), Enum.Material.Neon) end
	local head, jaw, hornL, hornR = S.mesh("DragonHead", at .. "Head", GOLD), S.mesh("DragonJaw", at .. "Head", DARK), S.mesh("DragonHornL", at .. "Head", RGB(255, 222, 160)), S.mesh("DragonHornR", at .. "Head", RGB(255, 222, 160))
	local eyes = {} for k = 1, 2 do eyes[k] = S.part(at .. "Head", V(1, 1, 1), RGB(255, 255, 255), Enum.Material.Neon, Enum.PartType.Ball) end
	local limbs, bones = {}, {}
	for _, g in { { 15, .9 }, { 34, 1 } } do for _, m in { -1, 1 } do limbs[#limbs + 1] = { g[1], g[2], m, S.mesh("DragonLimbUpper", at .. "Limbs", GOLD), S.mesh("DragonLimbLower", at .. "Limbs", DARK), S.mesh("DragonClaw", at .. "Limbs", RGB(255, 214, 140)) } end end
	for k = 1, 4 do bones[k] = S.mesh("DragonWingBone", at .. "Wings", GOLD) end
	local lamps = {} for k = 1, 4 do lamps[k] = S.light(60, RGB(255, 178, 84), at .. "Lights") end
	local function rad(i) return if i < 13 then mix(1.75, 3.3, step(0, 13, i)) elseif i < 30 then 3.3 else mix(3.3, .32, ((i - 30) / 25) ^ 1.25) end

	-- places for blades, measured from the ring they belong to
	local slots = {}
	local function fixed(i, pos, dir, face, len) slots[#slots + 1] = { i = i, p = pos, r = S.aim(V(0, 0, 0), dir, face), len = len } end
	for i = 2, 53 do
		local n = if i < 40 then 6 else 4
		for k = 1, n do local a = math.pi / 2 + (k + (i % 2) * .5) / n * 2 * math.pi local o = V(math.cos(a), math.sin(a), 0) local r = rad(i) fixed(i, o * r * 1.1 + V(0, 0, 1.2), V(0, 0, 1) + o * .30, o, 2.4 + r * 1.35) end
	end
	for k = 1, 22 do local a = (k - 1) / 21 * math.pi * 1.5 - math.pi * .25 local o = V(math.cos(a), math.sin(a), 0) fixed(1 + k % 3, o * 2.3 + V(0, 0, 1.8), V(0, 0, 1) + o * (.62 + k % 2 * .25), o, 7.2 - k % 3) end -- mane
	for k = 1, 9 do local x = (k - 5) / 4 fixed(SEG, V(x * .5, 0, 3.2), V(x * .85, math.abs(x) * .12, 1), V(0, 1, 0), 9.5 - math.abs(x) * 3) end -- tail fan
	local J = { V(0, 0, 0), V(11, 0, -5.5), V(25, 0, -3.5) }
	local function bone(f) return if f < .44 then J[1]:Lerp(J[2], f / .44) else J[2]:Lerp(J[3], (f - .44) / .56) end
	for _, m in { -1, 1 } do
		for layer = 1, 2 do local n = if layer == 1 then 23 else 17 for j = 0, n do
			local f = j / n local o = bone(math.min(f / .74, 1)) local th = mix(-.08, 1.42, f ^ 1.35) local len = if layer == 1 then mix(9, 19, math.sin(math.min(f * 1.9, 1.75))) else mix(5.5, 9, f)
			slots[#slots + 1] = { m = m, a = o, b = o + V(math.sin(th), 0, math.cos(th)) * len, len = len, y = if layer == 1 then -.3 - j % 2 * .16 else .35 }
		end end
		for j = 0, 9 do local o, q = bone(j / 10), bone(math.min(j / 10 + .1, 1)) slots[#slots + 1] = { m = m, a = o, b = o + (q - o).Unit * 5, len = 5, y = .9 } end
	end
	S.slotCount = #slots

	local F, live = {}, {}
	local D = { slots = slots, frames = F, live = live, gap = GAP, seg = SEG }
	function D.pose(path, sHead, gap, amp, t, wing)
		D.scale, D.wing = wing.scale, wing
		for i = 0, SEG do
			local s = sHead - i * gap live[i] = if s <= path.length then 1 else 0
			if live[i] == 1 then
				local p, d, up = path.at(math.max(s, 0)) local x = d:Cross(up).Unit local y = x:Cross(d)
				local k = amp * math.min(i / 9, 1) * (if wing.swallow then clamp((path.length - s) / 30) else 1) local w = i * .34 - t * 4.2
				if wing.swallow and s > path.length - 26 then live[i] = clamp((path.length - s) / 26) ^ .8 end
				F[i] = CFrame.lookAlong(p + (x * math.sin(w) + y * .55 * math.cos(w * .8)) * k, d - x * math.cos(w) * k * .034 * GAP / gap, y)
			end
		end
	end
	local function W(m, p, y) -- wing plane, folded and flapped, in the shoulder ring's own space
		local w = D.wing local open = mix(.16, 1, w.open) local a1 = .10 + w.flap * .52 local a2 = a1 + w.flap2 * .42 - .10
		local u, h = p.X * open, 11 * open local x, z = u * math.cos(a1), u * math.sin(a1)
		if u > h then x, z = h * math.cos(a1) + (u - h) * math.cos(a2), h * math.sin(a1) + (u - h) * math.sin(a2) end
		local size = w.size or 1
		return V(m * (1.9 + x * size), 1.4 + z * size + (y or 0) * size, (p.Z + (1 - open) * p.X * .85) * size)
	end
	function D.slot(k) -- where blade k belongs right now; nil once swallowed
		local q, sc = slots[k], D.scale
		if q.m then
			local g = live[11] if not F[11] or g <= 0 then return nil end
			local a, b = W(q.m, q.a, q.y), W(q.m, q.b, q.y) local up = (W(q.m, q.a + V(1, 0, 0)) - W(q.m, q.a)):Cross(V(0, 0, 1))
			return F[11] * S.aim((a + b) / 2 * sc, b - a, up), q.len / 5 * sc * (D.wing.size or 1) * math.max(g, .05), 1 + (1 - g) * 2
		end
		local g = live[q.i] if not F[q.i] or g <= 0 then return nil end
		return F[q.i] * C(q.p * sc * V(g, g, 1)) * q.r, q.len / 5 * sc * math.max(g, .05), 1 + (1 - g) * 2
	end
	function D.hide()
		for i = 0, SEG do S.put(seg[i]) S.put(core[i]) end for _, m in { head, jaw, hornL, hornR } do S.put(m) end for _, e in eyes do S.move(e, S.FAR) end
		for _, l in limbs do S.put(l[4]) S.put(l[5]) S.put(l[6]) end for _, b in bones do S.put(b) end for _, l in lamps do l.l.Brightness = 0 end
	end
	function D.draw(t, solid, o) -- solid 0..1 builds the armour from the chest outwards
		local sc = D.scale
		for i = 0, SEG do
			local k = clamp(solid * 2.4 - math.abs(i - 12) / 34) * (if F[i] then live[i] else 0)
			if k > .01 then
				local r, z = rad(i) * sc * k, o.gap * .61 S.put(seg[i], F[i], r, r, z) S.put(core[i], F[i], r, r, z * .95) core[i].p.Color = RGB(140, 40, 0):Lerp(RGB(214, 112, 12), .5 + .5 * math.sin(t * 6 - i * .42))
			else S.put(seg[i]) S.put(core[i]) end
		end
		local k = clamp(solid * 2.4 - .5) * (live[0] or 0)
		if k > .01 then
			local h = 1.9 * sc * o.head * k local f = F[0] * CFrame.Angles(o.nod or 0, o.yaw or 0, 0) * C(0, .2 * h, -1.4 * h)
			S.put(head, f, h) S.put(hornL, f, h) S.put(hornR, f, h) S.put(jaw, f * C(0, -.42 * h, .9 * h) * CFrame.Angles(-o.jaw, 0, 0) * C(0, 0, -.9 * h), h)
			for e = 1, 2 do local m = e * 2 - 3 eyes[e].Size = V(.62, .5, .9) * h * (.35 + .65 * o.eyes) eyes[e].Color = RGB(200, 232, 236) S.move(eyes[e], f * C(m * 1.22 * h, .98 * h, -.55 * h)) end
			D.mouth, D.headFrame, D.headScale = f * V(0, -.5 * h, -4.6 * h), f, h
		else for _, m in { head, jaw, hornL, hornR } do S.put(m) end for _, e in eyes do S.move(e, S.FAR) end end
		for _, l in limbs do
			local i, s, m = l[1], l[2] * sc, l[3] local g = clamp(solid * 2.4 - math.abs(i - 12) / 34) * (if F[i] then live[i] else 0)
			if g > .3 then
				local w = math.sin(t * 4 + i) * .18 local f = F[i] * C(m * rad(i) * .85 * sc, -rad(i) * .35 * sc, 0) * CFrame.Angles(-.45 + w, 0, m * .75) s *= 1.55 * g
				local k2 = f * C(0, -2.75 * s, 0) * CFrame.Angles(1.15 - w, 0, -m * .35)
				S.put(l[4], f, s) S.put(l[5], k2, s) S.put(l[6], k2 * C(0, -2.5 * s, 0) * CFrame.Angles(.35, 0, 0), s * .95)
			else S.put(l[4]) S.put(l[5]) S.put(l[6]) end
		end
		local n, g = 0, clamp(solid * 2.4 - .3) * (live[11] or 0)
		for _, m in { -1, 1 } do for b = 1, 2 do
			n += 1
			if g > .3 then
				local a, e = F[11] * (W(m, J[b], .4) * sc), F[11] * (W(m, J[b + 1], .4) * sc) local r = 1.5 * sc * (D.wing.size or 1)
				S.put(bones[n], CFrame.lookAlong(a, e - a, F[11].UpVector), r, r, (e - a).Magnitude / 10)
			else S.put(bones[n]) end
		end end
		for q, l in lamps do
			local i = ({ 2, 12, 26, 42 })[q] local on = F[i] ~= nil and live[i] > 0
			l.l.Brightness, l.l.Range = if on then o.light * solid else 0, o.range or 60
			if on then S.move(l.p, C(F[i].Position + V(0, 4, 17) * sc)) end
		end
	end
	D.hide()
	return D
end
