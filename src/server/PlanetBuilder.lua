-- 행성 만들기: 플레이어마다 하늘에 떠 있는 행성 하나
-- 행성 위의 자원(덤불, 나무, 바위, 광석, 수정)을 클릭하면 채집된다.

local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Shapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shapes"))

local GameLogic = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameLogic"))
GameLogic.init(Config)

local PlanetBuilder = {}

local SPACING = 600
local HEIGHT = 300
local RADIUS = 120
local THICKNESS = 20

local folder = nil
local planets = {} -- [slot] = { model, center, surfaceY, groundColor, sites, wonder }

local MATERIALS = {
	arkea = Enum.Material.Grass,
	volkan = Enum.Material.Basalt,
	glacia = Enum.Material.Glacier,
}

local function getFolder()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "Planets"
		folder.Parent = Workspace
	end
	return folder
end

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function label(adornee, text, size, offsetY)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, size or 200, 0, 40)
	gui.StudsOffset = Vector3.new(0, offsetY or 4, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Adornee = adornee
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.4
	t.Text = text
	t.Parent = gui
	gui.Parent = adornee
	return gui
end

function PlanetBuilder.center(slot)
	return Vector3.new((slot - 2.5) * SPACING, HEIGHT, 0)
end

function PlanetBuilder.spawnCFrame(slot)
	return CFrame.new(PlanetBuilder.center(slot) + Vector3.new(0, THICKNESS / 2 + 5, 25))
end

-- 자원 노드 모양
local function makeNode(resource, pos, model)
	local nodePart
	if resource == "food" then
		nodePart = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), Color = Color3.fromRGB(70, 150, 60), Material = Enum.Material.Grass, Position = pos + Vector3.new(0, 2.5, 0) }, model)
		part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Color = Color3.fromRGB(200, 40, 50), Position = pos + Vector3.new(1.5, 4, 1), CanCollide = false }, model)
	elseif resource == "wood" then
		part({ Size = Vector3.new(2, 8, 2), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood, Position = pos + Vector3.new(0, 4, 0) }, model)
		nodePart = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(8, 8, 8), Color = Color3.fromRGB(45, 120, 50), Material = Enum.Material.Grass, Position = pos + Vector3.new(0, 10, 0) }, model)
	elseif resource == "stone" then
		nodePart = part({ Size = Vector3.new(6, 4, 5), Color = Color3.fromRGB(130, 130, 135), Material = Enum.Material.Slate, Position = pos + Vector3.new(0, 2, 0), Orientation = Vector3.new(0, 30, 10) }, model)
	elseif resource == "metal" then
		nodePart = part({ Size = Vector3.new(5, 4, 5), Color = Color3.fromRGB(90, 80, 75), Material = Enum.Material.CorrodedMetal, Position = pos + Vector3.new(0, 2, 0), Orientation = Vector3.new(10, 45, 0) }, model)
	else -- energy
		nodePart = part({ Size = Vector3.new(2, 7, 2), Color = Color3.fromRGB(80, 220, 255), Material = Enum.Material.Neon, Position = pos + Vector3.new(0, 3.5, 0), Orientation = Vector3.new(0, 0, 15) }, model)
	end
	return nodePart
end

-- 가운데를 바라보는 바닥 CFrame
local function facingCenter(center, surfaceY, angle, dist)
	local pos = Vector3.new(center.X + math.cos(angle) * dist, surfaceY, center.Z + math.sin(angle) * dist)
	return CFrame.lookAt(pos, Vector3.new(center.X, surfaceY, center.Z))
end

-- 행성마다 다른 꽃·용암·얼음을 흩뿌린다. 길과 건물을 막지 않게 통과할 수 있다.
local function scatterDecor(planetId, center, surfaceY, model)
	local shape = Shapes.DECOR[planetId]
	if not shape then return end
	for i = 1, 22 do
		local angle = (i / 22) * math.pi * 2 + math.random() * 0.2
		local dist = i % 2 == 0 and (102 + math.random() * 12) or (54 + math.random() * 5)
		local base = CFrame.new(center.X + math.cos(angle) * dist, surfaceY, center.Z + math.sin(angle) * dist)
		for _, p in ipairs(Shapes.make(shape, base * CFrame.Angles(0, math.random() * 6, 0), model)) do
			p.CanCollide = false
			p.CanQuery = false
		end
	end
end

