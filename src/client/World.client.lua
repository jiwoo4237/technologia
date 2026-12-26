-- 행성 위의 움직임: 돌아다니는 주민과 재난·결말 연출
-- 모두 내 화면에서만 만든다. 서버가 행성 모델에 적어 둔 값(Pop, Era, Job_*)을 읽기만 한다.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")

local MAX_VILLAGERS = 24     -- 행성 하나에 그리는 주민 수 상한
local VIEW_DISTANCE = 450    -- 이보다 먼 행성의 주민은 움직이지 않는다
local SPEED = 7

local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "LocalWorld"
folder.Parent = Workspace

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false -- 자원 클릭을 가리지 않는다
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent or folder
	return p
end

---------------------------------------------------------------------
-- 주민
---------------------------------------------------------------------
-- 시대마다 옷 색이 바뀐다
local CLOTHES = {
	Color3.fromRGB(140, 96, 60),
	Color3.fromRGB(226, 214, 186),
	Color3.fromRGB(74, 92, 128),
	Color3.fromRGB(240, 244, 250),
	Color3.fromRGB(120, 214, 232),
}
local SKINS = {
	Color3.fromRGB(244, 208, 172),
	Color3.fromRGB(206, 154, 112),
	Color3.fromRGB(128, 86, 60),
}
-- 나르는 자원 색
local CARGO = {
	food = Color3.fromRGB(214, 60, 70),
	wood = Color3.fromRGB(124, 84, 50),
	stone = Color3.fromRGB(150, 150, 154),
	metal = Color3.fromRGB(196, 140, 80),
	energy = Color3.fromRGB(80, 220, 255),
}

local crowds = {} -- [행성 모델] = 주민 목록

