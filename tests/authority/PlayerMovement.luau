-- Rollback adapter for the shared solver. Never cache mutable body state between ticks.
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local movement = game.ReplicatedStorage.Shared.Movement
local Motion = require(movement.Motion)
local Rules = require(movement.Rules)
local World = require(movement.World)
local zero = Vector3.zero
local params, spawnPad
local PlayerMovement = {}
local chaseConfig
if workspace:GetAttribute("GravitasChase") then
	chaseConfig = require(game.ReplicatedStorage:WaitForChild("ChaseConfig"))
end

function PlayerMovement.start()
	local arena = workspace:WaitForChild("GravitySnapTestArena")
	spawnPad = workspace:WaitForChild("SpawnLocation")
	local solids = arena:WaitForChild("CollisionGeometry")
	while #solids:GetChildren() < 17 do solids.ChildAdded:Wait() end
	params = World.params(arena, spawnPad)
end

local function restore(root, body)
	body.vel = root:GetAttribute("Velocity")
	body.up = root:GetAttribute("GravityUp")
	body.grounded = root:GetAttribute("Supported")
	body.flight = root:GetAttribute("InFlight")
	body.cooldown = root:GetAttribute("Recharge")
	body.jumpTime = root:GetAttribute("JumpTime")
	body.grace = root:GetAttribute("Grace")
	local life = root:GetAttribute("QueueLife")
	if life > 0 then
		body.queued = {point = root:GetAttribute("Point"), normal = root:GetAttribute("Normal"), life = life}
	end
end

local function commit(root, body, facing)
	root.CFrame = CFrame.lookAlong(body.pos, facing, body.up)
	root:SetAttribute("Velocity", body.vel)
	root:SetAttribute("GravityUp", body.up)
	root:SetAttribute("Supported", body.grounded)
	root:SetAttribute("InFlight", body.flight)
	root:SetAttribute("Recharge", body.cooldown)
	root:SetAttribute("JumpTime", body.jumpTime)
	root:SetAttribute("Grace", body.grace)
	local q = body.queued
	root:SetAttribute("QueueLife", if q then q.life else 0)
	root:SetAttribute("Point", if q then q.point else zero)
	root:SetAttribute("Normal", if q then q.normal else zero)
end

-- The engine may replace tracks on rollback. Look up the live track each tick.
local function animate(root, humanoid, body)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local clips = root.Parent:FindFirstChild("Animate")
	if not animator or not clips then return end
	local vertical = body.vel:Dot(body.up)
	local speed = (body.vel - body.up * vertical).Magnitude
	local state = ""
	if not body.grounded then
		state = if vertical > 3 then "jump" else "fall"
	elseif speed > 0.8 then
		state = if speed > 12 then "run" else "walk"
	end
	local previous = root:GetAttribute("MotionClip") or ""
	if previous ~= state then
		local group = clips:FindFirstChild(previous)
		local clip = group and group:FindFirstChildOfClass("Animation")
		local track = clip and animator:GetTrackByAnimationId(clip.AnimationId)
		if track then track:Stop(0.12) end
		root:SetAttribute("MotionClip", state)
	end
	if state == "" then return end
	local group = clips:FindFirstChild(state)
	local clip = group and group:FindFirstChildOfClass("Animation")
	if not clip or clip.AnimationId == "" then return end
	local track = animator:GetTrackByAnimationId(clip.AnimationId) or animator:LoadAnimation(clip)
	if not track.IsPlaying then track:Play(0.12) end
	if body.grounded then
		track:AdjustSpeed(math.clamp(speed / (if state == "run" then 16 else 8), 0.4, 1.7))
	end
end

function PlayerMovement.step(root, humanoid, context, dt)
	local travel = context:FindFirstChild("Travel")
	local target = context:FindFirstChild("Target")
	local leap = context:FindFirstChild("Leap")
	if not travel or not target or not leap then return end
	local role = root:GetAttribute("TrialRole")
	if not role then
		if Run:IsClient() then return end
		-- Original regression trial remains fixed Hider. The chase
		-- assigns a server-owned role before this life initializes.
		role = "Hider"
		if chaseConfig then
			local player = Players:GetPlayerFromCharacter(root.Parent)
			role = player and player:GetAttribute("ChaseRole")
			if role ~= "Seeker" and role ~= "Hider" then return end
		end
		root.Anchored = true
		root:SetAttribute("TrialRole", role)
		root:SetAttribute("BodyHeight", math.max(2.45, humanoid.HipHeight + root.Size.Y * 0.5))
		root:SetAttribute("LaunchId", 0)
		root:SetAttribute("LandingId", 0)
		root:SetAttribute("ImpactSpeed", 0)
		root:SetAttribute("HeldSnap", false)
		root:SetAttribute("HeldJump", false)
		local home = spawnPad.Position + Vector3.yAxis * (spawnPad.Size.Y * 0.5 + root:GetAttribute("BodyHeight") + 0.1)
		if chaseConfig then
			home += Vector3.xAxis * chaseConfig.SpawnOffset * (if role == "Seeker" then -1 else 1)
		end
		commit(root, Motion.new(params, root:GetAttribute("BodyHeight"), home, Rules.resolve("Competitive", role)), -Vector3.zAxis)
		return
	end
	local body = Motion.new(params, root:GetAttribute("BodyHeight"), root.Position, Rules.resolve("Competitive", role))
	restore(root, body)
	local wish = travel:GetState()
	if not (wish.Magnitude <= 1.001) then wish = zero end
	wish -= body.up * wish:Dot(body.up)
	if wish.Magnitude > 1 then wish = wish.Unit end
	local point = target:GetState()
	local snap = point ~= zero
	if snap and not root:GetAttribute("HeldSnap") and body.cooldown <= body.rules.SnapBuffer then
		body:request(World.validate(body, point))
	end
	root:SetAttribute("HeldSnap", snap)
	local jumping = leap:GetState()
	if jumping and not root:GetAttribute("HeldJump") then body.jumpTime = body.rules.JumpBuffer end
	root:SetAttribute("HeldJump", jumping)

	local oldUp = body.up
	local facing = root.CFrame.LookVector
	if body:consume(dt, true) then
		local turn = Motion.turn(oldUp, body.up, root.CFrame.RightVector)
		facing = turn:VectorToWorldSpace(facing)
		wish = turn:VectorToWorldSpace(wish)
		root:SetAttribute("LaunchId", root:GetAttribute("LaunchId") + 1)
	end
	body:advance(dt, wish)
	if body.impact > 18 then
		root:SetAttribute("LandingId", root:GetAttribute("LandingId") + 1)
		root:SetAttribute("ImpactSpeed", body.impact)
	end
	if wish.Magnitude > 0.05 then facing = wish.Unit end
	commit(root, body, facing)
	animate(root, humanoid, body)
end

return PlayerMovement
