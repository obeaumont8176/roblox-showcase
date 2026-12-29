-- The character's pose and the camera, both read straight from the clock.
local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local T = Config.Time
local key, smooth, rad = Util.key, Util.smooth, math.rad

local Performer = {}

-- Joint angles in degrees (X, Y, Z), added in place of the idle animation.
-- shortcut: R15 joint names only; an R6 avatar just stands still, add R6 names here if one is ever needed.
local CAST = {
	RightShoulder = { 158, 0, 14 }, RightElbow = { 14, 0, 0 }, RightWrist = { -18, 0, 0 },
	LeftShoulder = { -16, 0, -26 }, LeftElbow = { 22, 0, 0 },
	Waist = { 7, -8, 0 }, Neck = { 17, 6, 0 },
	RightHip = { -9, 0, 5 }, LeftHip = { 9, 0, -6 }, RightKnee = { -5, 0, 0 }, LeftKnee = { -9, 0, 0 },
}
local BRACE = {
	RightShoulder = { 74, 0, -26 }, RightElbow = { 68, 0, 0 }, RightWrist = { 0, 0, 0 },
	LeftShoulder = { 62, 0, 30 }, LeftElbow = { 76, 0, 0 },
	Waist = { 13, 0, 0 }, Neck = { 6, 0, 0 },
	RightHip = { -22, 0, 9 }, LeftHip = { 24, 0, -9 }, RightKnee = { -14, 0, 0 }, LeftKnee = { -30, 0, 0 },
}
local BLAST = {
	RightShoulder = { 22, 0, 74 }, RightElbow = { 26, 0, 0 }, RightWrist = { 0, 0, 0 },
	LeftShoulder = { 18, 0, -78 }, LeftElbow = { 30, 0, 0 },
	Waist = { 19, 0, 0 }, Neck = { 12, 0, 0 },
	RightHip = { -26, 0, 12 }, LeftHip = { 20, 0, -12 }, RightKnee = { -12, 0, 0 }, LeftKnee = { -34, 0, 0 },
}

function Performer.joints(character: Model)
	local found = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and CAST[d.Name] then found[d.Name] = d end
	end
	return found
end

-- Call in PreSimulation, after the Animator has written its own pose.
function Performer.pose(joints, t: number)
	local on = key(t, { { 0.25, 0 }, { 1.05, 1, "back" }, { T.Shatter + 0.5, 1 }, { T.Settle + 0.5, 0 } })
	if on == 0 then return end
	local brace = key(t, { { T.Implode - 0.1, 0 }, { T.Implode + 0.75, 1 } })
	local blast = key(t, { { T.Nova, 0 }, { T.Nova + 0.16, 1, "out" }, { T.Shatter, 0.85 }, { T.Shatter + 0.9, 0.25 } })
	local breathe = math.sin(t * 2.1) * 1.6
	local strain = math.noise(t * 7, 3) * key(t, { { 6, 0.6 }, { T.Awaken + 1, 3 }, { T.Implode + 0.7, 6 }, { T.Black + 0.2, 2 }, { T.Nova, 9 }, { T.Shatter + 0.6, 0 } })
	for name, joint in joints do
		local c, b, x = CAST[name], BRACE[name], BLAST[name]
		local v = Vector3.new(c[1], c[2], c[3]):Lerp(Vector3.new(b[1], b[2], b[3]), brace):Lerp(Vector3.new(x[1], x[2], x[3]), blast)
		local sway = if name == "Waist" then breathe else (if name == "RightShoulder" then breathe * 1.5 + strain else strain * 0.5)
		joint.Transform = joint.Transform:Lerp(CFrame.fromEulerAnglesYXZ(rad(v.X + sway), rad(v.Y), rad(v.Z + strain * 0.3)), on)
	end
end

