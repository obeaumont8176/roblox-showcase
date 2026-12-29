-- Shake and field-of-view kicks laid on top of the planned camera. Each one ends at exactly zero, so the framing always comes back.
-- moment, strength, seconds, extra field of view
local HITS = { { 2.18, .30, .5, 5 }, { 5.0, .45, .8, 4 }, { 10.85, 1.25, 1.1, 9 }, { 12.05, .5, .8, 5 }, { 15.9, .5, .7, 4 }, { 17.55, 1.9, .45, 8 }, { 19.0, .5, .8, 4 }, { 22.05, .10, .5, 0 }, { 22.75, .05, .4, 0 } }
return function(t, S)
	local k, fov = 0, 0
	for _, h in HITS do local e = S.hit(t, h[1], h[3]) k += h[2] * e local x = (t - h[1]) / h[3] if x > 0 and x < 1 then fov += h[4] * math.sin(x * math.pi) * (1 - x) end end
	if t > 2.75 and t < 5.2 then for i = 1, #S.blades, 6 do k += .035 * S.hit(t, S.blades[i].t, .22) end end -- small knock for each landing
	k += .16 * S.bump(6.4, 8, 10, 10.8, t) + .30 * S.bump(13, 17, 17.6, 18, t)
	k = math.min(k, 2) local n = math.noise
	return Vector3.new(n(t * 13, 1), n(t * 13, 7), n(t * 13, 13)) * k * 1.3, n(t * 11, 21) * k * .035, fov
end
