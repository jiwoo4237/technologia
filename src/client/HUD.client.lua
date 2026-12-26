-- 테크놀로지아 화면(HUD)
-- 서버가 보내준 상태로 화면을 다시 그린다. 모든 판정은 서버가 한다.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ActionRemote = Remotes:WaitForChild("Action")
local StateRemote = Remotes:WaitForChild("State")
local LogRemote = Remotes:WaitForChild("Log")
local Icons = require(script.Parent:WaitForChild("Icons"))
local Art = require(script.Parent:WaitForChild("Art"))
local Gains = require(script.Parent:WaitForChild("Gains"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Volume = require(script.Parent:WaitForChild("Volume"))

-- 기본 채팅창은 왼쪽 위라 행동 패널을 가린다. 왼쪽 아래로 옮긴다.
local TextChatService = game:GetService("TextChatService")
local chatWindow = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
if chatWindow then
	chatWindow.HorizontalAlignment = Enum.HorizontalAlignment.Left
	chatWindow.VerticalAlignment = Enum.VerticalAlignment.Bottom
	chatWindow.WidthScale = 0.65 -- 가운데 팝업의 선택지를 가리지 않는 너비
end

-- 기본 참가자 목록은 오른쪽 위라 재난 경고를 가린다. 다른 사람은 행성 창에서 볼 수 있다.
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

local state = nil
local currentTab = nil -- 열려 있는 창 (nil이면 아이콘만 보인다)
local logLines = {}
local guideStep, guideDay, guideSeen = nil, 1, false -- 튜토리얼 단계, 그 단계를 시작한 날, 이미 봤는지

---------------------------------------------------------------------
-- 색과 UI 도우미
---------------------------------------------------------------------
local C = {
	panel = Color3.fromRGB(18, 21, 38),
	card = Color3.fromRGB(34, 39, 62),
	line = Color3.fromRGB(78, 88, 130),
	button = Color3.fromRGB(72, 104, 216),
	buttonOff = Color3.fromRGB(56, 61, 82),
	good = Color3.fromRGB(66, 160, 104),
	danger = Color3.fromRGB(200, 70, 70),
	text = Color3.fromRGB(242, 243, 250),
	quiet = Color3.fromRGB(170, 176, 200),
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

local function stroke(parent, color, thickness)
	return make("UIStroke", { Color = color or C.line, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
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

local function clickSound(b)
	b.MouseButton1Click:Connect(function() Sfx.play("click") end)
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
		clickSound(b)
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

-- 비용을 아이콘과 숫자로 한 줄에. 모자란 자원은 빨갛게
local function costRow(parent, cost, x, y)
	local free = true
	for _, r in ipairs(Config.RESOURCES) do
		local n = cost[r]
		if n and n > 0 then
			free = false
			Icons.draw(parent, r, 15, { Position = UDim2.new(0, x, 0, y + 1) })
			local digits = #tostring(n) * 7.5
			text(parent, tostring(n), { Position = UDim2.new(0, x + 17, 0, y), Size = UDim2.new(0, digits + 4, 0, 18), TextSize = 12, Font = Enum.Font.GothamBold, TextWrapped = false, TextColor3 = (state.res[r] or 0) >= n and C.text or C.warn })
			x = x + 24 + digits
		end
	end
	if free then text(parent, "무료", { Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 60, 0, 18), TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = C.good }) end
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
local screen = make("ScreenGui", { Name = "TechnologiaHUD", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

-- 1280×662 화면을 기준으로 만들고, 작은 화면에서는 전체를 같은 비율로 줄인다
local gui = make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, screen)
local uiScale = make("UIScale", { Scale = 1 }, gui)
local function fitScreen()
	local size = (screen :: any).AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local k = math.clamp(math.min(size.X / 1280, size.Y / 662), 0.45, 1.3)
	uiScale.Scale = k
	gui.Size = UDim2.fromScale(1 / k, 1 / k)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScreen)
fitScreen()

-- 위쪽 상태 바: 첫 줄은 날짜·AP·인구·불만, 둘째 줄은 자원, 아래는 조언
local topBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, 560, 0, 128),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12,
	Visible = false,
}, gui)
corner(topBar, 12)
stroke(topBar)

-- 아이콘 + 큰 글자 + 작은 글자 (+ 아래 막대)
local function statChip(x, iconName, barColor)
	local chip = make("Frame", { BackgroundColor3 = C.card, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x + 65, 0, 31), Size = UDim2.new(0, 130, 0, 46) }, topBar)
	corner(chip, 8)
	make("UIScale", {}, chip)
	local refs = { chip = chip, iconBox = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 7), Size = UDim2.new(0, 28, 0, 28) }, chip) }
	refs.iconName = iconName
	Icons.draw(refs.iconBox, iconName, 28)
	refs.main = text(chip, "", { Position = UDim2.new(0, 44, 0, 4), Size = UDim2.new(1, -48, 0, 20), TextSize = 16, Font = Enum.Font.GothamBold, TextWrapped = false })
	refs.sub = text(chip, "", { Position = UDim2.new(0, 44, 0, 22), Size = UDim2.new(1, -48, 0, 14), TextSize = 11, TextColor3 = C.quiet, TextWrapped = false })
	if barColor then
		local back = make("Frame", { BackgroundColor3 = C.panel, BorderSizePixel = 0, Position = UDim2.new(0, 8, 1, -7), Size = UDim2.new(1, -16, 0, 3) }, chip)
		corner(back, 2)
		refs.bar = make("Frame", { BackgroundColor3 = barColor, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0) }, back)
		corner(refs.bar, 2)
	end
	return refs
end

local function setChipIcon(chip, name)
	if chip.iconName == name then return end
	chip.iconName = name
	chip.iconBox:ClearAllChildren()
	Icons.draw(chip.iconBox, name, 28)
end

local dayChip = statChip(8, "sun", C.gold)
local apChip = statChip(146, "ap", C.gold)
local popChip = statChip(284, "people", C.good)
local unrestChip = statChip(422, "calm", C.warn)

local resourceLabels = {}
local resourceChips = {}
local shownRes = {} -- 연출이 끝날 때까지 화면에 보여 줄 숫자
for i, r in ipairs(Config.RESOURCES) do
	local chip = make("Frame", { BackgroundColor3 = C.card, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 60 + (i - 1) * 110, 0, 75), Size = UDim2.new(0, 104, 0, 30) }, topBar)
	make("UIScale", {}, chip)
	resourceChips[r] = chip
	corner(chip, 8)
	Icons.draw(chip, r, 20, { Position = UDim2.new(0, 8, 0, 5) })
	text(chip, Config.RESOURCE_NAMES[r], { Position = UDim2.new(0, 34, 0, 0), Size = UDim2.new(0, 40, 1, 0), TextSize = 11, TextColor3 = C.quiet, TextWrapped = false })
	resourceLabels[r] = text(chip, "0", { Position = UDim2.new(0, 34, 0, 0), Size = UDim2.new(1, -42, 1, 0), TextSize = 16, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
end

Icons.draw(topBar, "advice", 20, { Position = UDim2.new(0, 12, 0, 99) })
local adviceLine = text(topBar, "", { Position = UDim2.new(0, 38, 0, 98), Size = UDim2.new(1, -50, 0, 22), TextSize = 13, TextColor3 = C.gold })

-- 왼쪽 아이콘 줄: 누르면 옆에 창이 열리고, 다시 누르면 닫힌다
local TABS = {
	{ id = "gather", name = "채집" },
	{ id = "jobs", name = "직업" },
	{ id = "research", name = "연구" },
	{ id = "explore", name = "탐험" },
	{ id = "planets", name = "행성" },
}
local render -- 아래에서 정의

local tabBar = make("Frame", {
	Position = UDim2.new(0, 10, 0, 8),
	Size = UDim2.new(0, 54, 0, #TABS * 50 + 4),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12,
	Visible = false,
}, gui)
corner(tabBar, 12)
stroke(tabBar)

-- 아이콘을 눌렀을 때 열리는 창
local leftPanel = make("Frame", {
	Position = UDim2.new(0, 70, 0, 8),
	Size = UDim2.new(0, 282, 1, -262), -- 아래쪽은 채팅창 자리
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12,
	Visible = false,
}, gui)
corner(leftPanel, 12)
stroke(leftPanel)
local panelTitle = text(leftPanel, "", { Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -60, 0, 28), TextSize = 18, Font = Enum.Font.GothamBold })
button(leftPanel, "×", true, function()
	currentTab = nil
	render()
end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 30, 0, 28), TextSize = 18, BackgroundColor3 = C.card })

