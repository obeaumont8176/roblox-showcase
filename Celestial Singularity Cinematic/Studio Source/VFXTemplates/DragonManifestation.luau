-- The whirlwind folds itself into the dragon, which holds a pose, then flies round the disk and into the hole.
return function(S, T, D, Path)
	local V, RGB, step, bump, mix = S.V, S.RGB, S.step, S.bump, S.mix local P = Path.big local was = false
	return function(t)
		S.dragonOn = t > 8.9 and t < T.DragonGone + .3 if not S.dragonOn then if was then D.hide() was = false end return end
		was = true
		local x = S.clamp((t - T.DragonFlies) / (T.DragonGone - T.DragonFlies)) local travel = (P.length - P.head + D.seg * D.gap + 6) * (.42 * x * x * (3 - 2 * x) + .58 * x ^ 1.55)
		local fly = step(T.DragonFlies, 13, t) S.dragonSpeed = fly local beat = (t - 10.6) * 3.2 + math.max(t - 12.2, 0) * 2.6
		D.pose(P, P.head + math.sin(t * 1.6) * 1.2 * (1 - fly) + travel, D.gap, 1.5 + fly * .9, t, { scale = 1, swallow = true, open = step(10.3, 11.15, t), flap = math.sin(beat) * mix(.55, .9, fly) + .2 * (1 - fly), flap2 = math.sin(beat - .8) })
		D.draw(t, step(9.9, T.Manifest + .1, t), { gap = D.gap, head = 1.35, jaw = .16 + .62 * bump(10.95, 11.15, 11.75, 12.05, t) + .4 * bump(13.6, 13.8, 14.5, 14.9, t), eyes = step(10.7, 10.95, t), light = 1, nod = -.1 * bump(10.9, 11.1, 11.7, 12.1, t), yaw = math.sin(t * 1.3) * .1 * (1 - fly) })
		for i, b in S.blades do
			local k = step(T.Condense + .15 + b.k * .85, T.Condense + 1.05 + b.k * .85, t)
			if k > 0 then
				local cf, s, l = D.slot(i)
				if not cf then b.cf = nil elseif k >= 1 or not b.cf then b.cf, b.now, b.l = cf, s, l else b.cf, b.now = b.cf:Lerp(cf, k), mix(b.s, s, k) end
			end
		end
		local a = t - T.Manifest
		if a > 0 and a < 1.7 then
			local base = S.column for i = 0, 2 do S.ring(base + V(0, .4 + i * .5, 0), V(0, 1, 0), 2 + S.out(a / 1.5) * (190 - i * 45), RGB(255, 190, 96), S.clamp(a / 1.4 + i * .16)) end
			S.ring(base + V(0, 46, 0), V(0, .25, 1), 4 + S.out(a / 1.1) * 120, RGB(255, 206, 130), S.clamp(.25 + a / .9), true)
			local h = S.hit(t, T.Manifest, .9) S.card("glow", base + V(0, 46, 8), 40 + 120 * h, RGB(255, 206, 120), 1 - h)
			for i = 1, 170 do local an, el = i * 2.4, math.asin((i * .618 % 1) * 2 - 1) local dir = V(math.cos(an) * math.cos(el), math.sin(el), math.sin(an) * math.cos(el)) local r = S.out(a / 1.6) * (50 + i % 7 * 11) S.bar(CFrame.lookAlong(base + V(0, 44, 0) + dir * r - V(0, a * a * 9, 0), dir), V(.16, .16, 3.4 * (1 - a / 1.7) + .2), RGB(255, 196, 84), S.clamp(a / 1.6)) end
		end
		local storm = bump(10.6, 10.9, 11.9, 12.4, t)
		if storm > .05 then for b = 1, 5 do local r = Random.new(math.floor(t * 15 + b * .37) * 31 + b) if r:NextNumber() < .6 * storm then
			local p = S.column + V(r:NextNumber(-34, 34), r:NextNumber(20, 74), 6) local d = V(r:NextNumber(-1, 1), r:NextNumber(-.9, .5), r:NextNumber(-.2, .5)).Unit
			for k = 1, 7 do local q = p + d * 5.5 + V(r:NextNumber(-3, 3), r:NextNumber(-3, 3), r:NextNumber(-1, 1)) S.line(p, q, .3 - k * .03, RGB(255, 238, 200), .05) p = q end
		end end end
	end
end
