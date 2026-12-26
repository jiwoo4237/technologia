-- 효과음: 버튼 소리와 기술 분야마다 다른 연구 소리. 음원 번호는 Config.SOUNDS
-- 긴 음원은 앞부분만 쓰고 부드럽게 줄인다. 게임 방법 창에서 효과음(NoSiren)을 끄면 나지 않는다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local player = Players.LocalPlayer

local Sfx = {}
local sounds = {} -- 미리 만들어 두어야 누르자마자 소리가 난다
local turn = {}   -- 같은 소리를 다시 틀면 앞의 줄이기를 멈춘다

for name, info in pairs(Config.SOUNDS) do
	local s = Instance.new("Sound")
	s.Name = "Sfx_" .. name
	s.SoundId = "rbxassetid://" .. info.id
	s.Volume = info.volume
	s.Parent = SoundService
	sounds[name] = s
end

function Sfx.play(name)
	if player:GetAttribute("NoSiren") then return end
	local info, s = Config.SOUNDS[name], sounds[name]
	if not s then return end
	local id = (turn[name] or 0) + 1
	turn[name] = id
	s.Volume = info.volume
	s.TimePosition = 0
	s:Play()
	if info.seconds then
		task.delay(info.seconds, function()
			if turn[name] ~= id then return end
			TweenService:Create(s, TweenInfo.new(0.5), { Volume = 0 }):Play()
			task.delay(0.55, function()
				if turn[name] == id then s:Stop() end
			end)
		end)
	end
end

return Sfx
