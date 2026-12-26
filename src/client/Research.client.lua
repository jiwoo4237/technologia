-- 연구 장소: 연구는 행성 위의 정해진 자리로 직접 가서 한다
-- 배울 수 있는 기술마다 자리에 표시가 뜨고, 가까이 가면 E(휴대폰은 누르기)로 연구한다.
-- 연구 탭에서 하나를 고르면(플레이어의 ResearchTarget 속성) 그 자리에 빛기둥과 길 안내가 생긴다.
-- 모두 내 화면에서만 만든다. 거리와 비용은 서버가 다시 확인한다.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameLogic = require(Shared:WaitForChild("GameLogic"))
GameLogic.init(Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local ActionRemote = Remotes:WaitForChild("Action")
local StateRemote = Remotes:WaitForChild("State")

local GOLD = Color3.fromRGB(255, 205, 96)
local BLUE = Color3.fromRGB(120, 180, 255)
local GREY = Color3.fromRGB(150, 156, 176)

local folder = Instance.new("Folder")
folder.Name = "ResearchSpots"
folder.Parent = Workspace

local spots = {}   -- [기술 id] = { disc, gui, title, prompt }
local known = nil  -- 이미 배운 기술. 게임을 시작할 때 비운다
local state = nil
local guide = nil  -- 고른 기술까지의 안내 { id, pillar, beam, attachments }

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false -- 뒤에 있는 자원을 누르는 데 방해되지 않게
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	return p
end

local function spotPosition(id)
	local home = player:GetAttribute("Home")
	local x, z = GameLogic.techSpot(id)
	return home + Vector3.new(x, 0, z)
end

local function rootPart()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

---------------------------------------------------------------------
-- 길 안내: 빛기둥, 캐릭터에서 이어지는 빛줄기, 남은 거리
---------------------------------------------------------------------
local function clearGuide()
	if not guide then return end
	guide.pillar:Destroy()
	guide.beam:Destroy()
	guide.to:Destroy()
	if guide.from then guide.from:Destroy() end
	guide = nil
end

local function setGuide(id)
	clearGuide()
	local pos = spotPosition(id)
	local pillar = part({
		Name = "Pillar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(110, 5, 5),
		CFrame = CFrame.new(pos + Vector3.new(0, 55, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = GOLD,
		Transparency = 0.55,
	})
	local to = Instance.new("Attachment")
	to.Name = "GuideTo"
	to.Parent = spots[id].disc
	local beam = Instance.new("Beam")
	beam.Attachment1 = to
	beam.Width0 = 1.2
	beam.Width1 = 3
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(GOLD)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.2) })
	beam.Parent = folder
	guide = { id = id, pillar = pillar, beam = beam, to = to }
end

---------------------------------------------------------------------
-- 자리 표시
---------------------------------------------------------------------
local function addSpot(id)
	local disc = part({
		Name = "Spot_" .. id,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 9, 9),
		CFrame = CFrame.new(spotPosition(id) + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = BLUE,
		Transparency = 0.5,
	})
	-- 원판은 90도 누워 있어서 원판의 x축이 하늘 쪽이다
	local above = Instance.new("Attachment")
	above.Name = "LabelPoint"
	above.Position = Vector3.new(7, 0, 0)
	above.Parent = disc
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 150, 0, 40)
	gui.MaxDistance = 260
	gui.Adornee = above
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.4
	title.Text = Config.TECHS[id].name
	title.Parent = gui
	gui.Parent = disc
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "연구하기"
	prompt.ObjectText = Config.TECHS[id].name
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = Config.RESEARCH_RANGE - 4 -- 서버보다 조금 짧게
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function() ActionRemote:FireServer("research", id) end)
	prompt.Parent = disc
	spots[id] = { disc = disc, gui = gui, title = title, prompt = prompt }
end

local function removeSpot(id)
	if guide and guide.id == id then clearGuide() end
	spots[id].disc:Destroy()
	spots[id] = nil
end

