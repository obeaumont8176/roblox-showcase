-- Builds the sanctuary from the mesh data stored beside this script. Meshes made in code are not saved inside a place file,
-- and Play mode allows too little memory for this many, so run it in the normal editing view. Command bar:
--   require(game.ReplicatedStorage.Sanctuary.Film).watch()
local AssetService = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Http = game:GetService("HttpService")
local M = Enum.Material
local rgb = Color3.fromRGB
-- one entry per named material; the painted colours live on the meshes
local LOOK = {
	DragonScales = { M.SmoothPlastic, 0.05 }, DragonBelly = { M.SmoothPlastic, 0.02 }, DragonHorns = { M.SmoothPlastic, 0.03 }, DragonClaws = { M.SmoothPlastic, 0.08 },
	DragonEyes = { M.SmoothPlastic, 0.12 }, DragonLids = { M.SmoothPlastic, 0.03 }, DragonMane = { M.SmoothPlastic, 0 }, DragonMouth = { M.SmoothPlastic, 0.06 }, Pearl = { M.SmoothPlastic, 0.22 },
	Rock = { M.SmoothPlastic, 0 }, Moss = { M.SmoothPlastic, 0 }, Grass = { M.SmoothPlastic, 0 }, Leaves = { M.SmoothPlastic, 0 }, Bark = { M.SmoothPlastic, 0 }, Stone = { M.SmoothPlastic, 0 },
	Blossom = { M.SmoothPlastic, 0 }, Petal = { M.SmoothPlastic, 0 }, Wood = { M.SmoothPlastic, 0 }, RedLacquer = { M.SmoothPlastic, 0.04 }, RoofTile = { M.SmoothPlastic, 0.05 }, Gold = { M.SmoothPlastic, 0.16 },
	Plaster = { M.SmoothPlastic, 0 }, Window = { M.Neon, 0 }, Glow = { M.Neon, 0 }, Water = { M.SmoothPlastic, 0.06 }, Foam = { M.SmoothPlastic, 0 }, Cloud = { M.SmoothPlastic, 0 },
}
local HOME = { Dragon = "Dragon", Celestial = "Dragon", Splash = "Water", Island = "Island", Floating = "Island", Terrain = "Island", Moss = "Island", Pool = "Island", Clouds = "Sky",
	Cherry = "Nature", Fallen = "Nature", Grass = "Nature", Flowers = "Nature", Ferns = "Nature", Pines = "Nature", Hanging = "Nature", Lily = "Nature" }

-- tileable flowing-water picture: long pale streaks over clear blue
local function flow()
	local n, px, g = 128, buffer.create(128 * 128 * 4), Random.new(4)
	local lines = {}
	for i = 1, 26 do lines[i] = { g:NextNumber(0, 128), g:NextNumber(0, 128), g:NextNumber(0.8, 2.6), g:NextNumber(16, 58), g:NextNumber(0.35, 1) } end
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local a = 0
			for _, l in lines do
				local dx = math.abs((x - l[1] + 1.5 * math.sin(y / 128 * math.pi * 4 + l[2]) + 64) % 128 - 64)
				local dy = math.abs((y - l[2] + 64) % 128 - 64)
				a = math.max(a, l[5] * math.clamp(1.3 - dx / l[3], 0, 1) * math.clamp((l[4] - dy) / 9, 0, 1))
			end
			local c = rgb(150, 208, 232):Lerp(rgb(255, 255, 255), a)
			buffer.writeu32(px, (y * n + x) * 4, 0xFF000000 + math.floor(c.B * 255) * 65536 + math.floor(c.G * 255) * 256 + math.floor(c.R * 255))
		end
	end
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), px)
	return img
end

local clock = os.clock()
local function breathe() if os.clock() - clock > 0.1 then task.wait() clock = os.clock() end end

