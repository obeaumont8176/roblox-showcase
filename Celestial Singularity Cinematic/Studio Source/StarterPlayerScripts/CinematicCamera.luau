-- Camera path: seconds, position, look-at point, field of view. The loop is hidden by running the last second as "one second before the start".
local V = Vector3.new
local DAY = { { -1, V(0, 8.9, 31.5), V(0, 5, 0), 50 }, { 0, V(0, 8.7, 31), V(0, 5, 0), 50 }, { 1.9, V(.2, 7.2, 22), V(.2, 5, 0), 50 }, { 2.6, V(2.7, 5, 14), V(.7, 5.5, -2), 57 }, { 3.4, V(2.4, 4.6, 18), V(0, 8, -14), 66 }, { 4.9, V(-1, 6.6, 24), V(0, 9, -30), 68 }, { 5.8, V(-2, 5.4, 21), V(0, 9, -30), 62 },
	{ 7.4, V(-7, 5, 28), V(0, 29, -62), 72 }, { 9, V(-4, 5, 30), V(0, 38, -62), 72 }, { 10.8, V(2, 4.8, 30), V(0, 40, -62), 67 }, { 12, V(4, 5, 28), V(0, 40, -66), 68 }, { 13.4, V(0, 5.6, 30), V(0, 41, -92), 74 }, { 15.6, V(-3, 5.4, 25), V(0, 41, -100), 72 }, { 17.4, V(0, 5.4, 18), V(0, 40, -110), 72 }, { 18, V(0, 5.6, 14), V(0, 36, -112), 88 } }
local NIGHT = { { 18, V(0, 6.2, 22), V(0, 12, -40), 56 }, { 19, V(0, 5.6, 22.5), V(0, 18, -60), 60 }, { 20.4, V(-.6, 4.8, 23), V(0, 31, -80), 68 }, { 21.6, V(.6, 4.2, 17.5), V(0, 14, -24), 64 }, { 22.6, V(2.6, 4.1, 12.2), V(.35, 5.6, 0), 58 }, { 24, V(4.1, 4.3, 10.4), V(.5, 5.2, 0), 54 } }
local function along(K, t)
	local i = 1 while i < #K - 1 and t >= K[i + 1][1] do i += 1 end
	local a, b, c, d = K[math.max(i - 1, 1)], K[i], K[i + 1], K[math.min(i + 2, #K)] local h = c[1] - b[1] local x = math.clamp((t - b[1]) / h, 0, 1)
	local function H(k) local ma, mb = (c[k] - a[k]) * (h / math.max(c[1] - a[1], .01)), (d[k] - b[k]) * (h / math.max(d[1] - b[1], .01)) local x2, x3 = x * x, x * x * x return b[k] * (2 * x3 - 3 * x2 + 1) + ma * (x3 - 2 * x2 + x) + c[k] * (3 * x2 - 2 * x3) + mb * (x3 - x2) end
	return H(2), H(3), H(4)
end
return function(t, T) if t >= T.SnapBack then return along(DAY, t - T.Length) elseif t >= T.Blackout then return along(NIGHT, t) end return along(DAY, t) end
