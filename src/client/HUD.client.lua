-- 테크놀로지아 화면(HUD)
-- 서버가 보내준 상태로 화면을 다시 그린다. 모든 판정은 서버가 한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ActionRemote = Remotes:WaitForChild("Action")
local StateRemote = Remotes:WaitForChild("State")
local LogRemote = Remotes:WaitForChild("Log")

-- 기본 채팅창은 왼쪽 위라 행동 패널을 가린다. 왼쪽 아래로 옮긴다.
local TextChatService = game:GetService("TextChatService")
local chatWindow = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
if chatWindow then
	chatWindow.HorizontalAlignment = Enum.HorizontalAlignment.Left
	chatWindow.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

-- 기본 참가자 목록은 오른쪽 위라 재난 경고를 가린다. 다른 사람은 행성 탭에서 볼 수 있다.
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

local state = nil
local currentTab = "gather"
local logLines = {}

---------------------------------------------------------------------
-- 색과 UI 도우미
---------------------------------------------------------------------
local C = {
	panel = Color3.fromRGB(20, 24, 32),
	card = Color3.fromRGB(36, 42, 54),
	button = Color3.fromRGB(58, 110, 200),
	buttonOff = Color3.fromRGB(70, 74, 84),
	good = Color3.fromRGB(70, 170, 110),
	danger = Color3.fromRGB(200, 70, 70),
	text = Color3.fromRGB(240, 242, 245),
	quiet = Color3.fromRGB(165, 172, 185),
	gold = Color3.fromRGB(255, 214, 120),
	warn = Color3.fromRGB(255, 130, 110),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(parent, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

local function text(parent, str, props)
	local t = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = str,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 22),
	}, parent)
	if props then
		for k, v in pairs(props) do t[k] = v end
	end
	return t
end

local function button(parent, str, enabled, onClick, props)
	local b = make("TextButton", {
		Text = str,
		TextColor3 = C.text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		AutoButtonColor = enabled,
		BackgroundColor3 = enabled and C.button or C.buttonOff,
		Size = UDim2.new(1, 0, 0, 34),
	}, parent)
	corner(b, 6)
	if props then
		for k, v in pairs(props) do b[k] = v end
	end
	if enabled and onClick then
		b.MouseButton1Click:Connect(onClick)
	end
	return b
end

local function listLayout(parent, padding)
	return make("UIListLayout", {
		Padding = UDim.new(0, padding or 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

local function costText(cost)
	local parts = {}
	for _, r in ipairs(Config.RESOURCES) do
		if cost[r] and cost[r] > 0 then
			table.insert(parts, Config.RESOURCE_NAMES[r] .. " " .. cost[r])
		end
	end
	if #parts == 0 then return "무료" end
	return table.concat(parts, ", ")
end

local function canAfford(cost)
	for r, amount in pairs(cost) do
		if (state.res[r] or 0) < amount then return false end
	end
	return true
end

local function send(action, a1, a2)
	ActionRemote:FireServer(action, a1, a2)
end

---------------------------------------------------------------------
-- 화면 뼈대
---------------------------------------------------------------------
local gui = make("ScreenGui", { Name = "TechnologiaHUD", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

-- 위쪽 상태 바
local topBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, 640, 0, 82),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
}, gui)
corner(topBar)
local statusLine = text(topBar, "", { Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 22), TextSize = 16, Font = Enum.Font.GothamBold })
local resourceLine = text(topBar, "", { Position = UDim2.new(0, 12, 0, 30), Size = UDim2.new(1, -24, 0, 22), TextColor3 = C.quiet })
local adviceLine = text(topBar, "", { Position = UDim2.new(0, 12, 0, 54), Size = UDim2.new(1, -24, 0, 20), TextSize = 14, TextColor3 = C.gold })

-- 왼쪽 행동 패널
local leftPanel = make("Frame", {
	Position = UDim2.new(0, 10, 0, 100),
	Size = UDim2.new(0, 340, 1, -354), -- 아래쪽은 채팅창 자리
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
}, gui)
corner(leftPanel)

local tabBar = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 0, 32) }, leftPanel)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)