local content = make("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 42),
	Size = UDim2.new(1, -12, 1, -50),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, leftPanel)
listLayout(content, 6)

local tabButtons = {}
local tabDots = {} -- 창을 닫아 두어도 할 일이 있는 아이콘을 알 수 있게 하는 점

for i, tab in ipairs(TABS) do
	local b = make("TextButton", {
		Name = "Tab_" .. tab.id,
		Text = "",
		BackgroundColor3 = C.card,
		Position = UDim2.new(0, 4, 0, 4 + (i - 1) * 50),
		Size = UDim2.new(0, 46, 0, 46),
	}, tabBar)
	corner(b, 9)
	Icons.draw(b, tab.id, 32, { Position = UDim2.new(0, 7, 0, 7) })
	local dot = make("Frame", { BackgroundColor3 = C.gold, BorderSizePixel = 0, Position = UDim2.new(1, -13, 0, 3), Size = UDim2.new(0, 10, 0, 10), Visible = false, ZIndex = 3 }, b)
	corner(dot, 5)
	tabDots[tab.id] = dot
	clickSound(b)
	b.MouseButton1Click:Connect(function()
		currentTab = currentTab ~= tab.id and tab.id or nil
		content.CanvasPosition = Vector2.new(0, 0)
		render()
	end)
	tabButtons[tab.id] = b
end

-- 소리 크기: 아이콘 줄 아래 스피커 버튼. 대기실에서도 보인다
local volumePanel = make("Frame", {
	Position = UDim2.new(0, 70, 0, 270),
	Size = UDim2.new(0, 282, 0, 124),
	BackgroundColor3 = C.panel,
	Visible = false,
	ZIndex = 7,
}, gui)
corner(volumePanel, 12)
stroke(volumePanel, C.gold)

local volumeButton = button(gui, "", true, function()
	volumePanel.Visible = not volumePanel.Visible
end, { Name = "VolumeButton", Position = UDim2.new(0, 10, 0, 270), Size = UDim2.new(0, 54, 0, 48), BackgroundColor3 = C.panel, ZIndex = 7 })
corner(volumeButton, 12)
stroke(volumeButton)
Icons.draw(volumeButton, "speaker", 30, { Position = UDim2.new(0, 12, 0, 9) })

local function volumeSlider(y, title, name)
	local group = Volume[name]
	text(volumePanel, title, { Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(0, 120, 0, 20), Font = Enum.Font.GothamBold })
	local value = text(volumePanel, "", { Position = UDim2.new(1, -94, 0, y), Size = UDim2.new(0, 80, 0, 20), Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.gold })
	local area = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.new(0, 52, 0, y + 21), Size = UDim2.new(1, -104, 0, 30) }, volumePanel)
	local bar = make("Frame", { BackgroundColor3 = C.buttonOff, Position = UDim2.new(0, 0, 0, 11), Size = UDim2.new(1, 0, 0, 8) }, area)
	corner(bar, 4)
	local fill = make("Frame", { BackgroundColor3 = C.button, Size = UDim2.fromScale(0, 1) }, bar)
	corner(fill, 4)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.text, Size = UDim2.new(0, 20, 0, 20), ZIndex = 2 }, bar)
	corner(knob, 10)

	local function show()
		local v = group.Volume
		value.Text = v <= 0 and "꺼짐" or math.floor(v * 100 + 0.5) .. "%"
		fill.Size = UDim2.fromScale(v, 1)
		knob.Position = UDim2.fromScale(v, 0.5)
	end
	local function change(v)
		Volume.set(name, v)
		show()
	end
	for _, s in ipairs({ { "-", 14, -0.05 }, { "+", 238, 0.05 } }) do
		button(volumePanel, s[1], true, function() change(group.Volume + s[3]) end, { Position = UDim2.new(0, s[2], 0, y + 21), Size = UDim2.new(0, 30, 0, 30), TextSize = 18, BackgroundColor3 = C.card })
	end

	-- 막대를 누르거나 끌어서 바꾼다 (마우스, 손가락)
	local drag = nil
	local function follow(input)
		change((input.Position.X - area.AbsolutePosition.X) / area.AbsoluteSize.X)
	end
	area.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drag = input
			follow(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if drag and (input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			follow(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if drag and (input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
			drag = nil
			if name == "effects" then Sfx.play("click") end -- 바꾼 크기를 바로 들려준다
		end
	end)
	show()
end
volumeSlider(8, "배경음", "music")
volumeSlider(66, "효과음", "effects")

-- 오른쪽 아래 알림 기록
local logPanel = make("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -10, 1, -10),
	Size = UDim2.new(0, 300, 0, 230), -- 가운데 팝업(너비 560)과 겹치지 않는 너비
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.25,
	Visible = false, -- 첫 알림이 오면 보인다
}, gui)
corner(logPanel, 12)
stroke(logPanel)
local logBox = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 1, -16) }, logPanel)
listLayout(logBox, 2)

-- 오른쪽 위: 고른 증강 카드, 그 아래 재난 대비 퀘스트
local rightColumn = make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.new(0, 300, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, gui)
listLayout(rightColumn, 8)

-- 누르면 카드 설명이 크게 열린다
local cardStrip = make("TextButton", {
	Text = "",
	Size = UDim2.new(1, 0, 0, 0),
	LayoutOrder = 1,
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12,
	Visible = false,
}, rightColumn)
corner(cardStrip, 12)
stroke(cardStrip)
clickSound(cardStrip)

local questPanel = make("Frame", {
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 2,
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12,
	Visible = false,
}, rightColumn)
corner(questPanel, 12)
stroke(questPanel)
make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, questPanel)
listLayout(questPanel, 6)

-- 아래 가운데 하루 마치기
local readyButton = button(gui, "", true, function() send("ready") end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0, 230, 0, 48),
	Visible = false,
})
corner(readyButton, 12)
stroke(readyButton, C.gold)
Icons.draw(readyButton, "moon", 26, { Position = UDim2.new(0, 16, 0, 11) })
local readyLabel = text(readyButton, "하루 마치기", { Position = UDim2.new(0, 50, 0, 0), Size = UDim2.new(1, -62, 1, 0), TextSize = 17, Font = Enum.Font.GothamBold })

