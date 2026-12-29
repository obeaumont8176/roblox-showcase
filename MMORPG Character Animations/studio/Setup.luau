-- Run once in Studio's Edit mode: require(game.ReplicatedStorage.MMO.Setup)()
-- Makes the R15 adventurer, the sword, the key bindings and the test course. Safe to run again: it replaces its own work.
local MMO = script.Parent
local V, RGB = Vector3.new, Color3.fromRGB
local SKIN, CLOTH, CLOTH2, LEATHER, DARK, GOLD, HAIR, STEEL = RGB(229, 178, 140), RGB(38, 104, 128), RGB(28, 74, 96), RGB(122, 78, 50), RGB(188, 160, 120), RGB(222, 174, 76), RGB(84, 50, 34), RGB(214, 224, 234)

local function part(parent, name, size, colour, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, size, colour, material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.Parent = parent
	return p
end
local function weld(a, b, offset, name)
	local w = Instance.new("Weld")
	w.Name, w.Part0, w.Part1, w.C0 = name or "GearWeld", a, b, offset
	w.Parent = b
	b.CFrame = a.CFrame * offset
	return w
end

local function character()
	local desc = Instance.new("HumanoidDescription")
	for _, k in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do desc[k .. "Color"] = SKIN end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	m.Name = "StarterCharacter"
	for _, d in m:GetDescendants() do
		if d:IsA("BodyColors") or d:IsA("Clothing") or d:IsA("Accessory") or d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	local paint = { UpperTorso = CLOTH, LowerTorso = DARK, RightUpperArm = CLOTH2, LeftUpperArm = CLOTH2, RightLowerArm = LEATHER, LeftLowerArm = LEATHER,
		RightUpperLeg = DARK, LeftUpperLeg = DARK, RightLowerLeg = LEATHER, LeftLowerLeg = LEATHER, RightFoot = RGB(74, 46, 32), LeftFoot = RGB(74, 46, 32) }
	for name, c in paint do m[name].Color = c if m[name]:IsA("MeshPart") then m[name].TextureID = "" end end
	local gear = Instance.new("Model")
	gear.Name, gear.Parent = "Gear", m
	local function add(on, name, size, colour, at) return weld(m[on], part(gear, name, size, colour), typeof(at) == "CFrame" and at or CFrame.new(at)) end
	add("LowerTorso", "Belt", V(2.04, 0.3, 1.06), LEATHER, V(0, 0.1, 0))
	add("LowerTorso", "Buckle", V(0.42, 0.36, 0.1), GOLD, V(0, 0.1, -0.55))
	add("UpperTorso", "Trim", V(0.22, 1.5, 0.06), GOLD, V(0, 0, -0.51))
	add("UpperTorso", "Collar", V(1.3, 0.2, 1.08), GOLD, V(0, 0.8, 0))
	add("UpperTorso", "Strap", V(0.3, 2.1, 0.05), LEATHER, CFrame.new(0, 0, -0.505) * CFrame.Angles(0, 0, math.rad(-42)))
	for _, s in { "Right", "Left" } do
		local k = if s == "Right" then 1 else -1
		add(s .. "UpperArm", "Pad", V(1.14, 0.34, 1.14), GOLD, V(0.02 * k, 0.5, 0))
		add(s .. "LowerArm", "Cuff", V(1.08, 0.18, 1.08), GOLD, V(0, 0.18, 0))
		add(s .. "LowerLeg", "BootTop", V(1.07, 0.2, 1.05), GOLD, V(0, 0.28, 0))
	end
	-- hair: chunky blocks that frame the face
	add("Head", "HairTop", V(1.3, 0.3, 1.3), HAIR, V(0, 0.6, 0.02))
	add("Head", "HairBack", V(1.3, 0.95, 0.28), HAIR, V(0, 0.2, 0.56))
	add("Head", "HairRight", V(0.16, 0.62, 0.95), HAIR, V(0.6, 0.32, 0.22))
	add("Head", "HairLeft", V(0.16, 0.62, 0.95), HAIR, V(-0.6, 0.32, 0.22))
	add("Head", "Fringe", V(0.8, 0.26, 0.18), HAIR, CFrame.new(0.2, 0.44, -0.6) * CFrame.Angles(0, 0, math.rad(-9)))
	add("Head", "Fringe", V(0.42, 0.34, 0.18), HAIR, CFrame.new(-0.42, 0.42, -0.6) * CFrame.Angles(0, 0, math.rad(12)))

	local sword = Instance.new("Model")
	sword.Name, sword.Parent = "Sword", m
	local grip = part(sword, "Handle", V(0.16, 0.18, 0.9), LEATHER)
	local function bit_(name, size, colour, at, material) return weld(grip, part(sword, name, size, colour, material), CFrame.new(at)), sword[name] end
	bit_("Guard", V(0.24, 0.95, 0.18), GOLD, V(0, 0, -0.42))
	bit_("Pommel", V(0.28, 0.28, 0.24), GOLD, V(0, 0, 0.5))
	local _, blade = bit_("Blade", V(0.09, 0.36, 3.0), STEEL, V(0, 0, -2.0), Enum.Material.Metal)
	bit_("Tip", V(0.09, 0.2, 0.3), STEEL, V(0, 0, -3.62), Enum.Material.Metal)
	bit_("Fuller", V(0.11, 0.08, 2.5), RGB(150, 168, 186), V(0, 0, -1.8), Enum.Material.Metal)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position, a0.Parent, a1.Parent = V(0, 0, 0.9), V(0, 0, -1.7), blade, blade
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.LightEmission, trail.FaceCamera, trail.Enabled = a0, a1, 0.16, 0.6, false, false
	trail.Color = ColorSequence.new(RGB(214, 240, 255), RGB(120, 190, 235))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	trail.Parent = blade
	local hand, back = Instance.new("Attachment"), Instance.new("Attachment")
	hand.Name, hand.CFrame, hand.Parent = "HandSpot", CFrame.new(0, -0.03, 0), m.RightHand
	back.Name, back.CFrame, back.Parent = "BackSpot", CFrame.lookAlong(V(1.0, 1.24, 0.66), V(-0.54, -0.84, 0.02), V(0.84, -0.54, 0)), m.UpperTorso
	weld(m.UpperTorso, grip, back.CFrame, "SwordGrip")
	local old = game.StarterPlayer:FindFirstChild("StarterCharacter")
	if old then old:Destroy() end
	m:PivotTo(CFrame.new(0, 3.2, 0))
	m.Parent = game.StarterPlayer
	return m
end

local KEYS = { Sprint = { "LeftShift", "ButtonL3" }, Crouch = { "C", "ButtonB" }, Evade = { "Q", "ButtonR1" }, Light = { "MouseLeftButton", "ButtonR2" }, Heavy = { "R", "ButtonY" },
	Block = { "F", "ButtonL2" }, Equip = { "E", "DPadUp" }, Guard = { "T", "ButtonR3" }, Walk = { "Z", "DPadDown" } }
local function inputs()
	local old = MMO:FindFirstChild("Inputs")
	if old then old:Destroy() end
	local folder, context = Instance.new("Folder"), Instance.new("InputContext")
	folder.Name, context.Name, context.Parent = "Inputs", "Movement", folder
	for name, keys in KEYS do
		local action = Instance.new("InputAction")
		action.Name, action.Type, action.Parent = name, Enum.InputActionType.Bool, context
		for i, key in keys do
			local b = Instance.new("InputBinding")
			b.Name, b.KeyCode, b.Parent = if i == 1 then "Keyboard" else "Gamepad", Enum.KeyCode[key], action
		end
	end
	folder.Parent = MMO
	local gui, label = Instance.new("ScreenGui"), Instance.new("TextLabel")
	gui.Name, gui.ResetOnSpawn = "Controls", false
	label.AnchorPoint, label.Position, label.Size, label.BackgroundTransparency = Vector2.new(0, 1), UDim2.new(0, 16, 1, -16), UDim2.fromOffset(300, 190), 1
	label.Font, label.TextSize, label.TextColor3, label.TextStrokeTransparency = Enum.Font.GothamMedium, 14, Color3.new(1, 1, 1), 0.6
	label.TextXAlignment, label.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Bottom
	label.Text = "Shift  sprint\nC  crouch, or slide while sprinting\nQ  roll, or dodge in guard\nE  draw or put away sword\nClick  attack     R  heavy     F  block\nT  guard stance (sword out)\nZ  walk"
	label.Parent = gui
	local g = game.StarterGui:FindFirstChild("Controls")
	if g then g:Destroy() end
	gui.Parent = game.StarterGui
end

local function course()
	local old = workspace:FindFirstChild("Course")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Course"
	local function block(name, size, at, colour)
		local p = part(f, name, size, colour or RGB(120, 132, 150))
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Position = true, true, true, true, at
		return p
	end
	for i = 1, 6 do block("Step", V(12, i, 4), V(-40, i / 2, -20 - i * 4)) end
	block("Tower", V(16, 34, 16), V(40, 17, -48))
	local truss = Instance.new("TrussPart")
	truss.Name, truss.Size, truss.Position, truss.Anchored, truss.Color, truss.Parent = "Ladder", V(2, 36, 2), V(40, 18, -39), true, RGB(150, 112, 74), f
	block("PoolWall", V(44, 10, 2), V(0, 5, -101)) block("PoolWall", V(44, 10, 2), V(0, 5, -143))
	block("PoolWall", V(2, 10, 40), V(-21, 5, -122)) block("PoolWall", V(2, 10, 40), V(21, 5, -122))
	block("PoolRamp", V(12, 1, 24), V(0, 4.6, -90)).CFrame = CFrame.new(0, 4.6, -90) * CFrame.Angles(math.rad(24), 0, 0)
	f.Parent = workspace
	workspace.Terrain:FillBlock(CFrame.new(0, 4.5, -122), V(40, 9, 40), Enum.Material.Water)
	local spawn_ = Instance.new("SpawnLocation")
	spawn_.Size, spawn_.Position, spawn_.Anchored, spawn_.Transparency, spawn_.CanCollide, spawn_.Neutral, spawn_.Duration, spawn_.Parent = V(6, 1, 6), V(0, -0.45, 0), true, 1, false, true, 0, f
	workspace.Baseplate.Color = RGB(108, 118, 134)
end

return function()
	character()
	inputs()
	course()
	local L = game.Lighting
	L.Brightness, L.ClockTime, L.GeographicLatitude, L.ShadowSoftness, L.GlobalShadows = 2.6, 14.25, -10, 0.2, true
	L.Ambient, L.OutdoorAmbient, L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = RGB(120, 124, 138), RGB(140, 146, 162), 0.6, 0.4
	game.StarterPlayer.EnableMouseLockOption = false
	return "ready"
end