-- Temporary local Studio diagnostic. Reads rendered tracks only during onset.
-- No measurements are sent to the server or used to drive the rig.
local Run = game:GetService("RunService")
local Probe = {}
Probe.__index = Probe

function Probe.new(root, gui)
	local label = Instance.new("TextLabel")
	label.Name = "RunCheck"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 54)
	label.Size = UDim2.fromOffset(440, 58)
	label.BackgroundColor3 = Color3.fromRGB(15,24,37)
	label.BackgroundTransparency = 0.12
	label.TextColor3 = Color3.fromRGB(195,245,249)
	label.Font = Enum.Font.Code
	label.TextSize = 15
	label.Visible = false
	label.Parent = gui
	local self = setmetatable({root=root, label=label, attempts=0}, Probe)
	-- Event availability varies by Studio version. Missing data is not zero.
	local ok, connection = pcall(function()
		return Run.Misprediction:Connect(function(_, entries)
			local s = self.sample
			if not s then return end
			s.events = s.events + 1
			for _, entry in ipairs(entries) do
				local object = entry
				if type(entry) == "table" then object = entry.Instance or entry end
				if object == root then s.rootErrors = s.rootErrors + 1; break end
			end
		end)
	end)
	if ok then self.connection = connection end
	return self
end

local function inspect(root, s, now)
	s.gap = math.max(s.gap, now - s.last)
	s.last = now
	local gait = root:GetAttribute("MotionClip") or ""
	if gait ~= "run" then
		if s.running then s.drops = s.drops + 1 end
		s.running = false
		return
	end
	s.running = true
	local rig = root.Parent
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local clips = rig:FindFirstChild("Animate")
	local group = clips and clips:FindFirstChild("run")
	local clip = group and group:FindFirstChildOfClass("Animation")
	local id = clip and clip.AnimationId:match("%d+")
	local live, count = nil, 0
	if animator and id then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			if track.IsPlaying and track.WeightTarget > 0.01 then
				if track.Priority ~= Enum.AnimationPriority.Core and track.Priority ~= Enum.AnimationPriority.Idle then
					count = count + 1
				end
				if track.Animation and track.Animation.AnimationId:match("%d+") == id then live = track end
			end
		end
	end
	s.peak = math.max(s.peak, count)
	if not live or live.Length <= 0 then s.missing = s.missing + 1; return end
	if not s.delay then s.delay = now - s.start end
	local phase = live.TimePosition / live.Length
	if s.track and s.track ~= live then
		s.swaps = s.swaps + 1
	elseif s.phase and s.phase < 0.85 and phase < s.phase - 0.1 then
		s.rewinds = s.rewinds + 1
	end
	s.track, s.phase = live, phase
end

function Probe:update(now, moving)
	if moving and not self.moving and self.root:GetAttribute("Supported") then
		self.attempts = self.attempts + 1
		self.sample = {start=now, last=now, gap=0, peak=0, missing=0, drops=0,
			swaps=0, rewinds=0, events=0, rootErrors=0}
		self.label.Visible = false
	end
	self.moving = moving
	local s = self.sample
	if not s then
		if self.label.Visible and now > self.hideAt then self.label.Visible = false end
		return
	end
	inspect(self.root, s, now)
	if now - s.start < 0.75 then return end
	self.sample = nil
	local errors = self.connection and string.format("%d/%d", s.rootErrors, s.events) or "n/a"
	local delay = s.delay and string.format("%.0fms", s.delay*1000) or "none"
	self.label.Text = string.format(
		"RUN CHECK #%d   clip %s   max frame %.0fms\nGait exits %d   missing %d   peak tracks %d\nSwaps %d   rewinds %d   prediction (root/all) %s",
		self.attempts, delay, s.gap*1000, s.drops, s.missing, s.peak, s.swaps, s.rewinds, errors)
	self.hideAt = now + 12
	self.label.Visible = true
end

function Probe:destroy()
	if self.connection then self.connection:Disconnect() end
	self.label:Destroy()
end

return Probe
