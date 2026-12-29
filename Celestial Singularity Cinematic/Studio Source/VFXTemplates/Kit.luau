-- Shared tools: maths, mesh copies, and pools of glowing bits that are reused every frame instead of being made and destroyed.
local AssetService = game:GetService("AssetService")
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local K = { V = V, C = C, RGB = RGB, FAR = C(0, -4000, 0) }
function K.clamp(x) return math.clamp(x, 0, 1) end
function K.step(a, b, x) x = math.clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end
function K.mix(a, b, k) return a + (b - a) * k end
function K.out(x) return 1 - (1 - math.clamp(x, 0, 1)) ^ 3 end
function K.bump(a, b, c, d, x) return K.step(a, b, x) * (1 - K.step(c, d, x)) end
-- a hit that starts at t0, is worth 1 and is exactly 0 after len seconds
function K.hit(t, t0, len) local x = (t - t0) / len return if x < 0 or x >= 1 then 0 else (1 - x) ^ 2 end
K.ICE, K.STEEL, K.GOLD, K.BRASS = RGB(84, 150, 255), RGB(178, 194, 232), RGB(255, 150, 24), RGB(178, 122, 40)
K.EDGEICE, K.EDGEGOLD = RGB(34, 92, 214), RGB(208, 128, 14) -- darker than they look: glow brightens them