local function newVillager()
	return {
		body = part({ Name = "Body", Size = Vector3.new(1.4, 2, 1), CastShadow = false }),
		head = part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), Color = SKINS[rng:NextInteger(1, #SKINS)], CastShadow = false }),
		cargo = part({ Name = "Cargo", Size = Vector3.new(0.9, 0.9, 0.9), Transparency = 1, CastShadow = false }),
		pos = nil,
		target = nil,
		job = nil,
		carrying = false,
		wait = 0,
		step = rng:NextNumber(0, 6),
		speed = SPEED * rng:NextNumber(0.8, 1.2),
		look = CFrame.new(),
	}
end

local function removeVillager(v)
	v.body:Destroy()
	v.head:Destroy()
	v.cargo:Destroy()
end

local function around(center, minDist, maxDist)
	local a = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(minDist, maxDist)
	return center + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

-- 일터(자원 노드) 앞. 아직 불러오지 못했으면 바깥쪽 아무 곳
local function workplace(model, center, job)
	local nodes = {}
	for _, child in ipairs(model:GetChildren()) do
		if child.Name == "Node_" .. job then table.insert(nodes, child) end
	end
	if #nodes == 0 then return around(center, 70, 85) end
	local p = nodes[rng:NextInteger(1, #nodes)].Position
	local out = Vector3.new(p.X - center.X, 0, p.Z - center.Z)
	return center + out.Unit * (out.Magnitude - 6) + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
end

local function chooseTarget(v, model, center, night)
	if night then
		v.carrying = false
		v.target = around(center, 6, 14) -- 밤에는 모닥불에 모인다
	elseif v.job then
		if v.carrying or not v.worked then
			v.carrying = false
			v.worked = true
			v.target = workplace(model, center, v.job)
		else
			v.carrying = true
			v.target = around(center, 8, 16)
		end
	else
		v.target = around(center, 8, 38)
	end
end

local wasNight = false
local function updateCrowd(model, dt, night, nightChanged, parts, cframes)
	local center = model:GetAttribute("Center")
	if not center then return end
	local crowd = crowds[model]
	if not crowd then
		crowd = {}
		crowds[model] = crowd
	end

	-- 인구만큼 늘리고 줄인다
	local want = model:GetAttribute("Dead") and 0 or math.min(MAX_VILLAGERS, model:GetAttribute("Pop") or 0)
	while #crowd < want do
		local v = newVillager()
		v.pos = around(center, 8, 20)
		table.insert(crowd, v)
	end
	while #crowd > want do
		removeVillager(table.remove(crowd))
	end

	-- 직업을 앞에서부터 나눠 맡는다. 인구가 상한보다 많으면 비율대로 줄인다
	local pop = model:GetAttribute("Pop") or 0
	local scale = pop > MAX_VILLAGERS and MAX_VILLAGERS / pop or 1
	local jobs = {}
	for _, r in ipairs(Config.RESOURCES) do
		for _ = 1, math.floor((model:GetAttribute("Job_" .. r) or 0) * scale + 0.5) do
			table.insert(jobs, r)
		end
	end
	local clothes = CLOTHES[model:GetAttribute("Era") or 1]

	for i, v in ipairs(crowd) do
		if v.job ~= jobs[i] then
			v.job = jobs[i]
			v.target, v.worked, v.carrying = nil, false, false
		end
		if nightChanged then v.target = nil end
		if v.wait > 0 then
			v.wait = v.wait - dt
		else
			if not v.target then chooseTarget(v, model, center, night) end
			local diff = v.target - v.pos
			local dist = diff.Magnitude
			local move = v.speed * dt * (night and 2 or 1)
			if dist <= move or dist < 0.1 then
				v.pos = v.target
				v.target = nil
				v.wait = rng:NextNumber(0.6, 2.5)
			else
				v.pos = v.pos + diff.Unit * move
				v.look = CFrame.lookAt(Vector3.new(), diff.Unit)
				v.step = v.step + dt * 9
			end
		end
		local hop = v.wait > 0 and 0 or math.abs(math.sin(v.step)) * 0.5
		local base = CFrame.new(v.pos + Vector3.new(0, hop, 0)) * v.look
		v.body.Color = clothes
		local showCargo = v.carrying and v.job ~= nil
		v.cargo.Transparency = showCargo and 0 or 1
		if showCargo then v.cargo.Color = CARGO[v.job] end
		table.insert(parts, v.body)
		table.insert(cframes, base * CFrame.new(0, 1, 0))
		table.insert(parts, v.head)
		table.insert(cframes, base * CFrame.new(0, 2.6, 0))
		table.insert(parts, v.cargo)
		table.insert(cframes, base * CFrame.new(0, 3.7, 0))
	end
end

RunService.Heartbeat:Connect(function(dt)
	-- 사라진 행성의 주민을 치운다
	for model, crowd in pairs(crowds) do
		if not model.Parent then
			for _, v in ipairs(crowd) do removeVillager(v) end
			crowds[model] = nil
		end
	end
	local planets = Workspace:FindFirstChild("Planets")
	local camera = Workspace.CurrentCamera
	if not planets or not camera then return end
	local night = ReplicatedStorage:GetAttribute("DayPhase") == "night"
	local nightChanged = night ~= wasNight
	wasNight = night
	local parts, cframes = {}, {}
	for _, model in ipairs(planets:GetChildren()) do
		local center = model:GetAttribute("Center")
		if center and (camera.CFrame.Position - center).Magnitude < VIEW_DISTANCE then
			updateCrowd(model, dt, night, nightChanged, parts, cframes)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

---------------------------------------------------------------------
-- 연출
---------------------------------------------------------------------
local function tween(o, seconds, goal, style)
	local t = TweenService:Create(o, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal)
	t:Play()
	return t
end

local function near(center)
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - center).Magnitude < 300
end

-- 카메라 흔들기 (내 행성일 때만)
local function shake(center, seconds, power)
	if not near(center) then return end
	local left = seconds
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		left = left - dt
		local camera = Workspace.CurrentCamera
		if left <= 0 or not camera then
			connection:Disconnect()
			return
		end
		local p = power * (left / seconds)
		camera.CFrame = camera.CFrame * CFrame.new(rng:NextNumber(-p, p), rng:NextNumber(-p, p), 0)
	end)
end

local function boom(position, radius)
	local e = Instance.new("Explosion")
	e.Position = position
	e.BlastPressure = 0
	e.DestroyJointRadiusPercent = 0
	e.BlastRadius = radius
	e.Parent = Workspace
end

local FX = {}

function FX.earthquake(center)
	shake(center, 3, 0.9)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + rng:NextNumber(0, 0.5)
		local crack = part({
			Name = "Crack",
			Size = Vector3.new(1.2, 0.3, 2),
			CFrame = CFrame.new(center + Vector3.new(math.cos(a) * 40, 0.1, math.sin(a) * 40)) * CFrame.Angles(0, -a + rng:NextNumber(-0.4, 0.4), 0),
			Color = Color3.fromRGB(40, 28, 24),
			Material = Enum.Material.CrackedLava,
		})
		tween(crack, 0.8, { Size = Vector3.new(rng:NextNumber(24, 40), 0.3, 2) })
		Debris:AddItem(crack, 8)
	end
end

function FX.plague(center)
	for _ = 1, 14 do
		local p = around(center, 8, 50)
		local cloud = part({
			Name = "Miasma",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4, 4, 4),
			Position = p + Vector3.new(0, 2, 0),
			Color = Color3.fromRGB(130, 170, 60),
			Transparency = 0.5,
		})
		tween(cloud, 4, { Size = Vector3.new(14, 14, 14), Position = p + Vector3.new(0, 14, 0), Transparency = 1 })
		Debris:AddItem(cloud, 5)
	end
end

function FX.drought(center)
	local sun = part({
		Name = "HotSun",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(10, 10, 10),
		Position = center + Vector3.new(0, 90, -60),
		Color = Color3.fromRGB(255, 150, 60),
		Material = Enum.Material.Neon,
	})
	tween(sun, 2, { Size = Vector3.new(46, 46, 46) })
	task.delay(3, function() tween(sun, 1.5, { Transparency = 1 }) end)
	Debris:AddItem(sun, 5)
end

function FX.alien(center)
	local top = center + Vector3.new(0, 160, 0)
	local low = center + Vector3.new(0, 48, 12)
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local disc = part({ Name = "UFO", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 34, 34), CFrame = CFrame.new(top) * flat, Color = Color3.fromRGB(110, 118, 136), Material = Enum.Material.Metal })
	local ring = part({ Name = "UFORing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 37, 37), CFrame = CFrame.new(top) * flat, Color = Color3.fromRGB(150, 255, 140), Material = Enum.Material.Neon })
	local dome = part({ Name = "UFODome", Shape = Enum.PartType.Ball, Size = Vector3.new(15, 15, 15), CFrame = CFrame.new(top), Color = Color3.fromRGB(170, 240, 255), Material = Enum.Material.Glass, Transparency = 0.25 })
	local ship = { disc, ring, dome }
	local function fly(to, seconds)
		for _, p in ipairs(ship) do
			tween(p, seconds, { CFrame = CFrame.new(to) * p.CFrame.Rotation }, Enum.EasingStyle.Sine)
		end
	end
	fly(low, 1.5)
	task.delay(1.5, function()
		local height = low.Y - center.Y
		local beam = part({ Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, 20, 20), CFrame = CFrame.new(low - Vector3.new(0, height / 2, 0)) * flat, Color = Color3.fromRGB(150, 255, 140), Material = Enum.Material.Neon, Transparency = 0.6 })
		tween(beam, 2, { Transparency = 0.85 })
		Debris:AddItem(beam, 2)
	end)
	task.delay(3.6, function() fly(top + Vector3.new(300, 200, 0), 1.2) end)
	for _, p in ipairs(ship) do Debris:AddItem(p, 5) end
end

-- 불타는 돌이 from에서 to로 떨어진다
local function meteor(from, to, seconds, size)
	local rock = part({ Name = "Meteor", Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Position = from, Color = Color3.fromRGB(90, 60, 50), Material = Enum.Material.CrackedLava })
	local fire = Instance.new("Fire")
	fire.Size = 30
	fire.Heat = 0
	fire.Parent = rock
	tween(rock, seconds, { Position = to }, Enum.EasingStyle.Linear)
	Debris:AddItem(rock, seconds)
end

function FX.asteroid(center)
	meteor(center + Vector3.new(160, 260, -120), center, 1.4, 36)
	task.delay(1.4, function()
		boom(center, 60)
		shake(center, 3, 2)
	end)
end

function FX.intercept(center)
	local meet = center + Vector3.new(60, 110, -50)
	meteor(center + Vector3.new(180, 270, -150), meet, 1.6, 26)
	local missile = part({ Name = "Missile", Size = Vector3.new(2, 2, 9), CFrame = CFrame.lookAt(center + Vector3.new(0, 14, 0), meet), Color = Color3.fromRGB(240, 244, 250), Material = Enum.Material.Metal })
	tween(missile, 1.6, { Position = meet }, Enum.EasingStyle.Quad)
	Debris:AddItem(missile, 1.6)
	task.delay(1.6, function()
		boom(meet, 40)
		for _ = 1, 12 do
			local chip = part({ Name = "Chip", Size = Vector3.new(2, 2, 2), Position = meet, Color = Color3.fromRGB(255, 170, 80), Material = Enum.Material.Neon })
			tween(chip, 1.4, { Position = meet + rng:NextUnitVector() * 50, Transparency = 1 })
			Debris:AddItem(chip, 1.5)
		end
	end)
end

function FX.fireworks(center)
	for i = 1, 8 do
		task.delay(i * 0.6, function()
			local p = around(center, 10, 60) + Vector3.new(0, rng:NextNumber(40, 70), 0)
			local color = Color3.fromHSV(rng:NextNumber(), 0.6, 1)
			for _ = 1, 16 do
				local spark = part({ Name = "Spark", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Position = p, Color = color, Material = Enum.Material.Neon })
				tween(spark, 1.4, { Position = p + rng:NextUnitVector() * 24 - Vector3.new(0, 6, 0), Transparency = 1 })
				Debris:AddItem(spark, 1.6)
			end
		end)
	end
end

FxRemote.OnClientEvent:Connect(function(kind, center)
	if FX[kind] then FX[kind](center) end
end)