-- 연구가 끝난 자리에서 빛이 솟는다
local function celebrate(id)
	Sfx.play(Config.TECHS[id].sound)
	local pos = spotPosition(id)
	local ring = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 4, 4), CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD, Transparency = 0.3 })
	TweenService:Create(ring, TweenInfo.new(1.1), { Size = Vector3.new(0.5, 34, 34), Transparency = 1 }):Play()
	Debris:AddItem(ring, 1.2)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local spark = part({ Name = "Spark", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Position = pos + Vector3.new(math.cos(a) * 4, 1, math.sin(a) * 4), Color = i % 2 == 0 and GOLD or BLUE })
		TweenService:Create(spark, TweenInfo.new(1.3), { Position = pos + Vector3.new(math.cos(a) * 9, 16 + i % 3 * 5, math.sin(a) * 9), Transparency = 1 }):Play()
		Debris:AddItem(spark, 1.4)
	end
end

local function ready(t)
	if state.ap < state.researchAP then return false end
	for r, n in pairs(t.cost) do
		if state.res[r] < n then return false end
	end
	return true
end

local function refresh()
	local playing = state ~= nil and state.name ~= nil and state.alive and player:GetAttribute("Home") ~= nil
	if not playing then
		for id in pairs(spots) do removeSpot(id) end
		known = nil
		player:SetAttribute("ResearchTarget", nil)
		return
	end
	local first = known == nil
	known = known or {}
	local target = player:GetAttribute("ResearchTarget")
	local open = false -- 고른 연구를 아직 할 수 있는지
	for _, t in ipairs(state.techs) do
		if t.status == "done" and not known[t.id] then
			known[t.id] = true
			if not first then celebrate(t.id) end
		end
		if t.status == "available" and not spots[t.id] then
			addSpot(t.id)
		elseif t.status ~= "available" and spots[t.id] then
			removeSpot(t.id)
		end
		if t.status == "available" then
			local can = ready(t)
			local spot = spots[t.id]
			if t.id == target and can then open = true end
			spot.can = can
		end
	end
	if target and not open then
		player:SetAttribute("ResearchTarget", nil)
		target = nil
	end
	for id, spot in pairs(spots) do
		local chosen = id == target
		spot.disc.Color = chosen and GOLD or spot.can and BLUE or GREY
		spot.disc.Transparency = chosen and 0.2 or spot.can and 0.5 or 0.8
		spot.title.TextColor3 = chosen and GOLD or spot.can and Color3.new(1, 1, 1) or GREY
		spot.gui.AlwaysOnTop = chosen
		spot.title.Text = Config.TECHS[id].name
		-- 하나를 골랐으면 옆자리와 헷갈리지 않게 그 자리만 켠다
		spot.prompt.Enabled = spot.can and (chosen or not target)
	end
	if target and not (guide and guide.id == target) then
		setGuide(target)
	elseif not target then
		clearGuide()
	end
end

StateRemote.OnClientEvent:Connect(function(snap)
	state = snap
	refresh()
end)
player:GetAttributeChangedSignal("ResearchTarget"):Connect(refresh)
player:GetAttributeChangedSignal("Home"):Connect(refresh)

local time = 0
RunService.Heartbeat:Connect(function(dt)
	if not guide then return end
	local root = rootPart()
	if not root then return end
	-- 캐릭터가 다시 태어나면 빛줄기를 새 몸에 잇는다
	if not guide.from or guide.from.Parent ~= root then
		if guide.from then guide.from:Destroy() end
		local from = Instance.new("Attachment")
		from.Name = "GuideFrom"
		from.Parent = root
		guide.from = from
		guide.beam.Attachment0 = from
	end
	time = time + dt
	guide.pillar.Transparency = 0.6 + math.sin(time * 2.5) * 0.12
	local spot = spots[guide.id]
	local distance = (root.Position - spot.disc.Position).Magnitude
	spot.title.Text = Config.TECHS[guide.id].name .. " · " .. math.floor(distance + 0.5) .. "m"
end)
