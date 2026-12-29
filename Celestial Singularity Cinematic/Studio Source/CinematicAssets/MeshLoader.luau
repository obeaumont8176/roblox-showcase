-- Turns the Blender export (MeshData) into MeshParts. Made on the spot, so nothing is uploaded to an account.
local AssetService, Encoding, Http = game:GetService("AssetService"), game:GetService("EncodingService"), game:GetService("HttpService")
return function(data: Instance)
	local parts = data:GetChildren() table.sort(parts, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
	local s = {} for i, p in parts do s[i] = p.Value end
	local b = Encoding:Base64Decode(buffer.fromstring(table.concat(s))) local o = 0
	while buffer.readu8(b, o) ~= 10 do o += 1 end
	local head, out = Http:JSONDecode(buffer.readstring(b, 0, o)), {} o += 1
	local function v3(i) return Vector3.new(buffer.readf32(b, i), buffer.readf32(b, i + 4), buffer.readf32(b, i + 8)) end
	for _, h in head do
		local em = AssetService:CreateEditableMesh() assert(em, "Roblox refused a mesh: switch on Allow Mesh / Image APIs in Game Settings > Security")
		local lo, hi, ids = Vector3.one * 1e9, Vector3.one * -1e9, table.create(h.v)
		for i = 0, h.v - 1 do local p = v3(o + i * 12) lo, hi = lo:Min(p), hi:Max(p) end
		local mid = (lo + hi) / 2
		for i = 0, h.v - 1 do ids[i] = em:AddVertex(v3(o + i * 12) - mid) end
		o += h.v * 12 local nrm = o + h.t * 6
		for i = 0, h.t - 1 do
			local f = em:AddTriangle(ids[buffer.readu16(b, o + i * 6)], ids[buffer.readu16(b, o + i * 6 + 2)], ids[buffer.readu16(b, o + i * 6 + 4)])
			if f then local n = em:AddNormal(v3(nrm + i * 12)) em:SetFaceNormals(f, { n, n, n }) end
		end
		o = nrm + h.t * 12
		local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em)) assert(result == Enum.CreateContentResult.Success, h.n .. ": " .. tostring(result)) em:Destroy()
		local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Locked = h.n, true, false, false, false, false, true
		out[h.n] = { part = p, size = p.Size, mid = mid }
	end
	return out
end