-- A spiral galaxy, stars, constellations, neon blocks and a horizon ring, all mirrored under a dark see-through floor so it looks polished.
return function(S, T)
	local V, C, RGB, R, clamp = S.V, S.C, S.RGB, S.R, S.clamp local at = "CinematicEnvironment/CosmicEnvironment/" local NEON, BALL = Enum.Material.Neon, Enum.PartType.Ball
	local stars = {} for i = 1, 420 do local p = S.part(at .. "Stars", V(1, 1, 1) * R(1.2, 4) * (R(0, 1) ^ 3 + .4), RGB(210, 222, 255):Lerp(RGB(255, 220, 190), R(0, 1) ^ 3), NEON, BALL) stars[i] = { p, C(R(-900, 900), R(6, 640), -930), R(0, 6) } end
	local gal, clouds = {}, {}
	local BLUE, PINK, VIO = RGB(80, 130, 255), RGB(255, 96, 214), RGB(150, 104, 255)
	for i = 1, 1500 do
		local f = R(0, 1) ^ .72 local arm = i % 3 local a = arm * math.pi * 2 / 3 + f * 4 + R(-1, 1) * R(0, 1) * (.75 - f * .25)
		local col = (if arm == 0 then BLUE elseif arm == 1 then PINK else VIO):Lerp(RGB(255, 255, 255), clamp(1.1 - f * 2.2) + R(0, .5))
		gal[i] = { f * 410, a, R(-1, 1) * 22 * (1.15 - f), S.part(at .. "Galaxy", V(1, 1, 1) * R(1.8, 5.2) * (1.2 - f * .4), col, NEON, BALL), if i % 3 == 0 then S.part(at .. "Reflection", V(1, 1, 1) * R(1.8, 4.4), col, NEON, BALL) else false }
	end
	for i = 1, 72 do local f = (i / 72) ^ .85 local arm = i % 3 clouds[i] = { f * 385, arm * math.pi * 2 / 3 + f * 4 + R(-.2, .2), if arm == 0 then RGB(36, 84, 255) elseif arm == 1 then RGB(255, 46, 186) else RGB(132, 50, 255), S.mix(215, 170, f) * R(.8, 1.25) } end
	local shapes = { { V(-520, 380, -900), V(-440, 440, -900), V(-350, 410, -900), V(-300, 330, -900), V(-390, 290, -900), V(-480, 310, -900), V(-520, 380, -900) }, { V(330, 420, -900), V(410, 470, -900), V(500, 430, -900), V(560, 500, -900), V(640, 450, -900) }, { V(420, 210, -900), V(500, 260, -900), V(590, 220, -900), V(540, 150, -900), V(420, 210, -900) } }
	local blocks = {}
	for i = 1, 14 do
		local side = if i % 2 == 0 then 1 else -1 local d = R(0, 1) local pink = i % 4 < 2 local size = V(R(2, 5), R(1.2, 3), R(2, 5)) * (1 + d) local col = if pink then RGB(150, 22, 128) else RGB(16, 84, 170)
		blocks[i] = { V(side * R(26, 74) * (1 + d * .7), R(5, 30) * (1 + d * .6), -26 - d * 95), S.part(at .. "NeonBlocks", size, col, NEON), S.part(at .. "Reflection", size, col, NEON), R(-.4, .4), R(0, 6), R(-.3, .3) }
	end
	local GC = V(-14, 262, -640) S.galaxy = GC
	return function(t)
		local seen = if t < T.Blackout then S.step(11.9, 13, t) elseif t >= T.Cosmos and t < T.SnapBack then 1 else 0
		for _, s in stars do if seen > 0 then s[1].Transparency = 1 - seen * (.72 + .28 * math.sin(t * 3 + s[3])) S.move(s[1], s[2]) else S.move(s[1], S.FAR) end end
		if t < T.Cosmos or t >= T.SnapBack then
			for _, s in gal do S.move(s[4], S.FAR) if s[5] then S.move(s[5], S.FAR) end end for _, b in blocks do S.move(b[2], S.FAR) S.move(b[3], S.FAR) end return
		end
		local a = t - T.Cosmos local open = S.out(a / 2.2) local show = S.step(0, 1.2, a) local tilt = CFrame.Angles(math.rad(60), 0, math.rad(-16)) local spin = 1.4 * (1 - open) + a * .06
		local function where(r, an, y) return GC + tilt * V(math.cos(an + spin) * r * open, y * open, math.sin(an + spin) * r * open) end
		for _, s in gal do local p = where(s[1], s[2], s[3]) s[4].Transparency = 1 - show S.move(s[4], C(p)) if s[5] then s[5].Transparency = 1 - show * .8 S.move(s[5], C(p.X, -p.Y, p.Z)) end end
		for i, c in clouds do local p = where(c[1], c[2], 0) local z = c[4] * (.3 + .7 * open) S.card("glow", p, z * 1.5, c[3], 1 - .36 * show) if i % 2 == 0 then S.card("smoke", p + V(0, 0, 4), z * 1.35, c[3]:Lerp(RGB(255, 255, 255), .25), 1 - .26 * show, i * 47 + t * 2) S.card("glow", V(p.X, -p.Y, p.Z), z * 1.7, c[3], 1 - .4 * show) end end
		local burst = S.hit(t, T.Cosmos, 1.4) S.card("glow", GC + V(0, 0, 14), 430 * (1 + .9 * burst), RGB(255, 196, 244), 1 - .85 * show) S.card("glow", GC + V(0, 0, 18), 230, RGB(255, 250, 255), 1 - show) S.card("glow", V(GC.X, -GC.Y, GC.Z), 430, RGB(255, 170, 235), 1 - .6 * show)
		for k, s in shapes do local d = S.step(.7 + k * .3, 1.6 + k * .3, a) for i = 1, #s - 1 do local g = clamp(d * (#s - 1) - i + 1) if g > 0 then S.line(s[i], s[i]:Lerp(s[i + 1], g), 1.5, RGB(150, 190, 255), .5) S.card("glow", s[i], 34, RGB(180, 210, 255), .2) end end end
		local r = math.max(S.out(a / 1.8) * 520, 1) for i = 0, 59 do local u, w = i / 60 * 2 * math.pi, (i + 1) / 60 * 2 * math.pi S.line(V(math.cos(u) * r, 1.6, math.sin(u) * r - 120), V(math.cos(w) * r, 1.6, math.sin(w) * r - 120), 1.5, RGB(150, 60, 190):Lerp(RGB(40, 90, 200), math.abs(i / 30 - 1)), 1 - show) end -- the glowing horizon ring
		for i = -9, 9 do S.card("glow", V(i * 62, 1, -560), 150 - math.abs(i) * 5, if i % 2 == 0 then RGB(255, 90, 206) else RGB(84, 110, 255), 1 - .34 * show) end
		for _, b in blocks do local g = S.step(.3, 1.5, a) local cf = C(b[1] + V(0, math.sin(t * .9 + b[5]) * 1.1 - (1 - g) * 14, 0)) * CFrame.Angles(b[4] + t * .05, b[5] + t * .12, b[6]) for _, p in { b[2], b[3] } do p.Transparency = 1 - g * (if p == b[2] then 1 else .7) end S.move(b[2], cf) S.move(b[3], S.flip(cf)) end
		for i = 1, 5 do local x = (a * .55 + i * .23) % 1 local p = V(-420 + i * 190 + x * 260, 430 - i * 22 - x * 120, -880) S.line(p, p - V(70, -32, 0) * math.sin(x * math.pi), 1.2, RGB(200, 224, 255), 1 - .8 * math.sin(x * math.pi) * show) end -- blue streaks
		for i = 1, 70 do local x = (t * .12 + i * .618) % 1 S.bar(C(math.sin(i * 7.1) * 26, x * 14, -math.abs(math.cos(i * 3.3)) * 34 + 4) * CFrame.Angles(i, i, t), V(.07, .07, .07), if i % 2 == 0 then RGB(255, 170, 236) else RGB(150, 190, 255), 1 - show * clamp(1.1 - math.abs(x - .5) * 2.2)) end
	end
end