local SHAKE = {
	{ 0.9, 0 }, { 1.05, 0.25, "out" }, { 1.8, 0.03 }, { T.Galaxy + 2, 0.08 }, { T.Tilt, 0.1 }, { T.Tilt + 0.15, 0.42, "out" }, { T.Tilt + 1.2, 0.14 },
	{ T.Awaken + 0.2, 0.42 }, { T.Awaken + 1.5, 0.22 }, { T.Implode, 0.3 }, { T.Black - 0.1, 0.85, "in" }, { T.Black, 0.015 }, { T.Nova - 0.01, 0.015 },
	{ T.Nova, 2.6, "snap" }, { T.Shatter - 0.05, 0.55, "out" }, { T.Shatter, 1.7, "snap" }, { T.Settle - 0.3, 0.08, "out" }, { T.Settle, 0.16 }, { T.Settle + 0.4, 0 },
}

-- Returns camera CFrame and field of view. from/fromFov are what the player had before pressing the button.
function Performer.camera(t: number, origin: CFrame, from: CFrame, fromFov: number): (CFrame, number)
	local dist = key(t, { { 0, 15 }, { 2.4, 18 }, { T.Tilt, 20 }, { T.Awaken, 19 }, { T.Implode, 18 }, { T.Black, 15 }, { T.Nova, 14, "lin" }, { T.Nova + 0.3, 17.5, "out" }, { T.Shatter, 18.5 }, { T.Settle, 15 } })
	local side = key(t, { { 0, 0 }, { 2.4, 6 }, { T.Tilt, 7.4 }, { T.Awaken + 1, 7.4 }, { T.Implode, 7 }, { T.Black, 2.2 }, { T.Nova, 2 }, { T.Shatter, 3.2 }, { T.Settle, 0 } })
	local high = key(t, { { 0, 5 }, { 2.2, 3.2 }, { T.Awaken, 2.2 }, { T.Implode, 1.7 }, { T.Black, 2.6 }, { T.Shatter, 3.4 }, { T.Settle, 5 } })
	local up = key(t, { { 0, 0 }, { 1.9, 17 }, { T.Tilt, 19 }, { T.Awaken + 1, 19 }, { T.Implode, 19.5 }, { T.Black, 15 }, { T.Shatter, 13 }, { T.Settle, 1 } })
	local fov = key(t, { { 0, fromFov }, { 2.4, 72 }, { T.Tilt, 78 }, { T.Awaken, 76 }, { T.Implode, 82 }, { T.Black, 62 }, { T.Nova, 58, "lin" }, { T.Nova + 0.16, 102, "out" }, { T.Shatter, 82 }, { T.Settle, 70 }, { T.Settle + 0.9, fromFov } })
	local lean = key(t, { { T.Tilt, 0 }, { T.Awaken, 2.2 }, { T.Implode, -1.5 }, { T.Black, -4 }, { T.Nova, -4 }, { T.Nova + 0.25, 1.5 }, { T.Settle, 0 } })
	local drift = math.sin(t * 0.7) * 0.25
	local cf = origin * CFrame.new(side + drift, high, dist) * CFrame.Angles(rad(up), 0, rad(lean))
	-- two layers of shake: slow heavy sway and a fast rattle, plus a directional kick on the big hits
	local amp = key(t, SHAKE) * Config.Shake
	local function n(speed, seed) return math.noise(t * speed, seed, 0.5) end
	local kick = 0
	for _, at in { T.Nova, T.Shatter } do
		local s = t - at
		if s > 0 then kick += math.exp(-s * 6) * math.sin(s * 34) end
	end
	cf *= CFrame.new(n(5, 1) * amp * 0.6, n(5, 2) * amp * 0.6 + kick * 0.25 * Config.Shake, kick * 0.6 * Config.Shake)
	cf *= CFrame.Angles(rad((n(6, 3) + n(23, 4) * 0.5) * amp * 1.5 + kick * 1.1 * Config.Shake), rad((n(6, 5) + n(23, 6) * 0.5) * amp * 1.5), rad(n(5, 7) * amp * 1.8))
	local settle = smooth(T.Settle - 0.35, T.Finish - 0.1, t)
	return from:Lerp(cf, smooth(0, 1.7, t) * (1 - settle)), fov
end

return Performer
