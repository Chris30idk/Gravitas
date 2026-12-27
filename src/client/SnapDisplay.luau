local Display = {}
Display.__index = Display
local white = Color3.fromRGB(244, 247, 250)
local amber = Color3.fromRGB(255, 182, 77)
local cyan = Color3.fromRGB(117, 242, 231)
local dark = Color3.fromRGB(15, 24, 37)

local function make(class, parent, props)
	local obj = Instance.new(class)
	for key, value in props do obj[key] = value end
	obj.Parent = parent
	return obj
end

function Display.new(playerGui, touch, character, trial)
	local self = setmetatable({}, Display)
	local gui = make("ScreenGui", playerGui, {
		Name = "GravitySnap", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 2,
	})
	self.gui = gui
	self.ring = make("Frame", gui, {
		Name = "Reticle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1,
	})
	make("UICorner", self.ring, {CornerRadius = UDim.new(1, 0)})
	self.stroke = make("UIStroke", self.ring, {Thickness = 2})
	local dot = make("Frame", self.ring, {
		BorderSizePixel = 0, BackgroundColor3 = white, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4),
	})
	make("UICorner", dot, {CornerRadius = UDim.new(1, 0)})
	make("UIStroke", dot, {Color = dark, Thickness = 1})
	local bar = make("Frame", gui, {
		Name = "Readout", BackgroundColor3 = dark, BackgroundTransparency = 0.14,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.fromOffset(if touch then 170 else 330, if trial then 66 else 48), BorderSizePixel = 0, ClipsDescendants = true,
	})
	make("UICorner", bar, {CornerRadius = UDim.new(0, 8)})
	local function label(parent, h, y, size)
		return make("TextLabel", parent, {
			BackgroundTransparency = 1, TextColor3 = white, Font = Enum.Font.GothamBold,
			TextSize = size, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), Text = "",
		})
	end
	self.readout = label(bar, 22, 3, 13)
	self.help = label(bar, 16, 23, 11)
	self.help.TextColor3 = Color3.fromRGB(198, 211, 227)
	if trial then
		self.vaultHint = label(bar, 18, 40, 12)
		self.vaultHint.TextColor3 = cyan
		self.vaultHint.Text = if touch then "Jump near edge to vault" else "Space  Jump / Vault near a ledge"
		self.vaultUntil = 0
	end
	self.touch = touch
	self.help.Text = "Drag to aim"
	self.fill = make("Frame", bar, {
		BackgroundColor3 = amber, Position = UDim2.new(0, 0, 1, -3), BorderSizePixel = 0,
	})
	-- The target marker stays flush with the actual surface, including slopes.
	self.target = make("Part", workspace, {
		Name = "LocalSnapTarget", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		Transparency = 1, CastShadow = false, Size = Vector3.new(4, 4, 0.02),
	})
	self.face = make("SurfaceGui", self.target, {
		Face = Enum.NormalId.Front, LightInfluence = 0, CanvasSize = Vector2.new(160, 160),
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, Enabled = false,
	})
	local circle = make("Frame", self.face, {
		Size = UDim2.fromOffset(146, 146), Position = UDim2.fromOffset(7, 7), BackgroundTransparency = 1,
	})
	make("UICorner", circle, {CornerRadius = UDim.new(1, 0)})
	make("UIStroke", circle, {Thickness = 6, Color = cyan, Transparency = 0.13})
	self.launch = make("Sound", gui, {
		Name = "SnapImpulse", SoundId = "rbxasset://sounds/action_jump.mp3", PlaybackSpeed = 1.4, Volume = 0.32,
	})
	self.land = make("Sound", gui, {
		Name = "SnapImpact", SoundId = "rbxasset://sounds/action_jump_land.mp3", PlaybackSpeed = 0.92, Volume = 0.45,
	})
	if trial then
		self.wind = make("Sound", gui, {
			Name = "Slipstream", SoundId = "rbxasset://sounds/action_falling.mp3", Volume = 0, Looped = true,
		})
	end
	self.trails, self.attachments = {}, {}
	for _, side in {"Left", "Right"} do
		local foot = character:FindFirstChild(side .. "Foot") or character:FindFirstChild(side .. " Leg")
		if not foot then continue end
		local function heel(x)
			local a = make("Attachment", foot, {
				Name = "SnapHeel", Position = Vector3.new(x, -foot.Size.Y * 0.35, 0.23),
			})
			table.insert(self.attachments, a)
			return a
		end
		local trail = make("Trail", foot, {
			Name = "SnapWake", Enabled = false, Attachment0 = heel(-0.19), Attachment1 = heel(0.19),
			Lifetime = 0.14, FaceCamera = true, MinLength = 0.08, LightEmission = 0.75,
			WidthScale = NumberSequence.new(1, 0), Transparency = NumberSequence.new(0.16, 1),
			Color = ColorSequence.new(white, cyan),
		})
		table.insert(self.trails, trail)
	end
	return self
