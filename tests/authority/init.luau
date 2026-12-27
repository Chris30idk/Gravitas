-- Separate Studio trial only. Both peers execute one fixed simulation callback.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Movement = require(script.PlayerMovement)

local Simulation = {}
local contextName = "GravitasInput"

local function createContext(player)
	if player:FindFirstChild(contextName) then return end
	local context = Instance.new("InputContext")
	context.Name = contextName
	for _, name in {"Travel", "Target", "Dash", "Leap", "Slide", "Sprint"} do
		local action = Instance.new("InputAction")
		action.Name = name
		local vector = name == "Travel" or name == "Target" or name == "Dash"
		action.Type = if vector then Enum.InputActionType.Direction3D else Enum.InputActionType.Bool
		local binding = Instance.new("InputBinding")
		binding.Name = "Feed"
		binding.Type = Enum.InputBindingType.Scriptable
		binding.Parent = action
		action.Parent = context
	end
	context.Parent = player
end

local function simulate(dt)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(contextName)
		if not root or not humanoid or not context or humanoid.Health <= 0 then continue end
		if Run:GetPredictionStatus(root) == Enum.PredictionStatus.None then continue end
		Movement.step(root, humanoid, context, dt)
	end
end

function Simulation.Start()
	assert(Run:IsStudio() and workspace.AuthorityMode == Enum.AuthorityMode.Server, "Use the Studio authority trial build")
	Movement.start()
	if Run:IsServer() then
		Players.PlayerAdded:Connect(createContext)
		for _, player in Players:GetPlayers() do createContext(player) end
	end
	Run:BindToSimulation(simulate, Enum.StepFrequency.Hz60)
end

return Simulation
