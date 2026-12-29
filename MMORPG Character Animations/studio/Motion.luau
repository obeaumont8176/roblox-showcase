--!strict
-- Decides which animations play. It is told how the character is moving and blends to match; it never moves anything.
--   local m = Motion.new(animator)
--   m:step(dt, { vel = localVelocity, crouch = false, armed = false, guard = false })   every frame
--   m:play("Roll")            one-shot, or a looping state such as "Fall"; m:release() hands back to walking and idling
local Clips = require(script.Parent.Clips)
local Motion = {}
Motion.__index = Motion

local DIRS = { "Forward", "ForwardRight", "Right", "BackRight", "Back", "BackLeft", "Left", "ForwardLeft" }
-- where in the stride the legs are when these hand over to a run or walk (0 = right foot about to land)
local PHASE = { RunStart = 0, SprintStart = 0, CrouchToRun = 0, LandRun = 0.5, SlideToRun = 0.5, Turn180 = 0.5 }
local UPPER = { Equip = true, Unequip = true }
local IDLE_EXTRAS = { "IdleLookAround", "IdleRelaxed" }

local function stride(name) local c = Clips.list[name] return c.speed * c.frames / 30 end

function Motion.new(animator: Animator)
	return setmetatable({ animator = animator, tracks = {}, loco = {}, phase = 0, vel = Vector3.zero, crouch = 0, idleTime = 0, extra = 0, marker = {} }, Motion)
end

-- Clips load the first time they are needed and are then reused. One-shots get two copies so a repeat can blend into itself.
function Motion:track(name: string, copy: number?): AnimationTrack
	local key = name .. (copy or "")
	local t = self.tracks[key]
	if not t then
		t = self.animator:LoadAnimation(Clips.animation(name))
		self.tracks[key] = t
		for mark in Clips.list[name].marks do
			t:GetMarkerReachedSignal(mark):Connect(function() if self.onMarker then self.onMarker(mark, name) end end)
		end
	end
	return t
end

function Motion:play(name: string, fade: number?, opts)
	opts = opts or {}
	local clip = Clips.list[name]
	local slot = if UPPER[name] then "upper" else "body"
	local old = self[slot]
	if old and old.name == name and clip.loop then return old end
	fade = fade or 0.1
	if old then old.track:Stop(fade) end
	local copy = if old and old.name == name and old.copy == 1 then 2 else 1
	local speed = opts.speed or 1
	local track = self:track(name, copy)
	track:Play(fade, 1, speed)
	if opts.from then track.TimePosition = opts.from end
	local act = { name = name, track = track, copy = copy, loop = clip.loop, hold = opts.hold, out = opts.out or 0.15, left = clip.frames / 30 - (opts.from or 0), speed = speed, next = opts.next, done = opts.done, time = 0 }
	self[slot] = act
	return act
end

function Motion:release(fade: number?, slot: string?)
	slot = slot or "body"
	local act = self[slot]
	if not act then return end
	self[slot] = nil
	act.track:Stop(fade or act.out)
	if PHASE[act.name] then self.phase = PHASE[act.name] end
end

function Motion:advance(slot: string, dt: number)
	local act = self[slot]
	if not act or act.loop then return end
	act.left -= dt * act.speed
	act.time += dt * act.speed
	if act.hold then
		-- stay on the last frame (lying on the ground) until told otherwise
		if act.left <= 0.05 and act.speed ~= 0 then act.track:AdjustSpeed(0) act.speed = 0 if act.done then act.done() end end
	elseif act.left <= act.out then
		if act.done then act.done() end
		if self[slot] == act then
			if act.next then self:play(act.next, act.out) else self:release(act.out, slot) end
		end
	end
end

local function idleName(self, s)
	if s.crouch then return "CrouchIdle" end
	if s.guard and s.armed then return "IdleCombat" end
	if s.armed then return "IdleWeapon" end
	return "Idle"
end

