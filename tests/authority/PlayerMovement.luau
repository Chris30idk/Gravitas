-- Rollback adapter for the shared solver. Never cache mutable body state between ticks.
local Run = game:GetService("RunService")
local movement = game.ReplicatedStorage.Shared.Movement
local Motion = require(movement.Motion)
local Rules = require(movement.Rules)
local World = require(movement.World)
local Slide = require(movement.Slide)
local Dash = require(movement.Dash)
local TrialAnimation = require(script.Parent.TrialAnimation)
local turnFacing = require(script.Parent.TurnFacing)
local zero = Vector3.zero
local params, spawnPad
local PlayerMovement = {}
local serverPreset = "Practice"

function PlayerMovement.start()
	-- The scripted routes intentionally attempt an illegal snap during recharge.
	if Run:IsServer() then
		local ok, args = pcall(function() return game:GetService("StudioTestService"):GetTestArgs() end)
		if ok and (args == "GravitasPair" or args == "GravitasPairEarly" or args == "GravitasSlidePair") then
			serverPreset = "Competitive"
		end
	end
	local arena = workspace:WaitForChild("GravitySnapTestArena")
	spawnPad = workspace:WaitForChild("SpawnLocation")
	local solids = arena:WaitForChild("CollisionGeometry")
	while #solids:GetChildren() < 17 do solids.ChildAdded:Wait() end
	params = World.params(arena, spawnPad)
end

local function restore(root, body)
	body.vel = root:GetAttribute("Velocity")
	body.vaultExit = root:GetAttribute("VaultExit") or zero
	body.vaultHeight = root:GetAttribute("VaultHeight") or 0
	body.up = root:GetAttribute("GravityUp")
	body.grounded = root:GetAttribute("Supported")
	body.flight = root:GetAttribute("InFlight")
	body.cooldown = root:GetAttribute("Recharge")
	body.dashLock = root:GetAttribute("DashLock")
	body.jumpTime = root:GetAttribute("JumpTime")
	body.grace = root:GetAttribute("Grace")
	Slide.restoreHeight(body, root:GetAttribute("Low"))
	body.slideTime = root:GetAttribute("SlideTime")
	body.slideBuffer = root:GetAttribute("SlideBuffer")
	body.slideLock = root:GetAttribute("SlideLock")
	local life = root:GetAttribute("QueueLife")
	if life > 0 then
		body.queued = {point = root:GetAttribute("Point"), normal = root:GetAttribute("Normal"), life = life}
	end
end

local function commit(root, body, facing)
	root.CFrame = CFrame.lookAlong(body.pos, facing, body.up)
	root:SetAttribute("Velocity", body.vel)
	root:SetAttribute("VaultExit", body.vaultExit)
	root:SetAttribute("VaultHeight", body.vaultHeight)
	root:SetAttribute("GravityUp", body.up)
	root:SetAttribute("Supported", body.grounded)
	root:SetAttribute("InFlight", body.flight)
	root:SetAttribute("Recharge", body.cooldown)
	root:SetAttribute("DashLock", body.dashLock)
	root:SetAttribute("JumpTime", body.jumpTime)
	root:SetAttribute("Grace", body.grace)
	root:SetAttribute("Low", body.low)
	root:SetAttribute("SlideTime", body.slideTime)
	root:SetAttribute("SlideBuffer", body.slideBuffer)
	root:SetAttribute("SlideLock", body.slideLock)
	local q = body.queued
	root:SetAttribute("QueueLife", if q then q.life else 0)
	root:SetAttribute("Point", if q then q.point else zero)
	root:SetAttribute("Normal", if q then q.normal else zero)
end

