-- Trial-only, owner-local artwork. All geometry is pooled per life and depth tested.
local Ink = {}
Ink.__index = Ink
local black = Color3.fromRGB(14, 15, 27)
local paper = Color3.fromRGB(255, 249, 222)
local flame = Color3.fromRGB(255, 73, 37)
local lime = Color3.fromRGB(202, 255, 35)
local aqua = Color3.fromRGB(45, 247, 229)
local colors = {
	DASH=flame, SLIDE=lime, ["SLIDE JUMP"]=lime, SNAP=aqua, IMPACT=aqua, REDIRECT=lime,
}

local function shape(parent, class)
	local part = Instance.new(class)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow, part.Transparency = false, 1
	part.Material = Enum.Material.SmoothPlastic
	part.Size = Vector3.new(0.1, 0.1, 0.1)
	part.Parent = parent
	return part
end

-- Two tapered skate marks follow the contact plane even when feet cross in a clip.
local function stripe(carrier, offset, width, color)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position = Vector3.new(offset - width / 2, 0, 0)
	b.Position = Vector3.new(offset + width / 2, 0, 0)
	a.Parent, b.Parent = carrier, carrier
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Enabled, trail.Lifetime, trail.MinLength = false, 0.24, 0.08
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Color, trail.LightEmission = ColorSequence.new(paper, color), 0.45
	trail.Parent = carrier
	return trail
end

-- A quick, tilted print above the instrument strip. Leave the reticle clear.
local function stamp(gui)
	local tag = Instance.new("Frame")
	tag.Name, tag.Visible, tag.Rotation = "MoveStamp", false, -5
	tag.AnchorPoint = Vector2.new(0.5, 1)
	tag.Size = UDim2.fromOffset(166, 32)
	tag.BackgroundColor3, tag.BorderSizePixel = black, 0
	tag.Parent = gui
	local face = Instance.new("TextLabel")
	face.Size, face.Position = UDim2.fromScale(1, 1), UDim2.fromOffset(-4, -4)
	face.BorderSizePixel, face.TextColor3 = 0, black
	face.Font, face.TextSize = Enum.Font.GothamBlack, 21
	face.Parent = tag
	for i = 1, 3 do
		local tick = Instance.new("Frame")
		tick.BorderSizePixel, tick.Rotation = 0, 16
		tick.Position = UDim2.fromOffset(165 + i * 8, 0)
		tick.Size = UDim2.fromOffset(6, 32 - i * 5)
		tick.BackgroundColor3 = i == 1 and black or paper
		tick.Parent = tag
	end
	return tag, face
end

function Ink.new(character, gui)
	local self = setmetatable({}, Ink)
	local group = Instance.new("Folder")
	group.Name, group.Parent = "GravitasInk", workspace
	self.group = group
	self.tag, self.face = stamp(gui)
	local outline = Instance.new("Highlight")
	outline.Adornee, outline.DepthMode = character, Enum.HighlightDepthMode.Occluded
	outline.OutlineColor, outline.FillTransparency = black, 1
	outline.Parent = group
	self.outline = outline
	self.skate = shape(group, "Part")
	self.rails = {}
	for _, side in ipairs({-1, 1}) do
		table.insert(self.rails, stripe(self.skate, 0.72 * side, 0.32, lime))
		table.insert(self.rails, stripe(self.skate, 1.03 * side, 0.09, aqua))
	end
	self.marks = {}
	for i = 1, 12 do
		local edge, fill = shape(group, "WedgePart"), shape(group, "WedgePart")
		edge.Color, fill.Material = black, Enum.Material.Neon
		self.marks[i] = {edge=edge, fill=fill}
	end
	local wind = Instance.new("Sound")
	wind.Name, wind.SoundId = "Slipstream", "rbxasset://sounds/action_falling.mp3"
	wind.Volume, wind.Looped, wind.Parent = 0, true, gui
	self.wind = wind
	return self
end

