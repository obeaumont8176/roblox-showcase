-- Celestial VFX test. Client only. To remove it, stop the game and delete the CelestialVFXTest folder.
-- One button (top right) plays the sequence on your own character, then puts everything back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local root = script.Parent
local Config = require(root.Config)
local Util = require(root.Util)
local Stage = require(root.Stage)
local Performer = require(root.Performer)
local Audio = require(root.Audio)

local T, C = Config.Time, Config.Color
local key, smooth = Util.key, Util.smooth
local player = Players.LocalPlayer
local STEP = "CelestialVFX"

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "CelestialVFXTest", false, false
local button = Instance.new("TextButton")
button.Name = "Play"
button.AnchorPoint, button.Position, button.Size = Vector2.new(1, 0), UDim2.new(1, -16, 0, 12), UDim2.fromOffset(150, 40)
button.BackgroundColor3, button.TextColor3 = Color3.fromRGB(24, 26, 52), Color3.new(1, 1, 1)
button.Font, button.TextSize, button.Text, button.Active = Enum.Font.GothamMedium, 16, "Preparing...", false
button.AutoButtonColor = false
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 8)
round.Parent = button
button.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local prepStart = os.clock()
local stage = Stage.build()
local audio = Audio.build()
audio.folder.Parent = root
print(("[CelestialVFX] ready in %.1f s"):format(os.clock() - prepStart))

-- Remembers a property the first time it is changed, so restore() can put every one of them back.
local saved = {}
local function change(object: Instance, property: string, value: any)
	local list = saved[object]
	if not list then
		list = {}
		saved[object] = list
	end
	if list[property] == nil then list[property] = object[property] end
	object[property] = value
end
local function original(object: Instance, property: string): any
	local list = saved[object]
	return if list and list[property] ~= nil then list[property] else object[property]
end
local function restore()
	for object, list in saved do
		for property, value in list do object[property] = value end
	end
	table.clear(saved)
end

