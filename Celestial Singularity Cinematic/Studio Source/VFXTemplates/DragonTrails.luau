-- Fire and embers streaming off the dragon in flight, and the flash as each part crosses into the hole.
return function(S, T, D, Path)
	local V, RGB = S.V, S.RGB
	return function(t)
		if not S.dragonOn or t < T.DragonFlies then return end
		local k, inside = S.dragonSpeed, 0
		for i = 0, D.seg do local f, g = D.frames[i], D.live[i] if f and g > 0 then
			if g < 1 then inside += 1 end
			for j = 1, 3 do local x = (t * 2.1 + i * .37 + j * .33) % 1 local o = f.RightVector * math.sin(i * 3 + j * 2) + f.UpVector * math.cos(i * 5 + j) S.bar(CFrame.lookAlong(f.Position + o * (3 + x * 6) - f.LookVector * x * 16, f.LookVector + o * .2), V(.18, .18, 2.8 * (1 - x) + .3), RGB(255, 210, 110):Lerp(RGB(255, 78, 10), x), 1 - k * (1 - x) * .85) end
			if i % 5 == 0 then S.card("glow", f.Position, 17, RGB(255, 112, 18), 1 - .2 * k) end
		end end
		local tail = D.frames[D.seg] if tail and D.live[D.seg] > 0 then for i = 1, 14 do S.card("glow", tail.Position - tail.LookVector * i * 3.4 + V(math.sin(t * 9 + i), math.cos(t * 7 + i), 0) * i * .2, 11 - i * .55, RGB(255, 150, 40):Lerp(RGB(200, 40, 6), i / 14), 1 - k * .42 * (1 - i / 15)) end end
		if inside > 0 then S.card("glow", Path.HOLE + V(0, 0, 24), 62 + 10 * math.sin(t * 40), RGB(255, 190, 90), .45) end
	end
end
