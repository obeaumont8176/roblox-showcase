-- The singularity: a black sphere, a bright ring, arcs that always face the camera (a picture of bent light, not real lensing) and moving filaments.
return function(S, T, D, Path)
	local V, C, RGB, step, mix = S.V, S.C, S.RGB, S.step, S.mix local H = Path.HOLE local at = "VFX/BlackHole/"
	local ball = S.part(at .. "EventHorizon", V(1, 1, 1), RGB(0, 0, 0), Enum.Material.Neon, Enum.PartType.Ball)
	local halo = {} for i = 1, 3 do halo[i] = S.mesh("Halo" .. i, at .. "BentLight", ({ RGB(255, 232, 200), RGB(255, 176, 92), RGB(255, 112, 30) })[i], Enum.Material.Neon, true) end
	local beams = {}
	for i = 1, 16 do
		local a, b = S.part(at .. "Filaments", V(.1, .1, .1), RGB(0, 0, 0)), S.part(at .. "Filaments", V(.1, .1, .1), RGB(0, 0, 0)) a.Transparency, b.Transparency = 1, 1
		local x, y, m = Instance.new("Attachment", a), Instance.new("Attachment", b), Instance.new("Beam")
		m.Attachment0, m.Attachment1, m.FaceCamera, m.LightEmission, m.LightInfluence, m.Segments, m.Brightness = x, y, true, 1, 0, 24, 2.4
		m.Color = ColorSequence.new(if i % 3 == 0 then RGB(255, 240, 220) else RGB(255, 150, 50)) m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.25, .15), NumberSequenceKeypoint.new(1, 1) }) m.Parent = a
		beams[i] = { a = a, b = b, m = m }
	end
	S.holeAt = H
	return function(t)
		local on = t > T.HoleOpens and t < T.Blackout
		local R = if on then step(T.HoleOpens, 13, t) * mix(17, 34, step(13, 17.4, t)) * (1 + .02 * math.sin(t * 9)) + 20 * S.clamp((t - T.Impact) / .45) ^ 2 else 0
		S.holeR = R for _, b in beams do b.m.Enabled = R > 1 end
		if R <= .05 then S.move(ball, S.FAR) for _, h in halo do S.put(h) end return end
		local f = (S.eye - H).Unit S.holeFace = f ball.Size = V(2, 2, 2) * R S.move(ball, C(H))
		S.card("glow", H - f * R * 1.3, R * 9, RGB(255, 96, 22), .5) S.card("glow", H - f * R * 1.1, R * 4.2, RGB(255, 206, 150), .2)
		for i = 0, 2 do S.ring(H + f * (.3 + .2 * i), f, R * (1.0 + i * .035), RGB(255, 236, 206):Lerp(RGB(255, 170, 90), i / 2), .05 + i * .22) end
		for i, h in halo do h.p.Transparency = .1 + i * .16 S.put(h, S.flatTo(H + f * .1 * i, f) * CFrame.Angles(0, t * (1.5 - i * .35), 0), R, 1, R) end
		local fx = f:Cross(V(0, 1, 0)).Unit local fy = fx:Cross(f)
		for i, b in beams do
			local a = i * 2.4 + t * (.5 + i % 4 * .22) local function on2(r, an) return H + (fx * math.cos(an) + fy * math.sin(an) * .8) * R * r end local p, q = on2(1.12, a), on2(2.1 + i % 5 * .42 + .2 * math.sin(t * 3 + i), a + .9 + .35 * math.sin(t * 2.1 + i * 2))
			S.move(b.a, CFrame.lookAlong(p, p - H) * CFrame.Angles(0, math.pi / 2, 0)) S.move(b.b, CFrame.lookAlong(q, fx * -math.sin(a) + fy * math.cos(a)) * CFrame.Angles(0, math.pi / 2, 0))
			b.m.CurveSize0, b.m.CurveSize1, b.m.Width0, b.m.Width1 = R * .8, R * 1.1, .16 * R * .12 + .25, .05
		end
		for i = 1, 54 do local x = (t * (.6 + i % 4 * .16) + i * .377) % 1 local a = i * 2.4 local far = R * mix(6, 1.3, x * x) local an = a + x * 1.3 S.line(H + (fx * math.cos(an) + fy * math.sin(an)) * far, H + (fx * math.cos(an - .12) + fy * math.sin(an - .12)) * (far + R * (.4 + x)), .06 + .1 * x, RGB(255, 226, 190), 1 - .6 * x) end
		local hit = S.hit(t, T.Impact, .45) if hit > 0 then S.card("glow", H + f * R * 1.4, 150 * hit + 60, RGB(255, 226, 180), 1 - hit * .95) S.ring(H + f * 5, f, R + (1 - hit) * 150, RGB(255, 220, 170), 1 - hit) end
	end
end