local content = make("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 48),
	Size = UDim2.new(1, -16, 1, -56),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, leftPanel)
listLayout(content, 6)

local TABS = {
	{ id = "gather", name = "채집" },
	{ id = "jobs", name = "직업" },
	{ id = "research", name = "연구" },
	{ id = "explore", name = "탐험" },
	{ id = "planets", name = "행성" },
}
local tabButtons = {}
local render -- 아래에서 정의

for i, tab in ipairs(TABS) do
	local b = make("TextButton", {
		Text = tab.name,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = C.text,
		BackgroundColor3 = C.card,
		Size = UDim2.new(1 / #TABS, -5, 1, 0),
		LayoutOrder = i,
	}, tabBar)
	corner(b, 6)
	b.MouseButton1Click:Connect(function()
		currentTab = tab.id
		render()
	end)
	tabButtons[tab.id] = b
end

-- 오른쪽 아래 알림 기록
local logPanel = make("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -10, 1, -10),
	Size = UDim2.new(0, 360, 0, 230),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.25,
	Visible = false, -- 첫 알림이 오면 보인다
}, gui)
corner(logPanel)
local logBox = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 1, -16) }, logPanel)
listLayout(logBox, 2)

-- 오른쪽 위 재난 예고
local warnPanel = make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 100),
	Size = UDim2.new(0, 300, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
	Visible = false,
}, gui)
corner(warnPanel)
make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, warnPanel)
listLayout(warnPanel, 4)

-- 아래 가운데 하루 마치기
local readyButton = button(gui, "하루 마치기", true, function() send("ready") end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0, 220, 0, 42),
	TextSize = 16,
})

-- 가운데 팝업 (로비, 증강 카드, 결말)
local overlay = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 560, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 5,
}, gui)
corner(overlay, 12)
make("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, overlay)
listLayout(overlay, 10)

local function clear(frame)
	for _, child in ipairs(frame:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") and not child:IsA("UICorner") then
			child:Destroy()
		end
	end
end

---------------------------------------------------------------------
-- 탭 내용
---------------------------------------------------------------------
local function renderGather()
	text(content, "AP 1을 써서 자원을 모읍니다. 행성 위 자원을 클릭해도 됩니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0 })
	for i, r in ipairs(Config.RESOURCES) do
		local name = Config.RESOURCE_NAMES[r]
		if state.unlocked[r] then
			button(content, name .. " 채집  +" .. state.gather[r] .. "   (1 AP)", state.ap >= 1, function()
				send("gather", r)
			end, { LayoutOrder = i })
		else
			local need = Config.TECHS[Config.RESOURCE_REQUIRES[r]].name
			button(content, name .. " — " .. need .. " 연구 필요", false, nil, { LayoutOrder = i })
		end
	end
end

local function renderJobs()
	text(content, "쉬는 원시인 " .. state.idle .. "명 · 일꾼은 밤마다 자동으로 자원을 만듭니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0 })
	for i, r in ipairs(Config.RESOURCES) do
		local row = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = i }, content)
		corner(row, 6)
		local count = state.jobs[r]
		local label
		if state.unlocked[r] then
			label = Config.RESOURCE_NAMES[r] .. " 일꾼 " .. count .. "명  → 밤마다 +" .. (count * state.yields[r])
		else
			label = Config.RESOURCE_NAMES[r] .. " 일꾼 (잠김)"
		end
		text(row, label, { Position = UDim2.new(0, 10, 0, 11), Size = UDim2.new(1, -100, 0, 22), TextSize = 14 })
		button(row, "-", count > 0, function() send("assign", r, -1) end, { Position = UDim2.new(1, -84, 0, 6), Size = UDim2.new(0, 36, 0, 32) })
		button(row, "+", state.unlocked[r] and state.idle > 0, function() send("assign", r, 1) end, { Position = UDim2.new(1, -42, 0, 6), Size = UDim2.new(0, 36, 0, 32) })
	end
end

local function renderResearch()
	text(content, "연구 1회에 AP " .. state.researchAP .. " · 연구하면 행성에 건물이 생깁니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 0 })
	local order = 0
	local lastEra = 0
	for _, t in ipairs(state.techs) do
		local tech = Config.TECHS[t.id]
		if tech.era ~= lastEra then
			lastEra = tech.era
			order = order + 1
			text(content, Config.ERA_NAMES[tech.era], { Font = Enum.Font.GothamBold, TextColor3 = C.quiet, LayoutOrder = order })
		end
		order = order + 1
		local card = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = order }, content)
		corner(card, 6)
		text(card, tech.name, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 20), Font = Enum.Font.GothamBold })
		text(card, tech.desc, { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 0, 18), TextSize = 13, TextColor3 = C.quiet })
		if t.status == "done" then
			text(card, "완료", { Position = UDim2.new(0, 10, 0, 56), Size = UDim2.new(1, -20, 0, 28), TextColor3 = C.good, Font = Enum.Font.GothamBold })
		elseif t.status == "locked" then
			local reqs = {}
			for _, req in ipairs(tech.requires) do
				table.insert(reqs, Config.TECHS[req].name)
			end
			text(card, "선행 기술: " .. table.concat(reqs, ", "), { Position = UDim2.new(0, 10, 0, 56), Size = UDim2.new(1, -20, 0, 28), TextColor3 = C.quiet, TextSize = 13 })
		else
			local enabled = canAfford(t.cost) and state.ap >= state.researchAP
			button(card, "연구하기 · " .. costText(t.cost), enabled, function()
				send("research", t.id)
			end, { Position = UDim2.new(0, 10, 0, 50), Size = UDim2.new(1, -20, 0, 34) })
		end
	end
