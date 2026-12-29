--!native
--!optimize 2
-- Builds every mesh in code. All flat meshes lie in the XY plane and face +Z.
local AssetService = game:GetService("AssetService")
local Util = require(script.Parent.Util)

local Attr = Enum.MeshAttribute
local TAU = 2 * math.pi

local Meshes = {}

-- A growing list of vertices, UVs, alphas and triangles.
local function builder()
	local b = { pos = {}, uv = {}, alpha = {}, tri = {} }
	function b.vert(p: Vector3, u: number, v: number, alpha: number?): number
		table.insert(b.pos, p)
		table.insert(b.uv, Vector2.new(u, v))
		table.insert(b.alpha, alpha or 1)
		return #b.pos
	end
	function b.quad(i, j, k, l)
		table.insert(b.tri, { i, j, k })
		table.insert(b.tri, { i, k, l })
	end
	return b
end

-- Turns a builder into a MeshPart. Dynamic meshes keep their ids so vertices can move every frame.
-- extent pins the bounding box to a symmetric cube, so the part's centre is always the mesh origin.
local function finish(b, extent: Vector3, dynamic: boolean?)
	for _, s in { 1, -1 } do
		local p = extent * s
		local i = b.vert(p, 0, 0, 0)
		b.vert(p, 0, 0, 0)
		b.vert(p, 0, 0, 0)
		table.insert(b.tri, { i, i + 1, i + 2 })
	end
	local mesh = AssetService:CreateEditableMesh()
	local V = mesh:BatchAdd(Attr.Vertex, b.pos)
	local U = mesh:BatchAdd(Attr.UV, b.uv)
	local white = table.create(#b.alpha, Color3.new(1, 1, 1))
	local C = mesh:BatchAdd(Attr.Color, white, b.alpha)
	local faces, fu, fc = {}, {}, {}
	for i, t in b.tri do
		faces[i] = { V[t[1]], V[t[2]], V[t[3]] }
		fu[i] = { U[t[1]], U[t[2]], U[t[3]] }
		fc[i] = { C[t[1]], C[t[2]], C[t[3]] }
	end
	local F = mesh:BatchAdd(Attr.Face, faces)
	mesh:BatchSetFaceAttributes(F, fu)
	mesh:BatchSetFaceAttributes(F, fc)
	local content = Content.fromObject(mesh)
	if not dynamic then
		local result, frozen = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = frozen
			mesh:Destroy()
		end
	end
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.DoubleSided = true
	return part, if dynamic then { mesh = mesh, V = V, U = U } else nil
end

function Meshes.quad()
	local b = builder()
	b.quad(b.vert(Vector3.new(-0.5, -0.5, 0), 0, 1), b.vert(Vector3.new(0.5, -0.5, 0), 1, 1), b.vert(Vector3.new(0.5, 0.5, 0), 1, 0), b.vert(Vector3.new(-0.5, 0.5, 0), 0, 0))
	return finish(b, Vector3.new(0.5, 0.5, 0.05))
end

-- Ring of radius 1. width is the crisp line, halo the soft band (0 for none). Uses the Ribbon texture.
function Meshes.ring(width: number, halo: number)
	local b = builder()
	local seg = 160
	local out = 1 + math.max(width, halo)
	for _, layer in { { halo, 0.5 }, { width, 0 } } do
		if layer[1] <= 0 then continue end
		local first = #b.pos
		for i = 0, seg do
			local a = i / seg * TAU
			local d = Vector3.new(math.cos(a), math.sin(a), 0)
			b.vert(d * (1 - layer[1]), layer[2], 0.5)
			b.vert(d * (1 + layer[1]), layer[2] + 0.5, 0.5)
		end
		for i = 0, seg - 1 do
			local k = first + i * 2
			b.quad(k + 1, k + 2, k + 4, k + 3)
		end
	end
	return finish(b, Vector3.new(out, out, 0.01))
end

-- Inside-out sky sphere of radius 1; the texture is centred on -Z and mirrored behind.
function Meshes.dome()
	local b = builder()
	local rows, cols = 28, 48
	for i = 0, rows do
		local polar = i / rows * math.pi
		for j = 0, cols do
			local a = j / cols * TAU
			local r = 0.5 * math.min(polar, math.pi - polar) / math.rad(92)
			b.vert(Vector3.new(math.sin(polar) * math.cos(a), math.sin(polar) * math.sin(a), -math.cos(polar)), 0.5 + r * math.cos(a), 0.5 - r * math.sin(a))
		end
	end
	for i = 0, rows - 1 do
		for j = 0, cols - 1 do
			local k = i * (cols + 1) + j + 1
			b.quad(k, k + 1, k + cols + 2, k + cols + 1)
		end
	end
	return finish(b, Vector3.one)
end

-- Bright stars as tiny diamonds on a sphere of radius 1, denser toward -Z. Uses the Streak palette.
function Meshes.stars(count: number, size: number, rng: Random)
	local b = builder()
	for _ = 1, count do
		local d = (rng:NextUnitVector() - Vector3.zAxis * 0.35).Unit
		local x = d:Cross(Vector3.yAxis).Unit
		local y = x:Cross(d)
		local s = size * (0.35 + rng:NextNumber() ^ 4 * 2.2)
		local u = (rng:NextInteger(0, 2) + 0.5) / 8
		b.quad(b.vert(d - x * s, u, 0.5), b.vert(d - y * s, u, 0.5), b.vert(d + x * s, u, 0.5), b.vert(d + y * s, u, 0.5))
	end
	return finish(b, Vector3.one)
end

-- One ring-shaped band of curved star streaks between r0 and r1 (galaxy radius is 1).
function Meshes.streaks(count: number, r0: number, r1: number, twist: number, armBias: number, rng: Random)
	local b = builder()
	local made = 0
	while made < count do
		local r = math.sqrt(rng:NextNumber(r0 * r0, r1 * r1))
		local a = rng:NextNumber(0, TAU)
		local arm = 0.5 + 0.5 * math.cos(2 * (a - twist * math.log(r + 0.03)))
		if rng:NextNumber() > (1 - armBias) + armBias * arm ^ 3 then continue end
		made += 1
		local len = rng:NextNumber(0.018, 0.06) / math.max(r, 0.25) ^ 0.6
		local w = rng:NextNumber(0.0009, 0.0024)
		local roll = rng:NextNumber()
		local c = if roll < 0.34 then 0 elseif roll < 0.58 then 1 elseif roll < 0.72 then 2 elseif roll < 0.8 then 3 elseif roll < 0.92 then 4 else 6
		local u = (c + 0.5) / 8
		local z = rng:NextNumber(-0.012, 0.012) * (1 + r)
		local prev1, prev2
		for s = 0, 2 do
			local th = a + (s / 2 - 0.5) * len
			local d = Vector3.new(math.cos(th), math.sin(th), 0)
			local half = w * (if s == 1 then 1 else 0.45)
			local p = b.vert(d * (r - half) + Vector3.zAxis * z, u, s / 2)
			local q = b.vert(d * (r + half) + Vector3.zAxis * z, u, s / 2)
			if prev1 then b.quad(prev1, prev2, q, p) end
			prev1, prev2 = p, q
		end
	end
	return finish(b, Vector3.new(r1 * 1.02, r1 * 1.02, 0.03 * (1 + r1)))
end

-- Dashed concentric trails for the implosion: long thin arcs, radius 0.25 to 1.
function Meshes.dashes(count: number, rng: Random)
	local b = builder()
	for _ = 1, count do
		local r = 0.25 + 0.75 * math.floor(rng:NextNumber(0, 15)) / 15 + rng:NextNumber(-0.008, 0.008)
		local a, len, w = rng:NextNumber(0, TAU), rng:NextNumber(0.06, 0.26), rng:NextNumber(0.0014, 0.0035)
		local u = (({ 0, 1, 3, 4, 5 })[rng:NextInteger(1, 5)] + 0.5) / 8
		local prev1, prev2
		for s = 0, 5 do
			local th = a + s / 5 * len
			local d = Vector3.new(math.cos(th), math.sin(th), 0)
			local p, q = b.vert(d * (r - w), u, s / 5), b.vert(d * (r + w), u, s / 5)
			if prev1 then b.quad(prev1, prev2, q, p) end
			prev1, prev2 = p, q
		end
	end
	return finish(b, Vector3.new(1.05, 1.05, 0.01))
end

-- Adds a line from p to q (XY plane): crisp ribbon, plus soft halo when halo > 0.
local function line(b, p: Vector3, q: Vector3, width: number, halo: number, alpha: number)
	local d = q - p
	if d.Magnitude < 1e-4 then return end
	local n = Vector3.new(-d.Y, d.X, 0).Unit
	for _, layer in { { halo, 0.5, -0.02 }, { width, 0, 0 } } do
		if layer[1] <= 0 then continue end
		local o, z = n * layer[1], Vector3.zAxis * layer[3]
		b.quad(b.vert(p - o + z, layer[2], 0.5, alpha), b.vert(q - o + z, layer[2], 0.5, alpha), b.vert(q + o + z, layer[2] + 0.5, 0.5, alpha), b.vert(p + o + z, layer[2] + 0.5, 0.5, alpha))
	end
end

-- Cell borders split into rings by distance from the centre, so the web can race outward.
-- Each ring is one MeshPart. jag breaks every border into small zigzags.
function Meshes.web(cells, groups: number, reach: number, width: number, halo: number, jag: number, rng: Random, skip: ((Vector2) -> boolean)?)
	local lists = {}
	for g = 1, groups do lists[g] = builder() end
	for _, cell in cells do
		local n = #cell.points
		for i = 1, n do
			if cell.neighbour[i] <= cell.index then continue end -- each border once, box edges never
			local p, q = cell.points[i], cell.points[i % n + 1]
			local steps = math.max(1, math.floor((q - p).Magnitude / (reach / 26)))
			local side = Vector2.new(p.Y - q.Y, q.X - p.X).Unit
			local last = p
			for s = 1, steps do
				local at = p:Lerp(q, s / steps)
				if s < steps then at += side * rng:NextNumber(-jag, jag) end
				local dist = ((last + at) / 2).Magnitude
				if dist < reach and not (skip and skip(at)) then
					local g = math.clamp(math.ceil(dist / reach * groups), 1, groups)
					line(lists[g], Vector3.new(last.X, last.Y, 0), Vector3.new(at.X, at.Y, 0), width, halo, 1 - (dist / reach) ^ 3 * 0.8)
				end
				last = at
			end
		end
	end
	local parts = {}
	-- a tall bounding box: a paper-thin one lying on the floor was sometimes skipped by occlusion culling
	for g, b in lists do parts[g] = finish(b, Vector3.new(reach * 1.05, reach * 1.05, 4)) end
	return parts
end

-- Fine impact cracks: jagged spokes joined by broken rungs. Same ring grouping as the web.
function Meshes.spider(spokes: number, groups: number, reach: number, width: number, rng: Random)
	local lists, rows = {}, {}
	for g = 1, groups do lists[g] = builder() end
	for s = 1, spokes do
		local a = (s + rng:NextNumber(-0.35, 0.35)) / spokes * TAU
		rows[s] = { [0] = Vector3.zero }
		for g = 1, groups * 2 do
			local r = reach * (g / (groups * 2)) ^ 1.35
			a += rng:NextNumber(-0.05, 0.05)
			rows[s][g] = Vector3.new(math.cos(a), math.sin(a), 0) * r
		end
	end
	for s = 1, spokes do
		local nextRow = rows[s % spokes + 1]
		for g = 1, groups * 2 do
			local b = lists[math.ceil(g / 2)]
			line(b, rows[s][g - 1], rows[s][g], width * rng:NextNumber(0.5, 1.2), 0, 0.9)
			if rng:NextNumber() < 0.5 then line(b, rows[s][g], nextRow[g]:Lerp(nextRow[g - 1], rng:NextNumber(0, 0.6)), width * 0.6, 0, 0.6) end
		end
	end
	local parts = {}
	for g, b in lists do parts[g] = finish(b, Vector3.new(reach * 1.1, reach * 1.1, 0.05)) end
	return parts
end

-- Sky glass: one mesh for the faces, one for the glowing rims, both moved cell by cell.
function Meshes.shards(cells, halfX: number, halfY: number, thick: number, rim: number)
	local face, edge = builder(), builder()
	local list = {}
	for _, cell in cells do
		local n = #cell.points
		local c = Vector2.zero
		for _, p in cell.points do c += p / n end
		local item = { center = Vector3.new(c.X, c.Y, 0), face0 = #face.pos + 1, edge0 = #edge.pos + 1, faceLocal = {}, edgeLocal = {} }
		local function fv(p: Vector2, z: number)
			table.insert(item.faceLocal, Vector3.new(p.X - c.X, p.Y - c.Y, z))
			return face.vert(Vector3.new(p.X, p.Y, z), 0.5 + p.X / halfX * 0.5, 0.5 - p.Y / halfX * 0.5)
		end
		local function ev(p: Vector2, z: number, u: number)
			table.insert(item.edgeLocal, Vector3.new(p.X - c.X, p.Y - c.Y, z))
			return edge.vert(Vector3.new(p.X, p.Y, z), u, 0.5)
		end
		local front = {}
		for i, p in cell.points do front[i] = fv(p, thick) end
		for i = 2, n - 1 do table.insert(face.tri, { front[1], front[i], front[i + 1] }) end
		for i = 1, n do
			local p, q = cell.points[i], cell.points[i % n + 1]
			local pi, qi = p + (c - p).Unit * rim, q + (c - q).Unit * rim
			edge.quad(ev(p, thick + 0.4, 0.26), ev(q, thick + 0.4, 0.26), ev(qi, thick + 0.4, 0.06), ev(pi, thick + 0.4, 0.06)) -- bevel
			edge.quad(ev(p, -thick, 0.18), ev(q, -thick, 0.18), ev(q, thick, 0.26), ev(p, thick, 0.26)) -- glass side
		end
		item.face1, item.edge1 = #face.pos, #edge.pos
		table.insert(list, item)
	end
	local extent = Vector3.new(halfX * 1.2, halfX * 1.2, halfX)
	local facePart, faceDyn = finish(face, extent, true)
	local edgePart, edgeDyn = finish(edge, extent, true)
	local home = { face = face.pos, edge = edge.pos }
	local P, Q = table.clone(face.pos), table.clone(edge.pos)
	-- pose(item) returns the shard's CFrame (relative to the glass centre) and scale, or nil to leave it home.
	local function move(pose)
		for _, item in list do
			local cf, scale = pose(item)
			if cf then
				for i, v in item.faceLocal do P[item.face0 + i - 1] = cf * (v * scale) end
				for i, v in item.edgeLocal do Q[item.edge0 + i - 1] = cf * (v * scale) end
			end
		end
		faceDyn.mesh:BatchSetValues(faceDyn.V, P)
		edgeDyn.mesh:BatchSetValues(edgeDyn.V, Q)
	end
	local function reset()
		P, Q = table.clone(home.face), table.clone(home.edge)
		faceDyn.mesh:BatchSetValues(faceDyn.V, P)
		edgeDyn.mesh:BatchSetValues(edgeDyn.V, Q)
	end
	return facePart, edgePart, list, move, reset
end

function Meshes.rock(rng: Random)
	local b = builder()
	local rows, cols = 5, 7
	local seed = rng:NextNumber(0, 100)
	for i = 0, rows do
		for j = 0, cols do
			local p, a = i / rows * math.pi, (j % cols) / cols * TAU
			local d = Vector3.new(math.sin(p) * math.cos(a), math.cos(p), math.sin(p) * math.sin(a))
			local r = 0.72 + 0.55 * math.noise(d.X * 1.4 + seed, d.Y * 1.4, d.Z * 1.4)
			b.vert(d * r * Vector3.new(1, 0.62, 0.8), 0.5, 0.5)
		end
	end
	for i = 0, rows - 1 do
		for j = 0, cols - 1 do
			local k = i * (cols + 1) + j + 1
			b.quad(k, k + 1, k + cols + 2, k + cols + 1)
		end
	end
	return finish(b, Vector3.one)
end

--[[ The black hole's disk as it looks after gravity bends the light.

	Light is traced once with the Schwarzschild orbit equation u'' = 3u^2 - u (u = 1/r, hole mass = 1,
	horizon at r = 2, shadow edge at b = 3*sqrt(3)). Each disk point (r, angle) then gets the screen
	position its light really arrives from: "direct" is the main image, whose far side is lifted over the
	top of the hole; "under" is light that went round the back, which makes the lower arc.
	Positions blend from a plain flat ellipse (mass = 0) to the bent shape (mass = 1), and the texture is
	slid round the disk every frame, faster near the hole, so nothing is re-traced while it plays.
]]
local B_CRIT = 3 * math.sqrt(3)
Meshes.LensExtent = 30 -- half-size of the lens mesh in hole masses

local function traceTable()
	local phiSteps, bs = 256, {}
	for i = 0, 120 do table.insert(bs, 0.3 + (B_CRIT - 0.02 - 0.3) * (1 - (1 - i / 120) ^ 2)) end
	for i = 0, 150 do table.insert(bs, B_CRIT + 0.0004 * (24 / 0.0004) ^ (i / 150)) end
	local rows = {}
	local h = TAU / phiSteps / 4
	for i, imp in bs do
		local u, du, row = 0, 1 / imp, table.create(phiSteps + 1, 0)
		local state = 0
		for p = 1, phiSteps do
			for _ = 1, 4 do
				if state ~= 0 then break end
				du += (3 * u * u - u) * h * 0.5
				u += du * h
				du += (3 * u * u - u) * h * 0.5
				if u > 0.5 then state = 1e3 elseif u < 0 then state = -1 end
			end
			row[p + 1] = if state ~= 0 then state else u
		end
		rows[i] = row
	end
	return bs, rows, phiSteps
end

function Meshes.lens(inclineDeg: number)
	local bs, rows, phiSteps = traceTable()
	local function impact(phi: number, u: number): number
		local f = phi / TAU * phiSteps
		local i = math.clamp(math.floor(f), 0, phiSteps - 1)
		local k = f - i
		local lastU
		for n, row in rows do
			local a, c = row[i + 1], row[i + 2]
			local value = if a >= 1e3 or c >= 1e3 then 1e3 elseif a < 0 or c < 0 then -1 else a + (c - a) * k
			if value <= u then
				if n == 1 or lastU >= 1e3 or value < 0 then return bs[n] end
				return bs[n - 1] + (bs[n] - bs[n - 1]) * (lastU - u) / (lastU - value)
			end
			lastU = value
		end
		return bs[#bs]
	end

	local incline = math.rad(inclineDeg)
	local si, co = math.sin(incline), math.cos(incline)
	local rIn, rOut, nr, nt = 4.6, 24, 20, 168
	local images = {}
	for name, order in { direct = 0, under = 1 } do
		local b = builder()
		local flat, bent, uvBase, spin = {}, {}, {}, {}
		for j = 0, nr do
			local v = (j / nr) ^ 1.5
			local r = rIn + (rOut - rIn) * v
			for i = 0, nt do
				local th = i / nt * TAU
				local x, y = math.cos(th), si * math.sin(th)
				local dir = Vector3.new(x, y, 0).Unit
				local phi = math.acos(math.clamp(-co * math.sin(th), -1, 1))
				local at
				if order == 0 then
					at = dir * impact(phi, 1 / r)
				else
					-- widened: the true second image is only a hairline
					local reach = impact(TAU - phi, 1 / r)
					at = -dir * (B_CRIT + math.min(reach - B_CRIT, 1.2) * 1.9 + v * 0.9)
				end
				-- light from the approaching (left) side is brighter
				local beam = 0.72 - 0.28 * x
				local n = b.vert(at, i / nt * 2, v, math.clamp(beam * (if order == 1 then 0.95 * (1 - v) + 0.05 else 1), 0, 1))
				flat[n] = Vector3.new(x * r, y * r, 0) * (if order == 1 then 0.9 else 1)
				bent[n], uvBase[n], spin[n] = at, b.uv[n], 3.4 / (r / rIn) ^ 1.1
			end
		end
		for j = 0, nr - 1 do
			for i = 0, nt - 1 do
				local k = j * (nt + 1) + i + 1
				b.quad(k, k + nt + 1, k + nt + 2, k + 1)
			end
		end
		local e = Meshes.LensExtent
		local count = #b.pos
		local part, dyn = finish(b, Vector3.new(e, e, 0.1), true)
		local P, Uv = table.clone(b.pos), table.clone(b.uv)
		local lastMass
		images[name] = {
			part = part,
			update = function(mass: number, turn: number)
				for i = 1, count do
					local base = uvBase[i]
					Uv[i] = Vector2.new(base.X + spin[i] * turn, base.Y)
				end
				dyn.mesh:BatchSetValues(dyn.U, Uv)
				if mass ~= lastMass then
					lastMass = mass
					for i = 1, count do P[i] = flat[i]:Lerp(bent[i], mass) end
					dyn.mesh:BatchSetValues(dyn.V, P)
				end
			end,
		}
	end
	return images
end

Meshes.BCrit = B_CRIT
return Meshes
