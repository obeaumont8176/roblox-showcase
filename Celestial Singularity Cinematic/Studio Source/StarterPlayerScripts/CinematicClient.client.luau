-- Plays the film on the player's own screen from the shared start time, with optional text and sounds.
local RS, Run, Sound = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("SoundService")
local Config, T = require(RS:WaitForChild("Configuration"):WaitForChild("CinematicConfig")), require(RS.Configuration:WaitForChild("Timeline"))
local show = require(RS:WaitForChild("CinematicTimeline"))(workspace)
local gui = Instance.new("ScreenGui") gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn = "CinematicText", true, false
local function label(on, text, y, size) if on and text ~= "" then local l = Instance.new("TextLabel") l.BackgroundTransparency, l.Text, l.Font, l.TextScaled, l.TextColor3, l.TextTransparency, l.AnchorPoint, l.Position, l.Size, l.Parent = 1, text, Enum.Font.GothamBold, true, Color3.new(1, 1, 1), .25, Vector2.new(.5, .5), UDim2.fromScale(.5, y), UDim2.fromScale(.6, size), gui end end
label(Config.ShowTitle, Config.TitleText, .1, .06) label(Config.ShowCreatorName, Config.CreatorText, .9, .035) label(Config.ShowWatermark, Config.WatermarkText, .95, .03)
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local cues = Sound:WaitForChild("CinematicAudio"):GetChildren() local start, last = os.clock(), -1
workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
Run.PreRender:Connect(function()
	local t = os.clock() - start t = if Config.Loop then t % T.Length else math.min(t, T.Length)
	if t < last then last = -1 end
	for _, s in cues do local at = s:GetAttribute("At") if at > last and at <= t then s:Play() end end
	last = t workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable show(t)
end)
