-- White mist round the noob's feet, storm clouds, and wind-blown dust.
return function(S, T)
	local V, RGB = S.V, S.RGB
	return function(t)
		local a = t - (T.SwordDraw - .12)
		if a > 0 and a < 1.7 then for i = 1, 24 do local an = i * 2.4 local r = 1 + S.out(a / 1.3) * (4 + i % 6 * 1.7) S.card("smoke", V(math.cos(an) * r, .6 + a * (.8 + i % 3 * .5), math.sin(an) * r), 3.5 + a * 6, RGB(236, 244, 255), .35 + a * .4, i * 47 + a * 40) end end
		local storm = S.bump(T.Nightfall, 2.9, 11.6, 12.6, t)
		if storm > 0 then
			local gold = S.step(5.2, 7, t) local flash = if math.noise(math.floor(t * 14) * .77, 3) > .3 then .3 else 0
			for i = 1, 30 do local an = -1.45 + (i * .618 % 1) * 2.9 + t * .012 local d = 330 + i % 5 * 46 S.card("smoke", V(math.sin(an) * d, 88 + i % 4 * 46, -math.cos(an) * d), 250 + i % 3 * 70, RGB(58, 78, 138):Lerp(RGB(128, 84, 60), gold * .7):Lerp(RGB(170, 200, 255), flash), 1 - storm * .62, i * 71 + t * 3) end
			for i = 1, 16 do local x = (t * .09 + i * .618) % 1 S.card("smoke", V(-90 + x * 180, 2.5 + i % 3, -14 - i * 6), 34, RGB(120, 146, 214):Lerp(RGB(214, 150, 84), gold), 1 - storm * .26 * math.sin(x * math.pi), i * 50) end
			for i = 1, 60 do local x = (t * (.35 + i % 4 * .1) + i * .618) % 1 local p = V(-60 + x * 120, 2 + (i * 7 % 26), 6 - i % 11 * 8) S.bar(CFrame.lookAlong(p, V(1, .08 * math.sin(i), .1)), V(.04, .04, 1.5), RGB(150, 190, 255):Lerp(RGB(255, 190, 90), gold), 1 - .5 * storm * math.sin(x * math.pi)) end
		end
	end
end