-- 하루 마치기 양옆: 게임 방법, 날기
local helpPage = nil       -- 게임 방법 창에서 보고 있는 쪽 (닫혀 있으면 nil)
local showCards = false    -- 그동안 고른 증강 카드 창을 열었는지
local showCollection = false -- 대기실에서 결말 도감을 펼쳤는지
local helpButton = button(gui, "?", true, function()
	helpPage = 1
	render()
end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -123, 1, -12), Size = UDim2.new(0, 48, 0, 48), TextSize = 22, BackgroundColor3 = C.card, Visible = false })
stroke(helpButton)
local flyButton = button(gui, "", true, function()
	player:SetAttribute("Flying", not player:GetAttribute("Flying"))
end, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 123, 1, -12), Size = UDim2.new(0, 96, 0, 48), BackgroundColor3 = C.card, Visible = false })
stroke(flyButton)
Icons.draw(flyButton, "fly", 28, { Position = UDim2.new(0, 10, 0, 10) })
text(flyButton, "날기", { Position = UDim2.new(0, 46, 0, 7), Size = UDim2.new(1, -50, 0, 18), Font = Enum.Font.GothamBold })
text(flyButton, "F 키", { Position = UDim2.new(0, 46, 0, 25), Size = UDim2.new(1, -50, 0, 15), TextSize = 11, TextColor3 = C.quiet })
player:GetAttributeChangedSignal("Flying"):Connect(function()
	flyButton.BackgroundColor3 = player:GetAttribute("Flying") and C.button or C.card
end)

cardStrip.MouseButton1Click:Connect(function()
	showCards = true
	render()
end)

-- 첫 판 따라 하기 안내
local guidePanel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -66),
	Size = UDim2.new(0, 540, 0, 70),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 4,
}, gui)
corner(guidePanel, 12)
stroke(guidePanel, C.gold, 2)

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
corner(overlay, 16)
stroke(overlay)
make("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, overlay)
listLayout(overlay, 10)

local function clear(frame)
	Art.release(frame) -- 일러스트는 버리지 않고 다시 쓴다
	for _, child in ipairs(frame:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") and not child:IsA("UICorner") and not child:IsA("UIStroke") then
			child:Destroy()
		end
	end
end

---------------------------------------------------------------------
-- 창 내용
---------------------------------------------------------------------
-- 왼쪽에 그림 칸이 있는 카드
local function artCard(height, order)
	local card = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, -8, 0, height), LayoutOrder = order }, content)
	corner(card, 8)
	local tile = make("Frame", { BackgroundColor3 = C.panel, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 52, 0, 52) }, card)
	corner(tile, 8)
	return card, tile
end

local ART_FILL = { Size = UDim2.fromScale(1, 1) }

