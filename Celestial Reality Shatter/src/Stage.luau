--!native
--!optimize 2
-- Everything you see. build() makes the objects once; update(t) places them for that moment.
-- A = crisp structure, B = soft glow and depth.
local AssetService = game:GetService("AssetService")
local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Textures = require(script.Parent.Textures)
local Meshes = require(script.Parent.Meshes)

local T, S, C = Config.Time, Config.Scale, Config.Color
local key, smooth = Util.key, Util.smooth
local TAU = 2 * math.pi
local CLEAR = 1
local FAR = CFrame.new(0, -5000, 0)

local Stage = {}
Stage.__index = Stage

local function glow(part: MeshPart, texture: Content, white: Content, strength: number, tint: Color3?)
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = CLEAR
	local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = texture, EmissiveMask = white })
	s.AlphaMode = Enum.AlphaMode.Transparency
	s.EmissiveStrength = strength
	s.EmissiveTint = tint or C.White
	s.Parent = part
	return { part = part, skin = s, base = part.Size }
end

-- alpha 0 hides; anything else shows. The tiny floor keeps the part in the soft-transparency pass.
local function set(o, cf: CFrame, sx: number, sy: number, alpha: number)
	if alpha <= 0.004 then
		o.part.Transparency = CLEAR
		return
	end
	o.part.Transparency = math.max(1 - alpha, 0.02)
	o.part.CFrame = cf
	o.part.Size = Vector3.new(math.min(o.base.X * sx, 2048), math.min(o.base.Y * sy, 2048), o.base.Z)
end

