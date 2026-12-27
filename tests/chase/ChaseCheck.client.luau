-- Scripted keyboard-equivalent intent for the Studio chase integration route.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local sync = Storage:WaitForChild("ChaseCheck", 15)
if not sync then return end
local player = Players.LocalPlayer
local state = Storage:WaitForChild("GravitasChaseState")
local request = state:WaitForChild("TagRequest")
local context = player:WaitForChild("GravitasInput")
local role = player:GetAttribute("ChaseRole")
while not role do
	player:GetAttributeChangedSignal("ChaseRole"):Wait()
	role = player:GetAttribute("ChaseRole")
end
local function root(p)
	return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end
local function peer()
	for _, p in Players:GetPlayers() do if p ~= player then return root(p) end end
end
request.OnClientEvent:Connect(function(_, result)
	sync:FireServer(sync:GetAttribute("Stage"), result)
end)
local lastStage
local function drive()
	local stage = sync:GetAttribute("Stage")
	local a,b = root(player),peer()
	if stage == "Approach" and role == "Seeker" and a and b then
		local delta = b.Position-a.Position
		context.Travel.Feed:Fire(if delta.Magnitude > 2.5 then Vector3.xAxis * math.sign(delta.X) else Vector3.zero)
	else
		context.Travel.Feed:Fire(Vector3.zero)
	end
	if lastStage == stage then return end
	local epoch = state:GetAttribute("Epoch")
	if epoch == nil then return end
	lastStage = stage
	if stage == "Invalid" then
		request:FireServer(if role == "Seeker" then epoch-1 else epoch)
	elseif role == "Seeker" and (stage == "Far" or stage == "Valid" or stage == "Duplicate") then
		request:FireServer(epoch)
	end
end
Run:BindToRenderStep("GravitasChaseCheck", Enum.RenderPriority.Last.Value, drive)
sync:FireServer("Ready")