local function load(folder, root, skin)
	local parts = folder:GetChildren()
	table.sort(parts, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
	local s = {}
	for i, p in parts do s[i] = p.Value end
	local data = Encoding:Base64Decode(buffer.fromstring(table.concat(s)))
	local o = 0
	while buffer.readu8(data, o) ~= 10 do o += 1 end
	local head = Http:JSONDecode(buffer.readstring(data, 0, o))
	o += 1
	local rig = { bones = head.bones, meta = head.meta, sets = {}, bits = {}, water = {}, index = {} }
	for i, b in head.bones do b.at = Vector3.new(b.at[1], b.at[2], b.at[3]) rig.index[b.n] = i end
	local f32, u8, u16 = buffer.readf32, buffer.readu8, buffer.readu16
	local function home(g)
		local top = HOME[string.match(g, "^%w+")] or (string.find(g, "^Water") and g ~= "Water Shrine" and "Water") or "Architecture"
		local a = root:FindFirstChild(top) or Instance.new("Model")
		a.Name, a.Parent = top, root
		local m = a:FindFirstChild(g) or Instance.new("Model")
		m.Name, m.Parent = g, a
		return m
	end
	for _, h in head.meshes do
		local em = AssetService:CreateEditableMesh()
		local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
		for i = 0, h.nv - 1 do
			local p = Vector3.new(f32(data, o + i * 44), f32(data, o + i * 44 + 4), f32(data, o + i * 44 + 8))
			lo, hi = lo:Min(p), hi:Max(p)
		end
		local mid = (lo + hi) / 2 -- Studio keeps the mesh origin, so centre the points and move the part instead
		local ids, water, rigged = {}, h.m == "Water", #h.b > 0
		for i, b in h.b do ids[i] = em:AddBone({ Name = head.bones[b].n, CFrame = CFrame.new(head.bones[b].at - mid), Virtual = false }) end
		local v, n, t, c, uv = table.create(h.nv), table.create(h.nv), table.create(h.nv), table.create(h.nv), {}
		local flat = not water and em:AddUV(Vector2.zero)
		for i = 1, h.nv do
			v[i] = em:AddVertex(Vector3.new(f32(data, o), f32(data, o + 4), f32(data, o + 8)) - mid)
			n[i] = em:AddNormal(Vector3.new(f32(data, o + 12), f32(data, o + 16), f32(data, o + 20)))
			if water then uv[i] = Vector2.new(f32(data, o + 24), f32(data, o + 28)) t[i] = em:AddUV(uv[i]) else t[i] = flat end
			c[i] = em:AddColor(rgb(u8(data, o + 32), u8(data, o + 33), u8(data, o + 34)), 1)
			if rigged then
				local bs, ws = {}, {}
				for j = 0, 3 do
					local w = u8(data, o + 40 + j)
					if w > 0 then table.insert(bs, ids[u8(data, o + 36 + j) + 1]) table.insert(ws, w / 255) end
				end
				em:SetVertexBones(v[i], bs)
				em:SetVertexBoneWeights(v[i], ws)
			end
			o += 44
			if i % 500 == 0 then breathe() end
		end
		for i = 1, h.ni, 3 do
			local a, b, d = u16(data, o) + 1, u16(data, o + 2) + 1, u16(data, o + 4) + 1
			o += 6
			local f = em:AddTriangle(v[a], v[b], v[d])
			em:SetFaceNormals(f, { n[a], n[b], n[d] })
			em:SetFaceUVs(f, { t[a], t[b], t[d] })
			em:SetFaceColors(f, { c[a], c[b], c[d] })
			if i % 1500 == 1 then breathe() end
		end
		local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
		part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Locked = h.m, true, false, false, false, true
		part.Color, part.Material, part.Reflectance = Color3.new(1, 1, 1), LOOK[h.m][1], LOOK[h.m][2]
		part.CFrame = CFrame.new(mid)
		if h.m == "Blossom" or h.m == "Petal" then part.DoubleSided = true end
		if water then
			part.TextureContent, part.DoubleSided = Content.fromObject(skin), true
			local fall = string.find(h.g, "Fall") or string.find(h.g, "Strand") or string.find(h.g, "Stream")
			table.insert(rig.water, { mesh = em, ids = t, uv = uv, speed = if fall then (if string.find(h.g, "Stream") then 0.45 else 1.1) else 0 })
		end
		local set = {}
		for i, b in h.b do
			local bone = Instance.new("Bone")
			bone.Name, bone.CFrame, bone.Parent = head.bones[b].n, CFrame.new(head.bones[b].at - mid), part
			set[i] = { bone, b }
		end
		table.insert(rig.sets, set)
		part.Parent = home(h.g)
	end
	-- hidden inside the models: meshes made in code cast no shadow, ordinary parts do
	local shade = root:FindFirstChild("ShadowBlocks") or Instance.new("Folder")
	shade.Name, shade.Parent = "ShadowBlocks", root
	for _ = 1, head.shadows do
		local g = {}
		for j = 1, 13 do g[j] = f32(data, o) o += 4 end
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Locked, p.Material, p.Color = true, false, false, false, true, M.SmoothPlastic, rgb(60, 60, 62)
		p.Size, p.CFrame = Vector3.new(g[10], g[11], g[12]), CFrame.fromMatrix(Vector3.new(g[1], g[2], g[3]), Vector3.new(g[4], g[5], g[6]), Vector3.new(g[7], g[8], g[9]))
		p.Parent = shade
		if g[13] > 0 then table.insert(rig.bits, { p, p.CFrame, g[13] }) end
	end
	return rig
end

return function()
	local old = workspace:FindFirstChild("CelestialDragonSanctuary")
	if old then old:Destroy() end
	local root = Instance.new("Model")
	root.Name, root.Parent = "CelestialDragonSanctuary", workspace
	local skin = flow()
	return { root = root, dragon = load(script.Parent.dragon, root, skin), island = load(script.Parent.island, root, skin) }
end
