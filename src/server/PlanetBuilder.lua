-- 행성 만들기: 플레이어마다 하늘에 떠 있는 행성 하나
-- 행성 위의 자원(덤불, 나무, 바위, 광석, 수정)을 클릭하면 채집된다.

local Workspace = game:GetService("Workspace")

local PlanetBuilder = {}

local SPACING = 600
local HEIGHT = 300
local RADIUS = 120
local THICKNESS = 20

local folder = nil
local planets = {} -- [slot] = { model, center, buildings = count }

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
			click.MaxActivationDistance = 40
			click.Parent = node
			click.MouseClick:Connect(function(player)
				onClick(player, slot, r)
			end)
		end
	end

	model.PrimaryPart = ground
	model.Parent = getFolder()
	planets[slot] = { model = model, center = center, surfaceY = surfaceY, buildings = 0 }
end

-- 연구가 끝나면 마을 안쪽 고리에 건물이 하나씩 생긴다
function PlanetBuilder.addBuilding(slot, techName, era)
	local info = planets[slot]
	if not info then return end
	info.buildings = info.buildings + 1
	local angle = (info.buildings / 15) * math.pi * 2
	local dist = 45
	local height = 4 + era * 3
	local pos = Vector3.new(info.center.X + math.cos(angle) * dist, info.surfaceY + height / 2, info.center.Z + math.sin(angle) * dist)
	local colors = {
		Color3.fromRGB(150, 110, 70),
		Color3.fromRGB(190, 180, 160),
		Color3.fromRGB(110, 110, 120),
		Color3.fromRGB(220, 230, 240),
	}
	local b = part({
		Name = "Building",
		Size = Vector3.new(7, height, 7),
		Position = pos,
		Color = colors[era] or colors[1],
		Material = era >= 3 and Enum.Material.Metal or Enum.Material.WoodPlanks,
	}, info.model)
	label(b, techName, 160, height / 2 + 2)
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
