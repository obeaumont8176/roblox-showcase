--!strict
-- Every animation, its length in frames (30 a second), the ground speed it was made for, and its Roblox id.
-- Leave id empty to use the clip stored in the Animations folder: that works in Studio only. Fill in ids after uploading.
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Clips = {}
Clips.list = {
--ROWS--
} :: { [string]: { frames: number, loop: boolean, speed: number, marks: { [string]: boolean }, id: string } }
local made = {}
function Clips.animation(name: string): Animation
	local a = made[name]
	if not a then
		a = Instance.new("Animation")
		a.Name = name
		local id = Clips.list[name].id
		a.AnimationId = if id ~= "" then id else KeyframeSequenceProvider:RegisterKeyframeSequence(script.Parent.Animations[name])
		made[name] = a
	end
	return a
end
return Clips