function Stage.build()
	local self = setmetatable({}, Stage)
	local rng = Random.new(1915)
	local folder = Instance.new("Folder")
	folder.Name = "CelestialVFX_Runtime"
	self.folder = folder
	local tex = Textures.build()

	local quad = Meshes.quad()
	local ring = Meshes.ring(0.0045, 0.05)
	local function add(part, texture, strength, tint)
		local o = glow(part, texture, tex.White, strength, tint)
		o.part.Parent = folder
		return o
	end
	local function plane(texture, strength, tint) return add(quad:Clone(), texture, strength, tint) end
	local function hoop(strength, tint) return add(ring:Clone(), tex.Ribbon, strength, tint) end

	-- sky
	local dome = Meshes.dome()
	self.dome = add(dome, tex.Nebula, 1)
	self.starsNear = add(Meshes.stars(420, 0.0022, rng), tex.Streak, 3)
	self.starsFar = add(Meshes.stars(900, 0.0011, rng), tex.Streak, 2)

	-- hand: A = star, two sigil rings, tethers. B = halo, light, wide soft tethers.
	self.handStar = plane(tex.Flare, 6, C.Ice)
	self.handGlow = plane(tex.Glow, 2.5, C.Cyan)
	self.sigilA, self.sigilB = hoop(4, C.Cyan), hoop(3, C.Lavender)
	local anchor = Instance.new("Part")
	anchor.Name, anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = "Anchor", true, false, false, false
	anchor.Transparency, anchor.Size = 1, Vector3.one
	anchor.Parent = folder
	self.handAtt = Instance.new("Attachment")
	self.handAtt.Parent = anchor
	self.tethers = {}
	for i = 1, 4 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = anchor, anchor
		for layer = 1, 2 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a0, a1
			beam.LightEmission, beam.LightInfluence, beam.Segments, beam.FaceCamera = 1, 0, 60, true
			beam.Color = ColorSequence.new(if layer == 1 then C.White else C.Cyan, if layer == 1 then C.Ice else C.Violet)
			beam.Brightness = if layer == 1 then 3 else 1.2
			beam.Enabled = false
			beam.Parent = anchor
			table.insert(self.tethers, { beam = beam, a0 = a0, a1 = a1, lane = i - 2.5, soft = layer == 2 })
		end
	end
	local function light(color, range)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, 0, false
		return l
	end
	self.handLight = light(C.Cyan, 18)
	self.handLight.Parent = self.handAtt
	self.floorAtt, self.rimAtt = Instance.new("Attachment"), Instance.new("Attachment")
	self.floorAtt.Parent, self.rimAtt.Parent = anchor, anchor
	self.floorLight, self.rimLight = light(C.Violet, 60), light(C.Ice, 40)
	self.floorLight.Parent, self.rimLight.Parent = self.floorAtt, self.rimAtt

	-- core star and galaxy: A = 10 bands of streaks, B = painted arms, haze and glow
	self.coreGlow, self.coreFlare, self.coreHot = plane(tex.Glow, 2, C.Cyan), plane(tex.Flare, 8, C.Ice), plane(tex.Glow, 6, C.White)
	self.haze, self.arms = plane(tex.Galaxy, 0.8, C.Violet), plane(tex.Galaxy, 1.7)
	self.bands = {}
	local edges = { 0.07, 0.16, 0.26, 0.37, 0.48, 0.6, 0.73, 0.88, 1.05, 1.28, 1.6 }
	for i = 1, 10 do
		local bias = if i <= 8 then 0.93 else 0.75
		table.insert(self.bands, {
			o = add(Meshes.streaks(300 + i * 35, edges[i], edges[i + 1], Textures.ArmTwist, bias, rng), tex.Streak, 4.5),
			r = (edges[i] + edges[i + 1]) / 2,
			delay = rng:NextNumber(0, 0.5),
		})
	end

	-- floor cracks: every ring mesh already holds a crisp line (A) and a soft halo (B)
	local sites = { Vector2.new(5, -4), Vector2.new(-7, 3), Vector2.new(4, 8) }
	for _ = 1, 110 do
		local r, a = 13 + (S.CrackRadius * 1.05 - 13) * rng:NextNumber() ^ 0.75, rng:NextNumber(0, TAU)
		table.insert(sites, Vector2.new(math.cos(a), math.sin(a)) * r)
	end
	self.cracks = {}
	for _, part in Meshes.web(Util.voronoi(sites, S.CrackRadius * 1.1, S.CrackRadius * 1.1), 12, S.CrackRadius, 0.13, 1.3, 0.5, rng, function(p) return p.Y < -8 and p.Y > -30 and math.abs(p.X) < 26 end) do
		table.insert(self.cracks, add(part, tex.Ribbon, 3, C.Violet))
	end

	-- black hole
	local ball = Instance.new("Part")
	ball.Name, ball.Shape, ball.Material, ball.Color = "Horizon", Enum.PartType.Ball, Enum.Material.Neon, Color3.new()
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Transparency = 1
	ball.Parent = folder
	self.ball = ball
	-- both layers share one live mesh per image: B = soft plasma, A = thin bright filaments just in front
	local images = Meshes.lens(S.Incline)
	self.lens = {}
	for _, name in { "under", "direct" } do
		local image = images[name]
		local front = image.part:Clone()
		table.insert(self.lens, { o = add(image.part, tex.Plasma, 2.1), update = image.update, z = 0, a = 1 })
		table.insert(self.lens, { o = add(front, tex.Filament, 5.5), z = 3, a = 0.9 })
	end
	self.photon, self.photon2 = hoop(9, C.White), hoop(5, C.Magenta)
	self.holeGlow, self.holeGlow2 = plane(tex.Glow, 1.6, C.Violet), plane(tex.Glow, 1.2, C.Magenta)

	-- orbiting rock and grit
	self.rocks = {}
	local shapes = { Meshes.rock(rng), Meshes.rock(rng), Meshes.rock(rng) }
	for i = 1, S.RockCount do
		local rock = shapes[i % 3 + 1]:Clone()
		rock.Material, rock.Color = Enum.Material.Slate, Color3.fromRGB(26, 23, 38)
		rock.Size *= rng:NextNumber(7, 22) * (if i % 9 == 0 then 1.7 else 1)
		rock.CFrame = FAR
		rock.Parent = folder
		table.insert(self.rocks, {
			part = rock, r = rng:NextNumber(1.2, 2.7), a = rng:NextNumber(0, TAU), y = rng:NextNumber(-0.16, 0.16),
			axis = rng:NextUnitVector(), spin = rng:NextNumber(0.4, 1.8),
		})
	end

	-- implosion
	self.dashes = {}
	local dash = Meshes.dashes(260, rng)
	for i = 1, 3 do table.insert(self.dashes, add(dash:Clone(), tex.Streak, 5, ({ C.Ice, C.White, C.Lavender })[i])) end
	self.swirl, self.swirl2 = plane(tex.Swirl, 1.3), plane(tex.Swirl, 1.2, C.Violet)
	self.pin, self.pinGlow = plane(tex.Flare, 12, C.Ice), plane(tex.Glow, 3, C.Blue)

	-- impact frames sit right behind the character so the silhouette stays on top
	self.impact1, self.impact2 = plane(tex.Impact1, 3), plane(tex.Impact2, 3)

	-- nova: A = rings, rays, hot core. B = three cloud layers and a glow.
	self.nova = { plane(tex.Nova, 1.5), plane(tex.Nova, 1.9, Color3.fromRGB(255, 190, 255)), plane(tex.Nova, 1.3, C.Lavender) }
	self.rays, self.rays2 = plane(tex.Rays, 3.5), plane(tex.Rays, 2, C.Magenta)
	self.novaCore, self.novaGlow = plane(tex.Glow, 14, C.White), plane(tex.Glow, 3, C.Magenta)
	self.shocks = {}
	for i, tilt in { Vector3.zero, Vector3.zero, Vector3.new(74, 10, -8), Vector3.new(66, -24, 14), Vector3.new(82, 0, 30), Vector3.new(40, 50, 0) } do
		table.insert(self.shocks, { o = hoop(if i <= 2 then 3 else 2.4, if i % 2 == 1 then C.White else C.Lavender), tilt = CFrame.fromEulerAnglesYXZ(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z)), delay = (i - 1) * 0.045 })
	end

	-- sky glass: A = bold cell borders, shard rims and spider cracks. B = misty shard faces and border halo.
	local halfX, halfY = 720, 470
	self.glassHalf = halfX
	local panes = {}
	for i = 1, S.ShardCount do
		local k = (i / S.ShardCount) ^ 0.8
		local a = i * 2.39996 + rng:NextNumber(-0.5, 0.5)
		local p = Vector2.new(math.cos(a) * halfX * 1.25, math.sin(a) * halfY * 1.25) * k
		table.insert(panes, Vector2.new(math.clamp(p.X, -halfX, halfX), math.clamp(p.Y, -halfY, halfY)))
	end
	local cells = Util.voronoi(panes, halfX, halfY)
	local facePart, edgePart, list, move, reset = Meshes.shards(cells, halfX, halfY, 2.2, 1.7)
	self.glassFace, self.glassEdge = add(facePart, tex.Mist, 0.95), add(edgePart, tex.Ribbon, 4, C.Ice)
	self.shardList, self.moveShards, self.resetShards = list, move, reset
	for _, item in list do
		local d = item.center.Magnitude / halfX
		item.delay = 0.3 + d * 0.32 + rng:NextNumber(0, 0.08)
		local out = if item.center.Magnitude > 1 then item.center.Unit else Vector3.yAxis
		item.velocity = out * rng:NextNumber(120, 420) + Vector3.new(0, rng:NextNumber(0, 160), rng:NextNumber(-260, 420))
		item.axis, item.spin = rng:NextUnitVector(), rng:NextNumber(1.5, 5.5)
	end
	self.webParts, self.spiderParts = {}, {}
	for _, part in Meshes.web(cells, 8, halfX, 1.35, 8, 0, rng) do table.insert(self.webParts, add(part, tex.Ribbon, 3.5, C.Ice)) end
	for _, part in Meshes.spider(34, 8, halfX, 0.7, rng) do table.insert(self.spiderParts, add(part, tex.Ribbon, 4, C.White)) end

	-- lens post effects, off until the run starts
	self.color, self.bloom, self.depth = Instance.new("ColorCorrectionEffect"), Instance.new("BloomEffect"), Instance.new("DepthOfFieldEffect")
	self.silhouette = Instance.new("Highlight")
	self.silhouette.Enabled = false
	self.silhouette.DepthMode = Enum.HighlightDepthMode.Occluded
	quad:Destroy() ring:Destroy() dash:Destroy()
	for _, s in shapes do s:Destroy() end
	return self
