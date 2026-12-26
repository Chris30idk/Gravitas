-- Our anchored controller does not fire Humanoid.Running. Play the rig's
-- own locomotion clips from measured travel, independent of world gravity.
local Locomotion = {}
Locomotion.__index = Locomotion

function Locomotion.new(character, humanoid)
	local self = setmetatable({ tracks = {}, joints = {}, phase = 0, speed = 0 }, Locomotion)
	local function register(item)
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			self.joints[item.Name:gsub(" ", "")] = item
		end
	end
	for _, item in character:GetDescendants() do register(item) end
	self.added = character.DescendantAdded:Connect(register)
	self.character, self.humanoid = character, humanoid
	return self
end

function Locomotion:load(state)
	if self.tracks[state] ~= nil then return self.tracks[state] end
	local animate = self.character:FindFirstChild("Animate")
	local animator = self.humanoid:FindFirstChildOfClass("Animator")
	local group = animate and animate:FindFirstChild(state)
	local clip = group and group:FindFirstChildOfClass("Animation")
	if not animator or not clip then return nil end
	local ok, track = pcall(animator.LoadAnimation, animator, clip)
	if not ok then
		self.tracks[state] = false
		return nil
	end
	track.Priority = Enum.AnimationPriority.Movement
	track.Looped = state ~= "jump"
	self.tracks[state] = track
	return track
end

function Locomotion:update(body, distance, dt, simulated)
	local speed = if dt > 0 then math.min(distance / dt, 32) else 0
	self.speed += (speed - self.speed) * (1 - math.exp(-22 * dt))
	local state
	if not body.grounded then
		state = if body.vel:Dot(body.up) > 3 then "jump" else "fall"
	elseif self.speed > 0.8 then
		state = if self.speed > (if self.state == "run" then 10 else 13) then "run" else "walk"
	end
	if simulated then
		-- The trial starts tracks inside the rollback-aware simulation.
		local animator = self.humanoid:FindFirstChildOfClass("Animator")
		local clips = self.character:FindFirstChild("Animate")
		local group = state and clips and clips:FindFirstChild(state)
		local clip = group and group:FindFirstChildOfClass("Animation")
		local track = animator and clip and animator:GetTrackByAnimationId(clip.AnimationId)
		self.state = if track and track.IsPlaying and track.Length > 0 then nil else state
		self.phase += distance * 0.68
		return
	end
	local track = state and self:load(state)
	if self.active ~= track then
		if self.active then self.active:Stop(0.12) end
		if track then track:Play(0.12) end
		self.active = track
	end
	self.state = state
	if track and body.grounded then
		track:AdjustSpeed(math.clamp(self.speed / (if state == "run" then 16 else 8), 0.4, 1.7))
	end
	self.phase += distance * 0.68
end

-- Keep rigs without loaded clips moving. Animator updates before PreSimulation.
function Locomotion:pose()
	if not self.state or (self.active and self.active.Length > 0) then return end
	local function bend(name, angle)
		local joint = self.joints[name]
		if joint and joint.Parent then joint.Transform = CFrame.Angles(angle, 0, 0) end
	end
	local air = self.state == "jump" or self.state == "fall"
	local swing = math.sin(self.phase) * math.min(self.speed / 18, 1) * 0.78
	bend("RightHip", if air then 0.52 else swing)
	bend("LeftHip", if air then -0.27 else -swing)
	bend("LeftShoulder", if air then 0.65 else swing * 0.8)
	bend("RightShoulder", if air then -0.44 else -swing * 0.8)
	bend("RightKnee", if air then -0.72 else math.min(0, -swing))
	bend("LeftKnee", if air then -0.24 else math.min(0, swing))
end

function Locomotion:destroy()
	self.added:Disconnect()
	for _, track in self.tracks do
		if track then
			track:Stop(0)
			track:Destroy()
		end
	end
end

return Locomotion
