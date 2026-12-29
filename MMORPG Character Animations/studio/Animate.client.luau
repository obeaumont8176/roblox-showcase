--!strict
-- Player character: reads input, moves the character, and tells Motion what to show. Its name replaces Roblox's default Animate script.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local MMO = game:GetService("ReplicatedStorage"):WaitForChild("MMO")
local Motion = require(MMO:WaitForChild("Motion"))
local Clips = require(MMO:WaitForChild("Clips"))
local inputs = MMO:WaitForChild("Inputs"):WaitForChild("Movement")
local equipRemote = MMO:WaitForChild("Equip") :: RemoteEvent

local player = Players.LocalPlayer
local character = script.Parent
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local animator = humanoid:WaitForChild("Animator") :: Animator

local WALK, RUN, SPRINT, CROUCH, BLOCK, CLIMB = 7, 16, 24, 5, 7, 6
local ACCEL, JUMP_SPEED = 60, 53
local SLIDE_FROM, SLIDE_TO, SLIDE_TIME = 32, 12, 0.85

local motion = Motion.new(animator)
local mode = "Move" -- Move, Air, Slide, Roll, Dodge, Attack, Block, Hurt, Down, Dead, Climb, Swim
local crouch, armed, guard, walkOnly = false, false, false, false
local speed, airTime, fallSpeed, combo, comboUntil, queued = 0, 0, 0, 0, 0, nil :: string?
local clockIn = 0 -- seconds in the current mode
local conns = {} :: { RBXScriptConnection }

-- one constraint drives rolls, slides and lunges; it is off the rest of the time so normal movement is untouched
local att = Instance.new("Attachment")
att.Name, att.Parent = "DriveAttachment", root
local drive = Instance.new("LinearVelocity")
drive.Name, drive.Attachment0, drive.RelativeTo = "Drive", att, Enum.ActuatorRelativeTo.World
drive.VelocityConstraintMode, drive.PrimaryTangentAxis, drive.SecondaryTangentAxis = Enum.VelocityConstraintMode.Plane, Vector3.xAxis, Vector3.zAxis
drive.ForceLimitsEnabled = false
drive.Enabled, drive.Parent = false, root
local push = nil :: ((number) -> Vector3?)?

local function flat(v: Vector3) return Vector3.new(v.X, 0, v.Z) end
local function heading() local d = flat(humanoid.MoveDirection) return if d.Magnitude > 0.1 then d.Unit else nil end
local function face(d: Vector3) root.CFrame = CFrame.lookAlong(root.Position, d) end
local function held(name) return (inputs:FindFirstChild(name) :: any):GetState() end

local function setMode(m: string)
	if mode == "Dead" then return end
	mode, clockIn = m, 0
	push, drive.Enabled = nil, false
	humanoid.AutoRotate = m == "Move" and not guard or m == "Air" and not guard
end
local function toMove(fade: number?) setMode("Move") motion:release(fade) end
local function act(m: string, name: string, fade: number?, opts)
	setMode(m)
	opts = opts or {}
	local after = opts.done
	opts.done = function() if after then after() end if mode == m and not opts.hold then setMode("Move") end end
	return motion:play(name, fade, opts)
end
-- slows down along `from` over `time`; stops at walls because it is only a velocity
local function coast(from: Vector3, to: Vector3, time: number)
	clockIn = 0
	push = function(t) return if t < time then from:Lerp(to, (t / time) ^ 0.8) else nil end
end
local function free() return mode == "Move" end
local function grounded() return humanoid.FloorMaterial ~= Enum.Material.Air end

local function setCrouch(on: boolean)
	if crouch == on then return end
	crouch = on
	if free() and not on and heading() and not guard then motion:play("CrouchToRun", 0.08, { out = 0.1 })
	elseif free() and flat(root.AssemblyLinearVelocity).Magnitude < 2 then motion:play(if on then "CrouchEnter" else "CrouchExit", 0.08, { out = 0.08 }) end
end

local function jump()
	if mode == "Slide" then toMove(0.05) end
	if not (free() or mode == "Block") or not grounded() then return end
	crouch = false
	local fast = speed > 10
	local name, wait = if fast then "JumpRun" else "Jump", if fast then 2 / 30 else 3 / 30
	setMode("Air")
	motion:play(name, 0.05, { next = "Rise" })
	-- the feet leave the ground on the frame the legs push off
	task.delay(wait, function()
		if mode ~= "Air" then return end
		root.AssemblyLinearVelocity = flat(root.AssemblyLinearVelocity) + Vector3.new(0, JUMP_SPEED, 0)
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		airTime, fallSpeed = 0.01, 0
	end)
