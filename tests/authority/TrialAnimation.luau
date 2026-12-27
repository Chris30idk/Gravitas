-- Shared cosmetic adapter, called inside BindToSimulation on both peers.
-- Never retain AnimationTrack handles or non-rollback state across steps.
local TrialAnimation = {}
local fade = 0.12
local runThreshold = 13
local runStartFade = 0.06
local minDrivenRunRate = 0.85
-- Near zero keeps the paused loop available without a visible running pose.
local restingWeight = 0.0001

-- Full-speed ground input should start the run clip on the first moving tick,
-- not play a walk for the few acceleration ticks below 12 studs/s. Preserve
-- walking for slow analog input; hysteresis avoids threshold flicker.
function TrialAnimation.select(previous, grounded, vertical, speed, requestedSpeed)
	if not grounded then
		if vertical > 3 then return "jump" end
		return "fall"
	end
	if speed <= 0.8 then return "" end
	if requestedSpeed >= runThreshold or speed >= runThreshold then return "run" end
	if previous == "run" and (speed >= 10 or requestedSpeed <= 0.05) then return "run" end
	return "walk"
end

local function clipFor(clips, state)
	if state == "" then return nil end
	local group = clips:FindFirstChild(state)
	local clip = group and group:FindFirstChildOfClass("Animation")
	if clip and clip.AnimationId ~= "" then return clip end
end

function TrialAnimation.step(root, humanoid, body, wish)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local clips = root.Parent:FindFirstChild("Animate")
	if not animator or not clips then return end
	local vertical = body.vel:Dot(body.up)
	local speed = (body.vel - body.up * vertical).Magnitude
	local previous = root:GetAttribute("MotionClip") or ""
	local requestedSpeed = wish.Magnitude * body.rules.Speed
	local state = TrialAnimation.select(previous, body.grounded, vertical, speed, requestedSpeed)
	local clip = clipFor(clips, state)
	if previous ~= state then
		-- At rest the previous run can still exist. Resolve the current handle
		-- after rollback, including when idle leads straight into a jump.
		local old = clipFor(clips, previous == "" and "run" or previous)
		-- Some avatars use the same asset for walk and run. Do not stop and
		-- immediately restart the same track when only its gait changes.
		if old and (not clip or old.AnimationId ~= clip.AnimationId) then
			local track = animator:GetTrackByAnimationId(old.AnimationId)
			if track and previous == "run" and state == "" and track.IsPlaying then
				track:AdjustSpeed(0)
				track:AdjustWeight(restingWeight, fade)
			elseif track and (previous ~= "" or track.WeightTarget < 0.001) then
				track:Stop(fade)
			end
		end
		root:SetAttribute("MotionClip", state)
	end
	if not clip then return end
	local track = animator:GetTrackByAnimationId(clip.AnimationId) or animator:LoadAnimation(clip)
	local rate = 1
	if body.grounded then
		local nominal = 8
		if state == "run" then nominal = 16 end
		-- Continue the same run cycle across the sprint ramp. Cap the
		-- cadence during fast landings instead of matching flight speed.
		local maxRate = 1.7
		if state == "run" and body.rules.SprintBonus > 0 then maxRate = 1.75 end
		rate = math.clamp(speed / nominal, 0.4, maxRate)
		-- Avoid a slow-motion first stride while the body accelerates. Keep
		-- actual braking cadence on release and leave analog walks alone.
		if state == "run" and requestedSpeed >= runThreshold then
			rate = math.max(rate, minDrivenRunRate)
		end
		-- Keep default idle at its lower priority; our ground gait owns motion.
		if track.Priority ~= Enum.AnimationPriority.Movement then track.Priority = Enum.AnimationPriority.Movement end
		if not track.Looped then track.Looped = true end
	end
	if not track.IsPlaying then
		local startingRun = previous == "" and state == "run"
		track:Play(startingRun and runStartFade or fade, 1, rate)
	elseif body.grounded then
		if track.WeightTarget < 0.001 then
			track:AdjustWeight(1, state == "run" and runStartFade or fade)
		end
		track:AdjustSpeed(rate)
	end
end

return TrialAnimation
