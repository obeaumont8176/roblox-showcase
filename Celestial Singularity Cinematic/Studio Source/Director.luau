-- Central timeline controller. show(t) draws second t of the film; every module gets the same t from the same clock.
return function(root: Instance, tall: boolean?)
	local RS = game:GetService("ReplicatedStorage") local SP = game:GetService("StarterPlayer").StarterPlayerScripts
	local get = function(where, name) return require(where:WaitForChild(name)) end
	local T, V = get(RS.Configuration, "Timeline"), RS.VFXTemplates
	local S = get(V, "Kit").new(root, get(RS.CinematicAssets, "MeshLoader")(RS.CinematicAssets.MeshData))
	local Path = get(RS.AnimationData, "DragonPath") local D = get(RS.AnimationData, "DragonRig")(S, Path)
	local camera, shake, look, noob = get(SP, "CinematicCamera"), get(SP, "CameraShake"), get(SP, "PostProcessingController")(S, T), get(RS.AnimationData, "NoobPose")(S, T)
	local steps = {} -- order matters: blades fall, turn gold, spin, become the dragon
	for i, n in { "MistEffects", "SwordEffects", "BladeRain", "BladeImpact", "GoldenTransformation", "BladeVortex", "DragonManifestation", "BlackHole", "AccretionDisk", "DragonTrails", "FloatingDebris", "CosmicGalaxy", "MagicGlyph", "MiniatureDragon" } do steps[i] = get(V, n)(S, T, D, Path) end
	local function show(t: number, stretch: number?)
		t = math.clamp(t, 0, T.Length) S.begin()
		local td = if t >= T.SnapBack then t - T.Length else t -- the last second counts down to zero, so the end meets the start
		local p, at, fov = camera(t, T) local off, roll, kick = Vector3.zero, 0, 0 if t < T.SnapBack then off, roll, kick = shake(t, S) end
		if tall then fov = math.min(fov * 1.34, 100) end
		S.eye = p + off local cam = workspace.CurrentCamera cam.CFrame = CFrame.lookAt(S.eye, at) * CFrame.Angles(0, 0, roll) cam.FieldOfView = math.deg(2 * math.atan(math.tan(math.rad(math.clamp(fov + kick, 20, 105)) / 2) * (stretch or 1)))
		look(t) noob(t, td) for _, f in steps do f(t) end
		for _, b in S.blades do
			if b.cf then if math.abs(b.g - b.gold) > .01 then b.g = b.gold b.steel.p.Color, b.edge.p.Color = S.STEEL:Lerp(S.BRASS, b.gold), S.EDGEICE:Lerp(S.EDGEGOLD, b.gold) end S.put(b.steel, b.cf, b.now, b.now * b.l, b.now) S.put(b.edge, b.cf, b.now, b.now * b.l, b.now)
			else S.put(b.steel) S.put(b.edge) end
		end
		S.finish()
	end
	return show, T.Length, S.slotCount
end
