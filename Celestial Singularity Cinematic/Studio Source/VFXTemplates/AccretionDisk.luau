-- Eight torn bands, white-hot inside to deep red outside; the inner ones turn faster, as they would round a real hole.
return function(S, T, D, Path)
	local V, C, RGB = S.V, S.C, S.RGB local band = {} local N = V(-.22, .88, .42).Unit
	local col = { RGB(255, 240, 214), RGB(255, 206, 136), RGB(255, 168, 74), RGB(255, 136, 40), RGB(255, 104, 20), RGB(230, 72, 12), RGB(186, 44, 10), RGB(134, 24, 8) }
	for i = 1, 8 do band[i] = S.mesh("Disk" .. i, "VFX/BlackHole/AccretionDisk", col[i], Enum.Material.Neon, true) end
	local ax = N:Cross(V(0, 0, 1)).Unit local ay = N:Cross(ax)
	return function(t)
		local R = S.holeR or 0 if R <= .05 then for _, b in band do S.put(b) end return end
		for i, b in band do b.p.Transparency = ({ 0, 0, .04, .1, .2, .3, .42, .55 })[i] S.put(b, S.flatTo(Path.HOLE + N * R * .012 * (i % 3), N) * CFrame.Angles(0, t * 4.6 / (1 + i * .34) ^ 1.3, 0), R, R * 2.4, R) end
		for i = 1, 120 do local u = (i * .618) % 1 local r = R * S.mix(1.4, 3.7, u) local a = i * 2.4 + t * 6 * (R / r) ^ 1.3 S.bar(CFrame.lookAlong(Path.HOLE + (ax * math.cos(a) + ay * math.sin(a)) * r + N * math.sin(i * 7.7 + t) * R * .09, ay * math.cos(a) - ax * math.sin(a)), V(.02 * R, .02 * R, R * .16), RGB(255, 226, 170):Lerp(RGB(255, 90, 20), u), .1 + u * .5) end
	end
end