function PlayerMovement.step(root, humanoid, context, dt)
	local travel = context:FindFirstChild("Travel")
	local target = context:FindFirstChild("Target")
	local leap = context:FindFirstChild("Leap")
	local slide = context:FindFirstChild("Slide")
	local sprint = context:FindFirstChild("Sprint")
	local dashInput = context:FindFirstChild("Dash")
	if not travel or not target or not leap or not slide or not sprint or not dashInput then return end
	local role = root:GetAttribute("TrialRole")
	if not role then
		if Run:IsClient() then return end
		-- Fixed hider preset until a match service owns roles.
		role = "Hider"
		root.Anchored = true
		-- Match the owning client's custom controller. The server should
		-- not independently evaluate default walking, falling or facing.
		humanoid.AutoRotate = false
		humanoid.EvaluateStateMachine = false
		root:SetAttribute("TrialPreset", serverPreset)
		root:SetAttribute("TrialRole", role)
		root:SetAttribute("BodyHeight", math.max(2.45, humanoid.HipHeight + root.Size.Y * 0.5))
		root:SetAttribute("LaunchId", 0)
		root:SetAttribute("LandingId", 0)
		root:SetAttribute("ImpactSpeed", 0)
		root:SetAttribute("HeldActions", 0)
		root:SetAttribute("FacingTarget", -Vector3.zAxis)
		local home = spawnPad.Position + Vector3.yAxis * (spawnPad.Size.Y * 0.5 + root:GetAttribute("BodyHeight") + 0.1)
		commit(root, Motion.new(params, root:GetAttribute("BodyHeight"), home), -Vector3.zAxis)
		return
	end
	local preset = root:GetAttribute("TrialPreset")
	if not preset then return end
	local body = Motion.new(params, root:GetAttribute("BodyHeight"), root.Position, Rules.resolve(preset, role))
	restore(root, body)
	local wish = travel:GetState()
	if not (wish.Magnitude <= 1.001) then wish = zero end
	wish -= body.up * wish:Dot(body.up)
	if wish.Magnitude > 1 then wish = wish.Unit end
	local point = target:GetState()
	local snap = point ~= zero
	-- Pack the four input edges to stay within the predicted root budget.
	local SNAP, JUMP, SLIDE, DASH = 1, 2, 4, 8
	local held = root:GetAttribute("HeldActions") or 0
	if snap and bit32.band(held, SNAP) == 0 and body.cooldown <= body.rules.SnapBuffer then
		body:request(World.validate(body, point))
	end
	local jumping = leap:GetState()
	if jumping and bit32.band(held, JUMP) == 0 then body.jumpTime = body.rules.JumpBuffer end
	local sliding = slide:GetState()
	if sliding and bit32.band(held, SLIDE) == 0 then Slide.request(body) end
	local direction = dashInput:GetState()
	local dashPressed = direction ~= zero and bit32.band(held, DASH) == 0
	body.vaulting = bit32.band(held, Rules.VaultFlag) ~= 0

	local oldUp = body.up
	local facing = root.CFrame.LookVector
	local targetFacing = root:GetAttribute("FacingTarget") or facing
	if body:consume(dt, true) then
		-- Preserve the previous input basis for a half-turn during a steer.
		local turn = Motion.turn(oldUp, body.up, targetFacing:Cross(oldUp).Unit)
		facing = turn:VectorToWorldSpace(facing)
		targetFacing = turn:VectorToWorldSpace(targetFacing)
		wish = turn:VectorToWorldSpace(wish)
		root:SetAttribute("LaunchId", root:GetAttribute("LaunchId") + 1)
	elseif dashPressed and body:dash(direction) then
		targetFacing = (body.vel - body.up * body.vel:Dot(body.up)).Unit
	end
	body:advance(dt, wish, sprint:GetState() == true)
	root:SetAttribute("HeldActions", bit32.bor(snap and SNAP or 0, jumping and JUMP or 0,
		sliding and SLIDE or 0, direction ~= zero and DASH or 0, body.vaulting and Rules.VaultFlag or 0))
	if body.impact > 18 then
		root:SetAttribute("LandingId", root:GetAttribute("LandingId") + 1)
		root:SetAttribute("ImpactSpeed", body.impact)
	end
	if body.low or (body.grounded and Dash.active(body)) then
		local tangent = body.vel - body.up * body.vel:Dot(body.up)
		if tangent.Magnitude > 0.1 then targetFacing = tangent.Unit end
	elseif wish.Magnitude > 0.05 then
		targetFacing = wish.Unit
	end
	root:SetAttribute("FacingTarget", targetFacing)
	commit(root, body, turnFacing(facing, targetFacing, body.up, dt))
	TrialAnimation.step(root, humanoid, body, wish)
end

return PlayerMovement
