-- Plays the collision for this player, then starts it again. Set the Scrub attribute (seconds) on this script to freeze a moment.
local RunService = game:GetService("RunService")
local folder = game:GetService("ReplicatedStorage"):WaitForChild("PlanetaryCollision")
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
local show, length = require(folder:WaitForChild("Stage"))(workspace, if cam.ViewportSize.Y > cam.ViewportSize.X then "tall" else "wide")
script:SetAttribute("Ready", true)
local began = os.clock()
RunService:BindToRenderStep("PlanetaryCollision", Enum.RenderPriority.Camera.Value + 1, function()
	if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
	local now = os.clock() - began
	if now > length + 1 then began = os.clock() now = 0 end
	show(script:GetAttribute("Scrub") or math.min(now, length))
end)
