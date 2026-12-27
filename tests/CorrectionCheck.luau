-- Run in the trial's client Command Bar at spawn, at rest, with a ready snap.
-- The temporary target exists only on this client. The server must reject it.
assert(workspace:GetAttribute("GravitasTrial") and game:GetService("RunService"):IsClient())
local p = game.Players.LocalPlayer
local root = p.Character.PrimaryPart
local context = p.GravitasInput
local run = game:GetService("RunService")
assert(root:GetAttribute("Recharge") == 0 and root:GetAttribute("Supported"))
assert(root:GetAttribute("GravityUp") == Vector3.yAxis)
local wall = Instance.new("Part")
wall.Anchored = true
wall.Size = Vector3.new(12,12,2)
wall.Position = root.Position + Vector3.new(0,0,-18)
wall:AddTag("GravitySurface")
wall.Parent = workspace.GravitySnapTestArena
local point = wall.Position+Vector3.zAxis
local initial = root:GetAttribute("LaunchId")
local origin = root.Position
-- Studio can stall while opening the two client windows. Start the pulse
-- on the frame which actually feeds input, not when the binding is created.
local start, predictedAt, recoveredAt, lastFrame
local largestGap = 0
local initialPrediction
run:BindToRenderStep("TestCorrection", Enum.RenderPriority.Last.Value, function()
	local now = os.clock()
	if not start then
		start = now
		initialPrediction = tostring(run:GetPredictionStatus(root))
	end
	if lastFrame then largestGap = math.max(largestGap, now - lastFrame) end
	lastFrame = now
	if now - start < 0.09 then context.Target.Feed:Fire(point) end
	local launch = root:GetAttribute("LaunchId")
	if launch > initial then
		predictedAt = predictedAt or now
		recoveredAt = nil
	elseif predictedAt and root:GetAttribute("Recharge") == 0 and (root.Position - origin).Magnitude < 0.05 then
		recoveredAt = recoveredAt or now
	end
end)
repeat task.wait() until start and os.clock() - start >= 1.5
run:UnbindFromRenderStep("TestCorrection")
wall:Destroy()
local diagnostic = string.format("status at first pulse %s; input-to-prediction %s; max render gap %.0f ms",
	initialPrediction or "unknown", if predictedAt then string.format("%.0f ms", (predictedAt - start) * 1000) else "none", largestGap * 1000)
assert(predictedAt, "No predicted launch observed; " .. diagnostic)
assert(root:GetAttribute("LaunchId") == initial, "Launch did not roll back; " .. diagnostic)
assert(root:GetAttribute("Recharge") == 0, "Rejected snap spent cooldown; " .. diagnostic)
assert(recoveredAt and (root.Position - origin).Magnitude < 0.05, "Did not converge at spawn; " .. diagnostic)
return string.format("Prediction corrected in %.0f ms; %s", (recoveredAt - predictedAt) * 1000, diagnostic)
