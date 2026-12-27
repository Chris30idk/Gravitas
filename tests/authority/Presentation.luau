-- Client-only bridge. Render poses and feedback from the predicted snapshot.
local Run = game:GetService("RunService")
local Rules = require(game.ReplicatedStorage.Shared.Movement.Rules)
local Slide = require(game.ReplicatedStorage.Shared.Movement.Slide)
local RunProbe = require(script.Parent.RunProbe)
local Bridge = {}
Bridge.__index = Bridge

function Bridge.new(player, root)
	Run:SetPredictionMode(root, Enum.PredictionMode.On)
	local context = player:WaitForChild("GravitasInput")
	return setmetatable({
		root = root, player = player, travel = context.Travel.Feed, target = context.Target.Feed, leap = context.Leap.Feed,
		dashInput = context.Dash.Feed, dashUntil = 0, dashDirection = Vector3.zero,
		sprintInput = context.Sprint.Feed, slideInput = context.Slide.Feed, slideUntil = 0,
		launchId = 0, landingId = 0, snapUntil = 0, jumpUntil = 0, point = Vector3.zero,
	}, Bridge)
end

-- nil means pending. Start the 50 ms pulse on the first send so a slow
-- render frame cannot expire a button press before the simulation sees it.
local function deadline(value, now, paused)
	if paused then return 0 end
	return value or now + 0.05
end
function Bridge:snap(hit)
	if hit then
		self.point = hit.Position
		self.snapUntil = nil
	end
end

function Bridge:jump()
	self.jumpUntil = nil
end

function Bridge:dash(direction)
	self.dashDirection = direction
	self.dashUntil = nil
end

function Bridge:slide()
	self.slideUntil = nil
end

function Bridge:send(wish, paused, sprint)
	local now = os.clock()
	self.dashUntil = deadline(self.dashUntil, now, paused)
	self.slideUntil = deadline(self.slideUntil, now, paused)
	self.jumpUntil = deadline(self.jumpUntil, now, paused)
	self.snapUntil = deadline(self.snapUntil, now, paused)
	self.dashInput:Fire(now < self.dashUntil and self.dashDirection or Vector3.zero)
	self.travel:Fire(wish)
	self.sprintInput:Fire(not paused and sprint == true)
	self.target:Fire(if not paused and now < self.snapUntil then self.point else Vector3.zero)
	self.leap:Fire(not paused and now < self.jumpUntil)
	self.slideInput:Fire(not paused and now < self.slideUntil)
	if self.probe then self.probe:update(now, not paused and wish.Magnitude >= 0.65) end
end

function Bridge:read(body)
	local root = self.root
	local role = root:GetAttribute("TrialRole")
	local preset = root:GetAttribute("TrialPreset")
	if not role or not preset or not root:GetAttribute("GravityUp") then return false, false end
	if preset == "Practice" and not self.probe and workspace:GetAttribute("GravitasRunCheck") then
		local gui = self.player.PlayerGui:FindFirstChild("GravitySnap")
		if gui then self.probe = RunProbe.new(root, gui) end
	end
	body.rules = Rules.resolve(preset, role)
	body.pos, body.vel, body.up = root.Position, root:GetAttribute("Velocity"), root:GetAttribute("GravityUp")
	body.grounded, body.flight = root:GetAttribute("Supported"), root:GetAttribute("InFlight")
	body.cooldown = root:GetAttribute("Recharge")
	body.dashLock = root:GetAttribute("DashLock") or 0
	body.standHeight = root:GetAttribute("BodyHeight")
	Slide.restoreHeight(body, root:GetAttribute("Low"))
	body.slideTime = root:GetAttribute("SlideTime")
	body.slideLock = root:GetAttribute("SlideLock") or 0
	body.vaulting = bit32.band(root:GetAttribute("HeldActions") or 0, Rules.VaultFlag) ~= 0
	local launch = root:GetAttribute("LaunchId")
	local landing = root:GetAttribute("LandingId")
	local fresh = launch > self.launchId
	-- An authoritative rejection can rewind an ID. Let the next real launch reuse it.
	self.launchId = launch
	if landing > self.landingId then
		body.impact = root:GetAttribute("ImpactSpeed")
	end
	self.landingId = landing
	return true, fresh
end

function Bridge:destroy()
	if self.probe then self.probe:destroy(); self.probe = nil end
	if self.travel.Parent then self:send(Vector3.zero, true) end
end

return Bridge
