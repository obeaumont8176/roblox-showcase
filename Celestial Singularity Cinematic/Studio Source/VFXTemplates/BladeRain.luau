-- Waves of blades fall into rings round the noob. Also owns the pool of summoned blades every later module steers.
return function(S, T)
	local V, C, R = S.V, S.C, S.R local N = S.slotCount local at = "Weapons/SummonedBlades"
	local places = {}
	for w, r in { 12, 17, 23, 30, 38, 47, 57, 68, 80, 93, 107 } do
		local n = math.floor(r * 2 * math.pi / (3.3 + r * .05))
		for k = 1, n do
			local a = (k + w % 2 * .5) / n * 2 * math.pi + R(-.03, .03) local x, z = math.sin(a) * r, -math.cos(a) * r
			if not (z > 14 or (z > 1 and math.abs(x) < 9 + z * .5)) then places[#places + 1] = { x = x, z = z, r = r, w = w, a = a } end
		end
	end
	S.rng:Shuffle(places) local blades = {}
	for i = 1, N do
		local q = places[(i - 1) % #places + 1] if i > #places then q = { x = q.x * 1.07 + R(-2, 2), z = q.z * 1.07, r = q.r * 1.07, w = q.w, a = q.a } end
		local len = S.mix(4.6, 7.4, R(0, 1) ^ 1.5) * (1 + q.r / 230)
		local b = { p = V(q.x, len * .33, q.z), d = q.r, len = len, s = len / 5, ph = R(0, 6.28), k = R(0, 1), h = R(0, 1), sp = R(.8, 1.3), side = R(-1, 1), drop = R(70, 130), t = S.mix(T.RainStart + .3, T.RainEnd - .25, (q.w - 1) / 10 * .82 + R(0, .18)) }
		b.rot = CFrame.Angles(0, -q.a + R(-.5, .5), 0) * CFrame.Angles(R(.04, .2), 0, R(-.12, .12)) -- each ring leans the same way, like petals
		b.steel, b.edge = S.mesh("BladeSteel", at, S.STEEL), S.mesh("BladeEdge", at, S.EDGEICE, Enum.Material.Neon) b.steel.p.Reflectance = .04 b.g = -1 blades[i] = b
	end
	S.blades = blades
	return function(t)
		for _, b in blades do
			b.cf, b.l, b.now, b.gold = nil, 1, b.s, 0
			if t >= b.t - .5 and t < T.Blackout then
				local x = S.clamp((t - b.t + .5) / .5) local up = b.rot.UpVector
				b.cf = C(b.p + up * (1 - x * x) * b.drop) * CFrame.Angles(0, (1 - x) * 3 * b.side, 0) * b.rot
				if x < 1 then S.line(b.cf.Position + up * b.len * .5, b.cf.Position + up * (b.len * .5 + 3 + 22 * x), .05 + .05 * b.s, S.ICE, .4) end
			end
		end
	end
end
