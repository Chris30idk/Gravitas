-- Client-only bridge. Render poses and feedback from the predicted snapshot.
local Run = game:GetService("RunService")
local Rules = require(game.ReplicatedStorage.Shared.Movement.Rules)
local Bridge = {}
Bridge.__index = Bridge

function Bridge.new(player, root)
	Run:SetPredictionMode(root, Enum.PredictionMode.On)
	local context = player:WaitForChild("GravitasInput")
	return setmetatable({
		root = root, travel = context.Travel.Feed, target = context.Target.Feed, leap = context.Leap.Feed,
		launchId = 0, landingId = 0, snapUntil = 0, jumpUntil = 0, point = Vector3.zero,
	}, Bridge)
end

-- Hold computed pulses across a simulation tick, including at high render FPS.
function Bridge:snap(hit)
	if hit then
		self.point = hit.Position
		self.snapUntil = os.clock() + 0.05
	end
end

function Bridge:jump()
	self.jumpUntil = os.clock() + 0.05
end

function Bridge:send(wish, paused)
	local now = os.clock()
	self.travel:Fire(wish)
	self.target:Fire(if not paused and now < self.snapUntil then self.point else Vector3.zero)
	self.leap:Fire(not paused and now < self.jumpUntil)
end

function Bridge:read(body)
	local root = self.root
	local role = root:GetAttribute("TrialRole")
	local preset = root:GetAttribute("TrialPreset")
	if not role or not preset or not root:GetAttribute("GravityUp") then return false, false end
	body.rules = Rules.resolve(preset, role)
	body.pos, body.vel, body.up = root.Position, root:GetAttribute("Velocity"), root:GetAttribute("GravityUp")
	body.grounded, body.flight = root:GetAttribute("Supported"), root:GetAttribute("InFlight")
	body.cooldown = root:GetAttribute("Recharge")
	body.height = root:GetAttribute("BodyHeight")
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
	if self.travel.Parent then self:send(Vector3.zero, true) end
end

return Bridge
