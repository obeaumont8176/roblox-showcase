-- Blades shake loose, rise and ride a layered whirlwind.
return function(S, T)
	local V, C, RGB, step, mix, bump = S.V, S.C, S.RGB, S.step, S.mix, S.bump local COL = V(0, 0, -62) S.column = COL
	return function(t)
		if t < T.GoldWave + .3 or t > 11.4 then return end
		for i, b in S.blades do
			local go = T.Lift + b.d / 107 * .75 + b.k * .22
			if t > go - .5 then
				local sh = bump(go - .5, go - .05, go, go + .2, t) local rest = C(b.p + V(math.sin(t * 61 + b.ph), 0, math.cos(t * 57 + b.ph)) * .14 * sh) * b.rot local x = step(go, go + 1.45, t) b.cf = rest
				if x > 0 then
					local tight = 1 - .42 * step(T.Condense, 10.4, t) local rad = (5 + 19 * b.h ^ 1.3 + b.side * 4) * tight local a = b.ph + (t - go) * (5.2 * b.sp + (1 - b.h) * 2.2) + step(8.6, 10.4, t) * 4
					local o = V(math.cos(a), 0, math.sin(a)) local p = COL + o * rad + V(0, 2 + b.h * 74 + math.sin(t * 3 + b.ph) * 1.6, 0)
					local arc = b.p + V(0, math.sin(x * math.pi) * (12 + 18 * b.k), 0) local swing = CFrame.fromAxisAngle(V(0, 1, 0), (1 - x) * -1.6)
					b.cf = C(arc:Lerp(COL + swing * (p - COL), x)) * rest.Rotation:Lerp(S.aim(p, V(-o.Z, .3, o.X), o).Rotation, S.clamp(x * 1.6))
				end
			end
			local a = t - go if a > 0 and a < .9 and i % 5 == 0 then S.card("smoke", V(b.p.X, 1.4 + a * 5, b.p.Z), 5 + a * 11, RGB(182, 142, 100), .55 + a * .5, b.ph * 57) end
		end
		local v = bump(6.3, 7.9, 10.2, 10.95, t) if v <= 0 then return end
		local pulse = 1 + .16 * math.sin(t * 11)
		for i = 1, 18 do local h = i / 18 S.card("glow", COL + V(math.sin(t * 6 + i) * 1.6, h * 72, math.cos(t * 6 + i) * 1.6), mix(42, 20, h) * v * pulse, RGB(255, 136, 24), 1 - v * mix(.40, .2, h)) end
		S.card("glow", COL + V(0, 5, 4), 84 * v, RGB(255, 186, 88), 1 - .68 * v) S.line(COL, COL + V(0, 76, 0), 1.1 * v * pulse, RGB(255, 186, 74), .35)
		for i = 1, 210 do local h = (i * .618 + t * (.45 + i % 5 * .12)) % 1 local a = i * 2.39 + t * (8.5 - h * 3) local r = (5 + 23 * h) * (1.12 - .3 * v) S.bar(CFrame.lookAlong(COL + V(math.cos(a) * r, h * 80, math.sin(a) * r), V(-math.sin(a), .35, math.cos(a))), V(.12, .12, 2.4 + i % 4), RGB(255, 190, 74), 1 - v * .8) end
		for i = 1, 24 do local a = i * 2.1 + t * 1.9 local r = 11 + i % 5 * 5 S.card("smoke", COL + V(math.cos(a) * r, 2 + i % 3, math.sin(a) * r), 19, RGB(200, 142, 82), 1 - v * .4, i * 50 + t * 60) end
		for i = 1, 7 do local a = i / 7 * 6.28 + t * .35 S.line(COL + V(0, 60, -6), COL + V(math.cos(a) * 95, 34 + i % 3 * 26, math.sin(a) * 95 - 30), 1.6, RGB(255, 170, 70), 1 - v * .07) end -- soft rays
	end
end