end

-- Copies of the real floor cut into chunks: 8-stud tiles near the character, 32-stud slabs further out,
-- and four still slabs for the rest, so the grid lines up exactly with the original.
function Stage:buildTiles(floor: BasePart, center: Vector3)
	local rng = Random.new(8)
	local folder = Instance.new("Folder")
	folder.Name = "Tiles"
	local grid = floor:FindFirstChildOfClass("Texture")
	local top = floor.Position.Y + floor.Size.Y / 2
	local corner = floor.Position - floor.Size / 2
	local snap = 32
	local cx = corner.X + math.round((center.X - corner.X) / snap) * snap
	local cz = corner.Z + math.round((center.Z - corner.Z) / snap) * snap
	local parts, homes, info = {}, {}, {}
	local function tile(x0, z0, x1, z1, thick)
		local p = Instance.new("Part")
		p.Size = Vector3.new(x1 - x0, thick, z1 - z0)
		p.Material, p.Color, p.Reflectance = floor.Material, floor.Color, floor.Reflectance
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CFrame = FAR
		if grid then grid:Clone().Parent = p end
		p.Parent = folder
		local home = CFrame.new((x0 + x1) / 2, top - thick / 2, (z0 + z1) / 2)
		table.insert(parts, p)
		table.insert(homes, home)
		local away = (home.Position - center) * Vector3.new(1, 0, 1)
		local d = away.Magnitude
		table.insert(info, {
			dist = d, out = if d > 0.1 then away.Unit else Vector3.xAxis, moves = d > 7 and thick < 10,
			lift = rng:NextNumber(1.5, 8) * (if thick > 2 then 1.3 else 1), push = rng:NextNumber(3, 16),
			axis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.25, 0.25), rng:NextNumber(-1, 1)).Unit,
			turn = rng:NextNumber(0.25, 1.5), jitter = rng:NextNumber(0, 0.22),
		})
	end
	local near, far = 64, 320
	for x = -near, near - 8, 8 do
		for z = -near, near - 8, 8 do tile(cx + x, cz + z, cx + x + 8, cz + z + 8, 1.4) end
	end
	for x = -far, far - 32, 32 do
		for z = -far, far - 32, 32 do
			if x < -near or x >= near or z < -near or z >= near then tile(cx + x, cz + z, cx + x + 32, cz + z + 32, 3.5) end
		end
	end
	local ex, ez = floor.Size.X + corner.X, floor.Size.Z + corner.Z
	tile(corner.X, corner.Z, ex, cz - far, 16)
	tile(corner.X, cz + far, ex, ez, 16)
	tile(corner.X, cz - far, cx - far, cz + far, 16)
	tile(cx + far, cz - far, ex, cz + far, 16)
	self.tiles = { folder = folder, parts = parts, homes = homes, info = info, frames = table.clone(homes), state = "" }
	folder.Parent = self.folder
