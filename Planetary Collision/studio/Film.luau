-- Films the cinematic inside Studio, one numbered frame at a time, so every frame is exact however long it takes to draw.
-- The recorder (Recorder.cs) keeps a W x H cut from the middle of the window and reads the frame number from the strip below it.
local F = {}
local RunService = game:GetService("RunService")
function F.open(mode: string)
	F.close()
	F.W, F.H = if mode == "tall" then 1080 else 1920, if mode == "tall" then 1920 else 1080
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ScreenInsets = "FrameStrip", true, Enum.ScreenInsets.None
	F.cells = {}
	for i = 0, 15 do
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3, f.ZIndex = 0, Color3.new(), 9
		f.Size, f.Position, f.Parent = UDim2.fromOffset(F.W / 16, 64), UDim2.new(0.5, -F.W / 2 + i * F.W / 16, 0.5, F.H / 2), gui
		F.cells[i] = f
	end
	gui.Parent, F.gui = game.StarterGui, gui
	local old = workspace:FindFirstChild("Cinematic")
	if old then old:Destroy() end
	settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21 -- on Automatic the edit view drops glow and small objects
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	F.show, F.length = require(game.ReplicatedStorage.PlanetaryCollision:Clone().Stage)(workspace, mode)
end
function F.close()
	local gui = game.StarterGui:FindFirstChild("FrameStrip")
	if gui then gui:Destroy() end
	settings().Rendering.EditQualityLevel = Enum.QualityLevel.Automatic
end
function F.number(n: number?) -- white, black, 12 bits high first, parity, white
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
function F.record(frames: { number }, hold: number)
	local sel, now = game:GetService("Selection"), frames[1]
	local function draw() F.show(now / 60, workspace.CurrentCamera.ViewportSize.Y / F.H) end
	local pin = RunService.PreRender:Connect(function() draw() if #sel:Get() > 0 then sel:Set({}) end end)
	for _, n in frames do
		F.number(nil)
		now = n
		for _ = 1, if n == frames[1] then 20 else 2 do RunService.Heartbeat:Wait() end
		F.number(n)
		task.wait(hold)
	end
	pin:Disconnect()
end
return F
