-- Mounted only in the trial. Manual Play never starts the scripted route.
local Players = game:GetService("Players")
local studio = game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or not workspace:GetAttribute("GravitasTrial") then return end
local ok, args = pcall(function() return studio:GetTestArgs() end)
if not ok or (args ~= "GravitasPair" and args ~= "GravitasPairEarly" and args ~= "GravitasSlidePair") then return end

local sync = Instance.new("RemoteEvent")
sync.Name = "TwoClientCheck"
sync:SetAttribute("CheckSlide", args == "GravitasSlidePair")
sync:SetAttribute("CorrectionWarmup", if args == "GravitasPairEarly" then 0.5 else 3)
local phase, ready, reports, respawned = "ready", {}, {}, {}
local results = {}
local function finish(status)
	if phase == "done" then return end
	phase = "done"
	table.insert(results, status)
	studio:EndTest(table.concat(results, "\n"))
end
task.delay(65, function() finish("FAIL timeout in " .. phase) end)

sync.OnServerEvent:Connect(function(player, event, result, own, peer)
	local pair = Players:GetPlayers()
	if #pair ~= 2 then return end
	if event == "ready" and phase == "ready" then
		ready[player] = true
		if not ready[pair[1]] or not ready[pair[2]] then return end
		phase = "route"
		local start = workspace:GetServerTimeNow() + 2
		for i, p in pair do
			sync:FireClient(p, start, if i == 1 then -1 else 1)
		end
	elseif event == "route" and phase == "route" then
		local other = if player == pair[1] then pair[2] else pair[1]
		local root = player.Character.PrimaryPart
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.EvaluateStateMachine or not root.Anchored then
			finish("FAIL server Humanoid controller still active")
			return
		end
		-- Roblox's input replication can restore AutoRotate on an anchored rig.
		-- Check the settled pose against the solver after the route's idle tail.
		local facing, up = root:GetAttribute("FacingTarget"), root:GetAttribute("GravityUp")
		if not facing or not up or root.CFrame.LookVector:Dot(facing) < 0.999
			or root.CFrame.UpVector:Dot(up) < 0.999 then
			finish("FAIL server pose disagrees with movement")
			return
		end
		local here = (own - root.Position).Magnitude
		local there = (peer - other.Character.PrimaryPart.Position).Magnitude
		local errorStuds = math.max(here, there)
		table.insert(results, string.format("%s | max final error %.3f studs", result, errorStuds))
		if not string.find(result, "  PASS\n", 1, true) then finish("FAIL client regression") return end
		if root:GetAttribute("LaunchId") ~= 2 or errorStuds > 0.1 then finish("FAIL server disagreement") return end
		reports[player] = true
		if not reports[pair[1]] or not reports[pair[2]] then return end
		phase = "respawn"
		pair[1]:LoadCharacterAsync()
	elseif event == "respawn" and phase == "respawn" then
		respawned[player] = true
		if respawned[pair[1]] and respawned[pair[2]] then finish("Both clients observed a clean respawn") end
	end
end)
sync.Parent = game.ReplicatedStorage
