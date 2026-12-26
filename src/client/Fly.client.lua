-- 날아다니기: 창조주가 자기 행성 위를 자유롭게 난다
-- 켜고 끄기는 F 키 또는 화면의 "날기" 버튼. 둘 다 플레이어의 Flying 속성을 바꾼다.
-- 이동은 걷기와 같은 조작, 보는 방향으로 날아간다. Space 위로, C 아래로.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rig = nil -- 나는 중이면 { root, humanoid, attachment, velocity, align }

-- 휴대폰·패드·키보드를 모두 처리하는 Roblox 기본 조작 모듈
local controls = nil
task.spawn(function()
	pcall(function()
		local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
		controls = require(module):GetControls()
	end)
end)

local function stop()
	if not rig then return end
	local old = rig
	rig = nil
	old.velocity:Destroy()
	old.align:Destroy()
	old.attachment:Destroy()
	if old.humanoid.Parent then old.humanoid.PlatformStand = false end
end

local function start()
	stop()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	local attachment = Instance.new("Attachment")
	attachment.Name = "FlyAttachment"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.MaxForce = 1e6
	velocity.VectorVelocity = Vector3.new()
	velocity.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxTorque = 1e6
	align.Responsiveness = 20
	align.CFrame = root.CFrame.Rotation
	align.Parent = root
	humanoid.PlatformStand = true
	rig = { root = root, humanoid = humanoid, attachment = attachment, velocity = velocity, align = align, rising = true }
end

local function refresh()
	if player:GetAttribute("Flying") and player:GetAttribute("Home") then
		start()
	else
		local home = player:GetAttribute("Home")
		local character = player.Character
		if rig and home and character then
			rig.root.AssemblyLinearVelocity = Vector3.new() -- 날던 속도로 미끄러져 나가지 않게
			-- 행성 바깥에서 끄면 떨어져 죽으니 가장자리 안쪽으로 옮긴다 (행성 반지름 120)
			local pos = rig.root.Position
			local flat = Vector3.new(pos.X - home.X, 0, pos.Z - home.Z)
			if flat.Magnitude > 112 then
				local safe = home + flat.Unit * 105 + Vector3.new(0, 5, 0)
				stop()
				character:PivotTo(CFrame.new(safe))
			end
		end
		stop()
	end
end

local function key(code)
	return UserInputService:IsKeyDown(code)
end

-- 행성에서 너무 멀어지면 안쪽으로 되돌린다
local function keepNear(home, pos, v)
	local flat = Vector3.new(pos.X - home.X, 0, pos.Z - home.Z)
	if flat.Magnitude > Config.FLY_RANGE then
		v = v - flat.Unit * (flat.Magnitude - Config.FLY_RANGE + math.max(0, v:Dot(flat.Unit)))
	end
	local height = pos.Y - home.Y
	if height > Config.FLY_HEIGHT then
		v = Vector3.new(v.X, math.min(v.Y, Config.FLY_HEIGHT - height), v.Z)
	elseif height < 3 then
		-- 땅속이나 행성 옆 아래로 내려가지 않는다
		v = Vector3.new(v.X, math.max(v.Y, (3 - height) * 4), v.Z)
	end
	return v
end

RunService.Heartbeat:Connect(function()
	local home = player:GetAttribute("Home")
	local camera = Workspace.CurrentCamera
	if not rig or not home or not camera then return end
	if not rig.root.Parent or rig.humanoid.Health <= 0 then
		stop()
		return
	end
	local move = controls and controls:GetMoveVector() or Vector3.new()
	local look = camera.CFrame.LookVector
	local dir = camera.CFrame.RightVector * move.X - look * move.Z
	if not UserInputService:GetFocusedTextBox() then
		if key(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
		if key(Enum.KeyCode.C) then dir = dir - Vector3.new(0, 1, 0) end
	end
	if dir.Magnitude > 1 then dir = dir.Unit end
	local v = dir * Config.FLY_SPEED
	if rig.rising then
		-- 켠 직후에는 땅에서 떠오른다. 직접 위아래로 움직이면 그만둔다
		if rig.root.Position.Y - home.Y >= Config.FLY_START_HEIGHT or math.abs(dir.Y) > 0.3 then
			rig.rising = false
		else
			v = Vector3.new(v.X, 16, v.Z)
		end
	end
	rig.velocity.VectorVelocity = keepNear(home, rig.root.Position, v)

	-- 움직이는 쪽을 보고, 빠르게 갈수록 몸을 앞으로 기울인다
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 0.1 then
		rig.align.CFrame = CFrame.lookAt(Vector3.new(), flat.Unit) * CFrame.Angles(math.rad(-50 * flat.Magnitude), 0, 0)
	else
		local ahead = Vector3.new(look.X, 0, look.Z)
		if ahead.Magnitude > 0.01 then -- 똑바로 위나 아래를 볼 때는 방향을 그대로 둔다
			rig.align.CFrame = CFrame.lookAt(Vector3.new(), ahead.Unit)
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, handled)
	if handled or input.KeyCode ~= Enum.KeyCode.F then return end
	if player:GetAttribute("Home") then
		player:SetAttribute("Flying", not player:GetAttribute("Flying"))
	end
end)

player:GetAttributeChangedSignal("Flying"):Connect(refresh)
player:GetAttributeChangedSignal("Home"):Connect(function()
	-- 게임이 시작되면 날면서 시작하고, 대기실로 돌아가면 끈다
	player:SetAttribute("Flying", player:GetAttribute("Home") ~= nil)
	refresh()
end)
player.CharacterAdded:Connect(function(character)
	stop()
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Humanoid")
	task.wait(0.5) -- 서버가 행성으로 옮길 때까지 기다린다
	refresh()
end)
if player:GetAttribute("Home") then player:SetAttribute("Flying", true) end
refresh()
