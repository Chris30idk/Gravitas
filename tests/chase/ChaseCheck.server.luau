-- Automated Studio-only integration route. The normal chase never creates this
-- remote. Drive actual predicted movement; never teleport or edit live roots.
local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Studio = game:GetService("StudioTestService")
local ok, args = pcall(function() return Studio:GetTestArgs() end)
if not ok or args ~= "GravitasChasePair" then return end
local state = Storage:WaitForChild("GravitasChaseState")
local sync = Instance.new("RemoteEvent")
sync.Name = "ChaseCheck"
sync:SetAttribute("Stage", "Ready")
local reports, ready = {}, {}
local done = false
local function finish(message)
	if done then return end
	done = true
	Studio:EndTest(message)
end
task.delay(60, function() finish("FAIL timeout at " .. sync:GetAttribute("Stage")) end)
local function stage(name)
	sync:SetAttribute("Stage", name)
end
sync.OnServerEvent:Connect(function(player, name, result)
	if name == "Ready" then ready[player] = true
	elseif player:GetAttribute("ChaseRole") == "Seeker" and name == sync:GetAttribute("Stage") then
		reports[name] = result
	end
end)
sync.Parent = Storage
local function waitFor(predicate)
	repeat task.wait(0.05) until done or predicate()
	assert(not done, "Test timed out")
end
local function root(role)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("ChaseRole") == role then return p.Character and p.Character:FindFirstChild("HumanoidRootPart"), p end
	end
end
local function run()
	waitFor(function()
		local pair = Players:GetPlayers()
		return #pair == 2 and ready[pair[1]] and ready[pair[2]] and state:GetAttribute("Phase") == "Active"
	end)
	local seeker = assert(root("Seeker"))
	local hider, hiderPlayer = root("Hider")
	assert(hider and seeker:GetAttribute("TrialRole") == "Seeker" and hider:GetAttribute("TrialRole") == "Hider")
	assert((hider.Position-seeker.Position).Magnitude > 20, "Spawn separation")
	local epoch = state:GetAttribute("Epoch")
	local function captures(count)
		assert(state:GetAttribute("Captures") == count, "Unexpected capture count")
	end
	-- Confirm actual server geometry, including an opaque slab, not client guesses.
	local world = require(Storage.Shared.Movement.World)
	local geometry = require(script.Parent.TagGeometry)
	local params = world.params(workspace.GravitySnapTestArena, workspace.SpawnLocation)
	assert(geometry.clear(params, Vector3.new(-7,12,40), Vector3.new(-3,12,40)), "Clear LOS")
	assert(not geometry.clear(params, Vector3.new(-2.1,12,40), Vector3.new(2.1,12,40)), "Slab LOS")
	stage("Far")
	waitFor(function() return reports.Far end)
	assert(reports.Far == "TooFar"); captures(0)
	stage("Approach")
	waitFor(function() return (hider.Position-seeker.Position).Magnitude < 3.5 end)
	stage("Close")
	task.wait(0.8) -- let accepted ground acceleration/braking settle
	assert((hider.Position-seeker.Position).Magnitude <= state:GetAttribute("Reach"), "Approach missed")
	stage("Invalid")
	waitFor(function() return reports.Invalid end)
	assert(reports.Invalid == "Stale")
	task.wait(0.4); captures(0)
	stage("Valid")
	waitFor(function() return reports.Valid end)
	assert(reports.Valid == "Tagged", "Valid tag returned " .. tostring(reports.Valid))
	waitFor(function() return state:GetAttribute("Phase") == "Captured" end)
	captures(1)
	task.wait(0.7)
	stage("Duplicate")
	waitFor(function() return reports.Duplicate end)
	assert(reports.Duplicate == "Inactive"); captures(1)
	stage("Respawn")
	hiderPlayer:LoadCharacterAsync()
	waitFor(function() return root("Hider") ~= hider and state:GetAttribute("Phase") == "Active" end)
	assert(state:GetAttribute("Epoch") ~= epoch, "Epoch not replaced")
	captures(1)
end
local success, detail = pcall(run)
finish(if success then "PASS chase: roles, spawn separation, LOS, range, stale/wrong-role, valid tag, duplicate, respawn" else "FAIL " .. tostring(detail))
