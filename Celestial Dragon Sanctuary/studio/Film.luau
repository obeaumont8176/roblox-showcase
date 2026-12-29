-- The camera: one slow turn round the whole sanctuary, then close-ups, then the hero view. Numbered frames for the recorder.
--   local F = require(game.ReplicatedStorage.Sanctuary.Film); F.setup(); F.show(frame)
local RunService = game:GetService("RunService")
local F = { FPS = 30, LAST = 824, W = 1080 }
local V = Vector3.new
local STRIP = 64
local TAN = math.tan(math.rad(19)) -- half the picture height at zoom 1
local function ease(u) return u * u * (3 - 2 * u) end
local function mix(a, b, u) return a + (b - a) * u end
-- angle 0 is the front; positive turns towards the dragon's head. Studs; the baseplate is y = 0, the garden y = 22.
local function round(look, a, el, d)
	a, el = math.rad(a), math.rad(el)
	return look + V(-math.sin(a) * math.cos(el), math.sin(el), -math.cos(a) * math.cos(el)) * d, look
end
F.shots = {
	{ 0, "orbit", function(u) return round(V(0, 21.5, 0), -20 + 360 * u, 11 + 9 * math.sin(math.pi * u) ^ 2, 152) end },
	{ 360, "face", function(u) return round(V(-13, 32.6, -15.6), mix(-34, -6, ease(u)), mix(5, 2, u), mix(33, 28, u)) end },
	{ 442, "pagoda", function(u) return round(V(0, mix(29, 36, ease(u)), 3), mix(-34, -8, u), mix(20, 6, u), 47) end },
	{ 517, "falls", function(u) return round(V(-3, mix(20, 7, ease(u)), -12), mix(-26, -8, u), mix(8, 13, u), 44) end },
	{ 595, "garden", function(u) return round(V(1, 25.5, -5), mix(-10, -48, u), mix(30, 22, u), 40) end },
	{ 667, "above", function(u) return round(V(0, 23, 0), mix(150, 60, ease(u)), mix(42, 34, u), 132) end },
	{ 742, "hero", function(u) return round(V(0, 21.5, 0), mix(26, 12, ease(u)), mix(4, 8, u), mix(112, 134, ease(u))) end },
}
function F.setup()
	F.built = require(script.Parent.Build)()
	F.anim = require(script.Parent.Anim)(F.built)
	F.anim.pose(0)
	-- carry the baseplate on to the horizon
	local plate = workspace.Baseplate
	if not workspace:FindFirstChild("BaseplateEdge") then
		for x = -2, 2 do for z = -2, 2 do
			if x ~= 0 or z ~= 0 then local p = plate:Clone() p.Name, p.CFrame, p.Parent = "BaseplateEdge", plate.CFrame + V(x * 2048, 0, z * 2048), workspace end
		end end
	end
	F.posed = nil
end
function F.show(n: number)
	local i = 1
	for k, s in F.shots do if n >= s[1] then i = k end end
	local s, stop = F.shots[i], F.shots[i + 1] and F.shots[i + 1][1] or F.LAST + 1
	if F.posed ~= n then F.posed = n F.anim.pose(n / F.FPS) end
	local pos, look = s[3]((n - s[1]) / (stop - s[1]))
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	-- the recorder keeps a 1080x1920 cut from the middle of a taller window
	cam.FieldOfView = math.deg(2 * math.atan(TAN * (if F.cells then cam.ViewportSize.Y / 1920 else 1)))
	cam.CFrame = CFrame.lookAt(pos, look)
	return s[2]
end
-- builds everything and keeps it moving; fly round it freely, or watch(true) for the filmed camera. Stop with F.live:Disconnect()
function F.watch(film)
	if F.live then F.live:Disconnect() end
	if not F.built or not F.built.root.Parent then F.setup() end
	local start = os.clock()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
	F.live = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if film then F.show(t * F.FPS % (F.LAST + 1)) else F.anim.pose(t) end
	end)
end
-- white, black, 12 bits high first, parity, white: what Recorder.cs reads
function F.strip(on)
	local gui = game.StarterGui:FindFirstChild("FrameStrip")
	if gui then gui:Destroy() end
	if not on then F.cells = nil return end
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ScreenInsets = "FrameStrip", true, Enum.ScreenInsets.None
	F.cells = {}
	for i = 0, 15 do
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3 = 0, Color3.new()
		f.Size, f.Position = UDim2.fromOffset(F.W / 16, STRIP), UDim2.new(0.5, -F.W / 2 + i * F.W / 16, 1, -STRIP)
		f.Parent, F.cells[i] = gui, f
	end
	gui.Parent = game.StarterGui
end
function F.number(n: number?)
	local ones = 0
	for i = 0, 15 do
		local on = false
		if n then
			if i == 0 or i == 15 then on = true
			elseif i >= 2 and i <= 13 then on = bit32.band(bit32.rshift(n, 13 - i), 1) == 1 if on then ones += 1 end
			elseif i == 14 then on = ones % 2 == 1 end
		end
		F.cells[i].BackgroundColor3 = if on then Color3.new(1, 1, 1) else Color3.new()
	end
end
function F.record(from, to, hold)
	F.strip(true)
	-- someone may be using this window: hold the camera and keep nothing selected
	local now, sel = from, game:GetService("Selection")
	local pin = RunService.PreRender:Connect(function() F.show(now) if #sel:Get() > 0 then sel:Set({}) end end)
	local last
	for n = from, to do
		F.number(nil)
		now = n
		local who = F.show(n)
		for _ = 1, if who ~= last then 40 else 4 do RunService.Heartbeat:Wait() end -- shadows settle after a cut
		last = who
		F.number(n)
		task.wait(hold)
	end
	pin:Disconnect()
	F.strip(false)
end
return F