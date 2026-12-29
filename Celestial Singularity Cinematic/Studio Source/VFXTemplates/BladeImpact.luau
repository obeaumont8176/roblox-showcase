-- Dust, energy rings, sparks and a flash wherever a blade lands.
return function(S, T)
	local V, RGB = S.V, S.RGB
	return function(t)
		if t < T.RainStart or t > T.RainEnd + 1 then return end
		for i, b in S.blades do
			local a = t - b.t
			if a > 0 and a < .75 then
				local p = V(b.p.X, .13, b.p.Z)
				if i % 2 == 0 then S.ring(p, V(0, 1, 0), .8 + S.out(a / .5) * 4.6, S.ICE, .15 + a * 1.1, true) end
				S.card("smoke", p + V(0, .8 + a * 2.4, 0), 3 + a * 9, RGB(140, 158, 206), .5 + a * .66, b.ph * 57)
				if a < .16 then S.card("glow", p + V(0, 1, 0), 9, RGB(170, 210, 255), .25 + a * 4) end
				if a < .4 then for k = 1, 3 do local an = b.ph + k * 2.1 S.bar(CFrame.lookAlong(p + V(math.cos(an) * a * 13, .3 + a * 14 - a * a * 34, math.sin(an) * a * 13), V(math.cos(an), 1 - a * 5, math.sin(an))), V(.06, .06, .7), RGB(190, 226, 255), a * 2.4) end end
			end
		end
	end
end