end

local function slide()
	local dir = heading() or root.CFrame.LookVector
	face(dir)
	setMode("Slide")
	motion:play("SlideStart", 0.06, { out = 0.05, next = "SlideLoop" })
	push = function(t)
		local d = flat(root.CFrame.LookVector)
		-- a little steering, never enough to turn sideways
		local w = heading()
		if w and w:Dot(d) > 0.2 then d = d:Lerp(w, 0.02).Unit face(d) end
		return d * (SLIDE_FROM + (SLIDE_TO - SLIDE_FROM) * math.min(1, t / SLIDE_TIME) ^ 1.5)
	end
end
local function endSlide()
	local go = heading()
	if crouch then act("Slide", "SlideToCrouch", 0.08, { out = 0.12 }) coast(flat(root.AssemblyLinearVelocity), Vector3.zero, 0.25)
	elseif go then speed = SLIDE_TO + 4 toMove(0.08) motion:play("SlideToRun", 0.08, { out = 0.1 })
	else act("Slide", "SlideToStand", 0.08) coast(flat(root.AssemblyLinearVelocity), Vector3.zero, 0.35) end
end

local function evade()
	if not (free() or mode == "Block" or (mode == "Attack" and clockIn > 0.35)) or not grounded() then return end
	crouch = false
	local dir = heading()
	if guard and armed then
		local l = if dir then root.CFrame:VectorToObjectSpace(dir) else Vector3.zAxis
		local name = if math.abs(l.X) > math.abs(l.Z) then (if l.X > 0 then "DodgeRight" else "DodgeLeft") else (if l.Z > 0 then "DodgeBack" else "DodgeForward")
		dir = dir or -flat(root.CFrame.LookVector).Unit
		act("Dodge", name, 0.05)
		local d = dir :: Vector3
		-- still while the legs load, fast while the feet are off the floor, planted on landing
		push = function(t) return if t < 0.05 then Vector3.zero elseif t < 0.3 then d * 30 elseif t < 0.4 then d * 30 * (0.4 - t) / 0.1 else Vector3.zero end
	else
		local d = dir or flat(root.CFrame.LookVector).Unit
		face(d)
		act("Roll", "Roll", 0.08, { out = 0.12 })
		push = function(t) return d * (if t < 0.55 then 24 else 24 + (if heading() then -8 else -20) * math.min(1, (t - 0.55) / 0.15)) end
	end
end

local LIGHT = { { "AttackLight1", 9 }, { "AttackLight2", 8 }, { "AttackLight3", 16 } }
local function attack(kind: string)
	if not armed or not grounded() then return end
	if mode == "Attack" and kind == "Light" and clockIn < comboUntil then queued = kind return end
	if not (free() or mode == "Attack") then return end
	crouch, queued = false, nil
	local dir = heading()
	if dir and not guard then face(dir) end
	local look = flat(root.CFrame.LookVector).Unit
	if kind == "Heavy" then
		combo = 0
		act("Attack", "AttackHeavy", 0.08)
		comboUntil = 1.2
		push = function(t) return if t > 0.6 and t < 0.74 then look * 18 else Vector3.zero end
	else
		combo = combo % 3 + 1
		act("Attack", LIGHT[combo][1], 0.06, { done = function() combo = 0 end })
		comboUntil = if combo == 3 then 0.6 else 0.43
		local lunge = LIGHT[combo][2]
		push = function(t) return if t > 0.12 and t < 0.27 then look * lunge else Vector3.zero end
	end
end

local function equip(on: boolean)
	if armed == on or motion.upper or not (free() or mode == "Air") then return end
	if on then motion:play("Equip", 0.1) else guard = false motion:play("Unequip", 0.1) end
	armed = on
end
motion.onMarker = function(mark: string, name: string)
	if mark == "Attach" then equipRemote:FireServer(true)
	elseif mark == "Stow" then equipRemote:FireServer(false)
	elseif string.find(mark, "Trail") then
		local trail = character:FindFirstChild("Trail", true)
		if trail then (trail :: Trail).Enabled = mark == "TrailOn" end
	end
	character:SetAttribute("LastMarker", name .. "." .. mark)
end

