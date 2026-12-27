-- Inputs are scripted only in this test. Measure the other player's actual rig.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
if not Run:IsStudio() or not workspace:GetAttribute("GravitasTrial") then return end
local player = Players.LocalPlayer
local sync = game.ReplicatedStorage:WaitForChild("TwoClientCheck", 15)
if not sync then return end
local checkSlide = sync:GetAttribute("CheckSlide")
local context = player:WaitForChild("GravitasInput")
local gui = Instance.new("ScreenGui")
gui.Name = "TrialResults"
gui.ResetOnSpawn = false
gui.Parent = player.PlayerGui
local label = Instance.new("TextLabel")
label.Size = UDim2.new(1,0,0,96)
label.BackgroundColor3 = Color3.fromRGB(24,32,40)
label.TextColor3 = Color3.new(1,1,1)
label.Font = Enum.Font.Code
label.TextSize = 15
label.TextWrapped = true
label.Text = "Waiting for both players"
label.Parent = gui

local function readyRoot(p)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return root and root:GetAttribute("GravityUp") and root
end
local other
repeat
	task.wait(0.1)
	for _, p in Players:GetPlayers() do
		if p ~= player then other = p end
	end
until other and readyRoot(player) and readyRoot(other) and player.PlayerGui:FindFirstChild("GravitySnap")
local own, remote = readyRoot(player), readyRoot(other)
local animator = remote.Parent.Humanoid:WaitForChild("Animator")
local function animationId(animation)
	return animation and animation.AnimationId:match("%d+")
end
local clips = remote.Parent:WaitForChild("Animate")
local runId = animationId(clips.run:FindFirstChildOfClass("Animation"))
local jumpId = animationId(clips.jump:FindFirstChildOfClass("Animation"))
repeat task.wait() until own:GetAttribute("Supported")
-- Isolate steady-state rollback from Studio startup stalls.
task.wait(sync:GetAttribute("CorrectionWarmup") or 3)
local corrected, detail = pcall(require, game.ReplicatedStorage.CorrectionCheck)
corrected = corrected and type(detail) == "string" and detail:find("Prediction corrected in ", 1, true) == 1
if not corrected then warn(detail) end
local started, side
sync.OnClientEvent:Connect(function(at, direction)
	started, side = at, direction
end)
sync:FireServer("ready")
repeat task.wait() until started
local saw = {correction = corrected}
local peakPing = 0
-- Diagnostic only: track replacements/phase reversals can be legitimate
-- reconciliation or looping. Observe both local and remote rigs without
-- changing any animation, physics, or input timing.
local function onsetProbe(root)
	local rigAnimator = root.Parent.Humanoid:FindFirstChildOfClass("Animator")
	local rigClips = root.Parent:FindFirstChild("Animate")
	local group = rigClips and rigClips:FindFirstChild("run")
	local clip = group and group:FindFirstChildOfClass("Animation")
	return {root = root, animator = rigAnimator, id = animationId(clip), transitions = 0,
		walk = 0, run = 0, replacements = 0, rewinds = 0, duplicates = 0}
end
local localProbe, remoteProbe = onsetProbe(own), onsetProbe(remote)
local function inspectOnset(probe)
	local state = probe.root:GetAttribute("MotionClip") or ""
	if probe.state ~= nil and state ~= probe.state then probe.transitions += 1 end
	probe.state = state
	if state == "walk" then probe.walk += 1 end
	if not probe.animator or not probe.id then return end
	local count, live = 0, nil
	for _, track in probe.animator:GetPlayingAnimationTracks() do
		if track.IsPlaying and track.WeightTarget > 0.01 and track.Length > 0 and animationId(track.Animation) == probe.id then
			count += 1
			live = track
		end
	end
	if count > 1 then probe.duplicates += 1 end
	if live then
		probe.run += 1
		local phase = live.TimePosition / live.Length
		if probe.track and probe.track ~= live then probe.replacements += 1 end
		if probe.phase and probe.phase < 0.85 and phase < probe.phase - 0.03 then
			probe.rewinds += 1
		end
		probe.track, probe.phase = live, phase
	else
		probe.track, probe.phase = nil, nil
	end
end
local function onsetReport(name, probe)
	return string.format("%s onset: gait changes=%d walk frames=%d run frames=%d handle changes=%d phase reversals=%d duplicate frames=%d",
		name, probe.transitions, probe.walk, probe.run, probe.replacements, probe.rewinds, probe.duplicates)
end
local function observeSlide(root, prefix, direction)
	if root.CFrame.UpVector.Y > -0.99 then return end
	local velocity = root:GetAttribute("Velocity")
	if root:GetAttribute("Low") and root:GetAttribute("SlideTime") > 0 and velocity.Z > 28 then
		saw[prefix .. "Slide"] = true
	elseif saw[prefix .. "Slide"] and not root:GetAttribute("Low") and velocity.Y < -15 and velocity.Z > 28 then
		saw[prefix .. "SlideJump"] = true
	end
	if saw[prefix .. "SlideJump"] and not root:GetAttribute("Supported")
		and velocity.X * direction > 5 and velocity.Z > 25 then
		saw[prefix .. "AirTurn"] = true
	end