end

local function renderExplore()
	text(content, "탐험지", { Font = Enum.Font.GothamBold, LayoutOrder = 0 })
	if #state.sites == 0 then
		text(content, "아직 발견한 곳이 없습니다. Day " .. Config.SITE_DAYS[1] .. "부터 하나씩 나타납니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1 })
	end
	for i, s in ipairs(state.sites) do
		local info = Config.SITES[s.id]
		local card = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 84), LayoutOrder = 1 + i }, content)
		corner(card, 6)
		text(card, info.name, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 20), Font = Enum.Font.GothamBold })
		text(card, info.desc, { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 0, 18), TextSize = 13, TextColor3 = C.quiet })
		if s.explored then
			text(card, "탐험 완료", { Position = UDim2.new(0, 10, 0, 50), Size = UDim2.new(1, -20, 0, 28), TextColor3 = C.good, Font = Enum.Font.GothamBold })
		else
			button(card, "탐험하기 · " .. state.exploreAP .. " AP", state.ap >= state.exploreAP, function()
				send("explore", s.id)
			end, { Position = UDim2.new(0, 10, 0, 48), Size = UDim2.new(1, -20, 0, 30) })
		end
	end

	-- 하늘탑
	local base = 20
	local stages = Config.WONDER.stages
	text(content, Config.WONDER.name .. "  " .. state.wonder .. "/" .. #stages, { Font = Enum.Font.GothamBold, TextColor3 = C.gold, LayoutOrder = base })
	text(content, "끝까지 올리고 " .. Config.TOTAL_DAYS .. "일을 버티면 황금 문명 결말을 봅니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = base + 1 })
	for i, stage in ipairs(stages) do
		local card = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 84), LayoutOrder = base + 1 + i }, content)
		corner(card, 6)
		text(card, i .. "단계 " .. stage.name, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 20), Font = Enum.Font.GothamBold })
		text(card, stage.desc, { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 0, 18), TextSize = 13, TextColor3 = C.quiet })
		if i <= state.wonder then
			text(card, "완성", { Position = UDim2.new(0, 10, 0, 50), Size = UDim2.new(1, -20, 0, 28), TextColor3 = C.good, Font = Enum.Font.GothamBold })
		elseif i == state.wonder + 1 and state.canWonder then
			local enabled = canAfford(stage.cost) and state.ap >= Config.AP_COST.wonder
			button(card, "올리기 · " .. costText(stage.cost) .. " · " .. Config.AP_COST.wonder .. " AP", enabled, function()
				send("wonder")
			end, { Position = UDim2.new(0, 10, 0, 48), Size = UDim2.new(1, -20, 0, 30), TextSize = 13 })
		else
			local need = state.canWonder and "앞 단계를 먼저 올려야 합니다" or (Config.TECHS[Config.WONDER.requires].name .. " 연구 필요")
			text(card, need .. " · " .. costText(stage.cost), { Position = UDim2.new(0, 10, 0, 50), Size = UDim2.new(1, -20, 0, 28), TextColor3 = C.quiet, TextSize = 13 })
		end
	end
