-- Sky, floor, lights, bloom and colour for each stage of the film.
return function(S, T)
	local V, C, RGB, step, mix, bump = S.V, S.C, S.RGB, S.step, S.mix, S.bump local L = game:GetService("Lighting")
	local function effect(class, name) local e = L:FindFirstChildOfClass(class) or Instance.new(class) e.Name, e.Parent = name, L return e end
	local bloom, colour, atmo, sky = effect("BloomEffect", "Bloom"), effect("ColorCorrectionEffect", "Colour"), effect("Atmosphere", "Atmosphere"), effect("Sky", "Sky")
	local dof, rays = effect("DepthOfFieldEffect", "Focus"), effect("SunRaysEffect", "SunRays") rays.Intensity, rays.Spread = .05, .6
	sky.StarCount, sky.MoonAngularSize, sky.SunAngularSize = 0, 0, 11 L.GeographicLatitude = -8
	local floor = workspace:FindFirstChild("Baseplate", true) floor.Parent = S.folder("CinematicEnvironment") local grid = floor:FindFirstChildOfClass("Texture")
	local wall, under = S.part("CinematicEnvironment/SpaceBackdrop", V(2040, 2040, 1), RGB(0, 0, 0), Enum.Material.Neon), S.part("CinematicEnvironment/SpaceBackdrop", V(2040, 2040, 1), RGB(0, 0, 0), Enum.Material.Neon)
	local warm, warm2, fill, rim = S.light(60, RGB(255, 196, 120)), S.light(60, RGB(255, 196, 120)), S.light(40, RGB(190, 208, 255)), S.light(30, RGB(255, 180, 90))
	local neb = { { S.light(46, RGB(150, 60, 255)), V(-24, 6, -22) }, { S.light(46, RGB(60, 130, 255)), V(26, 6, -18) }, { S.light(50, RGB(255, 90, 190)), V(2, 7, -26) } }
	local key = S.light(30, RGB(255, 226, 246))
	return function(t)
		local day = t >= T.SnapBack local cosmos = t >= T.Cosmos and not day local black = t >= T.Blackout and t < T.Cosmos
		local night, space = if day then 0 elseif t >= T.Blackout then 1 else step(T.Nightfall, 2.85, t), if day then 0 elseif t >= T.Blackout then 1 else step(11.6, 12.7, t) local cos = if cosmos then step(19, 19.8, t) else 0
		L.ClockTime = if night < .5 then mix(14.2, 17.9, night * 2) else 0
		L.Brightness, L.ExposureCompensation = mix(2.8, .35, night) * (1 - cos * .8) * (if black then 0 else 1), 0
		L.Ambient = RGB(112, 118, 134):Lerp(RGB(30, 36, 66), night):Lerp(RGB(19, 16, 25), space):Lerp(RGB(34, 24, 52), cos) L.OutdoorAmbient = L.Ambient
		L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = mix(1, .1, night), mix(1, .2, night)
		atmo.Density = mix(.3, .1, night) * (1 - space)
		wall.Transparency = 1 - space S.move(wall, if space > 0 then C(0, 900, -1000) else S.FAR) under.Transparency = if cosmos then 0 else 1 S.move(under, if cosmos then C(0, -1021, -999) else S.FAR)
		bloom.Intensity, bloom.Size, bloom.Threshold = mix(.35, .55, night), 24, mix(1.6, 1.2, night)
		colour.Saturation, colour.Contrast = mix(.12, .14, night), mix(.06, .12, night)
		colour.Brightness = .12 * S.hit(t, 2.18, .4) + .14 * S.hit(t, T.Manifest, .4) + .22 * S.hit(t, T.Impact, .42)
		dof.Enabled = t >= T.Glyph + .4 and not day dof.FocusDistance, dof.InFocusRadius, dof.NearIntensity, dof.FarIntensity = 12, 40, 0, .12
		rays.Enabled = night < .5
		floor.Transparency = if black then 1 else (if cosmos then .22 else 0) floor.Material = if cosmos then Enum.Material.SmoothPlastic else Enum.Material.Plastic
		floor.Color = RGB(99, 95, 98):Lerp(RGB(72, 74, 92), night):Lerp(RGB(6, 5, 12), if cosmos then 1 else 0) if grid then grid.Transparency = if cosmos or black then 1 else .8 end
		local fire = if t < T.Blackout then bump(5.0, 6.2, 17.7, 18, t) else 0
		warm.l.Brightness, warm2.l.Brightness = fire * 2.1, fire * 1.1 warm.l.Color = RGB(255, 190, 104):Lerp(RGB(255, 146, 80), space) warm2.l.Color = warm.l.Color S.move(warm.p, C(math.sin(t * 5) * 8, 12, -24)) S.move(warm2.p, C(8, 14, 2))
		fill.l.Brightness = if t < T.Blackout then bump(2.2, 2.5, 17.8, 18, t) * 1.5 else 0 fill.l.Color = RGB(180, 206, 255):Lerp(RGB(255, 222, 184), fire) S.move(fill.p, C(-5, 9, 12))
		rim.l.Brightness = fire * 1.6 S.move(rim.p, C(5, 8, -5))
		for _, n in neb do n[1].l.Brightness = cos * 2.4 S.move(n[1].p, C(n[2])) end
		key.l.Brightness = cos * 1.5 S.move(key.p, C(6, 9, 10))
	end
end
