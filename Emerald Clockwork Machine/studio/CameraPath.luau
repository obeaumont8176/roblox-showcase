-- Showcase camera. Nothing runs until a LocalScript calls require(this)(). Takes 14 seconds.
local RunService = game:GetService("RunService")
local machine = script.Parent.Parent
local controller = machine.AnimationController

-- time, camera position, look-at point, field of view. In studs from the foot of the machine: X right, Y up, Z toward the viewer.
local KEYS = {
	{ 0.0, Vector3.new(64, 52, 104), Vector3.new(0, 28, 2), 48 },
	{ 2.6, Vector3.new(48, 45, 98), Vector3.new(0, 29, 6), 47 },
	{ 4.8, Vector3.new(33, 38, 56), Vector3.new(1, 32, 14), 46 },
	{ 6.6, Vector3.new(8, 35, 43), Vector3.new(0, 31.5, 9), 46 },
	{ 8.6, Vector3.new(-6, 29, 38), Vector3.new(-0.5, 31, 7), 44 },
	{ 10.2, Vector3.new(-27, 43, 38), Vector3.new(-13, 40, 13), 40 },
	{ 11.6, Vector3.new(-34, 42, 60), Vector3.new(-4, 33, 8), 46 },
	{ 13.4, Vector3.new(-42, 46, 104), Vector3.new(0, 28, 2), 48 },
	{ 14.0, Vector3.new(-41, 46, 105), Vector3.new(0, 28, 2), 48 },
}

local function spline(t, f)
	local i = 1
	while i < #KEYS - 1 and t > KEYS[i + 1][1] do i += 1 end
	local a, b = KEYS[i], KEYS[i + 1]
	local function slope(k)
		local p, n = KEYS[math.max(k - 1, 1)], KEYS[math.min(k + 1, #KEYS)]
		return if k == 1 or k == #KEYS then a[f] * 0 else (n[f] - p[f]) / (n[1] - p[1])
	end
	local h = b[1] - a[1]
	local u = math.clamp((t - a[1]) / h, 0, 1)
	local u2, u3 = u * u, u * u * u
	return a[f] * (2 * u3 - 3 * u2 + 1) + slope(i) * h * (u3 - 2 * u2 + u) + b[f] * (3 * u2 - 2 * u3) + slope(i + 1) * h * (u3 - u2)
end

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

return function(seconds)
	local cam, scale = workspace.CurrentCamera, machine:GetScale()
	local foot = machine.Root.CFrame * CFrame.Angles(0, math.pi, 0)
	cam.CameraType = Enum.CameraType.Scriptable
	controller:SetAttribute("AutoOpen", false)
	local t = seconds or 0
	local function show()
		controller:SetAttribute("Open", ease((t - 2) / 2.8) - ease((t - 10.4) / 2.6))
		cam.CFrame = CFrame.lookAt(foot * (spline(t, 2) * scale), foot * (spline(t, 3) * scale))
		cam.FieldOfView = spline(t, 4)
	end
	show()
	if seconds then return end
	while t < 14 do
		t += RunService.PreRender:Wait()
		show()
	end
end
