-- 재난 경보: 내 행성에 재난이 닥치면 화면이 붉게 숨 쉬듯 깜빡이고 사이렌이 돈다
-- 빛에 민감한 사람을 위해 1초에 한 번보다 느리게, 번쩍이지 않고 서서히 밝아졌다 어두워진다.
-- "게임 방법" 창에서 붉은 화면을 끌 수 있다 (플레이어의 NoFlash 속성). 소리 크기는 효과음 묶음(Volume)을 따른다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local FxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")
local Icons = require(script.Parent:WaitForChild("Icons"))
local Volume = require(script.Parent:WaitForChild("Volume"))

local RED = Color3.fromRGB(226, 30, 36)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function fade(from, to)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, to) })
end

---------------------------------------------------------------------
-- 붉은 화면: 게임 화면 위, 버튼과 글자 아래
---------------------------------------------------------------------
local playerGui = player:WaitForChild("PlayerGui")
local tintGui = make("ScreenGui", { Name = "SirenTint", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1, Enabled = false }, playerGui)
local tint = make("Frame", { Name = "Tint", BackgroundColor3 = RED, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, tintGui)
local edges = {}
for _, e in ipairs({
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3), 90 },    -- 위
	{ UDim2.fromScale(0, 0.7), UDim2.fromScale(1, 0.3), 270 }, -- 아래
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.22, 1), 0 },    -- 왼쪽
	{ UDim2.fromScale(0.78, 0), UDim2.fromScale(0.22, 1), 180 }, -- 오른쪽
}) do
	local f = make("Frame", { Name = "Edge", BackgroundColor3 = RED, BorderSizePixel = 0, Position = e[1], Size = e[2], BackgroundTransparency = 1 }, tintGui)
	make("UIGradient", { Rotation = e[3], Transparency = fade(0, 1) }, f)
	table.insert(edges, f)
end

---------------------------------------------------------------------
-- 경보 띠: 양쪽에서 도는 사이렌과 재난 이름
---------------------------------------------------------------------
local alertGui = make("ScreenGui", { Name = "SirenAlert", ResetOnSpawn = false, DisplayOrder = 5, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local band = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 0), Size = UDim2.new(0, 540, 0, 96), BackgroundColor3 = Color3.fromRGB(52, 12, 18), BackgroundTransparency = 0.08 }, alertGui)
make("UICorner", { CornerRadius = UDim.new(0, 16) }, band)
make("UIStroke", { Color = RED, Thickness = 3 }, band)
local bandScale = make("UIScale", { Scale = 1 }, band)
local title = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 100, 0, 14), Size = UDim2.new(1, -200, 0, 38), Font = Enum.Font.GothamBold, TextSize = 30, TextColor3 = Color3.fromRGB(255, 240, 236), Text = "" }, band)
-- 어떤 재난인지 한 줄로
local detail = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 90, 0, 54), Size = UDim2.new(1, -180, 0, 26), Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = Color3.fromRGB(255, 196, 182), Text = "" }, band)

local beams = {}
for _, x in ipairs({ 50, 490 }) do
	-- 가운데를 축으로 도는 불빛 두 줄기
	local spin = make("Frame", { Name = "Beam", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Position = UDim2.new(0, x, 0, 40), Size = UDim2.new(0, 150, 0, 26) }, band)
	for side = 0, 1 do
		local beam = make("Frame", { BackgroundColor3 = Color3.fromRGB(255, 96, 80), BorderSizePixel = 0, Position = UDim2.fromScale(side * 0.5, 0), Size = UDim2.fromScale(0.5, 1) }, spin)
		make("UIGradient", { Transparency = side == 1 and fade(0.25, 1) or fade(1, 0.25) }, beam)
	end
	table.insert(beams, spin)
	Icons.draw(band, "siren", 62, { Position = UDim2.new(0, x - 31, 0, 14), ZIndex = 3 })
end

---------------------------------------------------------------------
-- 소리: Roblox에 들어 있는 기본 효과음을 높고 낮게 번갈아 낸다 (삐-뽀)
-- 직접 만든 사이렌 파일을 올렸다면 Config.SIREN_SOUND의 번호를 쓴다
---------------------------------------------------------------------
local tone = make("Sound", { Name = "SirenTone", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.35, SoundGroup = Volume.effects }, SoundService)
local custom = nil
if Config.SIREN_SOUND > 0 then
	custom = make("Sound", { Name = "Siren", SoundId = "rbxassetid://" .. Config.SIREN_SOUND, Volume = 0.35, Looped = true, SoundGroup = Volume.effects }, SoundService)
end

---------------------------------------------------------------------
-- 울리기
---------------------------------------------------------------------
local TEXT = { asteroid = "소행성 충돌!", intercept = "소행성 요격!" }
local running = nil

local function finish()
	if running then running:Disconnect() end
	running = nil
	player:SetAttribute("SirenOn", nil) -- 배경음이 다시 커진다 (Music)
	tintGui.Enabled = false
	alertGui.Enabled = false
	if custom then custom:Stop() end
end

local function ring(kind)
	finish()
	if player:GetAttribute("CivEnded") then return end
	local info = Config.DISASTERS[kind]
	title.Text = TEXT[kind] or (info.name .. " 발생!")
	detail.Text = kind == "intercept" and "레이더와 요격 미사일이 소행성을 막아 냈어요" or info.alert
	alertGui.Enabled = true
	tintGui.Enabled = not player:GetAttribute("NoFlash")
	-- 작은 화면에서는 띠를 줄인다
	bandScale.Scale = math.clamp(alertGui.AbsoluteSize.X / 1280, 0.7, 1.2) -- 휴대폰에서도 설명이 읽히는 크기까지만
	if custom then custom:Play() end

	player:SetAttribute("SirenOn", true)
	local time, nextTone, high = 0, 0, true
	running = RunService.Heartbeat:Connect(function(dt)
		time = time + dt
		-- 결말이 나면 결말 연출(Ending)에 자리를 내준다
		if time >= Config.SIREN_SECONDS or player:GetAttribute("CivEnded") then
			finish()
			return
		end
		-- 0에서 시작해 1까지 올랐다 내려오는 부드러운 물결
		local wave = (1 - math.cos(time * Config.SIREN_PULSES_PER_SECOND * math.pi * 2)) / 2
		tint.BackgroundTransparency = 1 - 0.16 * wave
		for _, f in ipairs(edges) do f.BackgroundTransparency = 1 - 0.75 * wave end
		for _, b in ipairs(beams) do b.Rotation = (time * 200) % 360 end
		if not custom and time >= nextTone then
			nextTone = nextTone + 0.45
			tone.PlaybackSpeed = high and 1 or 0.72
			high = not high
			tone:Play()
		end
	end)
end

FxRemote.OnClientEvent:Connect(function(kind, center)
	local home = player:GetAttribute("Home")
	if not home or (home - center).Magnitude > 1 then return end -- 다른 행성의 재난
	if kind == "intercept" or Config.DISASTERS[kind] then ring(kind) end
end)