end

local function tileState(self, name: string)
	local tiles = self.tiles
	if tiles.state == name then return end
	tiles.state = name
	workspace:BulkMoveTo(tiles.parts, if name == "home" then tiles.homes else table.create(#tiles.parts, FAR), Enum.BulkMoveMode.FireCFrameChanged)
end

local DARK = { { 0, 0 }, { 0.15, 0 }, { 1.55, 1 }, { T.Shatter + 0.15, 1 }, { T.Shatter + 1.0, 0 } }
function Stage.darkness(t: number): number return key(t, DARK) end

local SPIN = { { T.Galaxy, 0 }, { T.Tilt, 4.6, "lin" }, { T.Awaken, 8.4, "lin" }, { T.Implode, 15, "lin" }, { T.Black, 21, "in" }, { T.Impact, 22 } }

-- origin: flat CFrame at the character's feet, facing the show. cam: this frame's camera CFrame.
function Stage:update(t: number, origin: CFrame, cam: CFrame, view: Vector2, fov: number, hand: Vector3)
	local elev = math.rad(S.Elevation)
	local eye = origin * CFrame.new(0, 3, 16)
	local core = origin * Vector3.new(0, math.tan(elev) * S.Distance, -S.Distance)
	local B = CFrame.lookAt(core, core * 2 - eye.Position) -- +Z points at the viewer
	local function toward(p: Vector3): CFrame return CFrame.lookAt(p, p * 2 - cam.Position, cam.UpVector) end
	local R = S.HoleRadius
	local flick = math.noise(t * 9, 1) * 0.5

	-- sky
	local novaT = t - T.Nova
	local skyAlpha = key(t, { { 0.15, 0 }, { 1.5, 1 }, { T.Shatter, 1 }, { T.Shatter + 0.02, 0, "snap" } })
	local skyDim = key(t, { { T.Implode, 1 }, { T.Black, 0 }, { T.Nova, 0 }, { T.Nova + 0.06, 2.4, "out" }, { T.Nova + 0.7, 1.5 } })
	local swirlSky = CFrame.Angles(0, 0, t * 0.012)
	local out = CFrame.lookAt(cam.Position, core)
	set(self.dome, out * swirlSky, 1000, 1000, skyAlpha)
	self.dome.part.Size = Vector3.one * 2000
	-- fully opaque once dark: a see-through sky centred on the camera would be drawn over everything else
	if skyAlpha >= 1 then self.dome.part.Transparency = 0 end
	self.dome.skin.EmissiveStrength = skyDim
	self.dome.skin.EmissiveTint = key(t, { { T.Nova, C.White }, { T.Nova + 0.08, Color3.fromRGB(255, 90, 150) } })
	local starAlpha = key(t, { { 1.5, 0 }, { 2.1, 1 }, { T.Implode, 1 }, { T.Black - 0.3, 0 } })
	for i, layer in { self.starsNear, self.starsFar } do
		set(layer, out * CFrame.Angles(0, 0, -t * 0.02 * i), 1, 1, starAlpha)
		if starAlpha > 0.004 then layer.part.Transparency = 0 end
		layer.skin.EmissiveStrength = starAlpha * (4 - i) * (0.85 + 0.15 * math.sin(t * (5 + i * 3)))
		layer.part.Size = Vector3.one * (1960 - i * 60)
	end

	-- hand
	local cast = key(t, { { 0.7, 0 }, { 1.0, 1.7, "out" }, { 1.3, 1 }, { T.Implode, 1 }, { T.Implode + 0.5, 0 } })
	local handFace = toward(hand)
	local warm = key(t, { { T.Awaken, C.Ice }, { T.Awaken + 1.5, C.Lavender } })
	self.handStar.skin.EmissiveTint = warm
	set(self.handStar, handFace * CFrame.Angles(0, 0, t * 0.5), 3.1 * cast * (1 + flick * 0.5), 3.1 * cast, cast)
	set(self.handGlow, handFace * CFrame.new(0, 0, -0.1), 3.2 * cast, 3.2 * cast, 0.75 * cast)
	set(self.sigilA, handFace * CFrame.Angles(1.1, t * 2.2, 0), 0.62 * cast, 0.62 * cast, cast)
	set(self.sigilB, handFace * CFrame.Angles(-0.7, -t * 1.6, 0.6), 0.85 * cast, 0.85 * cast, cast * 0.8)
	self.handAtt.WorldPosition = hand
	self.handLight.Brightness = 0.9 * cast * (1 + flick)
	self.handLight.Color = warm

	-- tethers: reach out at ignition, then a second volley as the galaxy peaks
	local reach = key(t, { { 1.25, 0 }, { 1.75, 1, "out" }, { 2.7, 1 }, { 2.71, 0, "snap" }, { 5.0, 0 }, { 5.4, 1, "out" } })
	local tetherAlpha = key(t, { { 1.25, 1 }, { 2.1, 1 }, { 2.7, 0 }, { 5.0, 0 }, { 5.1, 1 }, { 5.9, 1 }, { 6.5, 0 } })
	-- They end 160 studs along the line to the core: it looks the same as the full distance and keeps the curve smooth.
	local tip = hand:Lerp(core, 160 / (core - hand).Magnitude * math.max(reach, 0.001))
	local forward = (core - hand).Unit
	local span = (tip - hand).Magnitude
	for _, tether in self.tethers do
		local beam, lane = tether.beam, tether.lane
		beam.Enabled = tetherAlpha > 0.01 and reach > 0.01
		if beam.Enabled then
			local wig = math.noise(t * 5, lane) * 0.12
			local bow = (cam.RightVector * (lane * 0.2 - 0.12 + wig) + cam.UpVector * (0.1 + wig * 0.5))
			tether.a0.WorldCFrame = CFrame.fromMatrix(hand, (forward * 0.7 + bow).Unit, cam.LookVector)
			tether.a1.WorldCFrame = CFrame.fromMatrix(tip, (forward - bow * 0.8).Unit, cam.LookVector)
			beam.CurveSize0, beam.CurveSize1 = span * 0.3, span * 0.35
			beam.Width0 = if tether.soft then 0.3 else 0.05
			beam.Width1 = (if tether.soft then 2.6 else 0.45) * reach
			beam.Transparency = NumberSequence.new(1 - tetherAlpha * (if tether.soft then 0.35 else 1), 1 - tetherAlpha * (if tether.soft then 0.05 else 0.5))
		end
	end
	-- galaxy frame: face-on-ish, then tipped almost edge-on
	local tilt = key(t, { { T.Galaxy, 40 }, { 5.2, 34 }, { T.Tilt, 38 }, { T.Awaken + 0.2, 90 - S.Incline } })
	local roll = key(t, { { T.Galaxy, -16 }, { T.Tilt, -14 }, { T.Awaken, S.Roll }, { T.Implode, S.Roll - 3 } })
	local G = B * CFrame.Angles(0, 0, math.rad(roll)) * CFrame.Angles(-math.rad(tilt), 0, 0)
	local spin = -key(t, SPIN)
	local grow = key(t, { { 1.4, 0 }, { T.Galaxy, 0.14 }, { 4.2, 0.82, "out" }, { T.Tilt, 1.05 }, { T.Awaken, 1.5 }, { T.Implode, 1.6 }, { T.Black, 0.02, "in" } })
	local GR = S.GalaxyRadius

	-- core star
	local star = key(t, { { 1.05, 0 }, { 1.35, 1.6, "out" }, { 1.8, 0.8 }, { 4.5, 1.15 }, { T.Tilt, 1.2 }, { T.Awaken - 0.7, 0.35 }, { T.Awaken, 0 } })
	local pulse = 1 + 0.06 * math.sin(t * 11) + flick * 0.08
	set(self.coreGlow, B, 620 * star * pulse, 520 * star * pulse, 0.62 * math.min(star, 1))
	set(self.coreFlare, B * CFrame.new(0, 0, 12), 700 * star * pulse, 360 * star * pulse, math.min(star, 1))
	set(self.coreHot, B * CFrame.new(0, 0, 10), 115 * star * pulse, 95 * star * pulse, math.min(star, 1))
	self.coreGlow.skin.EmissiveTint = key(t, { { 2, C.Cyan }, { 4.5, C.Blue }, { T.Tilt, C.Violet } })
	self.coreHot.skin.EmissiveTint = key(t, { { 3, C.Ice }, { 4.6, Color3.fromRGB(255, 244, 214) } })

	-- B: painted arms and a slower, larger violet haze under them
	local armsAlpha = key(t, { { T.Galaxy, 0 }, { 3.2, 0.95 }, { T.Tilt + 0.7, 0.9 }, { T.Awaken, 0 } })
	set(self.haze, G * CFrame.new(0, 0, -6) * CFrame.Angles(0, 0, spin * 0.55 + 0.7), GR * 2.7 * grow, GR * 2.7 * grow, armsAlpha * 0.4)
	set(self.arms, G * CFrame.Angles(0, 0, spin * 0.62), GR * 2 * grow, GR * 2 * grow, armsAlpha)

	-- A: streak bands sucked in from far outside, then orbiting; inner ones turn faster
	local sucked = key(t, { { T.Implode, 1 }, { T.Black - 0.1, 0.03, "in" } })
	for i, band in self.bands do
		local fall = smooth(T.Galaxy + band.delay * 0.4, T.Galaxy + 2.3 + band.delay, t)
		local pull = 1 + (1 - fall) ^ 2 * 3.2
		local hollow = if band.r < 0.42 then 1 - smooth(T.Tilt + 0.3 + band.r * 2, T.Tilt + 1.4 + band.r * 2, t) else 1
		local a = smooth(T.Galaxy - 0.25, T.Galaxy + 0.5 + band.delay, t) * hollow * (1 - smooth(T.Implode + 0.6, T.Black - 0.15, t))
		if t > T.Awaken then a *= key(t, { { T.Awaken, 1 }, { T.Awaken + 3, 0.55 } }) end
		local peel = smooth(T.Tilt, T.Awaken + 1, t) * band.r * 0.22
		local radius = (if t < T.Galaxy + 3 then 0.82 + 0.23 * smooth(4, T.Tilt, t) else grow) * pull * (1 + peel) * sucked
		if t < T.Galaxy + 3 then radius = GR * math.max(radius, 0.1) else radius = GR * radius end
		local wind = spin * 0.62 - (1 - fall) ^ 2 * 2.4 - math.max(t - 4.5, 0) * 0.11 * (0.55 / (band.r + 0.12) - 0.8)
		set(band.o, G * CFrame.new(0, 0, (i % 3 - 1) * 5 * (1 + peel * 4)) * CFrame.Angles(0, 0, wind), radius, radius, a)
	end

	-- floor cracks race outward, then pulse with the spin
	local floorY = origin * CFrame.new(0, 0.16, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	local crackOut = key(t, { { T.Tilt + 0.1, 0 }, { T.Awaken - 0.5, 13 }, { T.Implode + 0.2, 13 }, { T.Black - 0.2, 0, "in" }, { T.Shatter - 0.1, 0 }, { T.Shatter + 0.18, 13, "out" }, { T.Shatter + 0.45, 0 } })
	for g, crack in self.cracks do
		local a = math.clamp(crackOut - g + 1, 0, 1)
		local wave = 0.72 + 0.28 * math.sin(t * 5.5 - g * 0.75)
		local head = math.clamp(1.6 - math.abs(crackOut - g), 0, 1) -- bright leading edge
		crack.skin.EmissiveStrength = 1.1 * wave + head * 3 + (if t > T.Nova then 4 else 0)
		crack.skin.EmissiveTint = key(t, { { T.Tilt, C.Cyan }, { T.Awaken + 1, Color3.fromRGB(150, 120, 255) }, { T.Shatter - 0.2, C.Ice } })
		set(crack, floorY, 1, 1, a)
	end

	-- black hole
	local mass = key(t, { { T.Awaken - 0.7, 0 }, { T.Awaken + 1.1, 1, "back" } })
	local born = key(t, { { T.Awaken - 0.9, 0 }, { T.Awaken + 0.1, 0.3 }, { T.Awaken + 1.4, 0.92, "out" }, { T.Implode - 0.3, 1.12 }, { T.Implode + 0.15, 1.18 }, { T.Black - 0.1, 0.012, "in" } })
	local alive = smooth(T.Awaken - 0.8, T.Awaken + 0.1, t) * (1 - smooth(T.Black - 0.18, T.Black - 0.08, t))
	local HB = B * CFrame.Angles(0, 0, math.rad(roll))
	local shadow = R * born * math.clamp(mass, 0, 1.05)
	-- the disk is drawn on a plane in front of the ball, so shrink it to line up with the ball behind
	local depth = 1 - (shadow + 4) / S.Distance
	local unit = R * born / Meshes.BCrit * depth -- studs per hole mass
	self.ball.Transparency = if alive > 0.05 and shadow > 1 then 0 else 1
	if self.ball.Transparency == 0 then
		self.ball.CFrame = B
		self.ball.Size = Vector3.one * shadow * 2
	end
	local turn = key(t, { { T.Awaken - 1, 0 }, { T.Implode, 6.2, "lin" }, { T.Black, 10, "in" } })
	for _, lens in self.lens do
		if alive > 0 and lens.update then lens.update(math.clamp(mass, 0, 1.12), turn * 0.2) end
		local s = unit
		set(lens.o, HB * CFrame.new(0, 0, shadow + 4 + lens.z), s, s, alive * lens.a)
	end
	local shimmer = 1 + 0.05 * math.sin(t * 7)
	set(self.photon, HB * CFrame.new(0, 0, shadow + 9), shadow * depth * 1.01, shadow * depth * 1.01, alive * smooth(0.5, 1, mass))
	set(self.photon2, HB * CFrame.new(0, 0, shadow + 8), shadow * depth * 1.085, shadow * depth * 1.085, alive * 0.8 * smooth(0.5, 1, mass))
	set(self.holeGlow, B * CFrame.new(0, 0, -shadow - 30), R * 9 * born * shimmer, R * 6.5 * born * shimmer, alive * 0.42)
	set(self.holeGlow2, B * CFrame.new(0, 0, -shadow - 20), R * 5 * born, R * 4.4 * born * shimmer, alive * 0.4)

	-- rocks drift round the disk, some passing right in front of the horizon
	local rockIn = smooth(T.Awaken - 0.2, T.Awaken + 1.2, t)
	local rocksOn = t > T.Awaken - 0.2 and t < T.Black
	for _, rock in self.rocks do
		if rocksOn then
			local r = rock.r * (1 + (1 - rockIn) * 2.5) * R * (if t > T.Implode then sucked else 1) * 1.05
			local a = rock.a - (t - T.Awaken) * 0.75 / rock.r ^ 1.2 - (1 - sucked) * 3
			local at = HB * CFrame.Angles(-math.rad(90 - S.Incline - 4), 0, 0) * Vector3.new(math.cos(a) * r, math.sin(a) * r, rock.y * R)
			rock.part.CFrame = CFrame.new(at) * CFrame.fromAxisAngle(rock.axis, t * rock.spin)
		elseif rock.part.Position.Y > -4000 then
			rock.part.CFrame = FAR
		end
	end

	-- implosion: dashed rings rushing inward, then only a pinprick and dim arms
	for i, d in self.dashes do
		local k = ((t - T.Implode) * 1.7 + i / 3) % 1
		local on = smooth(T.Implode - 0.1, T.Implode + 0.2, t) * (1 - smooth(T.Black - 0.25, T.Black, t))
		local size = 620 * (1 - k) ^ 1.6 + 20
		set(d, B * CFrame.new(0, 0, 40 + i) * CFrame.Angles(0, 0, -t * 5 - k * 3), size, size, on * math.min(k * 5, 1))
	end
	local arms = key(t, { { T.Implode + 0.3, 0 }, { T.Black - 0.1, 0.9 }, { T.Impact - 0.1, 0.5 }, { T.Impact, 0 } })
	local close = key(t, { { T.Implode + 0.3, 2.2 }, { T.Impact, 1.15 } })
	set(self.swirl, B * CFrame.Angles(0, 0, -t * 1.4), 900 * close, 900 * close, arms * 0.75)
	set(self.swirl2, B * CFrame.new(0, 0, -8) * CFrame.Angles(0, 0, -t * 0.9 + 1), 1250 * close, 1250 * close, arms * 0.5)
	local pin = key(t, { { T.Implode + 0.6, 0 }, { T.Black, 1 }, { T.Impact - 0.06, 0.75 }, { T.Impact, 0 } })
	set(self.pin, B * CFrame.new(0, 0, 50), 190 * pin * pulse, 130 * pin * pulse, pin)
	set(self.pinGlow, B * CFrame.new(0, 0, 45), 200 * pin, 200 * pin, pin * 0.5)

	-- impact frames
	local gap = T.Nova - T.Impact
	local one, two = t >= T.Impact and t < T.Impact + gap * 0.45, t >= T.Impact + gap * 0.45 and t < T.Nova
	if one or two then
		local depth = 26
		local h = 2 * depth * math.tan(math.rad(fov) / 2) * 1.35
		local aim = cam:PointToObjectSpace(core)
		local at = cam * CFrame.new(aim.X / -aim.Z * depth, aim.Y / -aim.Z * depth, -depth)
		local wide = math.max(h * 2, h * view.X / view.Y * 1.1)
		set(self.impact1, at, wide, wide / 2, if one then 1 else 0)
		set(self.impact2, at, wide, wide / 2, if two then 1 else 0)
	else
		self.impact1.part.Transparency, self.impact2.part.Transparency = CLEAR, CLEAR
	end

	-- nova
	local boom = if novaT < 0 then 0 else 1 - math.exp(-novaT * 4.2)
	local fade = if novaT < 0 then 0 else 1 - smooth(T.Shatter - 0.1, T.Shatter + 0.05, t)
	for i, cloud in self.nova do
		local size = 260 + (1500 + i * 200) * boom
		cloud.skin.EmissiveStrength = key(novaT, { { 0, 5 }, { 0.22, 1.9 }, { 0.8, 1.1 } }) * (1 - i * 0.12)
		set(cloud, B * CFrame.new(0, 0, 60 + i * 25) * CFrame.Angles(0, 0, i * 2.1 + novaT * (0.35 - i * 0.2)), size, size, fade * (if i == 1 then 1 else 0.7))
	end
	local flash = key(novaT, { { 0, 1.5 }, { 0.1, 0.9 }, { 0.35, 0.45 }, { 0.85, 0.2 } }) * fade
	set(self.novaCore, B * CFrame.new(0, 0, 160), 700 * flash + 200 * boom, 700 * flash + 200 * boom, math.min(flash, 1))
	set(self.novaGlow, B * CFrame.new(0, 0, 150), 2000 * boom, 2000 * boom, flash * 0.6)
	set(self.rays, B * CFrame.new(0, 0, 170) * CFrame.Angles(0, 0, novaT * 0.25), 2000 * (0.35 + boom), 2000 * (0.35 + boom), flash)
	set(self.rays2, B * CFrame.new(0, 0, 172) * CFrame.Angles(0, 0, 1.3 - novaT * 0.4), 2000 * (0.5 + boom), 2000 * (0.5 + boom), flash * 0.7)
	for i, shock in self.shocks do
		local s = novaT - shock.delay
		local size = if s <= 0 then 0 else 60 + 900 * (1 - math.exp(-s * (3.4 - i * 0.25)))
		set(shock.o, B * CFrame.new(0, 0, 180) * shock.tilt, size, size, if s <= 0 then 0 else fade * (1 - smooth(0.45, 0.95, s) * 0.6))
	end

	-- sky glass, square to the core, near enough to fill an ultra-wide screen
	local glassCF = CFrame.lookAt(eye.Position, core) * CFrame.new(0, 0, -300)
	local glassOn = smooth(T.Shatter - 0.32, T.Shatter - 0.04, t) * (if t < T.Settle then 1 else 0)
	set(self.glassFace, glassCF, 1, 1, glassOn)
	if glassOn >= 1 then self.glassFace.part.Transparency = 0.02 end
	self.glassFace.skin.EmissiveStrength = key(t, { { T.Shatter - 0.3, 1.7 }, { T.Shatter + 0.3, 1.0 }, { T.Settle, 0.55 } })
	local breaking = t - T.Shatter
	set(self.glassEdge, glassCF, 1, 1, smooth(0.2, 0.32, breaking) * (if t < T.Settle then 1 else 0))
	self.glassEdge.skin.EmissiveStrength = key(breaking, { { 0.25, 2.8 }, { 0.6, 1.2 }, { 1.2, 0.7 } })
	local webFront = key(breaking, { { 0, 0 }, { 0.24, 9, "out" } })
	local webAlpha = 1 - smooth(0.3, 0.48, breaking)
	for g = 1, 8 do
		local a = math.clamp(webFront - g + 1, 0, 1) * webAlpha
		set(self.webParts[g], glassCF * CFrame.new(0, 0, 7), 1, 1, if breaking > 0.05 then a else 0)
		set(self.spiderParts[g], glassCF * CFrame.new(0, 0, 9), 1, 1, math.clamp(webFront * 1.5 - g + 1, 0, 1) * webAlpha * 0.9)
	end
	if breaking > 0.3 and t < T.Settle then
		self.shardsMoved = true
		self.moveShards(function(item)
			local s = breaking - item.delay
			if s <= 0 then return nil end
			local e = s + s * s * 0.9
			local p = item.center + item.velocity * e * 1.25 + Vector3.new(0, -430 * s * s, 0)
			return CFrame.new(p) * CFrame.fromAxisAngle(item.axis, item.spin * s), 1 - smooth(0.55, 1.05, s)
		end)
	elseif self.shardsMoved then
		self.shardsMoved = false
		self.resetShards()
	end

	-- floor tiles stand in for the real floor from the black beat until it has settled
	if t < T.Black or t >= T.Settle + 0.25 then
		tileState(self, "away")
	elseif t < T.Shatter - 0.02 then
		tileState(self, "away") -- open space below, so the nova fills the whole view
	else
		local tiles = self.tiles
		tiles.state = "moving"
		for i, info in tiles.info do
			if info.moves then
				local start = T.Shatter + 0.08 + info.dist / 320 * 0.55
				local up = smooth(start, start + 0.55, t)
				local back = smooth(T.Settle - 0.95 + info.jitter, T.Settle - 0.12 + info.jitter * 0.4, t)
				local e = up * (1 - back)
				local hover = math.sin(t * 3 + i) * 0.6
				local near = math.min(info.dist / 40, 1)
				tiles.frames[i] = CFrame.new(info.out * info.push * e * near + Vector3.yAxis * ((info.lift + hover) * near) * e) * tiles.homes[i] * CFrame.fromAxisAngle(info.axis, info.turn * e * near)
			end
		end
		workspace:BulkMoveTo(tiles.parts, tiles.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	-- ground bounce and rim light
	local dark = Stage.darkness(t)
	self.floorAtt.WorldPosition = origin * Vector3.new(0, 9, -14)
	self.rimAtt.WorldPosition = origin * Vector3.new(-3, 9, 9)
	local bounce = key(t, { { 1.2, 0 }, { 2.4, 0.16 }, { T.Tilt, 0.22 }, { T.Awaken + 1.5, 0.42 }, { T.Implode, 0.42 }, { T.Black - 0.2, 0 }, { T.Nova, 0 }, { T.Nova + 0.05, 1, "out" }, { T.Shatter, 0.45 }, { T.Shatter + 0.8, 0 } })
	self.floorLight.Brightness = bounce * (1 + flick * 0.35)
	self.floorLight.Color = key(t, { { 2, C.Cyan }, { T.Tilt, C.Blue }, { T.Awaken + 1.5, C.Violet }, { T.Nova, C.Magenta } })
	self.rimLight.Brightness = dark * key(t, { { 1, 0 }, { 2, 0.12 }, { T.Implode, 0.16 }, { T.Black, 0.02 }, { T.Nova, 0.02 }, { T.Nova + 0.1, 0.3 } })
	self.rimLight.Color = key(t, { { T.Awaken, C.Ice }, { T.Awaken + 1.5, C.Lavender } })
end

return Stage