end

local giftResource = "food"
local radioBox = nil
local function renderPlanets()
	local planet
	for _, p in ipairs(Config.PLANETS) do
		if p.id == state.planetId then planet = p end
	end
	text(content, "내 행성: " .. state.planetName, { Font = Enum.Font.GothamBold, LayoutOrder = 0 })
	text(content, planet and planet.desc or "", { TextColor3 = C.quiet, TextSize = 13, LayoutOrder = 1 })

	local augNames = {}
	for _, id in ipairs(state.augments) do
		table.insert(augNames, Config.AUGMENTS[id].name)
	end
	text(content, "보유 증강: " .. (#augNames > 0 and table.concat(augNames, ", ") or "없음"), { TextSize = 13, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 36) })

	if not state.isMulti then
		text(content, "싱글 게임입니다. 친구와 함께 들어오면 다른 행성이 보입니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 3 })
	else
		text(content, state.hasRadar and "레이더로 탐지한 행성" or "다른 행성 (레이더가 있으면 인구가 보입니다)", { Font = Enum.Font.GothamBold, LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 36) })
		for i, o in ipairs(state.others) do
			local card = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, o.alive and 114 or 52), LayoutOrder = 3 + i }, content)
			corner(card, 6)
			local status
			if o.alive then
				status = o.pop and ("인구 " .. o.pop .. "명") or "좌표 미확인"
			else
				status = Config.ENDINGS[o.ending] and Config.ENDINGS[o.ending].name or "탈락"
			end
			text(card, o.planetName .. " · " .. o.name, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 20), Font = Enum.Font.GothamBold })
			text(card, status, { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 0, 18), TextSize = 13, TextColor3 = C.quiet })
			if o.alive then
				local enabled = state.canAttack and state.ap >= Config.AP_COST.attack and canAfford(Config.ATTACK_COST)
				local label = state.canAttack and ("미사일 공격 · " .. costText(Config.ATTACK_COST) .. " · 4 AP") or "미사일 공격 (레이더 + 로켓 필요)"
				button(card, label, enabled, function()
					send("attack", o.userId)
				end, { Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(1, -20, 0, 28), BackgroundColor3 = enabled and C.danger or C.buttonOff, TextSize = 13 })

				-- 보급 로켓: 왼쪽을 누르면 보낼 자원이 바뀐다
				button(card, Config.RESOURCE_NAMES[giftResource] .. " · 변경", state.canRadio, function()
					local index = table.find(Config.RESOURCES, giftResource) or 1
					giftResource = Config.RESOURCES[index % #Config.RESOURCES + 1]
					render()
				end, { Position = UDim2.new(0, 10, 0, 80), Size = UDim2.new(0, 84, 0, 28), TextSize = 13 })
				local canGift = state.canRadio and not state.giftUsed and state.ap >= Config.AP_COST.gift and (state.res[giftResource] or 0) >= Config.GIFT_AMOUNT
				local giftLabel = "보급 " .. Config.GIFT_AMOUNT .. " 보내기 · 1 AP"
				if not state.canRadio then
					giftLabel = "보급 로켓 (무선통신 필요)"
				elseif state.giftUsed then
					giftLabel = "오늘은 이미 보냈습니다"
				end
				button(card, giftLabel, canGift, function()
					send("gift", o.userId, giftResource)
				end, { Position = UDim2.new(0, 100, 0, 80), Size = UDim2.new(1, -110, 0, 28), BackgroundColor3 = canGift and C.good or C.buttonOff, TextSize = 13 })
			end
		end
	end

	-- 라디오 방송
	local base = 20
	text(content, "라디오 방송 (하루 1번)", { Font = Enum.Font.GothamBold, LayoutOrder = base })
	if state.canRadio then
		radioBox = make("TextBox", {
			PlaceholderText = "예: 야!! 내가 니 위치 다 안다 ㅋㅋ",
			Text = "",
			ClearTextOnFocus = false,
			TextColor3 = C.text,
			PlaceholderColor3 = C.quiet,
			BackgroundColor3 = C.card,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = base + 1,
		}, content)
		corner(radioBox, 6)
		button(content, "방송 보내기", true, function()
			if radioBox and #radioBox.Text > 0 then
				send("broadcast", radioBox.Text)
				radioBox.Text = ""
			end
		end, { LayoutOrder = base + 2 })
	else
		text(content, "무선통신을 연구하면 모든 행성에 방송할 수 있습니다.", { TextColor3 = C.quiet, TextSize = 13, LayoutOrder = base + 1, Size = UDim2.new(1, 0, 0, 36) })
	end
end

---------------------------------------------------------------------
-- 팝업
---------------------------------------------------------------------
-- 결말 도감: 본 결말은 이름과 횟수, 못 본 결말은 물음표
local function renderCollection(order)
	local profile = state and state.profile
	if not profile then return end
	local seen = 0
	for _, id in ipairs(Config.ENDING_ORDER) do
		if (profile.endings[id] or 0) > 0 then seen = seen + 1 end
	end
	local title = "결말 도감 " .. seen .. "/" .. #Config.ENDING_ORDER .. " · 최고 점수 " .. profile.best
	if not profile.saved then title = title .. " (이번 접속 동안만 기록됩니다)" end
	text(overlay, title, { TextXAlignment = Enum.TextXAlignment.Center, TextSize = 13, TextColor3 = C.gold, LayoutOrder = order })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = order + 1 }, overlay)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, id in ipairs(Config.ENDING_ORDER) do
		local count = profile.endings[id] or 0
		local chip = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1 / #Config.ENDING_ORDER, -5, 1, 0), LayoutOrder = i }, row)
		corner(chip, 6)
		text(chip, count > 0 and (Config.ENDINGS[id].name .. "\n" .. count .. "번") or "???", {
			Position = UDim2.new(0, 4, 0, 4),
			Size = UDim2.new(1, -8, 1, -8),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = count > 0 and C.text or C.quiet,
		})
	end