-- A fingerprint of everything the effect may touch; compared before and after each run.
local function fingerprint(camera: Camera): string
	local f = { #workspace:GetDescendants(), #Lighting:GetDescendants(), #gui.Parent:GetDescendants(), #root:GetDescendants(), tostring(camera.CameraType), tostring(camera.CameraSubject), ("%.3f"):format(camera.FieldOfView) }
	for _, p in { "Brightness", "Ambient", "OutdoorAmbient", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation", "ClockTime", "FogEnd" } do table.insert(f, tostring(Lighting[p])) end
	for _, e in Lighting:GetDescendants() do
		if e:IsA("PostEffect") then table.insert(f, e.Name .. tostring(e.Enabled)) elseif e:IsA("Atmosphere") then table.insert(f, tostring(e.Density)) end
	end
	local floor = workspace:FindFirstChild(Config.FloorName)
	if floor then table.insert(f, tostring(floor.LocalTransparencyModifier) .. tostring(floor.CFrame)) end
	return table.concat(f, " | ")
end

local running = false
local function run()
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local floor = workspace:FindFirstChild(Config.FloorName)
	if running or not (body and humanoid and humanoid.Health > 0 and floor) then return end
	running = true

	local camera = workspace.CurrentCamera
	local before = fingerprint(camera)
	local cameraStart, fovStart = camera.CFrame, camera.FieldOfView
	local feet = body.Position - Vector3.yAxis * (humanoid.HipHeight + body.Size.Y / 2)
	local look = body.CFrame.LookVector * Vector3.new(1, 0, 1)
	local origin = CFrame.lookAlong(feet, look.Unit)
	local joints = Performer.joints(character)
	local handPart = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or body

	change(body, "Anchored", true)
	change(camera, "CameraType", Enum.CameraType.Scriptable)
	change(camera, "FieldOfView", fovStart)
	change(button, "Visible", false)
	stage.color.Parent, stage.bloom.Parent, stage.depth.Parent = Lighting, Lighting, Lighting
	stage.silhouette.Adornee = character
	stage.silhouette.Parent = stage.folder
	if not stage.tiles then stage:buildTiles(floor, origin.Position) end
	stage.folder.Parent = workspace

	local clock, last = 0, 0
	local ended = false
	local conns = {}

	local function finish()
		if ended then return end
		ended = true
		RunService:UnbindFromRenderStep(STEP)
		for _, c in conns do c:Disconnect() end
		audio:stop()
		stage.folder.Parent = nil
		stage.color.Parent, stage.bloom.Parent, stage.depth.Parent = nil, nil, nil
		stage.silhouette.Adornee, stage.silhouette.Parent = nil, nil
		if stage.tiles then
			stage.tiles.folder:Destroy() -- rebuilt next time, because the character may be standing elsewhere
			stage.tiles = nil
		end
		restore()
		running = false
		local after = fingerprint(camera)
		if after == before then
			print("[CelestialVFX] reset check passed")
		else
			warn("[CelestialVFX] reset check FAILED\nbefore: " .. before .. "\nafter:  " .. after)
		end
	end

	local function grade(t: number)
		local dark = Stage.darkness(t)
		local function blend(property, night)
			local day = original(Lighting, property)
			change(Lighting, property, if type(day) == "number" then day + (night - day) * dark else day:Lerp(night, dark))
		end
		local lift = key(t, { { T.Implode, 1 }, { T.Black, 0 }, { T.Nova, 0 }, { T.Nova + 0.1, 1.6 } })
		blend("Brightness", 0)
		blend("Ambient", Color3.new():Lerp(C.NightAmbient, math.min(lift, 1)))
		blend("OutdoorAmbient", Color3.new():Lerp(C.NightAmbient, math.min(lift, 1)))
		blend("EnvironmentDiffuseScale", 0)
		blend("EnvironmentSpecularScale", 0)
		for _, e in Lighting:GetChildren() do
			if e == stage.color or e == stage.bloom or e == stage.depth then continue end
			if e:IsA("PostEffect") then
				if original(e, "Enabled") then change(e, "Enabled", dark < 0.5) end
			elseif e:IsA("Atmosphere") then
				change(e, "Density", original(e, "Density") * (1 - dark))
			end
		end

		local black = t >= T.Impact and t < T.Nova
		stage.bloom.Intensity = if black then 0 else dark * key(t, { { 1.2, 0.6 }, { 4.5, 0.75 }, { T.Awaken + 1.5, 0.95 }, { T.Implode, 0.95 }, { T.Black, 0.5 }, { T.Nova, 1.7 }, { T.Nova + 0.5, 0.9 }, { T.Shatter, 0.8 }, { T.Shatter + 0.05, 1.3 }, { T.Shatter + 0.6, 0.5 } })
		stage.bloom.Size = key(t, { { 2, 30 }, { T.Awaken, 40 }, { T.Nova, 56 }, { T.Shatter, 34 } })
		stage.bloom.Threshold = key(t, { { 2, 1 }, { T.Awaken, 0.95 }, { T.Nova, 1 } })
		stage.color.Contrast = if black then 0.6 else dark * key(t, { { 1.5, 0.12 }, { T.Awaken + 1, 0.2 }, { T.Black, 0.3 }, { T.Nova + 0.1, 0.12 } })
		stage.color.Saturation = if black then -1 else dark * key(t, { { 1.5, 0.12 }, { T.Awaken + 1, 0.22 }, { T.Black, 0 }, { T.Nova + 0.2, 0.2 } })
		stage.color.Brightness = if black then 0 else key(t, { { 0.98, 0 }, { 1.04, 0.1, "out" }, { 1.5, 0 }, { T.Nova, 0.5 }, { T.Nova + 0.22, 0.02, "out" }, { T.Shatter, 0 }, { T.Shatter + 0.04, 0.14, "out" }, { T.Shatter + 0.35, 0 } }) * (if t < T.Nova and t > 2 then 0 else 1)
		stage.depth.FocusDistance, stage.depth.InFocusRadius, stage.depth.NearIntensity = 16, 60, 0
		stage.depth.FarIntensity = key(t, { { 0.3, 0 }, { 1.0, 0.25 }, { 1.7, 0 }, { T.Nova, 0 }, { T.Nova + 0.12, 0.3 }, { T.Shatter - 0.1, 0 } })

		local hide = t >= T.Black and t < T.Settle + 0.25
		change(floor, "LocalTransparencyModifier", if hide then 1 else original(floor, "LocalTransparencyModifier"))
		for _, d in floor:GetChildren() do
			if d:IsA("Decal") then change(d, "LocalTransparencyModifier", if hide then 1 else original(d, "LocalTransparencyModifier")) end
		end

		local sil = stage.silhouette
		-- a faint wash of starlight keeps dark avatars readable, then hardens into the silhouette
		sil.Enabled = t > 0.5 and t < T.Shatter + 0.5
		local ink = key(t, { { T.Implode, 0 }, { T.Black - 0.2, 1 }, { T.Nova + 0.3, 1 }, { T.Shatter, 0 } })
		local wash = 0.3 * smooth(0.5, 1.6, t) * (1 - smooth(T.Shatter - 0.1, T.Shatter + 0.4, t))
		sil.FillColor = key(t, { { T.Awaken, C.Starlight }, { T.Awaken + 1.5, C.Lavender }, { T.Black, C.Lavender } }):Lerp(C.Silhouette, ink)
		sil.OutlineColor = C.SilhouetteEdge
		sil.FillTransparency, sil.OutlineTransparency = 1 - math.max(wash, ink * 0.92), 1 - math.max(wash * 0.8, ink)
		if black then
			local first = t < T.Impact + (T.Nova - T.Impact) * 0.45
			sil.FillColor, sil.FillTransparency = Color3.new(), 0
			sil.OutlineColor, sil.OutlineTransparency = if first then Color3.new(1, 1, 1) else Color3.new(), 0
		end
	end

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
		-- A Scrub attribute on the folder freezes the show at that second, for tuning.
		local scrub = root:GetAttribute("Scrub")
		-- Loading hitches must not skip a beat, so one frame never moves the clock more than 1/20 s.
		clock = if scrub then scrub else clock + math.min(dt, 0.05)
		if clock >= T.Finish or character.Parent == nil or humanoid.Health <= 0 then
			finish()
			return
		end
		local cf, fov = Performer.camera(clock, origin, cameraStart, fovStart)
		camera.CFrame, camera.FieldOfView = cf, fov
		grade(clock)
		stage:update(clock, origin, cf, camera.ViewportSize, fov, handPart.Position + handPart.CFrame.UpVector * -0.75)
		if scrub then audio:stop() else audio:update(clock) end
		last = clock
	end)
	table.insert(conns, RunService.PreSimulation:Connect(function() Performer.pose(joints, last) end))
end

button.Activated:Connect(run)
button.Text, button.Active, button.AutoButtonColor = "Play black hole", true, true
