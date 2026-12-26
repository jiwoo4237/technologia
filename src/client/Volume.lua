-- 소리 크기: 배경음과 효과음을 따로 조절한다. 모든 소리는 이 두 묶음(SoundGroup) 중 하나에 넣는다
-- 값은 0(끔)부터 1(최대). 처음 크기는 Config.DEFAULT_VOLUME

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Volume = {}

for _, name in ipairs({ "music", "effects" }) do
	local group = Instance.new("SoundGroup")
	group.Name = "Volume_" .. name
	group.Volume = Config.DEFAULT_VOLUME[name]
	group.Parent = SoundService
	Volume[name] = group
end

function Volume.set(name, value)
	-- 5% 단위로 맞춘다
	Volume[name].Volume = math.clamp(math.floor(value * 20 + 0.5) / 20, 0, 1)
end

return Volume