-- Reactions: the server sets the "Reaction" attribute to a clip name and a changing number, such as "Stagger 3"
local function react(name: string)
	if mode == "Dead" or mode == "Down" or mode == "Swim" or mode == "Climb" then return end
	if mode == "Block" and string.sub(name, 1, 3) == "Hit" then
		motion:play("BlockHit", 0.04, { next = "BlockIdle" })
		coast(-flat(root.CFrame.LookVector) * 8, Vector3.zero, 0.2)
		return
	end
	local back = -flat(root.CFrame.LookVector).Unit
	crouch, combo, queued = false, 0, nil
	if name == "Knockdown" then
		act("Down", "Knockdown", 0.05, { hold = true, done = function()
			if mode ~= "Down" then return end
			task.delay(0.35, function() if mode == "Down" then act("Down", "GetUp", 0.1) push = function() return Vector3.zero end end end)
		end })
		coast(back * 26, Vector3.zero, 0.7)
	else
		act("Hurt", name, 0.04)
		coast(if name == "HitBack" then -back * 8 elseif name == "Stagger" then back * 12 else back * 8, Vector3.zero, if name == "Stagger" then 0.5 else 0.25)
	end
end
table.insert(conns, character:GetAttributeChangedSignal("Reaction"):Connect(function()
	local name = string.match(character:GetAttribute("Reaction") or "", "^%a+")
	if name and Clips.list[name] then react(name) end
end))

local function on(name: string, pressed: () -> ())
	table.insert(conns, (inputs:WaitForChild(name) :: any).Pressed:Connect(pressed))
end
on("Crouch", function()
	if free() and not crouch and speed > RUN + 1 and grounded() then slide() elseif free() or mode == "Slide" then setCrouch(not crouch) end
end)
on("Sprint", function() if crouch and free() and heading() then setCrouch(false) end end)
on("Evade", evade)
on("Light", function() attack("Light") end)
on("Heavy", function() attack("Heavy") end)
on("Equip", function() equip(not armed) end)
on("Walk", function() walkOnly = not walkOnly end)
on("Guard", function() guard = not guard and armed setMode(mode) end)
humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) -- jump() lifts off itself, after the crouch
table.insert(conns, UserInputService.JumpRequest:Connect(jump))
table.insert(conns, humanoid.Died:Connect(function()
	mode, push, drive.Enabled = "Dead", nil, false
	motion:release(0.05, "upper")
	motion:play("Death", 0.06, { hold = true })
	character:SetAttribute("MotionMode", mode)
end))

local function landed()
	local fast = flat(root.AssemblyLinearVelocity).Magnitude
	if fallSpeed > 85 then
		act("Hurt", "LandHeavy", 0.04, { out = 0.2 })
		coast(flat(root.AssemblyLinearVelocity) * 0.4, Vector3.zero, 0.2)
	else
		setMode("Move")
		-- stepping sideways or back in guard: the legs pick the stride straight up again
		if guard and heading() then motion:release(0.12) return end
		motion:play(if fast > 10 and heading() then "LandRun" else "Land", 0.04, { out = if fast > 10 then 0.1 else 0.18 })
	end
end

