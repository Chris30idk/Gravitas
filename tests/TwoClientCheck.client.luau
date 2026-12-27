-- Inputs are scripted only in this test. Measure the other player's actual rig.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
if not Run:IsStudio() or not workspace:GetAttribute("GravitasTrial") then return end
local player = Players.LocalPlayer
local sync = game.ReplicatedStorage:WaitForChild("TwoClientCheck", 15)
if not sync then return end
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
if not corrected then warn(detail) end
local started, side
sync.OnClientEvent:Connect(function(at, direction)
	started, side = at, direction
end)
sync:FireServer("ready")
repeat task.wait() until started
local saw = {correction = corrected}
local peakPing = 0
local function sample(t)
	local up, pos = remote.CFrame.UpVector, remote.Position
	local launches = remote:GetAttribute("LaunchId")
	if t >= 0 and t < 1.5 and pos.X * side < -4 then saw.run = true end
	if t > 2.6 and t < 6.9 and up.Z > 0.99 then
		if pos.Z < -66 and launches == 1 then saw.wall = true end
		if t > 3.4 and pos.Z > -63 then saw.jump = true end
	end
	if t > 5 and t < 6.9 and launches == 1 and remote:GetAttribute("Recharge") > 0 then saw.cooldown = true end
	for _, track in animator:GetPlayingAnimationTracks() do
		if track.IsPlaying and track.Length > 0 then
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
	if t >= 1.5 and t < 1.8 then target = Vector3.new(10*side,20,-70) end
	if (t >= 4.6 and t < 4.9) or (t >= 7 and t < 7.3) then
		target = Vector3.new(10*side,70.25,-30)
	end
	context.Travel.Feed:Fire(move)
	context.Leap.Feed:Fire(t >= 3.5 and t < 3.8)
	context.Target.Feed:Fire(target)
	sample(t)
	label.Text = string.format("%s watching %s  %.1fs", player.Name, other.Name, t)
end
Run:BindToRenderStep("TwoClientRoute", Enum.RenderPriority.Last.Value, drive)
repeat task.wait(0.1) until workspace:GetServerTimeNow() - started >= 10
Run:UnbindFromRenderStep("TwoClientRoute")
local function finished(root)
	return root:GetAttribute("LaunchId") == 2 and root.CFrame.UpVector.Y < -0.99
		and math.abs(root.Position.Y - (70.25 - root:GetAttribute("BodyHeight") - 0.035)) < 0.2
end
saw.self = finished(own)
saw.ceiling = finished(remote)
saw.predicted = Run:GetPredictionStatus(own) == Enum.PredictionStatus.Predicted
local missing = {}
for _, key in {"correction","run","wall","jump","cooldown","runClip","jumpClip","ceiling","self","predicted"} do
	if not saw[key] then table.insert(missing,key) end
end
local result = if #missing == 0 then "PASS" else "MISS " .. table.concat(missing, ",")
label.Text = string.format("%s watching %s  %s\nSelf %s\nPeer %s  Peak ping %.0f ms",
	player.Name, other.Name, result, tostring(own.Position), tostring(remote.Position), peakPing)
label.Text ..= "  " .. tostring(detail)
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
	and fresh:GetAttribute("GravityUp") == Vector3.yAxis
	and (fresh.Position - workspace.SpawnLocation.Position).Magnitude < 5
	and (replaced ~= player or (Run:GetPredictionStatus(fresh) == Enum.PredictionStatus.Predicted
		and player.PlayerGui:FindFirstChild("GravitySnap")))
sync:FireServer("respawn")
