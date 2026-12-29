--!optimize 2
-- Turns the packed files under Data into meshes and pictures. Everything is made on the player's side; nothing is uploaded.
local AssetService = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local RunService = game:GetService("RunService")
local Data = script.Parent.Data
local Load = {}

local last = os.clock()
local function breathe() if os.clock() - last > 0.02 then task.wait() last = os.clock() end end
function Load.raw(name: string): buffer
	local parts = Data:WaitForChild(name):GetChildren()
	table.sort(parts, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
	local s = table.create(#parts)
	for i, p in parts do s[i] = p.Value end
	return Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(table.concat(s))), Enum.CompressionAlgorithm.Zstd)
end
function Load.canvas(w: number, h: number, px: buffer?)
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	assert(img, "Roblox refused a picture: out of editable memory, or Mesh / Image APIs are switched off for this game")
	if px then img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), px) end
	return img
end
-- players' devices have a small budget for editable things, so freeze finished meshes and flat pictures and free the editable copy
-- (surface maps have to stay editable: CreateSurfaceAppearanceAsync turned frozen ones down in December 2026)
local function freeze(object)
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(object))
	assert(result == Enum.CreateContentResult.Success, "Roblox could not store a finished mesh or picture: " .. tostring(result))
	object:Destroy()
	return content
end
local function halve(px: buffer, w: number, h: number)
	local out = buffer.create(w * h)
	for y = 0, h / 2 - 1 do
		for x = 0, w / 2 - 1 do
			for c = 0, 3 do
				local i = (y * 2 * w + x * 2) * 4 + c
				buffer.writeu8(out, (y * w / 2 + x) * 4 + c, (buffer.readu8(px, i) + buffer.readu8(px, i + 4) + buffer.readu8(px, i + w * 4) + buffer.readu8(px, i + w * 4 + 4)) // 4)
			end
		end
		breathe()
	end
	return out
end
function Load.picture(name: string, w: number, h: number)
	breathe()
	local px = Load.raw(name)
	if RunService:IsRunning() and string.find(name, "glow") then -- in Play the glow maps are half size to fit the budget; filming in Edit has no budget
		px, w, h = halve(px, w, h), w / 2, h / 2
	end
	return Load.canvas(w, h, px)
end
function Load.paint(w: number, h: number, fn) -- fn(x, y in -1..1) returns alpha
	local px = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		for x = 0, w - 1 do buffer.writeu32(px, (y * w + x) * 4, math.floor(math.clamp(fn((x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1), 0, 1) * 255) * 16777216 + 16777215) end
		breathe()
	end
	return freeze(Load.canvas(w, h, px))
end

local function finish(em, name: string, material, colour)
	local part = AssetService:CreateMeshPartAsync(freeze(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = name, true, false, false, false, false
	part.Locked = true -- Studio draws no hover outline over locked parts
	part.Material, part.Color = material or Enum.Material.SmoothPlastic, colour or Color3.new(1, 1, 1)
	breathe()
	return part
end
-- a grid of points wrapped into any shape: at(u, v) gives the position, u and v run 0..1, v is the picture's height (0 = top)
function Load.grid(name: string, nu: number, nv: number, at, flip: boolean?, normal: Vector3?)
	local em = AssetService:CreateEditableMesh()
	assert(em, "Roblox refused a mesh: out of editable memory, or Mesh / Image APIs are switched off for this game")
	local v, t = {}, {}
	local facing = normal and em:AddNormal(normal)
	for j = 0, nv do
		for i = 0, nu do
			local k = j * (nu + 1) + i
			v[k] = em:AddVertex(at(i / nu, j / nv))
			t[k] = em:AddUV(Vector2.new(0.001 + 0.998 * i / nu, 0.003 + 0.994 * j / nv)) -- pictures wrap round, so stay clear of their edges
		end
	end
	for j = 0, nv - 1 do
		for i = 0, nu - 1 do
			local a, b, c, d = j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i
			for _, f in if flip then { { a, b, c }, { a, c, d } } else { { a, c, b }, { a, d, c } } do
				local face = em:AddTriangle(v[f[1]], v[f[2]], v[f[3]])
				if face then em:SetFaceUVs(face, { t[f[1]], t[f[2]], t[f[3]] }) end
				if face and facing then em:SetFaceNormals(face, { facing, facing, facing }) end
			end
		end
	end
	return finish(em, name)
end
function Load.ball(name: string, radius: number, nu: number, nv: number)
	return Load.grid(name, nu, nv, function(u, v)
		local a, b = u * 2 * math.pi, math.pi / 2 - v * math.pi
		return Vector3.new(math.cos(b) * math.cos(a), math.sin(b), -math.cos(b) * math.sin(a)) * radius
	end)
end
function Load.fragments(list, dark: Vector3) -- dark: molten sides take no sunlight, only their own glow
	local raw, o, out = Load.raw("fragments"), 0, {}
	for n, f in list do
		local set = {}
		for k, size in f.m do
			local nv, nt = size[1], size[2]
			if nt > 0 then
				local em = AssetService:CreateEditableMesh()
				assert(em, "Roblox refused a mesh: out of editable memory")
				local v = table.create(nv)
				local facing = k == 2 and em:AddNormal(dark)
				local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
				for i = 0, nv - 1 do
					local p = Vector3.new(buffer.readf32(raw, o + i * 12), buffer.readf32(raw, o + i * 12 + 4), buffer.readf32(raw, o + i * 12 + 8))
					-- break up the smooth outline; crust and molten side share the same points, so both move alike
					p += Vector3.new(math.noise(p.X * 0.55, p.Y * 0.55, p.Z * 0.55 + n), math.noise(p.X * 0.55 + 31, p.Y * 0.55 + n, p.Z * 0.55), math.noise(p.X * 0.55, p.Y * 0.55 + 57, p.Z * 0.55 + n)) * 1.4
					lo, hi = lo:Min(p), hi:Max(p)
					v[i] = p
				end
				local mid = (lo + hi) / 2 -- the part sits at the middle of its points, so remember how far that is from the fragment's own centre
				for i = 0, nv - 1 do v[i] = em:AddVertex(v[i] - mid) end
				o += nv * 12
				local uv = o + nt * 6
				for i = 0, nt - 1 do
					local face = em:AddTriangle(v[buffer.readu16(raw, o + i * 6)], v[buffer.readu16(raw, o + i * 6 + 2)], v[buffer.readu16(raw, o + i * 6 + 4)])
					if face then
						local t = {}
						for c = 0, 2 do t[c + 1] = em:AddUV(Vector2.new(buffer.readf32(raw, uv + i * 24 + c * 8), buffer.readf32(raw, uv + i * 24 + c * 8 + 4))) end
						em:SetFaceUVs(face, t)
						if facing then em:SetFaceNormals(face, { facing, facing, facing }) end
					end
				end
				o = uv + nt * 24
				local part = finish(em, if k == 1 then "Crust" .. n else "Molten" .. n, nil, Color3.fromRGB(48, 14, 8))
				table.insert(set, { part, CFrame.new(mid) })
			end
		end
		out[n] = set
	end
	return out
end
function Load.skin(part: MeshPart, maps, glow: number?, see: boolean?)
	local content = {}
	for k, img in maps do content[k] = Content.fromObject(img) end
	local s = AssetService:CreateSurfaceAppearanceAsync(content)
	s.EmissiveStrength = glow or 1
	if see then s.AlphaMode = Enum.AlphaMode.Transparency part.Transparency = 0.02 part.DoubleSided = true end
	s.Parent = part
	return s
end
return Load