local function renderGather()
	text(content, "행성 위의 자원을 직접 클릭해도 채집됩니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, -8, 0, 22), LayoutOrder = 0 })
	for i, r in ipairs(Config.RESOURCES) do
		local open = state.unlocked[r]
		local enabled = open and state.ap >= Config.AP_COST.gather
		local b = button(content, "", enabled, function() send("gather", r) end, { LayoutOrder = i, Size = UDim2.new(1, -8, 0, 50), BackgroundColor3 = enabled and C.card or C.buttonOff })
		if enabled then stroke(b) end
		Icons.draw(b, open and r or "lock", 32, { Position = UDim2.new(0, 10, 0, 9) })
		text(b, Config.RESOURCE_NAMES[r], { Position = UDim2.new(0, 50, 0, 6), Size = UDim2.new(1, -140, 0, 20), Font = Enum.Font.GothamBold, TextSize = 16 })
		if open then
			text(b, "채집 1 AP", { Position = UDim2.new(0, 50, 0, 27), Size = UDim2.new(1, -140, 0, 16), TextSize = 12, TextColor3 = C.quiet })
			text(b, "+" .. state.gather[r], { Position = UDim2.new(1, -80, 0, 0), Size = UDim2.new(0, 68, 1, 0), TextSize = 20, Font = Enum.Font.GothamBold, TextColor3 = enabled and C.gold or C.quiet, TextXAlignment = Enum.TextXAlignment.Right })
		else
			text(b, Config.TECHS[Config.RESOURCE_REQUIRES[r]].name .. " 연구 필요", { Position = UDim2.new(0, 50, 0, 27), Size = UDim2.new(1, -64, 0, 16), TextSize = 12, TextColor3 = C.quiet })
		end
	end
end

local function renderJobs()
	text(content, "쉬는 원시인 " .. state.idle .. "명 · 일꾼은 밤마다 자동으로 자원을 만듭니다.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, -8, 0, 36), LayoutOrder = 0 })
	for i, r in ipairs(Config.RESOURCES) do
		local open = state.unlocked[r]
		local row = make("Frame", { BackgroundColor3 = open and C.card or C.buttonOff, Size = UDim2.new(1, -8, 0, 50), LayoutOrder = i }, content)
		corner(row, 8)
		Icons.draw(row, open and r or "lock", 32, { Position = UDim2.new(0, 10, 0, 9) })
		local count = state.jobs[r]
		text(row, Config.RESOURCE_NAMES[r] .. " 일꾼", { Position = UDim2.new(0, 50, 0, 6), Size = UDim2.new(1, -174, 0, 20), Font = Enum.Font.GothamBold })
		local note = open and ("밤마다 +" .. (count * state.yields[r])) or (Config.TECHS[Config.RESOURCE_REQUIRES[r]].name .. " 연구 필요")
		text(row, note, { Position = UDim2.new(0, 50, 0, 27), Size = UDim2.new(1, open and -174 or -62, 0, 16), TextSize = 12, TextColor3 = count > 0 and C.gold or C.quiet })
		if open then
			button(row, "-", count > 0, function() send("assign", r, -1) end, { Position = UDim2.new(1, -118, 0, 9), Size = UDim2.new(0, 34, 0, 32), TextSize = 18 })
			text(row, tostring(count), { Position = UDim2.new(1, -82, 0, 9), Size = UDim2.new(0, 36, 0, 32), TextSize = 18, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
			button(row, "+", open and state.idle > 0, function() send("assign", r, 1) end, { Position = UDim2.new(1, -44, 0, 9), Size = UDim2.new(0, 34, 0, 32), TextSize = 18 })
		end
	end
end

local function renderResearch()
	text(content, "연구 1회에 AP " .. state.researchAP .. " · 고르고 빛기둥이 선 자리로 가세요.", { TextColor3 = C.quiet, TextSize = 13, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 0 })
	-- 지금 할 수 있는 연구를 맨 위에, 끝낸 연구는 맨 아래에
	local list = {}
	for _, group in ipairs({ "available", "locked", "done" }) do
		for _, t in ipairs(state.techs) do
			if t.status == group then table.insert(list, t) end
		end
	end
	local TITLES = { available = "지금 할 수 있는 연구", locked = "아직 잠긴 연구", done = "끝낸 연구" }
	local order = 0
	local lastGroup = nil
	for _, t in ipairs(list) do
		local tech = Config.TECHS[t.id]
		if t.status ~= lastGroup then
			lastGroup = t.status
			order = order + 1
			text(content, TITLES[t.status], { Font = Enum.Font.GothamBold, TextColor3 = t.status == "available" and C.gold or C.quiet, LayoutOrder = order })
		end
		order = order + 1
		local card, tile = artCard(t.status == "done" and 88 or 108, order)
		Art.object(tile, "tech", t.id, { Size = UDim2.fromScale(1, 1), ImageTransparency = t.status == "locked" and 0.65 or 0 })
		text(card, tech.name, { Position = UDim2.new(0, 68, 0, 7), Size = UDim2.new(1, -124, 0, 18), Font = Enum.Font.GothamBold })
		text(card, Config.ERA_NAMES[tech.era], { Position = UDim2.new(1, -66, 0, 7), Size = UDim2.new(0, 58, 0, 18), TextSize = 11, TextColor3 = C.quiet, TextXAlignment = Enum.TextXAlignment.Right })
		text(card, tech.desc, { Position = UDim2.new(0, 68, 0, 25), Size = UDim2.new(1, -76, 0, 28), TextSize = 12, TextColor3 = C.quiet, TextYAlignment = Enum.TextYAlignment.Top })
		if t.status == "done" then
			Icons.draw(card, "check", 18, { Position = UDim2.new(0, 68, 0, 60) })
			text(card, "완료", { Position = UDim2.new(0, 92, 0, 58), Size = UDim2.new(1, -98, 0, 22), TextColor3 = C.good, TextSize = 14, Font = Enum.Font.GothamBold })
		elseif t.status == "locked" then
			local reqs = {}
			for _, req in ipairs(tech.requires) do
				table.insert(reqs, Config.TECHS[req].name)
			end
			costRow(card, t.cost, 68, 56)
			Icons.draw(card, "lock", 18, { Position = UDim2.new(0, 68, 0, 80) })
			text(card, table.concat(reqs, ", ") .. " 먼저", { Position = UDim2.new(0, 92, 0, 78), Size = UDim2.new(1, -98, 0, 22), TextColor3 = C.quiet, TextSize = 13 })
		else
			local enabled = canAfford(t.cost) and state.ap >= state.researchAP
			costRow(card, t.cost, 68, 56)
			local chosen = player:GetAttribute("ResearchTarget") == t.id
			button(card, chosen and "가는 중 · 그 자리에서 E" or "연구하러 가기 · " .. state.researchAP .. " AP", enabled, function()
				player:SetAttribute("ResearchTarget", not chosen and t.id or nil)
			end, { TextColor3 = chosen and C.panel or C.text, BackgroundColor3 = chosen and C.gold or enabled and C.button or C.buttonOff, Position = UDim2.new(0, 68, 0, 76), Size = UDim2.new(1, -76, 0, 26), TextSize = 13 })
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
		local card, tile = artCard(88, 1 + i)
		Art.object(tile, "site", s.id, ART_FILL)
		text(card, info.name, { Position = UDim2.new(0, 68, 0, 7), Size = UDim2.new(1, -76, 0, 18), Font = Enum.Font.GothamBold })
		text(card, info.desc, { Position = UDim2.new(0, 68, 0, 26), Size = UDim2.new(1, -76, 0, 18), TextSize = 12, TextColor3 = C.quiet })
		if s.explored then
			Icons.draw(card, "check", 18, { Position = UDim2.new(0, 68, 0, 58) })
			text(card, "탐험 완료", { Position = UDim2.new(0, 92, 0, 56), Size = UDim2.new(1, -98, 0, 22), TextColor3 = C.good, TextSize = 14, Font = Enum.Font.GothamBold })
		else
			button(card, "탐험하기 · " .. state.exploreAP .. " AP", state.ap >= state.exploreAP, function()
				send("explore", s.id)
			end, { Position = UDim2.new(0, 68, 0, 52), Size = UDim2.new(1, -76, 0, 28), TextSize = 13 })
		end
	end

	-- 하늘탑
	local base = 20
	local stages = Config.WONDER.stages
	text(content, Config.WONDER.name .. "  " .. state.wonder .. "/" .. #stages, { Font = Enum.Font.GothamBold, TextColor3 = C.gold, LayoutOrder = base })
	local card = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1, -8, 0, 236), LayoutOrder = base + 1 }, content)
	corner(card, 8)
	local tile = make("Frame", { BackgroundColor3 = C.panel, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 80, 0, 154) }, card)
	corner(tile, 8)
	Art.wonder(tile, state.wonder, ART_FILL)
	-- 탑처럼 맨 위 단계를 위에 적는다
	for i, stage in ipairs(stages) do
		local y = 8 + (#stages - i) * 38
		local done = i <= state.wonder
		Icons.draw(card, done and "check" or "lock", 18, { Position = UDim2.new(0, 96, 0, y + 8) })
		text(card, stage.name, { Position = UDim2.new(0, 118, 0, y), Size = UDim2.new(1, -122, 0, 18), TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = done and C.gold or C.text })
		text(card, stage.desc, { Position = UDim2.new(0, 118, 0, y + 17), Size = UDim2.new(1, -122, 0, 16), TextSize = 11, TextColor3 = C.quiet, TextWrapped = false })
	end
	local nextStage = stages[state.wonder + 1]
	if not nextStage then
		text(card, "완성! 마지막 날까지 버티면 황금 문명입니다.", { Position = UDim2.new(0, 10, 0, 166), Size = UDim2.new(1, -20, 0, 60), TextSize = 13, TextColor3 = C.gold })
	else
		if state.canWonder then
			costRow(card, nextStage.cost, 10, 168)
		else
			text(card, Config.TECHS[Config.WONDER.requires].name .. " 연구 필요", { Position = UDim2.new(0, 10, 0, 166), Size = UDim2.new(1, -20, 0, 22), TextSize = 13, TextColor3 = C.quiet })
		end
		local enabled = state.canWonder and canAfford(nextStage.cost) and state.ap >= Config.AP_COST.wonder
		button(card, nextStage.name .. " 올리기 · " .. Config.AP_COST.wonder .. " AP", enabled, function()
			send("wonder")
		end, { Position = UDim2.new(0, 10, 0, 192), Size = UDim2.new(1, -20, 0, 34), TextSize = 13 })
	end
end

local giftResource = "food"
local radioBox = nil
local function renderPlanets()
	local planet
	for _, p in ipairs(Config.PLANETS) do
		if p.id == state.planetId then planet = p end
	end
	local head, tile = artCard(88, 0)
	Art.object(tile, "planet", state.planetId, ART_FILL)
	text(head, state.planetName, { Position = UDim2.new(0, 68, 0, 10), Size = UDim2.new(1, -76, 0, 22), TextSize = 18, Font = Enum.Font.GothamBold })
	text(head, planet and planet.desc or "", { Position = UDim2.new(0, 68, 0, 34), Size = UDim2.new(1, -76, 0, 40), TextColor3 = C.quiet, TextSize = 13, TextYAlignment = Enum.TextYAlignment.Top })

	button(content, "내 증강 카드 " .. #state.augments .. "장 보기", #state.augments > 0, function()
		showCards = true
		render()
	end, { LayoutOrder = 2, Size = UDim2.new(1, -8, 0, 32), TextSize = 13 })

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
				end, { Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(1, -20, 0, 28), BackgroundColor3 = enabled and C.danger or C.buttonOff, TextSize = 12 })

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
	local radioTitle = text(content, "        라디오 방송 (하루 1번)", { Font = Enum.Font.GothamBold, LayoutOrder = base })
	Icons.draw(radioTitle, "radio", 22)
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
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 78), LayoutOrder = order + 1 }, overlay)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, id in ipairs(Config.ENDING_ORDER) do
		local count = profile.endings[id] or 0
		local chip = make("Frame", { BackgroundColor3 = C.card, Size = UDim2.new(1 / #Config.ENDING_ORDER, -5, 1, 0), LayoutOrder = i }, row)
		corner(chip, 6)
		local pic = Art.scene(chip, count > 0 and id or "unknown", 1.9, { Position = UDim2.new(0, 4, 0, 4), Size = UDim2.new(1, -8, 0, 50) }, "_chip" .. i)
		if not pic:FindFirstChildOfClass("UICorner") then corner(pic, 6) end
		text(chip, count > 0 and (Config.ENDINGS[id].name .. " " .. count) or "???", {
			Position = UDim2.new(0, 2, 0, 56),
			Size = UDim2.new(1, -4, 0, 18),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = count > 0 and C.text or C.quiet,
		})
	end
end

-- 팝업 위쪽의 넓은 그림
local function banner(id, height, order)
	local pic = Art.scene(overlay, id, 528 / height, { Size = UDim2.new(1, 0, 0, height), LayoutOrder = order })
	if not pic:FindFirstChildOfClass("UICorner") then corner(pic, 12) end
	return pic
end

---------------------------------------------------------------------
-- 값 칩: 아이콘 옆에 바뀌는 값을 붙인다. 좋은 변화는 초록, 나쁜 변화는 빨강
---------------------------------------------------------------------
local PLUS = Color3.fromRGB(140, 232, 160)
local MINUS = Color3.fromRGB(255, 158, 146)

-- list: { { 아이콘 또는 nil, 글자, 색 } ... }
-- 칩은 아이콘과 글자 길이에 꼭 맞고, 줄도 칩들의 길이에 맞는다 (AutomaticSize)
local function statRow(parent, list, props)
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X }, parent)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, item in ipairs(list) do
		local iconName, str, color = item[1], item[2], item[3]
		local label = { Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X, TextSize = iconName and 14 or 13, TextColor3 = color or C.text, TextWrapped = false, LayoutOrder = i }
		if iconName then
			local chip = make("Frame", { BackgroundColor3 = C.panel, Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i }, row)
			corner(chip, 7)
			make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 8) }, chip)
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, chip)
			Icons.draw(chip, iconName, 18, { LayoutOrder = 1 })
			label.Font = Enum.Font.GothamBold
			label.LayoutOrder = 2
			text(chip, str, label)
		else
			text(row, str, label)
		end
	end
	for k, v in pairs(props or {}) do row[k] = v end