-- onClick(player, slot, resource)
function PlanetBuilder.build(slot, planet, ownerName, resourceNames, onClick)
	PlanetBuilder.remove(slot)
	local center = PlanetBuilder.center(slot)
	local model = Instance.new("Model")
	model.Name = "Planet_" .. slot

	local ground = part({
		Name = "Ground",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(THICKNESS, RADIUS * 2, RADIUS * 2),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(planet.color[1], planet.color[2], planet.color[3]),
		Material = MATERIALS[planet.id] or Enum.Material.Grass,
	}, model)

	local surfaceY = center.Y + THICKNESS / 2

	-- 가운데 모닥불과 행성 이름
	local fire = part({ Name = "Campfire", Size = Vector3.new(4, 1, 4), Color = Color3.fromRGB(90, 60, 40), Position = Vector3.new(center.X, surfaceY + 0.5, center.Z) }, model)
	local flame = Instance.new("Fire")
	flame.Size = 6
	flame.Parent = fire
	local sign = part({ Name = "Sign", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, Position = Vector3.new(center.X, surfaceY + 20, center.Z) }, model)
	label(sign, planet.name .. " · " .. ownerName .. "의 행성", 320, 0)

	-- 자원 노드: 자원마다 3개씩 바깥쪽 고리에
	local resources = { "food", "wood", "stone", "metal", "energy" }
	local index = 0
	for _, r in ipairs(resources) do
		for k = 1, 3 do
			index = index + 1
			local angle = (index / 15) * math.pi * 2
			local dist = RADIUS - 25 - (k % 2) * 12
			local pos = Vector3.new(center.X + math.cos(angle) * dist, surfaceY, center.Z + math.sin(angle) * dist)
			local node = makeNode(r, pos, model)
			node.Name = "Node_" .. r
			if k == 1 then
				label(node, resourceNames[r], 120, 6)
			end
			local click = Instance.new("ClickDetector")
			click.MaxActivationDistance = Config.CLICK_DISTANCE
			click.Parent = node
			click.MouseClick:Connect(function(player)
				onClick(player, slot, r)
			end)
		end
	end

	scatterDecor(planet.id, center, surfaceY, model)

	-- 클라이언트(World)가 주민을 그릴 때 읽는 값
	model:SetAttribute("Center", Vector3.new(center.X, surfaceY, center.Z))

	model.PrimaryPart = ground
	model.Parent = getFolder()
	planets[slot] = { model = model, center = center, surfaceY = surfaceY, groundColor = ground.Color, sites = {}, wonder = 0 }
end

---------------------------------------------------------------------
-- 탐험지와 하늘탑
---------------------------------------------------------------------
-- 새로 발견한 탐험지를 만들고, 다녀온 곳에는 깃발을 꽂는다
local function updateSites(slot, info, st, siteData, onSiteClick)
	for i, site in ipairs(st.sites) do
		local made = info.sites[site.id]
		if site.found and not made then
			local base = facingCenter(info.center, info.surfaceY, (i - 0.5) / 5 * math.pi * 2, 68)
			local m = Instance.new("Model")
			m.Name = "Site_" .. site.id
			local parts = Shapes.make(Shapes.SITES[site.id], base, m)
			local gui = label(parts[1], siteData[site.id].name .. " (클릭해서 탐험)", 220, 12)
			local click = Instance.new("ClickDetector")
			click.MaxActivationDistance = Config.CLICK_DISTANCE
			click.Parent = m
			click.MouseClick:Connect(function(player)
				onSiteClick(player, slot, site.id)
			end)
			m.Parent = info.model
			made = { model = m, gui = gui, click = click, base = base, explored = false }
			info.sites[site.id] = made
		end
		if made and site.explored and not made.explored then
			made.explored = true
			made.click:Destroy()
			made.gui.TextLabel.Text = siteData[site.id].name
			Shapes.make({
				{ "box", { 0.4, 8, 0.4 }, { 7, 4, -5 }, { 230, 230, 230 }, "Metal" },
				{ "box", { 0.2, 2, 3 }, { 7, 7, -3.4 }, { 240, 190, 70 }, "Fabric" },
			}, made.base, made.model)
		end
	end
end

