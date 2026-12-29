-- Pieces of the baseplate and rock tear loose, drift up, then speed up into the hole.
return function(S, T, D, Path)
	local V, C, RGB, R, step = S.V, S.C, S.RGB, S.R, S.step local list = {}
	for i = 1, 54 do
		local slab = i <= 30 local a = R(-1.3, 1.3) local d = R(24, 118) local s = if slab then R(1.8, 4.4) else R(.8, 2.4)
		list[i] = { m = S.mesh((if slab then "Slab" else "Rock") .. (i % 4 + 1), "CinematicEnvironment/FloatingDebris", if slab then RGB(99, 95, 98) else RGB(84, 78, 80)), p = V(math.sin(a) * d, -.6, -math.cos(a) * d), h = R(6, 26), s = s, t = R(12.6, 14.8), out = R(16, 17.7), r = V(R(-1, 1), R(-1, 1), R(-1, 1)) * R(.4, 1.4), sw = R(.5, 1.5), k = R(.7, 1) }
	end
	return function(t)
		for i, q in list do
			local a = t - q.t
			if a <= 0 or t >= T.Blackout or t > q.out + .3 then S.put(q.m) else
				local x = step(0, 1.5, a) local pull = S.clamp((a - .8) / (q.out + .3 - q.t - .8)) pull = pull ^ 3
				local lift = q.p + V(0, x * q.h + math.sin(t + i) * .6, 0) local v = (lift - Path.HOLE) * (1 - pull) v = CFrame.fromAxisAngle(V(-.2, .95, .24).Unit, pull * 2.6 * q.sw) * v
				S.put(q.m, C(Path.HOLE + v) * CFrame.Angles(q.r.X * a * x, q.r.Y * a, q.r.Z * a * x), q.s * (1 - pull * .7) * S.clamp(a * 5), q.s * q.k * (1 - pull * .7) * S.clamp(a * 5), q.s * (1 - pull * .7) * S.clamp(a * 5))
				if a < 1.2 then S.card("smoke", V(q.p.X, 1.4 + a * 3, q.p.Z), 9 + a * 12, RGB(158, 124, 104), .5 + a * .42, i * 40) end
			end
		end
		if t > 12.8 and t < T.Blackout then local on = step(12.8, 14, t) for i = 1, 130 do local x = (t * (.28 + i % 5 * .07) + i * .618) % 1 local a = i * 2.4 local p0 = V(math.sin(a) * (14 + i % 9 * 9), .4, -20 - (i * 37 % 80)) local v = CFrame.fromAxisAngle(V(0, 0, 1), x * x * 1.2) * ((p0 - Path.HOLE) * (1 - x * x)) S.bar(C(Path.HOLE + v) * CFrame.Angles(i, t * 3 + i, 0), V(.5, .5, .5) * (1.3 - x), RGB(130, 108, 100):Lerp(RGB(255, 140, 50), x), 1 - on * S.clamp(6 - x * 6)) end end
		-- the only things left moving in the blackout
		if t >= T.Blackout and t < T.Cosmos then for i = 1, 7 do local x = ((t - 18) * .5 + i * .37) % 1 S.bar(CFrame.lookAlong(V(-9 + i * 3.1 + x * 2, 5 + i % 3 * 4 + x * 3, -16 - i * 3), V(1, .6, 0)), V(.07, .07, .9), RGB(255, 110, 24), .25 + .75 * math.abs(x * 2 - 1)) end end
	end
end