end

local function signed(n)
	return (n > 0 and "+" or "") .. n
end

local function addEffects(list, effects)
	local before = #list
	for _, r in ipairs(Config.RESOURCES) do
		local n = effects.res and effects.res[r]
		if n then table.insert(list, { r, signed(n), n > 0 and PLUS or MINUS }) end
	end
	if effects.pop then table.insert(list, { "people", signed(effects.pop), effects.pop > 0 and PLUS or MINUS }) end
	-- 불만은 내려가는 쪽이 좋다
	if effects.unrest then
		table.insert(list, { effects.unrest > 0 and "unrest" or "calm", "불만 " .. signed(effects.unrest), effects.unrest > 0 and MINUS or PLUS })
	end
	if effects.genius then table.insert(list, { "research", "무료", PLUS }) end
	if effects.disaster then table.insert(list, { effects.disaster, "침공", MINUS }) end
	if #list == before then table.insert(list, { nil, "변화 없음", C.text }) end
end

-- 선택 사건
local function renderEvent()
	local event = Config.EVENTS[state.event]
	banner(state.event, 124, 1)
	text(overlay, event.name, { TextSize = 24, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 2 })
	text(overlay, event.desc, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 36), TextColor3 = C.quiet, LayoutOrder = 3 })
	for i, choice in ipairs(event.choices) do
		local enabled = canAfford(choice.cost or {}) and state.ap >= (choice.ap or 0)
		local b = button(overlay, "", enabled, function() send("event", i) end, { LayoutOrder = 3 + i, Size = UDim2.new(1, 0, 0, 62) })
		text(b, choice.label, { Position = UDim2.new(0, 12, 0, 5), Size = UDim2.new(0.6, 0, 0, 22), TextSize = 16, Font = Enum.Font.GothamBold })

		-- 오른쪽 위: 고를 때 내는 것
		local price = {}
		for _, r in ipairs(Config.RESOURCES) do
			if choice.cost and choice.cost[r] then table.insert(price, { r, "-" .. choice.cost[r], MINUS }) end
		end
		if choice.ap then table.insert(price, { "ap", "-" .. choice.ap, MINUS }) end
		if #price > 0 then
			table.insert(price, 1, { nil, "비용", C.text })
			statRow(b, price, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4) })
		end

		-- 아래: 바뀌는 값
		local result = {}
		if choice.chance then
			local percent = math.floor(choice.chance * 100 + 0.5)
			table.insert(result, { nil, percent .. "%", C.text })
			addEffects(result, choice.effects)
			table.insert(result, { nil, "/ " .. (100 - percent) .. "%", C.text })
			addEffects(result, choice.fail)
		else
			addEffects(result, choice.effects)
		end
		statRow(b, result, { Position = UDim2.new(0, 12, 0, 32) })
	end
	text(overlay, "안 고르고 밤이 되면 마지막 답으로 정해집니다.", { TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12, TextColor3 = C.quiet, LayoutOrder = 10, Size = UDim2.new(1, 0, 0, 18) })
end

---------------------------------------------------------------------
-- 게임 방법: 네 쪽짜리 설명
---------------------------------------------------------------------
local HELP = {
	{ title = "당신은 이 행성의 창조주", scene = "title", lines = {
		{ "sun", "30일을 버티면 이깁니다. 하루는 " .. Config.DAY_SECONDS .. "초입니다." },
		{ "food", "밤마다 한 사람이 식량 1을 먹습니다. 굶으면 인구가 줄어요." },
		{ "unrest", "사람이 많아지면 불만이 올라요. 100이 되면 문명이 무너집니다." },
	} },
	{ title = "하루에 할 일", lines = {
		{ "gather", "채집: 왼쪽 아이콘을 누르면 창이 열려요. 행성의 자원을 눌러도 돼요." },
		{ "jobs", "직업: 쉬는 원시인을 배치하면 밤마다 자원이 쌓입니다." },
		{ "research", "연구: 배울 기술을 고르고, 빛기둥이 선 자리로 가서 E(휴대폰은 화면의 버튼)를 누르세요." },
		{ "explore", "탐험: 새로 나타난 곳을 살피고 하늘탑을 올립니다." },
		{ "moon", "다 했으면 하루 마치기를 누르세요." },
	} },
	{ title = "재난에 대비하기", lines = {
		{ "drought", "가뭄: 관개를 연구하면 피해가 크게 줄어요." },
		{ "plague", "역병: 의학을 연구하세요." },
		{ "earthquake", "지진: 석조 건축을 연구하세요." },
		{ "alien", "외계인 침공: 로켓·요격 미사일을 연구하세요." },
		{ "asteroid", "소행성: Day " .. Config.ASTEROID_DAY_MIN .. "부터 옵니다. 레이더와 로켓이 둘 다 있어야 막아요." },
		{ "advice", "Day " .. Config.SEVERITY_FROM .. "이 지나면 재난이 날마다 더 세져요." },
	} },
	{ title = "날기와 화면 설정", settings = true, lines = {
		{ "fly", "F 키나 날기 버튼으로 켜고 끕니다. 보는 쪽으로 날아가요." },
		{ "planets", "Space는 위로, C는 아래로 움직입니다." },
	} },
}