local lastDir = nil :: Vector3?
table.insert(conns, RunService.PreSimulation:Connect(function(dt)
	if mode == "Dead" then return end
	clockIn += dt
	local dir, state = heading(), humanoid:GetState()
	local vel = root.AssemblyLinearVelocity
	-- ladders and water
	if state == Enum.HumanoidStateType.Climbing then
		if mode ~= "Climb" then setMode("Climb") motion:play("Climb", 0.15) end
		motion.body.track:AdjustSpeed(vel.Y / Clips.list.Climb.speed)
	elseif state == Enum.HumanoidStateType.Swimming then
		if mode ~= "Swim" then setMode("Swim") end
		motion:play(if dir then "Swim" else "SwimIdle", 0.25)
	elseif mode == "Climb" or mode == "Swim" then toMove(0.2) end
	-- in the air
	if mode == "Air" or (mode == "Move" or mode == "Slide" or mode == "Block") and not grounded() then
		airTime += dt
		fallSpeed = math.max(fallSpeed, -vel.Y)
		if mode ~= "Air" and airTime > 0.14 then setMode("Air") motion:play("Fall", 0.2)
		elseif mode == "Air" then
			if vel.Y < -12 and motion.body and motion.body.name ~= "Fall" then motion:play("Fall", 0.25) end
			if grounded() and airTime > 0.12 and vel.Y < 8 then airTime = 0 landed() fallSpeed = 0 end
		end
	elseif grounded() then airTime, fallSpeed = 0, 0 end
	-- blocking
	if held("Block") and armed and free() and grounded() then crouch = false setMode("Block") motion:play("BlockStart", 0.06, { out = 0.05, next = "BlockIdle" })
	elseif mode == "Block" and not held("Block") then toMove(0.15) end
	if mode == "Slide" and motion.body and motion.body.name == "SlideLoop" and clockIn > SLIDE_TIME then endSlide() end
	if queued and mode == "Attack" and clockIn >= comboUntil then attack("Light") end
	-- a hard reversal while running plants a foot and pushes off the other way
	if free() and not guard and not crouch and dir and lastDir and speed > 13 and dir:Dot(root.CFrame.LookVector) < -0.7 and not motion.body then
		local d, before = dir, speed
		face(d)
		motion:play("Turn180", 0.05, { out = 0.1 })
		mode, clockIn = "Move", 0
		push = function(t) return if t < 0.4 then d * (before * (t / 0.4 * 1.7 - 0.7)) else nil end
	end
	-- speed: quick but not instant, so starts and stops have something to push against
	local top = if mode == "Block" then BLOCK elseif crouch then CROUCH elseif walkOnly then WALK elseif held("Sprint") and not (guard and armed) then SPRINT else RUN
	if guard and dir and top > CROUCH then
		local l = root.CFrame:VectorToObjectSpace(dir)
		if l.Z > 0.5 then top = math.min(top, 11) end
	end
	local busy = mode ~= "Move" and mode ~= "Air" and mode ~= "Block" and mode ~= "Climb" and mode ~= "Swim"
	if free() and not push and grounded() then
		if dir and not lastDir and not guard and top >= RUN and speed < 3 and not motion.body then
			motion:play(if top > RUN then "SprintStart" else "RunStart", 0.06, { out = 0.1 })
		elseif not dir and lastDir and speed > 12 then
			local v = flat(vel)
			motion:play(if speed > RUN + 2 then "SprintStop" else "RunStop", 0.08)
			coast(v * 0.8, Vector3.zero, if speed > RUN + 2 then 0.38 else 0.22)
			speed = 0
		elseif dir and motion.body and (motion.body.name == "RunStop" or motion.body.name == "SprintStop" or motion.body.name == "Land" or motion.body.name == "CrouchEnter" or motion.body.name == "CrouchExit") and motion.body.time > 0.08 then
			motion:release(0.12)
		end
	elseif free() and push and dir and not lastDir then push, drive.Enabled = nil, false end
	lastDir = dir
	if dir then speed = if speed < top then math.min(top, speed + ACCEL * dt) else math.max(top, speed - ACCEL * dt) elseif not push then speed = math.max(0, speed - ACCEL * 2 * dt) end
	humanoid.WalkSpeed = if busy then 0 elseif mode == "Climb" then CLIMB else math.max(speed, 1)
	-- the drive
	if push then
		local p = push(clockIn)
		if p then drive.Enabled, drive.PlaneVelocity = true, Vector2.new(p.X, p.Z) else push, drive.Enabled = nil, false end
	end
	-- in guard the body faces where the camera looks; standing still it waits, then steps round
	if guard and (mode == "Move" or mode == "Block" or mode == "Air") then
		local look = flat(workspace.CurrentCamera.CFrame.LookVector)
		if look.Magnitude > 0.1 then
			look = look.Unit
			local l = root.CFrame:VectorToObjectSpace(look)
			local yaw = math.deg(math.atan2(-l.X, -l.Z))
			if dir or mode ~= "Move" then root.CFrame *= CFrame.Angles(0, math.rad(yaw) * (1 - math.exp(-16 * dt)), 0)
			elseif math.abs(yaw) > 62 and not motion.body then
				root.CFrame *= CFrame.Angles(0, math.rad(math.sign(yaw) * 62), 0)
				motion:play(if yaw > 0 then "TurnLeft" else "TurnRight", 0, { out = 0.15 })
			end
		end
	end
	motion:step(dt, { vel = root.CFrame:VectorToObjectSpace(vel), crouch = crouch, armed = armed, guard = guard or mode == "Block", still = mode ~= "Move" and mode ~= "Block" })
	character:SetAttribute("MotionMode", mode)
end))

-- first spawn stands ready; after a death the character gets back up
if player:GetAttribute("Fell") then
	player:SetAttribute("Fell", nil)
	act("Down", "Revive", 0, { from = 0.3 })
end
script.Destroying:Connect(function() for _, c in conns do c:Disconnect() end motion:destroy() end)