end

-- 선택 사건
local function renderEvent()
	local event = Config.EVENTS[state.event]
	text(overlay, "사건", { TextSize = 13, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold, LayoutOrder = 1 })
	text(overlay, event.name, { TextSize = 24, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 2 })
	text(overlay, event.desc, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 44), TextColor3 = C.quiet, LayoutOrder = 3 })
	for i, choice in ipairs(event.choices) do
		local price = {}
		if choice.cost then table.insert(price, costText(choice.cost)) end
		if choice.ap then table.insert(price, choice.ap .. " AP") end
		local enabled = canAfford(choice.cost or {}) and state.ap >= (choice.ap or 0)
		local b = button(overlay, "", enabled, function() send("event", i) end, { LayoutOrder = 3 + i, Size = UDim2.new(1, 0, 0, 52) })
		text(b, choice.label .. (#price > 0 and ("  (" .. table.concat(price, ", ") .. ")") or ""), { Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 20), Font = Enum.Font.GothamBold })
		text(b, choice.hint, { Position = UDim2.new(0, 12, 0, 27), Size = UDim2.new(1, -24, 0, 18), TextSize = 13 })
	end
	text(overlay, "안 고르고 밤이 되면 마지막 답으로 정해집니다.", { TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12, TextColor3 = C.quiet, LayoutOrder = 10 })
end

local function renderOverlay()
	clear(overlay)
	local phase = ReplicatedStorage:GetAttribute("Phase")

	-- 로비 안내는 화면 아래에 두어 우주 대기실을 가리지 않는다
	if phase == "lobby" or (state and state.spectator) then
		overlay.AnchorPoint = Vector2.new(0.5, 1)
		overlay.Position = UDim2.new(0.5, 0, 1, -16)
	else
		overlay.AnchorPoint = Vector2.new(0.5, 0.5)
		overlay.Position = UDim2.new(0.5, 0, 0.5, 0)
	end

	if phase == "lobby" then
		overlay.Visible = true
		text(overlay, "테크놀로지아", { TextSize = 28, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1 })
		local left = ReplicatedStorage:GetAttribute("LobbyTimeLeft") or 0
		local count = ReplicatedStorage:GetAttribute("LobbyCount") or 1
		local when = left < 0 and "모두 모이면 '지금 시작'을 누르세요" or (left .. "초 뒤 시작")
		text(overlay, "우주를 헤엄치며 기다리세요. 스페이스를 누르면 위로 올라갑니다.\n참가자 " .. count .. "명 · " .. when,{ TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 44), TextColor3 = C.quiet, LayoutOrder = 2 })
		button(overlay, "지금 시작", true, function() send("start") end, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 42), TextSize = 16 })
		renderCollection(4)
		return
	end

	if state and state.spectator then
		overlay.Visible = true
		text(overlay, "게임이 진행 중입니다. 우주 대기실에서 다음 판을 기다리세요.",{ TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1 })
		return
	end

	if not state or not state.name then
		overlay.Visible = false
		return
	end

	if not state.alive and state.ending then
		overlay.Visible = true
		local e = Config.ENDINGS[state.ending]
		text(overlay, e.win and "승리" or "패배", { TextSize = 16, TextColor3 = e.win and C.good or C.warn, TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold, LayoutOrder = 1 })
		text(overlay, e.name, { TextSize = 30, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 2 })
		text(overlay, state.endingReason or e.desc, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 44), TextColor3 = C.quiet, LayoutOrder = 3 })
		text(overlay, state.planetName .. " · Day " .. state.day .. " · 인구 " .. state.pop, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.quiet, TextSize = 13, LayoutOrder = 4 })
		text(overlay, "문명 점수 " .. state.score .. (state.newEnding and "  ·  새 결말 발견!" or ""), { TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 5 })
		renderCollection(6)
		return
	end

	if state.augmentOffer then
		overlay.Visible = true
		text(overlay, "증강 카드를 하나 고르세요", { TextSize = 20, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 1 })
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170), LayoutOrder = 2 }, overlay)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		for i, id in ipairs(state.augmentOffer) do
			local aug = Config.AUGMENTS[id]
			local card = make("TextButton", {
				Text = "",
				AutoButtonColor = true,
				BackgroundColor3 = C.card,
				Size = UDim2.new(1 / 3, -7, 1, 0),
				LayoutOrder = i,
			}, row)
			corner(card, 10)
			text(card, aug.kind, { Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(1, -20, 0, 18), TextSize = 12, TextColor3 = C.quiet, TextXAlignment = Enum.TextXAlignment.Center })
			text(card, aug.name, { Position = UDim2.new(0, 10, 0, 34), Size = UDim2.new(1, -20, 0, 28), TextSize = 20, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
			text(card, aug.desc, { Position = UDim2.new(0, 10, 0, 74), Size = UDim2.new(1, -20, 0, 80), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top })
			card.MouseButton1Click:Connect(function()
				send("pickAugment", id)
			end)
		end
		button(overlay, "다시 뽑기 (" .. state.rerollsLeft .. "회 남음)", state.rerollsLeft > 0, function() send("reroll") end, { LayoutOrder = 3 })
		return
	end

	if state.event and phase == "running" then
		overlay.Visible = true
		renderEvent()
		return
	end

	overlay.Visible = false
end

---------------------------------------------------------------------
-- 전체 그리기
---------------------------------------------------------------------
local function renderTop()
	local phase = ReplicatedStorage:GetAttribute("Phase")
	local day = ReplicatedStorage:GetAttribute("Day") or 0
	local timeLeft = ReplicatedStorage:GetAttribute("TimeLeft") or 0
	local dayPhase = ReplicatedStorage:GetAttribute("DayPhase")

	if phase ~= "running" or not state or not state.name then
		statusLine.Text = "테크놀로지아"
		resourceLine.Text = phase == "lobby" and "로비에서 기다리는 중" or ""
		adviceLine.Text = ""
		return
	end
	local clock = dayPhase == "night" and "밤 정산 중" or (timeLeft .. "초")
	statusLine.Text = ("Day %d/%d · %s · AP %d/%d · 인구 %d/%d (쉬는 %d) · 불만 %d"):format(
		day, Config.TOTAL_DAYS, clock, state.ap, state.maxAP, state.pop, state.popCap, state.idle, state.unrest)
	local parts = {}
	for _, r in ipairs(Config.RESOURCES) do
		table.insert(parts, Config.RESOURCE_NAMES[r] .. " " .. state.res[r])
	end
	local extra = state.droughtDaysLeft > 0 and ("   가뭄 " .. state.droughtDaysLeft .. "일 남음") or ""
	resourceLine.Text = table.concat(parts, "  |  ") .. extra
	adviceLine.Text = state.alive and ("조언: " .. state.advice) or ""
end

local function renderWarnings()
	clear(warnPanel)
	if not state or not state.warnings or #state.warnings == 0 or not state.alive then
		warnPanel.Visible = false
		return
	end
	warnPanel.Visible = true
	for i, w in ipairs(state.warnings) do
		local when = w.daysLeft <= 0 and "오늘 밤" or (w.daysLeft .. "일 뒤")
		text(warnPanel, "경고  " .. w.name .. " · " .. when, { TextColor3 = C.warn, Font = Enum.Font.GothamBold, LayoutOrder = i * 2 })
		text(warnPanel, w.prepared and ("대비 완료: " .. w.counter) or ("대비하려면: " .. w.counter .. " 연구"), { TextSize = 13, TextColor3 = w.prepared and C.good or C.quiet, LayoutOrder = i * 2 + 1 })
	end
end

local function renderLog()
	logPanel.Visible = #logLines > 0
	clear(logBox)
	local first = math.max(1, #logLines - 9)
	for i = first, #logLines do
		text(logBox, logLines[i], { TextSize = 13, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i })
	end
end

render = function()
	renderTop()
	renderOverlay()
	renderWarnings()

	local playing = state ~= nil and state.name ~= nil and state.alive and ReplicatedStorage:GetAttribute("Phase") == "running"
	leftPanel.Visible = playing
	readyButton.Visible = playing
	if not playing then return end

	readyButton.Text = state.ready and "다른 사람 기다리는 중..." or "하루 마치기"
	readyButton.BackgroundColor3 = state.ready and C.buttonOff or C.button

	for id, b in pairs(tabButtons) do
		b.BackgroundColor3 = id == currentTab and C.button or C.card
	end
	clear(content)
	if currentTab == "gather" then
		renderGather()
	elseif currentTab == "jobs" then
		renderJobs()
	elseif currentTab == "research" then
		renderResearch()
	elseif currentTab == "explore" then
		renderExplore()
	else
		renderPlanets()
	end
end

---------------------------------------------------------------------
-- 서버 신호
---------------------------------------------------------------------
StateRemote.OnClientEvent:Connect(function(snap)
	state = snap
	render()
end)

LogRemote.OnClientEvent:Connect(function(line)
	table.insert(logLines, line)
	if #logLines > 50 then
		table.remove(logLines, 1)
	end
	renderLog()
end)

for _, attr in ipairs({ "Phase", "Day", "DayPhase", "LobbyTimeLeft", "LobbyCount" }) do
	ReplicatedStorage:GetAttributeChangedSignal(attr):Connect(render)
end
-- 남은 시간은 매초 바뀌니 위쪽 바만 다시 그린다
ReplicatedStorage:GetAttributeChangedSignal("TimeLeft"):Connect(renderTop)

render()
send("hello")