-- A directional fan for pushes, a broken star for surface impacts.
function Ink:burst(body, event, forward)
	local up = body.up
	local origin = body.pos - up * body.height
	if event == "SLIDE JUMP" and self.contact then origin = self.contact end
	local right = forward:Cross(up)
	local radial = event == "REDIRECT" or event == "IMPACT"
	local span = radial and 2 * math.pi or 2.6
	local scale = radial and 1.3 or event == "SLIDE" and 0.72 or 1
	for i, mark in ipairs(self.marks) do
		local angle = ((i - 0.5) / #self.marks - 0.5) * span
		local out = right * math.sin(angle) - forward * math.cos(angle)
		local across = up:Cross(out)
		mark.frame = CFrame.fromMatrix(origin, up, across, -out)
		mark.length = (1.7 + (i * 7 % 5) * 0.64) * scale
		mark.width = i % 3 == 0 and 0.55 or 0.24
		mark.fill.Color = i % 3 == 1 and paper or colors[event]
	end
	self.time = 0
end

function Ink:drawBurst(dt)
	if not self.time then return end
	local t = math.min(1, self.time / 0.23)
	local fade = math.max(0, (t - 0.55) / 0.45)
	for _, mark in ipairs(self.marks) do
		local length = mark.length * (0.64 + 0.36 * math.sin(t * math.pi)) * (1 - t * t)
		local width = mark.width * (1 - t)
		local frame = mark.frame * CFrame.new(0.04, 0, -0.65 - 2.8 * t - length / 2)
		mark.edge.Size = Vector3.new(0.025, width + 0.13, length + 0.38)
		mark.fill.Size = Vector3.new(0.025, math.max(0.01, width), math.max(0.01, length))
		mark.edge.CFrame, mark.fill.CFrame = frame, frame * CFrame.new(0.03, 0, 0)
		mark.edge.Transparency, mark.fill.Transparency = fade, fade
	end
	self.time = self.time + dt
	if t >= 1 then self.time = nil end
end

function Ink:update(body, feel, event, forward, dt, paused, reduced)
	local active = not paused and not reduced
	local hue = colors[feel.action] or paper
	local flash = active and math.max(0, 1 - feel.age / 0.19) or 0
	self.outline.OutlineColor = black:Lerp(paper, flash)
	self.outline.FillColor = hue
	self.outline.FillTransparency = 1 - flash * 0.42
	local show = not paused and colors[feel.action] ~= nil and feel.age < 0.42
	self.tag.Visible = show
	if show then
		self.face.Text, self.face.BackgroundColor3 = feel.action, hue
		local offset = active and -28 * math.exp(-30 * feel.age) or 0
		self.tag.Position = UDim2.new(0.5, -12 + offset, 1, -87)
	end
	if body.grounded then self.contact = body.pos - body.up * body.height end
	if active and colors[event] and event ~= "SNAP" then
		self:burst(body, event, feel.dir or forward)
	elseif (not active or body.flight) and self.time then
		self.time = 1
	end
	self:drawBurst(dt)

	local sliding = feel.sliding and feel.speed > 9 and body.grounded
	local draw = active and sliding
	if draw then
		local origin = body.pos - body.up * (body.height - 0.065)
		if self.last and (origin - self.last).Magnitude > 6 then
			for _, trail in ipairs(self.rails) do trail:Clear() end
		end
		self.skate.CFrame = CFrame.lookAlong(origin, feel.dir, body.up)
		self.last = origin
	else
		self.last = nil
	end
	for _, trail in ipairs(self.rails) do
		if trail.Enabled ~= draw then
			if draw or not active then trail:Clear() end
			trail.Enabled = draw
		end
	end

	local sound = self.wind
	local level = 0
	if not paused then
		if sliding then level = 0.29
		elseif feel.dash and feel.speed > 30 then level = 0.45
		elseif body.flight then level = math.min(0.32, body.vel.Magnitude / 300) end
	end
	sound.PlaybackSpeed = sliding and 0.85 or feel.dash and 1.95 or 1.24
	sound.Volume = level + (sound.Volume - level) * math.exp(-(level > 0 and 32 or 16) * dt)
	if level > 0 and not self.playing then
		self.playing = true
		sound:Play()
	elseif level == 0 and sound.Volume < 0.01 and self.playing then
		self.playing = false
		sound:Stop()
	end
end

function Ink:destroy()
	self.tag:Destroy()
	self.wind:Destroy()
	self.group:Destroy()
end

return Ink