function Motion:step(dt: number, s)
	self:advance("body", dt)
	self:advance("upper", dt)
	-- ease the velocity as a vector, so a reversal passes through a stop instead of snapping round
	self.vel = self.vel:Lerp(s.vel * Vector3.new(1, 0, 1), 1 - math.exp(-14 * dt))
	self.crouch += ((if s.crouch then 1 else 0) - self.crouch) * (1 - math.exp(-12 * dt))
	local v, speed = self.vel, self.vel.Magnitude
	local want = {}
	local moving = 0
	if speed > 0.3 and not s.still then
		local a = (math.deg(math.atan2(v.X, -v.Z)) % 360) / 45
		local i, f = math.floor(a) % 8, a % 1
		if f < 0.02 then f = 0 elseif f > 0.98 then i, f = (i + 1) % 8, 0 end
		local crouch = self.crouch
		for k = 0, 1 do
			local share = if k == 0 then 1 - f else f
			if share > 0 then
				local d = DIRS[(i + k) % 8 + 1]
				local walk, run = Clips.list["Walk" .. d].speed, Clips.list["Run" .. d].speed
				local up = math.clamp((speed - walk) / (run - walk), 0, 1)
				local fast = if d == "Forward" then math.clamp((speed - run) / (Clips.list.Sprint.speed - run), 0, 1) else 0
				local blade = if s.armed and d == "Forward" and not s.guard then "Weapon" else nil
				want["Crouch" .. d] = share * crouch
				want[if blade then "WalkWeapon" else "Walk" .. d] = share * (1 - crouch) * (1 - up)
				want[if blade then "RunWeapon" else "Run" .. d] = share * (1 - crouch) * (up - fast)
				if fast > 0 then want[if s.armed then "SprintWeapon" else "Sprint"] = share * (1 - crouch) * fast end
			end
		end
		moving = math.clamp(speed / (if crouch > 0.5 then 3 else 4), 0, 1)
	end
	-- all strides share one phase, and it runs at exactly the rate that keeps planted feet still at this speed
	local length, total = 0, 0
	for name, w in want do if w > 0.02 then length += w * stride(name) total += w end end
	local rate = if total > 0 then speed / (length / total) else 0
	self.phase = (self.phase + rate * dt) % 1
	for name, w in want do
		w *= moving
		local l = self.loco[name]
		if w > 0.02 then
			local track = self:track(name)
			local len = Clips.list[name].frames / 30
			if not l then
				track:Play(0.12, w, rate * len)
				track.TimePosition = self.phase * len
				l = { w = w, rate = rate }
				self.loco[name] = l
			else
				if math.abs(l.w - w) > 0.04 then track:AdjustWeight(w, 0.08) l.w = w end
				-- a track that drifts from the shared stride is steered back by its speed; it only jumps when hopelessly out
				local off = (track.TimePosition / len - self.phase + 0.5) % 1 - 0.5
				local steer = rate * (1 - math.clamp(off * 5, -0.3, 0.3))
				if math.abs(l.rate - steer) > 0.03 * rate then track:AdjustSpeed(steer * len) l.rate = steer end
				if math.abs(off) > 0.2 then track.TimePosition = self.phase * len end
			end
			l.keep = true
		end
	end
	for name, l in self.loco do
		if l.keep then l.keep = nil else self:track(name):Stop(0.12) self.loco[name] = nil end
	end
	-- the ready sword arm stays up while the legs step sideways, back, or in guard
	local hold = s.armed and s.guard and moving > 0.3 and not self.body and not self.upper
	if hold ~= (self.holding or false) then
		self.holding = hold
		if hold then self:track("WeaponHold"):Play(0.15) else self:track("WeaponHold"):Stop(0.15) end
	end
	-- idle sits underneath everything, with a longer look-around now and then
	local idle = idleName(self, s)
	if idle ~= self.base then
		if self.idle then self.idle:Stop(0.25) end
		self.base, self.idleTime, self.idle, self.inExtra = idle, 0, self:track(idle), false
		self.idle:Play(0.25)
	end
	if idle == "Idle" then
		self.idleTime = if moving > 0 or self.body then 0 else self.idleTime + dt
		if not self.inExtra and self.idleTime > 9 then
			self.extra = self.extra % #IDLE_EXTRAS + 1
			local name = IDLE_EXTRAS[self.extra]
			self.idle:Stop(0.6)
			self.idle, self.inExtra, self.extraEnd = self:track(name), true, Clips.list[name].frames / 30 - 0.5
			self.idle:Play(0.6)
			self.idleTime = 0
		elseif self.inExtra and (moving > 0 or self.body or self.idleTime > self.extraEnd) then
			local fade = if moving > 0 or self.body then 0.2 else 0.6
			self.idle:Stop(fade)
			self.idle, self.inExtra, self.idleTime = self:track("Idle"), false, 0
			self.idle:Play(fade)
		end
	end
end

function Motion:destroy()
	for _, t in self.tracks do t:Stop(0) t:Destroy() end
	table.clear(self.tracks)
end

return Motion