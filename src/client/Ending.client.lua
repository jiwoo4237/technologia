-- 결말 연출: 이기면 색종이와 밝은 가락, 지면 화면이 잿빛으로 가라앉고 낮은 가락
-- 번쩍임 없이 한 번만 천천히 밝아지거나 어두워진다.
-- "게임 방법" 창에서 화면 효과(NoFlash)를 끄면 여기서도 꺼진다. 소리 크기는 효과음 묶음(Volume)을 따른다.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Volume = require(script.Parent:WaitForChild("Volume"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local StateRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("State")

local SECONDS = 9
local PIECES = 70
local rng = Random.new()

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local playerGui = player:WaitForChild("PlayerGui")
-- 색은 결말 창 아래에, 떨어지는 조각은 위에
local tintGui = make("ScreenGui", { Name = "EndingTint", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1, Enabled = false }, playerGui)
local tint = make("Frame", { Name = "Tint", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, tintGui)
local pieceGui = make("ScreenGui", { Name = "EndingPieces", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false }, playerGui)
local grey = make("ColorCorrectionEffect", { Name = "EndingGrey", Enabled = false }, Lighting)

---------------------------------------------------------------------
-- 가락: Roblox에 들어 있는 기본 효과음 하나를 높낮이만 바꿔 연주한다
-- { 시작(초), 음(반음), 크기 }
---------------------------------------------------------------------
local WIN = {
	{ 0, 0, 0.5 }, { 0.16, 4, 0.5 }, { 0.32, 7, 0.5 }, { 0.48, 12, 0.6 },
	{ 0.86, 7, 0.45 }, { 1.02, 12, 0.6 }, { 1.02, 4, 0.4 }, { 1.02, 7, 0.4 },
}
-- 황금 문명은 한 소절 더 올라간다
local GOLDEN = {
	{ 1.5, 5, 0.5 }, { 1.66, 9, 0.5 }, { 1.82, 12, 0.5 }, { 1.98, 17, 0.6 },
	{ 2.4, 12, 0.6 }, { 2.4, 16, 0.5 }, { 2.4, 19, 0.5 }, { 2.4, 7, 0.4 },
}
local LOSE = {
	{ 0, -5, 0.6 }, { 0.6, -7, 0.6 }, { 1.2, -9, 0.6 }, { 2, -14, 0.7 }, { 2, -17, 0.6 },
}

local voices = {}
for i = 1, 8 do
	voices[i] = make("Sound", { Name = "EndingTone" .. i, SoundId = "rbxasset://sounds/electronicpingshort.wav", SoundGroup = Volume.effects }, SoundService)
end

---------------------------------------------------------------------
-- 연출
---------------------------------------------------------------------
local CONFETTI = {
	Color3.fromRGB(255, 205, 96), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 130, 150),
	Color3.fromRGB(140, 226, 150), Color3.fromRGB(190, 150, 255),
}
local GOLD = { Color3.fromRGB(255, 205, 96), Color3.fromRGB(255, 232, 160), Color3.fromRGB(236, 166, 60) }
local ASH = { Color3.fromRGB(150, 150, 156), Color3.fromRGB(110, 110, 118), Color3.fromRGB(84, 80, 84) }
local EMBER = { Color3.fromRGB(255, 130, 60), Color3.fromRGB(120, 104, 104), Color3.fromRGB(84, 74, 74) }

local running = nil

local function finish()
	if running then running:Disconnect() end
	running = nil
	player:SetAttribute("EndingOn", nil) -- 배경음이 다시 커진다 (Music)
	tintGui.Enabled = false
	pieceGui.Enabled = false
	grey.Enabled = false
	pieceGui:ClearAllChildren()
end

local function scatter(colors, win)
	local pieces = {}
	for _ = 1, win and PIECES or 34 do
		local w = win and rng:NextInteger(7, 13) or rng:NextInteger(4, 8)
		local f = make("Frame", {
			BackgroundColor3 = colors[rng:NextInteger(1, #colors)],
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(w, win and math.floor(w * 0.6) or w),
			Position = UDim2.fromScale(0, -0.1),
		}, pieceGui)
		table.insert(pieces, {
			frame = f,
			x = rng:NextNumber(0, 1),
			start = rng:NextNumber(0, win and 3 or 4),
			fall = win and rng:NextNumber(0.22, 0.42) or rng:NextNumber(0.1, 0.18), -- 1초에 화면의 몇 배를 내려오는지
			sway = rng:NextNumber(0.01, 0.035),
			phase = rng:NextNumber(0, 6),
			spin = win and rng:NextNumber(-220, 220) or rng:NextNumber(-40, 40),
		})
	end
	return pieces
end

local function play(ending)
	finish()
	local win = Config.ENDINGS[ending].win
	local golden = ending == "golden"
	local notes = table.clone(win and WIN or LOSE)
	if golden then
		for _, n in ipairs(GOLDEN) do table.insert(notes, n) end
	end
	local pieces = {}
	if not player:GetAttribute("NoFlash") then
		local colors = golden and GOLD or win and CONFETTI or ending == "destroyed" and EMBER or ASH
		pieces = scatter(colors, win)
		tint.BackgroundColor3 = win and Color3.fromRGB(255, 214, 120) or Color3.fromRGB(12, 12, 18)
		tint.BackgroundTransparency = 1
		tintGui.Enabled = true
		pieceGui.Enabled = true
		grey.Saturation = 0
		grey.Enabled = not win
	end

	player:SetAttribute("EndingOn", true)
	local time, nextNote = 0, 1
	running = RunService.Heartbeat:Connect(function(dt)
		time = time + dt
		if time >= SECONDS then
			finish()
			return
		end
		while notes[nextNote] and time >= notes[nextNote][1] do
			local n = notes[nextNote]
			local voice = voices[(nextNote - 1) % #voices + 1]
			voice.PlaybackSpeed = 2 ^ (n[2] / 12)
			voice.Volume = n[3] * 0.6
			voice:Play()
			nextNote = nextNote + 1
		end
		-- 처음 1.5초에 천천히 나타나고 마지막 2초에 사라진다
		local level = math.clamp(math.min(time / 1.5, (SECONDS - time) / 2), 0, 1)
		tint.BackgroundTransparency = 1 - (win and 0.22 or 0.45) * level
		grey.Saturation = -0.85 * level
		for _, p in ipairs(pieces) do
			local t = time - p.start
			if t > 0 then
				p.frame.Position = UDim2.fromScale(p.x + math.sin(t * 2 + p.phase) * p.sway, -0.05 + t * p.fall)
				p.frame.Rotation = p.spin * t
			end
		end
	end)
end

local shown = nil -- 이미 보여 준 결말. 같은 상태가 여러 번 와도 한 번만 나온다
StateRemote.OnClientEvent:Connect(function(state)
	local ending = state and not state.spectator and state.alive == false and state.ending or nil
	if ending == shown then return end
	shown = ending
	if ending then play(ending) else finish() end
end)
