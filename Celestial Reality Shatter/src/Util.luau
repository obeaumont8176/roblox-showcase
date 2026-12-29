--!native
local Util = {}

function Util.smooth(a: number, b: number, x: number): number
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

local EASE = {
	lin = function(k) return k end,
	["in"] = function(k) return k * k * k end,
	out = function(k) return 1 - (1 - k) ^ 3 end,
	snap = function() return 1 end,
	back = function(k) return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2 end,
}

-- keys = { {time, value, ease?}, ... }; ease is how the value arrives at that key.
function Util.key(t: number, keys: { any }): any
	if t <= keys[1][1] then return keys[1][2] end
	for i = 2, #keys do
		local b = keys[i]
		if t < b[1] then
			local a = keys[i - 1]
			local k = (t - a[1]) / (b[1] - a[1])
			local ease = EASE[b[3]]
			k = if ease then ease(k) else k * k * (3 - 2 * k)
			local v0, v1 = a[2], b[2]
			return if type(v0) == "number" then v0 + (v1 - v0) * k else v0:Lerp(v1, k)
		end
	end
	return keys[#keys][2]
end

-- Voronoi by clipping a box with the bisector of every other site.
-- Returns cells: { site, points = {Vector2}, neighbour = {siteIndex or 0} }; edge i runs points[i] -> points[i+1].
function Util.voronoi(sites: { Vector2 }, halfX: number, halfY: number)
	local cells = {}
	for i, s in sites do
		local pts = { Vector2.new(-halfX, -halfY), Vector2.new(halfX, -halfY), Vector2.new(halfX, halfY), Vector2.new(-halfX, halfY) }
		local nb = { 0, 0, 0, 0 }
		for j, o in sites do
			if j == i then continue end
			local n = o - s
			local d = n:Dot((o + s) / 2)
			local outP, outN = {}, {}
			local count = #pts
			for a = 1, count do
				local p, q = pts[a], pts[a % count + 1]
				local dp, dq = p:Dot(n) - d, q:Dot(n) - d
				if dp <= 0 then
					table.insert(outP, p)
					table.insert(outN, nb[a])
					if dq > 0 then
						table.insert(outP, p:Lerp(q, dp / (dp - dq)))
						table.insert(outN, j)
					end
				elseif dq <= 0 then
					table.insert(outP, p:Lerp(q, dp / (dp - dq)))
					table.insert(outN, nb[a])
				end
			end
			pts, nb = outP, outN
			if #pts == 0 then break end
		end
		if #pts >= 3 then table.insert(cells, { index = i, site = s, points = pts, neighbour = nb }) end
	end
	return cells
end

return Util
