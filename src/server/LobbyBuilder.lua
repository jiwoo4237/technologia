-- 우주 대기실: 게임 시작 전과 관전 중에 머무는 곳
-- 하늘 높이 투명한 물을 채워 두어 캐릭터가 우주를 헤엄치듯 떠다닌다.
-- (Roblox 지형 물은 수영이 기본으로 되고, 물에서는 죽지 않는다)

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LobbyBuilder = {}

-- 행성들(높이 300, 가로 -900~900)과 멀리 떨어진 곳
local CENTER = Vector3.new(0, 800, 0)
local SIZE = Vector3.new(160, 80, 160) -- 지형 칸(4)의 배수
local WALL = 4

local rng = Random.new()
local folder = nil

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

-- 보이지 않는 벽: 물 밖으로 나가 떨어지지 않게 사방과 위아래를 막는다
local function walls(parent)
	local h = SIZE / 2
	local faces = {
		{ Vector3.new(0, -h.Y - WALL / 2, 0), Vector3.new(SIZE.X + WALL * 2, WALL, SIZE.Z + WALL * 2) },
		-- 천장은 물 표면보다 12칸 아래: 표면까지 못 올라가서 늘 물속(=우주)에 있다
		{ Vector3.new(0, h.Y - 12 + WALL / 2, 0), Vector3.new(SIZE.X + WALL * 2, WALL, SIZE.Z + WALL * 2) },
		{ Vector3.new(-h.X - WALL / 2, 0, 0), Vector3.new(WALL, SIZE.Y, SIZE.Z) },
		{ Vector3.new(h.X + WALL / 2, 0, 0), Vector3.new(WALL, SIZE.Y, SIZE.Z) },
		{ Vector3.new(0, 0, -h.Z - WALL / 2), Vector3.new(SIZE.X, SIZE.Y, WALL) },
		{ Vector3.new(0, 0, h.Z + WALL / 2), Vector3.new(SIZE.X, SIZE.Y, WALL) },
	}
	for i, f in ipairs(faces) do
		part({ Name = "Wall" .. i, Position = CENTER + f[1], Size = f[2], Transparency = 1 }, parent)
	end
end

local function randomInside(margin)
	local h = SIZE / 2 - Vector3.new(margin, margin, margin)
	return CENTER + Vector3.new(rng:NextNumber(-h.X, h.X), rng:NextNumber(-h.Y, h.Y), rng:NextNumber(-h.Z, h.Z))
end

-- 반짝이는 별
local function stars(parent)
	local colors = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(180, 210, 255),
		Color3.fromRGB(255, 230, 170),
	}
	for _ = 1, 50 do
		local s = rng:NextNumber(0.3, 0.9)
		part({
			Name = "Star",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(s, s, s),
			Position = randomInside(2),
			Color = colors[rng:NextInteger(1, #colors)],
			Material = Enum.Material.Neon,
			CanCollide = false,
			CastShadow = false,
		}, parent)
	end
end

-- 멀리 떠 있는 행성 하나
local function floatingPlanet(parent)
	local planet = part({
		Name = "MiniPlanet",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(26, 26, 26),
		Position = CENTER + Vector3.new(0, 2, -58),
		Color = Color3.fromRGB(90, 170, 80),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	}, parent)
	-- 천천히 위아래로 둥실둥실
	local info = TweenInfo.new(6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(planet, info, { Position = planet.Position + Vector3.new(0, 4, 0) }):Play()
end

function LobbyBuilder.build()
	if folder and folder.Parent then return end
	folder = Instance.new("Folder")
	folder.Name = "SpaceLobby"

	-- 물빛을 우주색으로: 물 표면은 안 보이고, 물속은 짙은 남보라
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(30, 25, 70)
	terrain.WaterTransparency = 1
	terrain.WaterReflectance = 0
	terrain.WaterWaveSize = 0
	terrain.WaterWaveSpeed = 0
	terrain:FillBlock(CFrame.new(CENTER), SIZE, Enum.Material.Water)

	walls(folder)
	stars(folder)
	floatingPlanet(folder)

	-- 어두운 우주에서도 캐릭터가 보이게 가운데 조명
	local lamp = part({ Name = "Lamp", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, Position = CENTER }, folder)
	local light = Instance.new("PointLight")
	light.Range = 60
	light.Brightness = 1.5
	light.Color = Color3.fromRGB(200, 200, 255)
	light.Parent = lamp

	folder.Parent = Workspace
end

-- 대기실 안 아무 곳에서나 시작
function LobbyBuilder.spawnCFrame()
	return CFrame.new(CENTER + Vector3.new(rng:NextNumber(-30, 30), rng:NextNumber(-10, 10), rng:NextNumber(-30, 30)))
end

-- 대기실에 있을 때는 밤하늘(별), 게임 중에는 낮
local dayLighting = nil
function LobbyBuilder.setMood(mood)
	if not dayLighting then
		dayLighting = { ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
	end
	if mood == "lobby" then
		Lighting.ClockTime = 0
		Lighting.Ambient = Color3.fromRGB(90, 90, 130)
		Lighting.OutdoorAmbient = Color3.fromRGB(110, 110, 150)
	else
		for k, v in pairs(dayLighting) do
			Lighting[k] = v
		end
	end
end

-- 게임 중 해의 움직임: fraction 0(아침) ~ 1(해 질 녘), nil이면 밤
function LobbyBuilder.setSun(fraction)
	Lighting.ClockTime = fraction and (8 + fraction * 9.5) or 21
end

return LobbyBuilder
