-- 자원 획득 연출: 아이콘이 튀어나와 위쪽 자원 칸으로 날아가고, 칸이 통통 튀며 숫자가 오른다

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Icons = require(script.Parent:WaitForChild("Icons"))
local player = Players.LocalPlayer

local Gains = {}

local GOOD = Color3.fromRGB(140, 232, 160)
local BAD = Color3.fromRGB(255, 158, 146)
local FLY = 0.55       -- 아이콘이 칸까지 날아가는 시간
local MAX_ICONS = 6
local rng = Random.new()

-- 자원마다 다른 높이의 짧은 소리 (Roblox 기본 효과음)
local PITCH = { food = 0, wood = 2, stone = 4, metal = 7, energy = 9, people = 12 }
local voices = {}
for name, semitone in pairs(PITCH) do
	local s = Instance.new("Sound")
	s.Name = "Gain_" .. name
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.18
	s.PlaybackSpeed = 1.2 * 2 ^ (semitone / 12)
	s.Parent = SoundService
	voices[name] = s
end

local function tween(o, seconds, goal, style, direction)
	TweenService:Create(o, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal):Play()
end

-- 칸 아래로 떠오르는 "+7"
local function floatText(layer, x, y, amount)
	local t = Instance.new("TextLabel")
	t.Name = "Amount"
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0.5, x, 0, y + 44)
	t.Size = UDim2.new(0, 90, 0, 30)
	t.Font = Enum.Font.GothamBlack
	t.TextSize = 24
	t.TextColor3 = amount > 0 and GOOD or BAD
	t.TextStrokeTransparency = 0.35
	t.Text = (amount > 0 and "+" or "") .. amount
	t.Parent = layer
	tween(t, 1.1, { Position = UDim2.new(0.5, x, 0, y + (amount > 0 and 28 or 60)) })
	task.delay(0.6, function()
		if t.Parent then tween(t, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
	end)
	task.delay(1.2, function() t:Destroy() end)
end

local function bump(chip)
	local scale = chip:FindFirstChildOfClass("UIScale")
	scale.Scale = 1.22
	tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.BackgroundColor3 = GOOD
	flash.BackgroundTransparency = 0.45
	flash.Size = UDim2.fromScale(1, 1)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = flash
	flash.Parent = chip
	tween(flash, 0.5, { BackgroundTransparency = 1 })
	task.delay(0.55, function() flash:Destroy() end)
end

-- layer: 화면 전체를 덮는 투명 칸, chip: 자원 칸(가운데 기준, UIScale 있음)
-- x, y: 화면 위쪽 가운데에서 잰 칸의 위치, wait: 여러 자원이 함께 오를 때 차례를 두는 시간
-- onArrive: 아이콘이 도착해 숫자를 올릴 때 부른다
function Gains.gain(layer, chip, name, amount, x, y, wait, onArrive)
	local count = math.clamp(math.ceil(amount / 3), 1, MAX_ICONS)
	for i = 1, count do
		task.delay(wait + (i - 1) * 0.04, function()
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(40, 90)
			local icon = Icons.draw(layer, name, 34, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.6, 0) })
			-- 먼저 사방으로 튀고, 이어서 칸으로 빨려 들어간다
			tween(icon, 0.22, { Position = UDim2.new(0.5, math.cos(a) * r, 0.6, math.sin(a) * r * 0.7) })
			task.delay(0.24, function()
				tween(icon, FLY - 0.24, { Position = UDim2.new(0.5, x, 0, y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			task.delay(FLY, function() icon:Destroy() end)
		end)
	end
	task.delay(wait + FLY, function()
		onArrive()
		bump(chip)
		floatText(layer, x, y, amount)
		if not player:GetAttribute("NoSiren") then voices[name]:Play() end
	end)
end

function Gains.lose(layer, amount, x, y)
	floatText(layer, x, y, -amount)
end

-- 숫자를 from에서 to까지 0.4초 동안 굴린다
function Gains.roll(from, to, show)
	local time = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		time = math.min(0.4, time + dt)
		show(math.floor(from + (to - from) * time / 0.4 + 0.5))
		if time >= 0.4 then connection:Disconnect() end
	end)
end

return Gains
