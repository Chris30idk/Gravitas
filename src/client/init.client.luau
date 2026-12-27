-- Gravity Snap | local movement lab. Requires the tagged Studio test chamber.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local Motion = require(script:WaitForChild("SnapMotion"))
local World = require(game.ReplicatedStorage.Shared.Movement.World)
local Display = require(script:WaitForChild("SnapDisplay"))
local Locomotion = require(script:WaitForChild("Locomotion"))
local SnapView = require(script:WaitForChild("SnapView"))
local Trial, MoveFeel, MoveInk
if Run:IsStudio() and workspace:GetAttribute("GravitasTrial") then
	local simulation = game.ReplicatedStorage:WaitForChild("Simulation")
	require(simulation).Start()
	Trial = require(simulation.Presentation)
	MoveFeel = require(script:WaitForChild("MoveFeel"))
	MoveInk = require(script:WaitForChild("MoveInk"))
end
local arena = workspace:WaitForChild("GravitySnapTestArena", 10)
if not arena then
	warn("Gravity Snap requires Workspace.GravitySnapTestArena. Using standard movement.")
	return
end
local spawnPad = workspace:WaitForChild("SpawnLocation", 10)
if not spawnPad then
	warn("Gravity Snap requires a SpawnLocation inside the chamber.")
	return
end
local touch = Input.TouchEnabled and not Input.MouseEnabled
local locked = not Input.MouseEnabled
local Y, ZERO = Vector3.yAxis, Vector3.zero
local function tangent(v, n)
	return v - n * v:Dot(n)
end

