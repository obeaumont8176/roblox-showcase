-- The noob: a classic six-block rig, posed by formula from the master clock.
return function(S, T)
	local V, C, RGB, step, bump = S.V, S.C, S.RGB, S.step, S.bump
	local YEL, BLU, GRN = RGB(245, 205, 48), RGB(13, 105, 172), RGB(75, 151, 75) local at = "Characters/NoobCharacter"
	local b = { Torso = S.part(at, V(2, 2, 1), BLU), LeftArm = S.part(at, V(1, 2, 1), YEL), RightArm = S.part(at, V(1, 2, 1), YEL), LeftLeg = S.part(at, V(1, 2, 1), GRN), RightLeg = S.part(at, V(1, 2, 1), GRN), Head = S.part(at, V(2, 1, 1), YEL) }
	local m = Instance.new("SpecialMesh") m.MeshType, m.Scale, m.Parent = Enum.MeshType.Head, V(1.25, 1.25, 1.25), b.Head
	local face = Instance.new("Decal") face.Texture, face.Face, face.Parent = "rbxasset://textures/face.png", Enum.NormalId.Front, b.Head
	local twin = {} for k, p in b do p.Name, p.CastShadow = k, true local q = p:Clone() q.Parent = S.folder("CinematicEnvironment/Reflections") twin[k] = q end
	local body = Instance.new("Model") body.Name = "Noob" for _, p in b do p.Parent = body end body.Parent = S.folder(at)
	local hl = Instance.new("Highlight") hl.Adornee, hl.FillColor, hl.OutlineColor, hl.DepthMode, hl.Enabled, hl.Parent = body, RGB(0, 0, 0), RGB(210, 220, 255), Enum.HighlightDepthMode.AlwaysOnTop, false, S.folder(at)
	function S.flip(cf) local x, y, z, a, d, c, e, f, g, h, i, j = cf:GetComponents() return CFrame.new(x, -y, z, a, -d, c, -e, f, -g, h, -i, j) end
	return function(t, td)
		local day = t >= T.SnapBack
		local lift = if day then 0 else bump(T.SwordDraw + .02, 2.38, 4.6, 5.0, t) + bump(5.0, 5.3, 8.6, 9.5, t) * .95
		local brace = if day then 0 else bump(12.9, 14, 17.9, 18, t)
		local up = if day then 0 else bump(9.6, 10.6, 12.4, 13, t) * .8 + bump(19.3, 20.1, 21.4, 22, t)
		local turn = if day then 0 else step(22.0, 22.7, t) local gaze = if day then 0 else step(22.6, 23, t)
		local breathe = math.sin(td * 2.6) * .03
		local base = C(0, 3 - brace * .12, 0) * CFrame.Angles(0, turn * math.rad(157), 0) * CFrame.Angles(-brace * .2, math.sin(td * 1.3) * .02, 0) * C(0, breathe * .6, 0)
		local pose = { Torso = base, Head = base * C(0, 1, 0) * CFrame.Angles(up * .4 + lift * .18 + gaze * .06, gaze * .5 + math.sin(td * 1.1) * .05, gaze * .08) * C(0, .5, 0) }
		local function limb(sx, x, z) return base * C(sx * 1.5, .5, 0) * CFrame.Angles(x, 0, z) * C(0, -.5, 0) end
		local draw = if day then 0 else bump(1.86, 2.02, 2.04, 2.36, t) -- hand to the hip, then up
		pose.RightArm = limb(1, lift * 2.95 + brace * .5 + breathe - draw * .55, .05 - lift * .14 - draw * .35)
		pose.LeftArm = limb(-1, brace * 1.8 - breathe + gaze * .1, -.05 + brace * .35)
		local st = brace * .22 + (if day then 0 else bump(2.0, 2.3, 9.4, 10, t) * .16)
		pose.LeftLeg = base * C(-.5, -1, 0) * CFrame.Angles(st, 0, 0) * C(0, -1, 0) pose.RightLeg = base * C(.5, -1, 0) * CFrame.Angles(-st, 0, 0) * C(0, -1, 0)
		local black, mirror = t >= T.Blackout and t < T.Cosmos, t >= T.Cosmos and not day
		for k, p in b do S.move(p, pose[k]) twin[k].Transparency = if mirror then .2 else 1 S.move(twin[k], if mirror then S.flip(pose[k]) else S.FAR) end
		hl.Enabled = black hl.FillTransparency = 0 hl.OutlineTransparency = .35 + .45 * step(18.5, 19, t)
		S.noob, S.base, S.hand, S.lift = pose, base, pose.RightArm * C(0, -1, 0), lift
	end
end