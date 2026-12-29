-- The cyan energy sword: drawn at the master clock's SwordDraw and held until the blackout.
return function(S, T)
	local V, C, RGB, step, bump = S.V, S.C, S.RGB, S.step, S.bump local at = "Weapons/CyanSword" local CY = RGB(70, 214, 255)
	local parts = { S.mesh("HeroSteel", at, RGB(206, 222, 246)), S.mesh("HeroEdge", at, CY, Enum.Material.Neon), S.mesh("HeroCore", at, RGB(190, 246, 255), Enum.Material.Neon), S.mesh("HeroWrap", at, RGB(26, 32, 58)) }
	local lamp = S.light(24, CY, at)
	return function(t)
		if t < T.SwordDraw - .02 or t >= T.Blackout then for _, p in parts do S.put(p) end lamp.l.Brightness = 0 return end
		local grow = S.out((t - T.SwordDraw + .02) / .24) local gold = step(4.95, 5.2, t)
		local hold = S.hand * CFrame.Angles(math.rad(96) - S.lift * 1.32, 0, .1) * C(0, -1.72, 0)
		for _, p in parts do S.put(p, hold * C(0, 1.72 * (1 - grow), 0), .92, .92 * math.max(grow, .03), .92) end
		parts[2].p.Color, parts[3].p.Color = CY:Lerp(S.GOLD, gold), RGB(190, 246, 255):Lerp(RGB(255, 226, 150), gold)
		local mid = hold * V(0, -1 * grow, 0) S.tip = hold * V(0, -3.2 * grow, 0)
		lamp.l.Brightness, lamp.l.Color = 2.2 + 5 * S.hit(t, 2.18, .6), parts[2].p.Color S.move(lamp.p, C(mid))
		S.card("glow", mid, 7, parts[2].p.Color, .62)
		local f = S.hit(t, 2.18, .55) if f > 0 then S.card("glow", mid, 7 + 15 * f, RGB(196, 240, 255), 1 - f) end
		if t < 3.3 then
			for i = 1, 2 do local r = t - 2.2 - i * .13 if r > 0 and r < .8 then S.ring(V(0, .14, 0), V(0, 1, 0), 1.5 + S.out(r / .8) * (10 + i * 18), CY, r / .8) end end
			for i = 1, 30 do local a = i * 2.4 local x = ((t - 2) * 1.8 + i * .37) % 1 S.bar(C(math.cos(a) * 3 * (1 - x * .8), .4 + i % 7 * .8 + x * 3, math.sin(a) * 3 * (1 - x * .8)), V(.05, .55, .05), CY, x) end
			for i = 0, 9 do local w = t - i * .022 if w > 2.05 and w < 2.7 then local l = bump(2.02, 2.38, 9, 9.1, w) S.card("glow", S.base * V(1.6 + math.sin(l * 3) * 1.2, .2 + l * 6, -.6 - math.sin(l * 3.1) * 3.4), 2.6, CY, .55 + i * .045) end end
		end
		for b = 1, 2 do local r = Random.new(math.floor(t * 18) * 7 + b) if r:NextNumber() < .5 then local p = hold * V(r:NextNumber(-.3, .3), r:NextNumber(-3, 0), 0) for _ = 1, 4 do local q = p + V(r:NextNumber(-.6, .6), r:NextNumber(-.6, .6), r:NextNumber(-.4, .4)) S.line(p, q, .05, RGB(220, 246, 255), .1) p = q end end end
	end
end
