-- Six layers of the circle under the noob, each turning on its own, with small runes rising from it.
return function(S, T)
	local V, C, RGB = S.V, S.C, S.RGB local CY, VI = RGB(86, 214, 255), RGB(176, 96, 255) local at = "VFX/MagicGlyph"
	local L = {} for i = 1, 6 do L[i] = { S.mesh("Glyph" .. i, at, if i % 2 == 1 then CY else VI, Enum.Material.Neon, true), ({ .25, -.4, .6, -.7, 1, -.2 })[i], ({ .07, .1, .13, .16, .19, .3 })[i] } end
	local tiny = {} for i = 1, 6 do tiny[i] = S.mesh(({ "Glyph5", "Glyph3" })[i % 2 + 1], at .. "/Runes", if i % 2 == 0 then CY else VI, Enum.Material.Neon, true) end
	local lamp = S.light(20, RGB(120, 170, 255), at)
	return function(t)
		local on = t >= T.Glyph and t < T.SnapBack
		if not on then for _, l in L do S.put(l[1]) end for _, m in tiny do S.put(m) end lamp.l.Brightness = 0 return end
		local a = t - T.Glyph
		for i, l in L do local g = S.out((a - (i - 1) * .07) / .6) if g > 0 then l[1].p.Transparency = 1 - g * .96 S.put(l[1], C(0, l[3], 0) * CFrame.Angles(0, t * l[2] + (1 - g) * 3 * (if i % 2 == 0 then 1 else -1), 0), .62 * (.3 + .7 * g), 1, .62 * (.3 + .7 * g)) else S.put(l[1]) end end
		for i, m in tiny do local x = (t * .22 + i / 6) % 1 local an = i / 6 * 6.28 + t * .3 local p = V(math.cos(an) * 6.3, .4 + x * 4.6, math.sin(an) * 6.3) m.p.Transparency = 1 - math.sin(x * math.pi) * S.clamp(a * 2) * .9 S.put(m, S.flatTo(p, (S.eye - p)) * CFrame.Angles(0, t, 0), .085, 1, .085) end
		for i = 1, 60 do local x = (t * (.3 + i % 4 * .08) + i * .618) % 1 local an = i * 2.4 + t * .2 local r = 5.4 + i % 5 * .5 S.bar(C(math.cos(an) * r, x * 3.4, math.sin(an) * r), V(.035, .3 * (1 - x) + .04, .035), if i % 2 == 0 then CY else VI, 1 - S.clamp(a * 2) * (1 - x) * .9) end
		lamp.l.Brightness = 1.7 * S.clamp(a * 2) + 4 * S.hit(t, T.Glyph + .1, .7) S.move(lamp.p, C(0, 1.4, 3))
		local r = a / .9 if r < 1 then S.ring(V(0, .1, 0), V(0, 1, 0), 1 + S.out(r) * 13, CY, r) end
	end
end