function K.new(root: Instance, meshes)
	local S = setmetatable({ mp = {}, mc = {}, root = root, rng = Random.new(11), pool = {}, used = {}, last = {} }, { __index = K })
	local made = {}
	function S.folder(path) -- "VFX/BlackHole"
		local at = root for name in string.gmatch(path, "[^/]+") do local f = at:FindFirstChild(name) if not f then f = Instance.new("Folder") f.Name, f.Parent = name, at end at = f end
		return at
	end
	function S.R(a, b) return S.rng:NextNumber(a, b) end
	function S.move(p, cf) S.mp[#S.mp + 1] = p S.mc[#S.mc + 1] = cf end
	function S.part(path, size, color, mat, shape)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Locked = true, false, false, false, false, true
		p.Size, p.Color, p.Material, p.Shape, p.TopSurface, p.BottomSurface, p.CFrame = size, color, mat or Enum.Material.SmoothPlastic, shape or Enum.PartType.Block, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, K.FAR
		p.Parent = S.folder(path) return p
	end
	function S.mesh(name, path, color, mat, twoSided)
		local m = meshes[name] local p = m.part:Clone() p.Color, p.Material, p.DoubleSided, p.CFrame, p.Parent = color, mat or Enum.Material.SmoothPlastic, twoSided == true, K.FAR, S.folder(path)
		return { p = p, size = m.size, mid = m.mid, sx = 1, sy = 1, sz = 1 }
	end
	function S.put(m, cf, sx, sy, sz)
		if not cf then S.move(m.p, K.FAR) return end
		sx = sx or 1 sy, sz = sy or sx, sz or sx
		if math.abs(m.sx - sx) + math.abs(m.sy - sy) + math.abs(m.sz - sz) > sx * .003 then m.sx, m.sy, m.sz = sx, sy, sz m.p.Size = m.size * V(sx, sy, sz) end
		S.move(m.p, cf * C(m.mid * V(sx, sy, sz)))
	end
	local function take(kind, build) local n = (S.used[kind] or 0) + 1 S.used[kind] = n local pool = S.pool[kind] or {} S.pool[kind] = pool if not pool[n] then pool[n] = build() end return pool[n] end
	function S.bar(cf, size, color, tr) local p = take("bar", function() return S.part("VFX/Pools/Streaks", V(1, 1, 1), color, Enum.Material.Neon) end) p.Size, p.Color, p.Transparency = size, color, tr or 0 S.move(p, cf) end
	function S.line(a, b, w, color, tr) local d = b - a local l = d.Magnitude if l > .01 then S.bar(CFrame.lookAlong((a + b) / 2, d, if math.abs(d.Unit.Y) > .98 then V(1, 0, 0) else V(0, 1, 0)), V(w, w, l), color, tr) end end
	function S.ring(pos, axis, radius, color, tr, thin)
		local m = take(if thin then "thin" else "ring", function() return S.mesh(if thin then "ThinRing" else "PhotonRing", "VFX/Pools/Rings", color, Enum.Material.Neon, true) end)
		m.p.Color, m.p.Transparency = color, tr or 0 S.put(m, K.flatTo(pos, axis), radius, 1, radius)
	end
	function K.flatTo(pos, axis) axis = axis.Unit local x = axis:Cross(if math.abs(axis.Z) > .9 then V(0, 1, 0) else V(0, 0, 1)).Unit return CFrame.fromMatrix(pos, x, axis) end
	local function picture(fn)
		local n = 128 local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) }) local b = buffer.create(n * n * 4)
		for y = 0, n - 1 do for x = 0, n - 1 do buffer.writeu32(b, (y * n + x) * 4, 0xFFFFFF + bit32.lshift(math.floor(255 * K.clamp(fn((x + .5) / n * 2 - 1, (y + .5) / n * 2 - 1))), 24)) end end
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), b) return Content.fromObject(img)
	end
	local pics = {
		glow = picture(function(x, y) return K.clamp(1 - math.sqrt(x * x + y * y)) ^ 2.2 end),
		smoke = picture(function(x, y) local s = 0 for o = 1, 4 do s += math.noise(x * 1.7 * o + 3, y * 1.7 * o, o * 7.3) / o end return K.clamp(1 - math.sqrt(x * x + y * y)) ^ .9 * K.clamp(.55 + s * .9) end),
	}
	function S.card(kind, pos, size, color, tr, spin, bright)
		if (tr or 0) >= .995 or size < .02 then return end
		local p = take(kind, function()
			local a = S.part("VFX/Pools/Glows", V(.1, .1, .1), RGB(0, 0, 0)) a.Transparency = 1
			local g = Instance.new("BillboardGui") g.LightInfluence, g.AlwaysOnTop, g.MaxDistance, g.ClipsDescendants = 0, false, 1e6, false
			local i = Instance.new("ImageLabel") i.BackgroundTransparency, i.Size, i.ImageContent, i.Parent = 1, UDim2.fromScale(1, 1), pics[kind], g
			g.Adornee, g.Parent = a, a return { a = a, g = g, i = i }
		end)
		p.g.Enabled, p.g.Size, p.g.Brightness = true, UDim2.fromScale(size, size), bright or (if kind == "glow" then 1.6 else 1)
		p.i.ImageColor3, p.i.ImageTransparency, p.i.Rotation = color, tr or 0, spin or 0 S.move(p.a, C(pos))
	end
	function S.light(range, color, path) local p = S.part(path or "CinematicEnvironment/Lights", V(.1, .1, .1), color) p.Transparency = 1 local l = Instance.new("PointLight") l.Range, l.Brightness, l.Color, l.Shadows, l.Parent = range, 0, color, false, p return { p = p, l = l } end
	function S.begin() table.clear(S.mp) table.clear(S.mc) for k in S.used do S.used[k] = 0 end end
	function S.finish()
		for kind, pool in S.pool do
			for i = (S.used[kind] or 0) + 1, S.last[kind] or 0 do local p = pool[i] if kind == "bar" then S.move(p, K.FAR) elseif kind == "glow" or kind == "smoke" then p.g.Enabled = false else S.move(p.p, K.FAR) end end
			S.last[kind] = S.used[kind]
		end
		workspace:BulkMoveTo(S.mp, S.mc, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return S
end
function K.aim(pos, dir, face) -- blade point along dir, flat side towards face
	dir = dir.Unit local x = dir:Cross(face) x = if x.Magnitude < .05 then dir:Cross(V(.3, .9, .2)).Unit else x.Unit
	return CFrame.fromMatrix(pos, x, -dir, x:Cross(-dir))
end
return K