local function run(character, root, humanoid)
	local scope = {}
	local function connect(event, fn)
		table.insert(scope, event:Connect(fn))
	end
	local previous = {
		auto = humanoid.AutoRotate, machine = humanoid.EvaluateStateMachine, anchored = root.Anchored,
		fov = workspace.CurrentCamera.FieldOfView, mode = workspace.CurrentCamera.CameraType,
		cursor = Input.MouseIconEnabled, behavior = Input.MouseBehavior,
	}
	local height = humanoid.HipHeight + root.Size.Y * 0.5
	if humanoid.RigType == Enum.HumanoidRigType.R6 then height += character["Left Leg"].Size.Y end
	local function origin()
		return spawnPad.Position + Y * (spawnPad.Size.Y * 0.5 + height + 0.1)
	end
	local params = World.params(arena, spawnPad)
	local body = Motion.new(params, height, origin())
	local trial = Trial and Trial.new(player, root)
	local hud = Display.new(player:WaitForChild("PlayerGui"), touch, character, trial ~= nil)
	local feel = trial and MoveFeel.new()
	local ink = trial and MoveInk.new(character, hud.gui)
	local yaw = CFrame.identity
	local facing = yaw.LookVector
	local pitch, zoom = math.rad(5), 11
	local avatarFrame = yaw
	local camera = SnapView.new(yaw * CFrame.Angles(pitch, 0, 0))
	local boom = zoom
	local cameraDrop = 0
	-- Trial animation is owned by the fixed-step adapter. Never write local
	-- procedural joint poses over a predicted or fading Animator track.
	local locomotion = if not trial then Locomotion.new(character, humanoid) else nil
	if locomotion then connect(Run.PreSimulation, function() locomotion:pose() end) end
	local inputDelta, stick = Vector2.zero, Vector2.zero
	local mouseDelta = Vector2.zero
	local orbitButton = trial and Enum.UserInputType.MouseButton1 or Enum.UserInputType.MouseButton2
	local windowFocused = true
	local walkStick, walkTouch, touchStart = Vector2.zero, nil, nil
	local function movement()
		local function key(code)
			return if Input:IsKeyDown(code) then 1 else 0
		end
		local k = Enum.KeyCode
		local move = Vector3.new(key(k.D) - key(k.A), 0, key(k.S) - key(k.W))
		if move.Magnitude > 0 then
			return move.Unit, Input:IsKeyDown(k.LeftShift) or Input:IsKeyDown(k.RightShift)
		end
		-- Analog movement keeps its existing progressive sprint at full tilt.
		return Vector3.new(walkStick.X, 0, -walkStick.Y), walkStick.Magnitude > 0
	end
	local function worldWish(move)
		local wish = yaw.RightVector * move.X - yaw.LookVector * move.Z
		if wish.Magnitude > 1 then return wish.Unit end
		return wish
	end
	local pulse, kick, fov = 0, 0, previous.fov
	local current, alive = nil, true
	local function blocked()
		return not windowFocused or GuiService.MenuIsOpen or Input:GetFocusedTextBox() ~= nil
	end
	local function desiredMouseBehavior()
		if blocked() then return Enum.MouseBehavior.Default end
		if locked then return Enum.MouseBehavior.LockCenter end
		if Input:IsMouseButtonPressed(orbitButton) then
			return Enum.MouseBehavior.LockCurrentPosition
		end
		return Enum.MouseBehavior.Default
	end
	local function applyMouseBehavior()
		if not Input.MouseEnabled then return end
		local wanted = desiredMouseBehavior()
		-- Setting MouseBehavior on every rendered frame can reset the
		-- accumulated mouse input. Change it only when necessary.
		if Input.MouseBehavior ~= wanted then Input.MouseBehavior = wanted end
		local visible = blocked() or not locked
		if Input.MouseIconEnabled ~= visible then Input.MouseIconEnabled = visible end
	end
	connect(Input.WindowFocusReleased, function()
		windowFocused, mouseDelta = false, Vector2.zero
		applyMouseBehavior()
	end)
	connect(Input.WindowFocused, function()
		windowFocused, mouseDelta = true, Vector2.zero
		applyMouseBehavior()
	end)
	connect(Input.InputChanged, function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement
			and not blocked() and (locked or Input:IsMouseButtonPressed(orbitButton)) then
			mouseDelta += Vector2.new(input.Delta.X, input.Delta.Y)
		end
	end)
	local function toggleLock(_, state)
		if blocked() or not Input.MouseEnabled then return Enum.ContextActionResult.Pass end
		if state == Enum.UserInputState.Begin then
			locked = not locked
			mouseDelta = Vector2.zero
			applyMouseBehavior()
		end
		return Enum.ContextActionResult.Sink
	end
	local priority = Enum.ContextActionPriority.High.Value + 1
	if trial then
		Actions:BindActionAtPriority("GravitasMouseLock", toggleLock, false, priority,
			Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl)
		-- Reserve Shift from the default mouse lock. Sample held keys in movement().
		Actions:BindActionAtPriority("GravitasSprint", function()
			if blocked() then return Enum.ContextActionResult.Pass end
			return Enum.ContextActionResult.Sink
		end, false, priority, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	else
		Actions:BindActionAtPriority("GravitasMouseLock", toggleLock, false, priority,
			Enum.KeyCode.V, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	end
	local function reset()
		hud:clear()
		body:reset(origin())
		yaw, avatarFrame = CFrame.identity, CFrame.identity
		pitch, facing, pulse, kick, current = math.rad(5), yaw.LookVector, 0, 0, nil
		camera = SnapView.new(yaw * CFrame.Angles(pitch, 0, 0))
		boom = zoom
	end
	local function action(name, state)
		if blocked() then return Enum.ContextActionResult.Pass end
		if state == Enum.UserInputState.Begin then
			if name == "Snap" then
				if trial then trial:snap(current) else body:request(current) end
			elseif name == "GravitasDash" and trial then
				local move = movement()
				local wish = worldWish(move)
				trial:dash(wish.Magnitude > 0.05 and wish.Unit or yaw.LookVector)
			elseif name == "GravitasSlide" and trial then
				trial:slide()
			elseif name == "Home" and not trial and body.rules.AllowReset then reset() end
		end
		return Enum.ContextActionResult.Sink
	end
	if trial then
		Actions:BindActionAtPriority("Snap", action, true, priority, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonR2)
		Actions:BindAction("GravitasDash", action, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)
		Actions:SetTitle("GravitasDash", "Dash")
		Actions:SetPosition("GravitasDash", UDim2.new(1, -225, 1, -125))
		Actions:BindAction("GravitasSlide", action, true, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
		Actions:SetTitle("GravitasSlide", "Slide")
		Actions:SetPosition("GravitasSlide", UDim2.new(1, -165, 1, -95))
	else
		Actions:BindAction("Snap", action, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonR2)
		Actions:BindAction("Home", action, true, Enum.KeyCode.R, Enum.KeyCode.ButtonY)
		Actions:SetTitle("Home", "Reset")
		Actions:SetPosition("Home", UDim2.new(1, -85, 0, 24))
	end
	Actions:SetTitle("Snap", "Snap")
	Actions:SetPosition("Snap", UDim2.new(1, -165, 1, -155))
	local function jump()
		if blocked() then return end
		if trial then trial:jump() else body.jumpTime = body.rules.JumpBuffer end
	end
	connect(Input.JumpRequest, jump)
	connect(Input.InputBegan, function(key, used)
		if key.UserInputType == orbitButton then applyMouseBehavior() end
		if used or blocked() then return end
		if key.KeyCode == Enum.KeyCode.Space or key.KeyCode == Enum.KeyCode.ButtonA then jump() end
	end)
	connect(Input.InputEnded, function(key)
		if key.UserInputType == orbitButton then applyMouseBehavior() end
	end)
	connect(Input.TouchStarted, function(input)
		local size = workspace.CurrentCamera.ViewportSize
		if not walkTouch and input.Position.X < size.X * 0.36 and input.Position.Y > size.Y * 0.4 then
			walkTouch, touchStart = input, input.Position
		end
	end)
	connect(Input.TouchEnded, function(input)
		if input == walkTouch then walkTouch, walkStick = nil, Vector2.zero end
	end)
	connect(Input.TouchMoved, function(input, used)
		if input == walkTouch then
			local v = (input.Position - touchStart) / 56
			walkStick = Vector2.new(v.X, -v.Y) / math.max(1, v.Magnitude)
		elseif not used and input.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.35 then
			inputDelta += Vector2.new(input.Delta.X, input.Delta.Y) * 1.6
		end
	end)
	connect(Input.InputChanged, function(key)
		if key.KeyCode == Enum.KeyCode.Thumbstick1 then
			local v = Vector2.new(key.Position.X, key.Position.Y)
			walkStick = if v.Magnitude > 0.14 then v else Vector2.zero
		elseif key.KeyCode == Enum.KeyCode.Thumbstick2 then
			local v = Vector2.new(key.Position.X, -key.Position.Y)
			stick = if v.Magnitude > 0.13 then v else Vector2.zero
		elseif key.UserInputType == Enum.UserInputType.MouseWheel and not blocked() then
			zoom = math.clamp(zoom - key.Position.Z * 1.5, 5, 18)
		end
	end)

	local function aim(cam, point)
		local size = cam.ViewportSize * 0.5
		if point.X < 0 or point.Y < 0 or point.X > size.X * 2 or point.Y > size.Y * 2 then return nil end
		local function cast(x, y)
			local ray = cam:ViewportPointToRay(point.X + x, point.Y + y)
			return World.aim(body, ray)
		end
		local hit = cast(0, 0)
		if hit then return hit end
		local d = math.clamp(size.Y * 0.035, 6, 22)
		return cast(0, -d) or cast(-d, 0) or cast(d, 0) or cast(0, d)
	end
	if not trial then root.Anchored = true end
	humanoid.AutoRotate = false
	humanoid.EvaluateStateMachine = false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	applyMouseBehavior()
	local function render(dt)
		if not alive or not root.Parent then return end
		dt = math.min(dt, 0.1)
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local paused = blocked()
		local cursorAim = Input.MouseEnabled and not locked
		local orbit = cursorAim and Input:IsMouseButtonPressed(orbitButton)
		local mouse = Vector2.zero
		if not paused and (locked or orbit) then
			-- Prefer event deltas. Use the frame delta on clients that
			-- coalesce movement events. Never count both.
			mouse = if mouseDelta.Magnitude > 0 then mouseDelta else Input:GetMouseDelta()
		end
		mouseDelta = Vector2.zero
		applyMouseBehavior()
		local delta = mouse + inputDelta + stick * (dt * 950)
		inputDelta = Vector2.zero
		if not paused then
			yaw *= CFrame.Angles(0, -delta.X * 0.003, 0)
			pitch = math.clamp(pitch - delta.Y * 0.003, -1.49, 1.49)
		end
		local lastUp, before = body.up, body.pos
		local launched
		if trial then
			local ready, fresh = trial:read(body)
			if not ready then return end
			launched = fresh
		else
			launched = body:consume(dt)
		end
		if launched or (trial and lastUp:Dot(body.up) < 0.99999) then
			local rotation = Motion.turn(lastUp, body.up, yaw.RightVector)
			yaw = (rotation * yaw):Orthonormalize()
			facing = tangent(rotation:VectorToWorldSpace(facing), body.up).Unit
			pitch = math.clamp(pitch * 0.2, -0.14, 0.14)
			camera:begin(yaw * CFrame.Angles(pitch, 0, 0), lastUp, body.up)
			if launched then
				hud.launch:Play()
				pulse = 1
			end
		end
		local move, sprint = ZERO, false
		if not paused then move, sprint = movement() end
		local wish = worldWish(move)
		if trial then trial:send(wish, paused, sprint) else body:advance(dt, wish) end
		if locomotion then locomotion:update(body, tangent(body.pos - before, body.up).Magnitude, dt) end
		if not trial and (body.pos - spawnPad.Position).Magnitude > 165 then reset() end
		local travel = tangent(body.vel, body.up)
		if feel then
			local reduced = GuiService.ReducedMotionEnabled
			local event = feel:step(body, travel, yaw.RightVector, launched, dt, paused, reduced, locked)
			ink:update(body, feel, event, yaw.LookVector, dt, paused, reduced)
		end
		if body.impact > 18 then
			kick = math.min(1, body.impact / 90)
			hud.land.Volume = 0.15 + 0.3 * kick
			hud.land:Play()
		end
		body.impact = 0
		if wish.Magnitude > 0.05 then facing = wish.Unit
		elseif travel.Magnitude > 4 then facing = travel.Unit end
		local target = CFrame.lookAlong(ZERO, facing, body.up)
		local rate = if avatarFrame.UpVector:Dot(body.up) < 0 then 7 else 16
		avatarFrame = avatarFrame:Lerp(target, 1 - math.exp(-rate * dt))
		if not trial then root.CFrame = avatarFrame + body.pos end

		local view = camera:step(yaw * CFrame.Angles(pitch, 0, 0), dt)
		local offset = view.UpVector * (1.85 - kick * 0.18) + view.RightVector * 2.45
		if trial then
			-- The stance changes immediately for collision. Ease only the view.
			local drop = body.standHeight - body.height
			cameraDrop += (drop - cameraDrop) * (1 - math.exp(-18 * dt))
			offset += body.up * (drop - cameraDrop - feel.dip)
		end
		local sideHit = workspace:Spherecast(body.pos, 0.4, offset, params)
		local focus = body.pos + (if sideHit then offset.Unit * math.max(0, sideHit.Distance - 0.1) else offset)
		local back = -view.LookVector
		local obstruction = workspace:Spherecast(focus, 0.38, back * zoom, params)
		local dist = if obstruction then math.max(0.05, obstruction.Distance - 0.14) else zoom
		boom = math.min(dist, boom + (dist - boom) * (1 - math.exp(-9 * dt)))
		-- Roll about the optical axis after obstruction checks. Steering stays in yaw.
		if feel then view *= CFrame.Angles(0, 0, math.rad(feel.bank)) end
		cam.CFrame = view + focus + back * boom
		cam.Focus = CFrame.new(focus)
		local widen = math.clamp((body.vel.Magnitude - 25) / 16, 0, 4) + pulse * 1.5
		if feel then widen = pulse * 1.5 end
		fov += (previous.fov + widen - fov) * (1 - math.exp(-10 * dt))
		cam.FieldOfView = math.clamp(fov + (feel and feel.lens + feel.accent * 2 or 0), 1, 120)
		pulse *= math.exp(-8 * dt)
		kick *= math.exp(-13 * dt)
		local point = if cursorAim then Input:GetMouseLocation() else cam.ViewportSize * 0.5
		current = if paused then nil else aim(cam, point)
		hud:update(body, current, pulse, paused, point, cursorAim)
	end
	Run:BindToRenderStep("Gravitas.Camera", Enum.RenderPriority.Camera.Value + 1, render)
	local function cleanup()
		if not alive then return end
		alive = false
		Run:UnbindFromRenderStep("Gravitas.Camera")
		Actions:UnbindAction("Snap")
		if trial then
			Actions:UnbindAction("GravitasDash")
			Actions:UnbindAction("GravitasSlide")
			Actions:UnbindAction("GravitasSprint")
		end
		Actions:UnbindAction("Home")
		Actions:UnbindAction("GravitasMouseLock")
		for _, connection in scope do connection:Disconnect() end
		if locomotion then locomotion:destroy() end
		if ink then ink:destroy() end
		hud:destroy()
		Input.MouseBehavior, Input.MouseIconEnabled = previous.behavior, previous.cursor
		workspace.CurrentCamera.CameraType = previous.mode
		workspace.CurrentCamera.FieldOfView = previous.fov
		if trial then trial:destroy()
		elseif root.Parent then root.Anchored = previous.anchored end
		if humanoid.Parent then
			humanoid.AutoRotate, humanoid.EvaluateStateMachine = previous.auto, previous.machine
		end
	end
	connect(humanoid.Died, cleanup)
	connect(script.Destroying, cleanup)
	connect(player.CharacterRemoving, function(removed)
		if removed == character then cleanup() end
	end)
	return cleanup
end

local dispose
local function start(character)
	local humanoid = character:WaitForChild("Humanoid", 8)
	local root = character:WaitForChild("HumanoidRootPart", 8)
	if not humanoid or not root or player.Character ~= character or humanoid.Health <= 0 then return end
	if dispose then dispose() end
	dispose = run(character, root, humanoid)
end
player.CharacterAdded:Connect(start)
if player.Character then start(player.Character) end