end
local function sample(t)
	if checkSlide and t >= 10 then
		observeSlide(own, "own", side)
		observeSlide(remote, "remote", -side)
	end
	if t >= 0 and t < 1.2 then
		inspectOnset(localProbe)
		inspectOnset(remoteProbe)
	end
	local up, pos = remote.CFrame.UpVector, remote.Position
	local launches = remote:GetAttribute("LaunchId")
	if t >= 0 and t < 1.5 and pos.X * side < -4 then saw.run = true end
	if t > 2.6 and t < 6.9 and up.Z > 0.99 then
		if pos.Z < -66 and launches == 1 then saw.wall = true end
		if t > 3.4 and pos.Z > -63 then saw.jump = true end
	end
	if t > 5 and t < 6.9 and launches == 1 and remote:GetAttribute("Recharge") > 0 then saw.cooldown = true end
	for _, track in animator:GetPlayingAnimationTracks() do
		if track.IsPlaying and track.WeightTarget > 0.01 and track.Length > 0 then
			local id = animationId(track.Animation)
			if id and id == runId then saw.runClip = true end
			if id and id == jumpId then saw.jumpClip = true end
		end
	end
	peakPing = math.max(peakPing, player:GetNetworkPing() * 1000)
end
local function drive()
	local t = workspace:GetServerTimeNow() - started
	local target, move = Vector3.zero, Vector3.zero
	if t >= 0 and t < 0.55 then move = Vector3.xAxis * side end
	-- A longer opening stride puts Step_1 across the left player's old
	-- sightline to X=-10. Aim through the clear middle of the chamber.
	if t >= 1.5 and t < 1.8 then target = Vector3.new(-5 * side, 20, -70) end
	if (t >= 4.6 and t < 4.9) or (t >= 7 and t < 7.3) then
		target = Vector3.new(10*side,70.25,-30)
	end
	local jump = t >= 3.5 and t < 3.8
	if checkSlide then
		if t >= 10 and t < 11.3 then
			move = Vector3.zAxis
		elseif t >= 11.3 and t < 11.55 then
			move = (Vector3.zAxis + Vector3.xAxis * side).Unit
		end
		context.Slide.Feed:Fire(t >= 10.9 and t < 11.05)
		jump = jump or (t >= 11.12 and t < 11.3)
	end
	context.Travel.Feed:Fire(move)
	context.Sprint.Feed:Fire(move.Magnitude > 0)
	context.Leap.Feed:Fire(jump)
	context.Target.Feed:Fire(target)
	sample(t)
	label.Text = string.format("%s watching %s  %.1fs", player.Name, other.Name, t)
end
Run:BindToRenderStep("TwoClientRoute", Enum.RenderPriority.Last.Value, drive)
local duration = if checkSlide then 13.5 else 10
repeat task.wait(0.1) until workspace:GetServerTimeNow() - started >= duration
Run:UnbindFromRenderStep("TwoClientRoute")
local function finished(root)
	return root:GetAttribute("LaunchId") == 2 and root.CFrame.UpVector.Y < -0.99
		and math.abs(root.Position.Y - (70.25 - root:GetAttribute("BodyHeight") - 0.035)) < 0.2
end
local function finishDetail(root)
	return string.format("launches=%d upY=%.3f height error=%.3f",
		root:GetAttribute("LaunchId"), root.CFrame.UpVector.Y,
		root.Position.Y - (70.25 - root:GetAttribute("BodyHeight") - 0.035))
end
saw.self = finished(own)
saw.ceiling = finished(remote)
saw.predicted = Run:GetPredictionStatus(own) == Enum.PredictionStatus.Predicted
saw.ownRunClip = localProbe.run > 0
local missing = {}
for _, key in {"correction","run","wall","jump","cooldown","runClip","ownRunClip","jumpClip","ceiling","self","predicted"} do
	if not saw[key] then table.insert(missing,key) end
end
if checkSlide then
	for _, key in {"ownSlide","ownSlideJump","ownAirTurn","remoteSlide","remoteSlideJump","remoteAirTurn"} do
		if not saw[key] then table.insert(missing,key) end
	end
end
local result = if #missing == 0 then "PASS" else "MISS " .. table.concat(missing, ",")
label.Text = string.format("%s watching %s  %s\nSelf %s\nPeer %s  Peak ping %.0f ms",
	player.Name, other.Name, result, tostring(own.Position), tostring(remote.Position), peakPing)
label.Text ..= "  " .. tostring(detail)
if not saw.self then label.Text ..= "\nSelf " .. finishDetail(own) end
if not saw.ceiling then label.Text ..= "\nPeer " .. finishDetail(remote) end
label.Text ..= "\n" .. onsetReport("Local", localProbe) .. "\n" .. onsetReport("Remote", remoteProbe)
print(label.Text)
sync:FireServer("route", label.Text, own.Position, remote.Position)

local replaced = if side == -1 then player else other
local previous = if side == -1 then own else remote
local fresh
repeat
	task.wait(0.1)
	fresh = readyRoot(replaced)
until fresh and fresh ~= previous and fresh:GetAttribute("Supported")
	and fresh:GetAttribute("LaunchId") == 0 and fresh:GetAttribute("Recharge") == 0
	and fresh:GetAttribute("DashLock") == 0 and fresh:GetAttribute("HeldActions") == 0
	and fresh:GetAttribute("VaultExit") == Vector3.zero and fresh:GetAttribute("VaultHeight") == 0
	and fresh:GetAttribute("Low") == false and fresh:GetAttribute("SlideTime") == 0
	and fresh:GetAttribute("SlideLock") == 0 and fresh:GetAttribute("SlideBuffer") == 0
	and fresh:GetAttribute("GravityUp") == Vector3.yAxis
	and (fresh.Position - workspace.SpawnLocation.Position).Magnitude < 5
	and (replaced ~= player or (Run:GetPredictionStatus(fresh) == Enum.PredictionStatus.Predicted
		and player.PlayerGui:FindFirstChild("GravitySnap")))
sync:FireServer("respawn")