end

function Display:updateWind(body, feel, dt, paused)
	local sliding = feel.sliding and feel.speed > 9 and body.grounded
	local sound = self.wind
	local level = 0
	if not paused then
		if sliding then level = 0.29
		elseif feel.dash and feel.speed > 30 then level = 0.45
		elseif body.flight then level = math.min(0.32, body.vel.Magnitude / 300) end
	end
	sound.PlaybackSpeed = sliding and 0.85 or feel.dash and 1.95 or 1.24
	sound.Volume = level + (sound.Volume - level) * math.exp(-(level > 0 and 32 or 16) * dt)
	if level > 0 and not self.windPlaying then
		self.windPlaying = true
		sound:Play()
	elseif level == 0 and sound.Volume < 0.01 and self.windPlaying then
		self.windPlaying = false
		sound:Stop()
	end
end

function Display:clear()
	for _, trail in self.trails do
		trail.Enabled = false
		trail:Clear()
	end
end

function Display:update(motion, hit, pulse, paused, point, cursorAim)
	if self.vaultHint then
		local now = os.clock()
		if motion.vaulting then self.vaultUntil = now + 1 end
		self.vaultHint.Text = if motion.vaulting then "VAULT"
			elseif now < self.vaultUntil then "VAULT triggered"
			elseif self.touch then "Jump near edge to vault" else "Space  Jump / Vault near a ledge"
	end
	local dashTenths = math.ceil(motion.dashLock * 10)
	local slideTenths = math.ceil(motion.slideLock * 10)
	if self.cursorAim ~= cursorAim or self.dashTenths ~= dashTenths or self.slideTenths ~= slideTenths then
		self.cursorAim, self.dashTenths, self.slideTenths = cursorAim, dashTenths, slideTenths
		local dash = dashTenths > 0 and string.format("%.1fs", dashTenths / 10) or "Dash"
		local slide = slideTenths > 0 and string.format("%.1fs", slideTenths / 10) or "Slide"
		if self.touch then
			local a = dashTenths > 0 and "Dash " .. dash or ""
			local b = slideTenths > 0 and "Slide " .. slide or ""
			self.help.Text = (a == "" and b == "") and "Drag to aim" or a .. "   " .. b
		elseif motion.rules.AllowReset then
			self.help.Text = if cursorAim then "Q  Snap    RMB  Orbit    Shift / V  Lock    R  Reset"
				else "Q  Snap    Space  Jump    Shift / V  Unlock    R  Reset"
		else
			local mode = if cursorAim then "Lock" else "Unlock"
			self.help.Text = "RMB Snap   Q " .. dash .. "   Ctrl " .. mode .. "   Shift Sprint   C " .. slide
		end
	end
	self.ring.Position = UDim2.fromOffset(point.X, point.Y)
	local dashWake = motion.dashLock > motion.rules.DashCooldown - 0.2
	for _, trail in self.trails do trail.Enabled = (motion.flight or dashWake) and motion.vel.Magnitude > 30 end
	local ready = motion.cooldown <= 0
	local color = if not ready then amber elseif hit then cyan else white
	self.stroke.Color = color
	self.stroke.Transparency = if hit or not ready then 0 else 0.6
	local size = math.round((if hit then 20 else 14) + pulse * 12)
	self.ring.Size = UDim2.fromOffset(size, size)
	self.ring.Visible = not paused
	self.face.Enabled = hit ~= nil and ready and not paused
	if self.face.Enabled then
		local n = hit.Normal
		local axis = if math.abs(n.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
		self.target.CFrame = CFrame.lookAlong(hit.Position + n * 0.065, n, axis)
	end
	self.readout.TextColor3 = color
	local state = if paused then "MENU" elseif not ready then "CHARGING"
		elseif hit then "SNAP READY" elseif motion.grounded then "GROUND" else "AIR"
	if not paused and not ready and not motion.rules.AllowReset then
		state = string.format("CHARGING %.1fs", math.ceil(motion.cooldown * 10) / 10)
	end
	if not paused and (motion.low or motion.vaulting) then
		local stance = if motion.vaulting then "VAULT" elseif motion.slideTime > 0 then "SLIDE" else "LOW"
		state = if ready then stance else string.format("%s  /  %.1fs", stance, motion.cooldown)
		self.readout.TextColor3 = cyan
	end
	self.readout.Text = string.format("%s    /    %d studs/s", state, math.round(motion.vel.Magnitude))
	self.fill.BackgroundColor3 = color
	self.fill.Size = UDim2.new(motion:charge(), 0, 0, 3)
end

function Display:destroy()
	for _, trail in self.trails do trail:Destroy() end
	for _, a in self.attachments do a:Destroy() end
	self.gui:Destroy()
	self.target:Destroy()
end

return Display
