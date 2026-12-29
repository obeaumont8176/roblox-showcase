-- The same dragon and the same blades, made tiny: it swoops in and settles over the noob's shoulder.
return function(S, T, D, Path)
	local V, C, RGB, step, bump = S.V, S.C, S.RGB, S.step, S.bump local P = Path.mini local was = false
	return function(t)
		if t < T.MiniArrives or t >= T.SnapBack then if was then D.hide() was = false end return end
		was = true
		local k = step(T.MiniArrives, T.MiniLands, t) local from = V(9, 13, -9) local shoulder = S.base
		local off = CFrame.new((V(0, 0, 0)):Lerp(shoulder:VectorToObjectSpace(from), 1 - k) + V(math.sin(k * math.pi) * -2.4, math.sin(k * math.pi) * 1.2, 0)) * CFrame.Angles(0, (1 - k) * 3.4, (1 - k) * .6)
		local move = shoulder * off
		local path = { length = P.length, at = function(s) local p, d, u = P.at(math.clamp(s, 0, P.length)) return move * p, move:VectorToWorldSpace(d), move:VectorToWorldSpace(u) end }
		local adjust = bump(23.2, 23.32, 23.5, 23.7, t) local gap = P.length * .97 / D.seg
		D.pose(path, P.length * .985, gap, .035 + .1 * (1 - k), t, { scale = .062, size = .60, open = S.mix(1, .82, k) + .18 * adjust, flap = if k < 1 then math.sin(t * 24) * .8 else .85 + math.sin(t * 2.6) * .10 + adjust * .4 * math.sin(t * 22), flap2 = if k < 1 then math.sin(t * 24 - .8) else -.2 + adjust * math.sin(t * 22 - .8) * .5 })
		D.draw(t, 1, { gap = gap, head = 1.75, jaw = .12 + .45 * bump(23.3, 23.4, 23.55, 23.7, t), eyes = .6 + .4 * math.sin(t * 5), light = .22, range = 6, nod = .1 + math.sin(t * 2.6) * .06, yaw = -.35 * step(22.9, 23.2, t) + .12 * math.sin(t * 1.9) })
		for i, b in S.blades do b.gold = 1 b.cf, b.now, b.l = D.slot(i) end
		local at = D.frames[8].Position S.card("glow", at, 3.2 + 7 * (1 - k), RGB(255, 176, 66), .62)
		for i = 1, 26 do local x = (t * .8 + i * .618) % 1 S.bar(C(at + V(math.cos(i * 2.4) * (.4 + x), x * 1.7 - .5, math.sin(i * 2.4) * (.4 + x))), V(.035, .035, .035), S.GOLD, x) end
		if k < 1 then for i = 1, 18 do local w = step(T.MiniArrives, T.MiniLands, t - i * .016) S.card("glow", (shoulder * V(-1.5, 2, 0)):Lerp(from + V(0, 2, 0), 1 - w), 1.7 * (1 - i / 19), RGB(255, 170, 60), .3 + i / 27) end end
		local a = t - T.MiniLands if a > 0 and a < .7 then S.ring(shoulder * V(-1.5, 1.1, 0), V(0, 1, 0), .4 + S.out(a / .7) * 2.4, RGB(255, 214, 140), a / .7, true) end
	end
end
