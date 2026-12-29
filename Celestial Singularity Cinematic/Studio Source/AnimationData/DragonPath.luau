-- One long curve: first the dragon's coiled hero pose, then its flight round the disk and into the hole.
-- The body simply follows the head along it, which is what makes it move like a real serpent.
local V = Vector3.new
local HOLE = V(0, 44, -118)
local P = { -- position, which way its back faces
	{ V(60, 5, -74), V(0, 1, 0) }, { V(35, 5, -52), V(0, 1, 0) }, { V(4, 8, -46), V(0, 1, 0) }, { V(-27, 14, -52), V(.2, 1, 0) }, { V(-38, 25, -68), V(.4, 1, 0) }, { V(-20, 33, -83), V(0, 1, -.2) }, { V(6, 31, -80), V(-.2, .9, -.5) },
	{ V(13, 36, -67), V(0, .5, -.9) }, { V(4, 45, -60), V(0, .25, -1) }, { V(0, 55, -61), V(0, .1, -1) }, { V(0, 66, -60), V(0, .35, -1) }, { V(0, 73, -50), V(0, 1, -.35) }, { V(0, 69.5, -39), V(0, 1, 0) },
	{ V(20, 54, -24), V(.5, 1, 0) }, { V(54, 46, -44), V(-.6, 1, 0) }, { V(80, 44, -96), V(-.8, 1, 0) }, { V(54, 54, -160), V(-.6, 1, .4) }, { V(-10, 64, -178), V(0, 1, .6) }, { V(-68, 58, -146), V(.6, 1, .3) }, { V(-76, 44, -94), V(.8, 1, 0) }, { V(-42, 34, -58), V(.4, 1, -.5) }, { V(6, 34, -58), V(0, 1, -.6) }, { V(26, 41, -84), V(-.5, 1, -.3) }, { HOLE, V(0, 1, 0) },
}
local M = { -- the little one, lying over the left shoulder (measured from the torso)
	{ V(-2.35, -1.5, .75), V(-.3, 0, 1) }, { V(-2.3, -.6, 1.0), V(-.3, .2, 1) }, { V(-2.05, .4, .95), V(-.2, .6, 1) }, { V(-1.75, 1.15, .6), V(0, 1, .4) }, { V(-1.5, 1.36, .05), V(0, 1, 0) }, { V(-1.42, 1.5, -.35), V(0, 1, .5) }, { V(-1.5, 1.95, -.42), V(0, .3, 1) }, { V(-1.58, 2.5, -.3), V(0, .2, 1) }, { V(-1.62, 2.95, -.42), V(0, .8, .7) }, { V(-1.64, 3.05, -.85), V(0, 1, .1) },
}
local function bake(list, headAt)
	local raw, len, mark = {}, 0, 0
	for i = 1, #list - 1 do
		local a, b, c, d = list[math.max(i - 1, 1)], list[i], list[i + 1], list[math.min(i + 2, #list)]
		for k = 0, 39 do
			local f = k / 40 local p = .5 * ((2 * b[1]) + (c[1] - a[1]) * f + (2 * a[1] - 5 * b[1] + 4 * c[1] - d[1]) * f * f + (3 * b[1] - a[1] - 3 * c[1] + d[1]) * f ^ 3)
			if #raw > 0 then len += (p - raw[#raw][1]).Magnitude end if i == headAt and k == 0 then mark = len end
			raw[#raw + 1] = { p, b[2]:Lerp(c[2], f), len }
		end
	end
	len += (list[#list][1] - raw[#raw][1]).Magnitude raw[#raw + 1] = { list[#list][1], list[#list][2], len }
	local n = 1200 local pos, up, j = table.create(n + 1), table.create(n + 1), 1
	for i = 0, n do local s = i / n * len while j < #raw - 1 and raw[j + 1][3] < s do j += 1 end local a, b = raw[j], raw[j + 1] local f = math.clamp((s - a[3]) / math.max(b[3] - a[3], 1e-6), 0, 1) pos[i], up[i] = a[1]:Lerp(b[1], f), a[2]:Lerp(b[2], f) end
	local L = { length = len, head = if headAt then mark else len }
	function L.at(s) local x = s / len * n local i = math.clamp(math.floor(x), 0, n - 1) local f = x - i return pos[i] + (pos[i + 1] - pos[i]) * f, (pos[i + 1] - pos[i]).Unit, up[i]:Lerp(up[i + 1], math.clamp(f, 0, 1)) end
	return L
end
return { big = bake(P, 13), mini = bake(M), HOLE = HOLE }