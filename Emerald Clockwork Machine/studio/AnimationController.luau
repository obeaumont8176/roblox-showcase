-- Turns the machine on each player's own screen. Change speeds with this script's attributes: 1 = normal, 0 = stop.
-- AutoOpen makes the layers slide apart and close again; turn it off to set Open (0 to 1) by hand.
local RunService = game:GetService("RunService")
local machine = script.Parent
local root = machine:WaitForChild("Root")
local turned, moving, lights = {}, {}, {}

local function add(p)
	if p.Name == "Pivot" then
		moving[p] = { rest = root.CFrame:ToObjectSpace(p.CFrame), speed = p:GetAttribute("Speed"), rate = math.rad(p:GetAttribute("Rate")), lift = p:GetAttribute("Lift"), swing = p:GetAttribute("Swing") }
	elseif p.Name == "Indicator" then
		lights[p] = p.Color
	end
end
machine.DescendantAdded:Connect(add) -- with streaming on, parts can arrive after this script
for _, p in machine:GetDescendants() do add(p) end

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local clock = 0
RunService.PreRender:Connect(function(dt)
	local scale = machine:GetScale()
	if (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > 450 * scale then return end
	clock += dt
	-- closed 5 s, opens over 3 s, stays open 4 s, closes over 3 s
	local t = clock % 15
	local open = if script:GetAttribute("AutoOpen") then ease((t - 5) / 3) - ease((t - 12) / 3) else script:GetAttribute("Open")
	for name, value in script:GetAttributes() do
		if type(value) == "number" then turned[name] = (turned[name] or 0) + value * dt end
	end
	for p, m in moving do
		local s = turned[m.speed] or 0
		local angle = if m.swing then math.rad(m.swing) * math.sin(s * 3) else m.rate * s
		p.CFrame = root.CFrame * m.rest * CFrame.Angles(0, 0, -angle) + root.CFrame.LookVector * (m.lift * open * scale)
	end
	for p, c in lights do
		p.Color = c:Lerp(Color3.fromRGB(24, 120, 72), 0.5 + 0.5 * math.cos((clock / 3 - p:GetAttribute("Beat")) * 2 * math.pi))
	end
end)