local function setting(order, iconName, name, attribute)
	local off = player:GetAttribute(attribute) == true
	local b = button(overlay, "", true, function()
		player:SetAttribute(attribute, not off)
		render()
	end, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = C.card })
	Icons.draw(b, iconName, 26, { Position = UDim2.new(0, 10, 0, 8) })
	text(b, name, { Position = UDim2.new(0, 48, 0, 0), Size = UDim2.new(1, -130, 1, 0) })
	text(b, off and "꺼짐" or "켜짐", { Position = UDim2.new(1, -80, 0, 0), Size = UDim2.new(0, 66, 1, 0), Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = off and C.quiet or C.good })
end

local function renderHelp()
	local page = HELP[helpPage]
	if page.scene then banner(page.scene, 120, 0) end
	text(overlay, page.title, { TextSize = 24, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1 })
	for i, line in ipairs(page.lines) do
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1 + i }, overlay)
		Icons.draw(row, line[1], 34, { Position = UDim2.new(0, 4, 0, 3) })
		text(row, line[2], { Position = UDim2.new(0, 52, 0, 0), Size = UDim2.new(1, -56, 1, 0), TextSize = 15 })
	end
	if page.settings then
		setting(20, "siren", "재난·결말 화면 효과", "NoFlash")
		text(overlay, "소리 크기는 왼쪽 스피커 버튼에서 바꿀 수 있어요.", { TextColor3 = C.gold, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 21 })
		local names = {}
		for _, m in ipairs(Config.MUSIC) do table.insert(names, m.composer .. " " .. m.name) end
		text(overlay, "음악: APM Music · 효과음: Pro Sound Effects (Roblox 제공)\n" .. table.concat(names, ", "), { TextSize = 11, TextColor3 = C.quiet, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 23 })
	end
	local nav = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = 30 }, overlay)
	button(nav, "이전", helpPage > 1, function()
		helpPage = helpPage - 1
		render()
	end, { Size = UDim2.new(0, 120, 1, 0) })
	text(nav, helpPage .. " / " .. #HELP, { Position = UDim2.new(0.5, -40, 0, 0), Size = UDim2.new(0, 80, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.quiet })
	local last = helpPage == #HELP
	button(nav, last and "닫기" or "다음", true, function()
		helpPage = not last and helpPage + 1 or nil
		render()
	end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 120, 1, 0) })
	if not last then
		button(overlay, "닫기", true, function()
			helpPage = nil
			render()
		end, { LayoutOrder = 31, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.card, TextSize = 13 })
	end
end

-- 증강 카드 테두리: 종류마다 다른 색
local KIND_COLORS = {
	["생산"] = Color3.fromRGB(120, 200, 110),
	["연구"] = Color3.fromRGB(170, 140, 250),
	["방어"] = Color3.fromRGB(110, 170, 250),
	["안정"] = Color3.fromRGB(255, 170, 200),
	["탐험"] = Color3.fromRGB(255, 205, 96),
	["위험 감수"] = Color3.fromRGB(255, 120, 100),
}