local function updateWonder(info, stage)
	while info.wonder < stage do
		info.wonder = info.wonder + 1
		local base = CFrame.new(info.center.X, info.surfaceY, info.center.Z - 23)
		local parts = Shapes.make(Shapes.WONDER[info.wonder], base, info.model)
		if info.wonder == #Shapes.WONDER then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 226, 140)
			light.Range = 60
			light.Brightness = 3
			light.Parent = parts[2]
		end
	end
end

-- 플레이어 상태를 행성 모습에 반영한다 (주민 수, 가뭄 색, 탐험지, 하늘탑)
-- onSiteClick(player, slot, siteId)
function PlanetBuilder.update(slot, st, config, onSiteClick)
	local info = planets[slot]
	if not info then return end
	local era = 1
	for id in pairs(st.techs) do
		era = math.max(era, config.TECHS[id].era)
	end
	info.model:SetAttribute("Pop", st.pop)
	info.model:SetAttribute("Era", era)
	for r, n in pairs(st.jobs) do
		info.model:SetAttribute("Job_" .. r, n)
	end
	updateSites(slot, info, st, config.SITES, onSiteClick)
	updateWonder(info, st.wonder)
	if st.alive then
		local ground = info.model:FindFirstChild("Ground")
		if ground then
			ground.Color = st.droughtDaysLeft > 0 and info.groundColor:Lerp(Color3.fromRGB(196, 160, 104), 0.7) or info.groundColor
		end
	end
end

-- 화면 연출이 쓸 행성 표면 가운데
function PlanetBuilder.surface(slot)
	local c = PlanetBuilder.center(slot)
	return Vector3.new(c.X, c.Y + THICKNESS / 2, c.Z)
end

-- 연구가 끝나면 연구한 자리에 그 기술의 건물이 생긴다
function PlanetBuilder.addBuilding(slot, techId, techName)
	local info = planets[slot]
	if not info then return end
	local x, z = GameLogic.techSpot(techId)
	local base = facingCenter(info.center, info.surfaceY, math.atan2(z, x), Config.TECH_RING)
	local m = Instance.new("Model")
	m.Name = "Building_" .. techId
	local parts = Shapes.make(Shapes.TECHS[techId], base, m)
	m.Parent = info.model
	local top = 0
	for _, p in ipairs(parts) do
		local cf, size = p.CFrame, p.Size
		-- 돌아간 파트도 맞게, 세로로 차지하는 길이의 절반
		local half = (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z) / 2
		top = math.max(top, p.Position.Y - info.surfaceY + half)
	end
	label(parts[1], techName, 160, top - (parts[1].Position.Y - info.surfaceY) + 2)
end

local function boom(position)
	local e = Instance.new("Explosion")
	e.Position = position
	e.BlastPressure = 0
	e.DestroyJointRadiusPercent = 0
	e.BlastRadius = 30
	e.Parent = Workspace
end

function PlanetBuilder.missileHit(slot)
	local info = planets[slot]
	if not info then return end
	local angle = math.random() * math.pi * 2
	boom(Vector3.new(info.center.X + math.cos(angle) * 40, info.surfaceY + 2, info.center.Z + math.sin(angle) * 40))
end

function PlanetBuilder.onEnding(slot, endingId)
	local info = planets[slot]
	if not info then return end
	if endingId == "destroyed" or endingId == "extinction" then
		info.model:SetAttribute("Dead", true) -- 주민이 사라진다
	end
	local ground = info.model:FindFirstChild("Ground")
	if endingId == "destroyed" then
		for _ = 1, 6 do
			local a = math.random() * math.pi * 2
			local d = math.random() * RADIUS * 0.8
			boom(Vector3.new(info.center.X + math.cos(a) * d, info.surfaceY + 2, info.center.Z + math.sin(a) * d))
		end
		if ground then
			ground.Color = Color3.fromRGB(60, 30, 25)
			ground.Material = Enum.Material.CrackedLava
		end
	elseif endingId == "extinction" then
		if ground then
			ground.Color = Color3.fromRGB(90, 90, 90)
		end
		local fire = info.model:FindFirstChild("Campfire")
		if fire and fire:FindFirstChildOfClass("Fire") then
			fire:FindFirstChildOfClass("Fire"):Destroy()
		end
	end
end

function PlanetBuilder.remove(slot)
	if planets[slot] then
		planets[slot].model:Destroy()
		planets[slot] = nil
	end
end

function PlanetBuilder.clearAll()
	for slot in pairs(planets) do
		PlanetBuilder.remove(slot)
	end
end

return PlanetBuilder
