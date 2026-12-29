-- A wave rolls out from the noob and turns every blade from cyan to gold.
return function(S, T)
	local V, RGB = S.V, S.RGB
	return function(t)
		local r = (t - T.GoldWave) * 128 if r <= 0 or t >= T.Blackout then return end
		for i, b in S.blades do b.gold = S.clamp((r - b.d) / 16) if b.gold > 0 and b.gold < 1 and i % 2 == 0 and b.cf then S.card("glow", b.cf.Position, 9, RGB(255, 206, 110), .45) end end
		if t < 6.4 then for i = 0, 2 do S.ring(V(0, .16 + i * .06, 0), V(0, 1, 0), math.max(r - i * 6, .5), S.GOLD, S.clamp(.05 + i * .28 + (t - 5.7) * 1.4)) end end
		local f = S.hit(t, T.GoldWave - .05, .9) if f > 0 and S.tip then S.card("glow", S.tip, 8 + 34 * f, RGB(255, 214, 130), 1 - f) end
	end
end