-- 오른쪽 위의 작은 카드 목록. 한 줄에 일곱 장
local function renderCardStrip(show)
	clear(cardStrip)
	cardStrip.Visible = show and #state.augments > 0
	if not cardStrip.Visible then return end
	text(cardStrip, "내 증강 카드 " .. #state.augments, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 18), TextSize = 13, Font = Enum.Font.GothamBold })
	for i, id in ipairs(state.augments) do
		local column, line = (i - 1) % 7, math.floor((i - 1) / 7)
		local tile = make("Frame", { BackgroundColor3 = C.card, Position = UDim2.new(0, 10 + column * 40.5, 0, 30 + line * 42), Size = UDim2.new(0, 36, 0, 36) }, cardStrip)
		corner(tile, 7)
		stroke(tile, KIND_COLORS[Config.AUGMENTS[id].kind], 2)
		Art.object(tile, "card", id, { Size = UDim2.fromScale(1, 1), ImageTransparency = state.spentAugments[id] and 0.6 or 0 }, "_strip")
	end
	cardStrip.Size = UDim2.new(1, 0, 0, 34 + math.ceil(#state.augments / 7) * 42)
end

-- 그동안 고른 카드와 효과
local function renderCards()
	text(overlay, "내 증강 카드 " .. #state.augments .. "장", { TextSize = 22, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1 })
	local rows = math.ceil(#state.augments / 2)
	local grid = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rows * 76 - 8), LayoutOrder = 2 }, overlay)
	for i, id in ipairs(state.augments) do
		local aug = Config.AUGMENTS[id]
		local spent = state.spentAugments[id]
		local card = make("Frame", { BackgroundColor3 = C.card, Position = UDim2.new((i - 1) % 2 * 0.5, (i - 1) % 2 * 4, 0, math.floor((i - 1) / 2) * 76), Size = UDim2.new(0.5, -4, 0, 68) }, grid)
		corner(card, 8)
		stroke(card, KIND_COLORS[aug.kind], 2)
		local tile = make("Frame", { BackgroundColor3 = C.panel, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 52, 0, 52) }, card)
		corner(tile, 7)
		Art.object(tile, "card", id, { Size = UDim2.fromScale(1, 1), ImageTransparency = spent and 0.6 or 0 })
		text(card, aug.name .. (spent and " (사용함)" or ""), { Position = UDim2.new(0, 70, 0, 7), Size = UDim2.new(1, -76, 0, 20), Font = Enum.Font.GothamBold, TextColor3 = spent and C.quiet or C.text, TextWrapped = false })
		text(card, aug.desc, { Position = UDim2.new(0, 70, 0, 28), Size = UDim2.new(1, -76, 0, 32), TextSize = 12, TextColor3 = C.quiet, TextYAlignment = Enum.TextYAlignment.Top })
	end
	button(overlay, "닫기", true, function()
		showCards = false
		render()
	end, { LayoutOrder = 3 })
end

local function renderOverlay()
	clear(overlay)
	local phase = ReplicatedStorage:GetAttribute("Phase")
	-- 새 카드나 사건이 오면 그쪽을 먼저 보여 준다
	if showCards and not (phase == "running" and state and state.alive and not state.augmentOffer and not state.event) then showCards = false end

	-- 로비 안내는 화면 아래에 작게 두어 우주 대기실을 가리지 않는다
	local small = phase == "lobby" and not helpPage and not showCollection
	overlay.Size = UDim2.new(0, small and 380 or 560, 0, 0)
	if helpPage then
		overlay.AnchorPoint = Vector2.new(0.5, 0.5)
		overlay.Position = UDim2.new(0.5, 0, 0.5, 0)
		overlay.Visible = true
		renderHelp()
		return
	elseif showCards then
		overlay.AnchorPoint = Vector2.new(0.5, 0.5)
		overlay.Position = UDim2.new(0.5, 0, 0.5, 0)
		overlay.Visible = true
		renderCards()
		return
	elseif phase == "lobby" or (state and state.spectator) then
		overlay.AnchorPoint = Vector2.new(0.5, 1)
		overlay.Position = UDim2.new(0.5, 0, 1, -16)
	elseif state and state.alive then
		-- 사건과 카드는 위쪽 자원 바를 보면서 고를 수 있게 바로 아래에 둔다
		overlay.AnchorPoint = Vector2.new(0.5, 0)
		overlay.Position = UDim2.new(0.5, 0, 0, 144)
	else
		overlay.AnchorPoint = Vector2.new(0.5, 0.5)
		overlay.Position = UDim2.new(0.5, 0, 0.5, 0)
	end

	if phase == "lobby" then
		overlay.Visible = true
		text(overlay, "테크놀로지아", { TextSize = 26, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 1 })
		local left = ReplicatedStorage:GetAttribute("LobbyTimeLeft") or 0
		local count = ReplicatedStorage:GetAttribute("LobbyCount") or 1
		local when = left < 0 and "모두 모이면 시작하세요" or (left .. "초 뒤 시작")
		text(overlay, "참가자 " .. count .. "명 · " .. when, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.quiet, LayoutOrder = 2 })
		button(overlay, "지금 시작", true, function() send("start") end, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 46), TextSize = 17 })
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 4 }, overlay)
		button(row, "게임 방법", true, function()
			helpPage = 1
			render()
		end, { Size = UDim2.new(0.5, -5, 1, 0), BackgroundColor3 = C.card })
		button(row, showCollection and "도감 접기" or "결말 도감", true, function()
			showCollection = not showCollection
			render()
		end, { Position = UDim2.new(0.5, 5, 0, 0), Size = UDim2.new(0.5, -5, 1, 0), BackgroundColor3 = C.card })
		if showCollection then renderCollection(5) end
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
		banner(state.ending, 190, 0)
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
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 262), LayoutOrder = 2 }, overlay)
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
			stroke(card, KIND_COLORS[aug.kind], 2)
			local tile = make("Frame", { BackgroundColor3 = C.panel, Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(1, -20, 0, 112) }, card)
			corner(tile, 8)
			Art.object(tile, "card", id, ART_FILL)
			text(card, aug.name, { Position = UDim2.new(0, 8, 0, 128), Size = UDim2.new(1, -16, 0, 24), TextSize = 18, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
			text(card, aug.kind, { Position = UDim2.new(0, 8, 0, 151), Size = UDim2.new(1, -16, 0, 16), TextSize = 12, TextColor3 = KIND_COLORS[aug.kind], TextXAlignment = Enum.TextXAlignment.Center })
			-- 값이 셋 이상이면 두 줄로 나눈다
			for line = 0, math.ceil(#aug.stats / 2) - 1 do
				local list = {}
				for k = line * 2 + 1, math.min(#aug.stats, line * 2 + 2) do
					local stat = aug.stats[k]
					table.insert(list, { stat[1], stat[2], stat[3] and PLUS or MINUS })
				end
				statRow(card, list, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 170 + line * 28) })
			end
			text(card, aug.desc, { Position = UDim2.new(0, 8, 0, 226), Size = UDim2.new(1, -16, 0, 32), TextSize = 12, TextColor3 = C.quiet, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top })
			clickSound(card)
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

	topBar.Visible = phase == "running" and state ~= nil and state.name ~= nil and state.alive
	if not topBar.Visible then return end

	local night = dayPhase == "night"
	setChipIcon(dayChip, night and "moon" or "sun")
	dayChip.main.Text = "Day " .. day .. "/" .. Config.TOTAL_DAYS
	dayChip.sub.Text = night and "밤 정산 중" or ("남은 시간 " .. timeLeft .. "초")
	dayChip.bar.Size = UDim2.new(math.clamp(timeLeft / Config.DAY_SECONDS, 0, 1), 0, 1, 0)

	apChip.main.Text = "AP " .. state.ap .. "/" .. state.maxAP
	apChip.sub.Text = "행동 포인트"
	apChip.bar.Size = UDim2.new(math.clamp(state.ap / state.maxAP, 0, 1), 0, 1, 0)

	popChip.main.Text = state.pop .. "/" .. state.popCap .. "명"
	popChip.sub.Text = "쉬는 사람 " .. state.idle .. "명"
	popChip.bar.Size = UDim2.new(math.clamp(state.pop / state.popCap, 0, 1), 0, 1, 0)

	setChipIcon(unrestChip, state.unrest >= 40 and "unrest" or "calm")
	unrestChip.main.Text = "불만 " .. state.unrest
	unrestChip.sub.Text = "밤마다 " .. (state.unrestNightly > 0 and "+" or "") .. state.unrestNightly
	unrestChip.sub.TextColor3 = state.unrestNightly > 0 and C.warn or C.quiet
	unrestChip.bar.Size = UDim2.new(math.clamp(state.unrest / Config.MAX_UNREST, 0, 1), 0, 1, 0)

	for _, r in ipairs(Config.RESOURCES) do
		resourceLabels[r].Text = tostring(shownRes[r] or state.res[r])
		resourceLabels[r].TextColor3 = (r == "food" and state.droughtDaysLeft > 0) and C.warn or C.text
	end
	local drought = state.droughtDaysLeft > 0 and ("가뭄 " .. state.droughtDaysLeft .. "일 남음 · ") or ""
	adviceLine.Text = state.alive and (drought .. state.advice) or ""
end

-- 재난 하나를 퀘스트처럼: 대비책을 했으면 체크, 안 했으면 빈 네모
local function quest(order, kind, title, tasks, urgent)
	local prepared = true
	for _, t in ipairs(tasks) do prepared = prepared and t.done end
	local row = make("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 32 + #tasks * 22), LayoutOrder = order }, questPanel)
	corner(row, 8)
	if urgent and not prepared then stroke(row, C.warn, 2) end
	clickSound(row)
	row.MouseButton1Click:Connect(function()
		currentTab = "research"
		render()
	end)
	Icons.draw(row, kind, 24, { Position = UDim2.new(0, 6, 0, 3) })
	text(row, title, { Position = UDim2.new(0, 36, 0, 5), Size = UDim2.new(1, -42, 0, 20), TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = prepared and C.good or urgent and C.warn or C.text, TextWrapped = false })
	for i, t in ipairs(tasks) do
		local y = 8 + i * 22
		Icons.draw(row, t.done and "boxcheck" or "box", 16, { Position = UDim2.new(0, 12, 0, y + 1) })
		text(row, t.name .. " 연구" .. (t.first and (" · 먼저 " .. t.first) or ""), { Position = UDim2.new(0, 36, 0, y), Size = UDim2.new(1, -42, 0, 18), TextSize = 12, TextColor3 = t.done and C.good or C.text, TextWrapped = false })
	end
end

local function renderQuests(show)
	clear(questPanel)
	questPanel.Visible = show
	if not show then return end
	text(questPanel, "재난 대비 퀘스트", { TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = C.gold, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 0 })
	local asteroid = false
	for i, w in ipairs(state.warnings) do
		asteroid = asteroid or w.kind == "asteroid"
		quest(i, w.kind, w.name .. " · " .. (w.daysLeft <= 0 and "오늘 밤" or (w.daysLeft .. "일 뒤")), w.tasks, true)
	end
	-- 소행성은 반드시 오니 예고 전에도 미리 준비하게 보여 준다
	if not asteroid and state.day <= Config.ASTEROID_DAY_MAX then
		local ready = state.asteroidTasks[1].done and state.asteroidTasks[2].done
		if not (ready and state.day >= Config.ASTEROID_DAY_MIN) then
			quest(100, "asteroid", "소행성 · Day " .. Config.ASTEROID_DAY_MIN .. "부터", state.asteroidTasks, false)
		end
	end
	if #questPanel:GetChildren() <= 5 then
		text(questPanel, "지금은 다가오는 재난이 없습니다", { TextSize = 12, TextColor3 = C.quiet, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 101 })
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

---------------------------------------------------------------------
-- 첫 판 따라 하기: 한 단계를 하면 다음으로 넘어간다
---------------------------------------------------------------------
local GUIDE = {
	{ icon = "star", text = "카드를 하나 고르세요. 이번 판 내내 도움이 됩니다.",
		done = function() return #state.augments > 0 or not state.augmentOffer end },
	{ icon = "gather", tab = "gather", text = "왼쪽의 금색 테두리 아이콘(채집)을 눌러 식량을 모아 보세요. 한 번에 AP 1을 씁니다.",
		done = function() return state.ap < state.maxAP end },
	{ icon = "jobs", tab = "jobs", text = "이번에는 직업 아이콘을 누르고, + 를 눌러 쉬는 원시인을 식량 일꾼으로 보내세요.",
		done = function() return state.idle < state.pop end },
	{ icon = "research", tab = "research", text = "연구 아이콘에서 '불'을 고르고 빛기둥으로 가서 E를 누르세요. AP가 모자라면 하루를 마치고 이어서 하세요.",
		done = function()
			for _, t in ipairs(state.techs) do
				if t.status == "done" then return true end
			end
			return false
		end },
	{ icon = "moon", ready = true, text = "할 일을 마쳤으면 하루 마치기를 누르세요. 밤에 일꾼이 자원을 모읍니다.",
		done = function() return state.ready or state.day > guideDay end },
}

local marks = {} -- 지금 눌러야 할 버튼의 금색 테두리
for id, b in pairs(tabButtons) do
	marks[id] = make("UIStroke", { Color = C.gold, Thickness = 3, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
end

local function endGuide()
	guideStep = nil
	guideSeen = true
end

local function renderGuide(playing)
	-- 처음 하는 사람(끝낸 판이 없음)에게만 첫날에 보여 준다
	-- 게임 시작 직후에는 day가 0인 상태가 먼저 온다. Day 1이 될 때까지 기다린다
	if playing and state.day >= 1 and not guideStep and not guideSeen and state.profile then
		if state.profile.games == 0 and state.day == 1 then guideStep = 1 else guideSeen = true end
	end
	while playing and guideStep and GUIDE[guideStep].done() do
		guideStep = guideStep + 1
		guideDay = state.day
		if not GUIDE[guideStep] then
			endGuide()
			table.insert(logLines, "튜토리얼을 마쳤습니다! 더 궁금하면 ? 버튼을 누르세요.")
			renderLog()
		end
	end
	local step = playing and guideStep and GUIDE[guideStep] or nil
	for id, mark in pairs(marks) do
		mark.Enabled = step ~= nil and step.tab == id and currentTab ~= id
	end
	guidePanel.Visible = step ~= nil and not state.event and not helpPage and not showCards
	if not guidePanel.Visible then return end
	clear(guidePanel)
	Icons.draw(guidePanel, step.icon, 42, { Position = UDim2.new(0, 14, 0, 14) })
	text(guidePanel, "튜토리얼 " .. guideStep .. "/" .. #GUIDE, { Position = UDim2.new(0, 70, 0, 8), Size = UDim2.new(1, -170, 0, 16), TextSize = 12, TextColor3 = C.gold, Font = Enum.Font.GothamBold })
	text(guidePanel, step.text, { Position = UDim2.new(0, 70, 0, 25), Size = UDim2.new(1, -164, 0, 38), TextSize = 14, TextYAlignment = Enum.TextYAlignment.Top })
	button(guidePanel, "건너뛰기", true, function()
		endGuide()
		render()
	end, { Position = UDim2.new(1, -86, 0, 19), Size = UDim2.new(0, 74, 0, 32), TextSize = 12, BackgroundColor3 = C.card })
end

render = function()
	renderTop()
	renderOverlay()

	local playing = state ~= nil and state.name ~= nil and state.alive and ReplicatedStorage:GetAttribute("Phase") == "running"
	tabBar.Visible = playing
	leftPanel.Visible = playing and currentTab ~= nil
	player:SetAttribute("CivEnded", state ~= nil and state.alive == false) -- 경보 띠가 결말 창을 가리지 않게 (Siren)
	-- 팝업이 떠 있으면 버튼이 겹치지 않게 숨긴다
	readyButton.Visible = playing and not overlay.Visible
	helpButton.Visible = readyButton.Visible
	flyButton.Visible = readyButton.Visible
	renderCardStrip(playing)
	renderQuests(playing)
	renderGuide(playing)
	if not playing then return end

	readyLabel.Text = state.ready and "다른 사람 기다리는 중..." or "하루 마치기"
	readyButton.BackgroundColor3 = state.ready and C.buttonOff or C.button

	for id, b in pairs(tabButtons) do
		b.BackgroundColor3 = id == currentTab and C.button or C.card
	end
	tabDots.jobs.Visible = state.idle > 0
	tabDots.research.Visible = false
	for _, t in ipairs(state.techs) do
		if t.status == "available" and state.ap >= state.researchAP and canAfford(t.cost) then tabDots.research.Visible = true end
	end
	tabDots.explore.Visible = false
	for _, s in ipairs(state.sites) do
		if not s.explored and state.ap >= state.exploreAP then tabDots.explore.Visible = true end
	end
	clear(content)
	if not currentTab then return end
	for _, tab in ipairs(TABS) do
		if tab.id == currentTab then panelTitle.Text = tab.name end
	end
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
-- 자원과 인구가 바뀌면 연출을 보여 준다
local fxLayer = make("Frame", { Name = "Gains", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, gui)
local rollId = {} -- 같은 자원이 또 바뀌면 앞의 숫자 굴리기를 멈춘다

local function showChanges(old, new)
	local wait = 0
	for i, r in ipairs(Config.RESOURCES) do
		local change = new.res[r] - old.res[r]
		local x, y = -220 + (i - 1) * 110, 83 -- 자원 칸 가운데 (topBar 위치 + 칸 위치)
		local id = (rollId[r] or 0) + 1
		if change > 0 then
			rollId[r] = id
			local from = shownRes[r] or old.res[r]
			shownRes[r] = from
			Gains.gain(fxLayer, resourceChips[r], r, change, x, y, wait, function()
				if rollId[r] ~= id then return end
				Gains.roll(from, new.res[r], function(n)
					if rollId[r] ~= id then return end
					shownRes[r] = n ~= new.res[r] and n or nil
					renderTop()
				end)
			end)
			wait = wait + 0.12
		elseif change < 0 then
			rollId[r] = id
			shownRes[r] = nil
			Gains.lose(fxLayer, -change, x, y)
		end
	end
	local people = new.pop - old.pop
	if people > 0 then
		Gains.gain(fxLayer, popChip.chip, "people", people, 69, 39, wait, function() end)
	elseif people < 0 then
		Gains.lose(fxLayer, -people, 69, 39)
	end
end

StateRemote.OnClientEvent:Connect(function(snap)
	local old = state
	state = snap
	fxLayer.Visible = snap.name ~= nil and snap.alive == true -- 결말 창 위에 숫자가 남지 않게
	local same = old and old.name and snap.name and old.alive and snap.alive and old.day > 0 and snap.day >= old.day
	if same then
		showChanges(old, snap)
	else
		for _, r in ipairs(Config.RESOURCES) do
			shownRes[r] = nil
			rollId[r] = (rollId[r] or 0) + 1
		end
	end
	render()
end)
player:GetAttributeChangedSignal("ResearchTarget"):Connect(function() render() end)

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
