--!strict
-- Shared parts of the character: where the sword hangs, and what death does. Animations themselves replicate from the owning player.
local Players = game:GetService("Players")
local equip = game:GetService("ReplicatedStorage").MMO.Equip

local function place(character: Model, inHand: boolean)
	local grip = character:FindFirstChild("SwordGrip", true) :: Weld?
	if not grip then return end
	local spot = character:FindFirstChild(if inHand then "HandSpot" else "BackSpot", true) :: Attachment
	grip.Part0, grip.C0 = spot.Parent :: BasePart, spot.CFrame
	character:SetAttribute("Armed", inHand)
end
equip.OnServerEvent:Connect(function(player, inHand)
	if typeof(inHand) == "boolean" and player.Character and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 then place(player.Character, inHand) end
end)
local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.BreakJointsOnDeath, humanoid.RequiresNeck = false, false
	humanoid.Died:Connect(function()
		player:SetAttribute("Fell", true)
		place(character, false)
		task.wait(0.3)
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then root.Anchored = true end -- the fall is animated, so the body must not also topple
	end)
end
local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(c) onCharacter(player, c) end)
	if player.Character then onCharacter(player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end