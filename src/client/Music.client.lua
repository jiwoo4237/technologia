-- 배경음: 클래식 메들리. 곡마다 앞부분을 들려주고 겹치듯 다음 곡으로 넘어간다
-- 사이렌이나 결말 가락이 나오면 작아진다. 크기는 배경음 묶음(Volume)을 따른다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Volume = require(script.Parent:WaitForChild("Volume"))
local FADE = Config.MUSIC_FADE

local index = Random.new():NextInteger(1, #Config.MUSIC) -- 첫 곡은 들어올 때마다 다르다
local current = nil -- { sound, volume, level, time, waited }
local leaving = {}  -- 작아지며 사라지는 곡
local loud = 0      -- 전체 크기. 사이렌과 결말에 맞춰 부드럽게 바뀐다
local failed = 0    -- 잇달아 불러오지 못한 곡 수

local function start()
	local track = Config.MUSIC[index]
	index = index % #Config.MUSIC + 1
	local s = Instance.new("Sound")
	s.Name = "Music"
	s.SoundId = "rbxassetid://" .. track.id
	s.Volume = 0
	s.SoundGroup = Volume.music
	s.Parent = SoundService
	s:Play()
	current = { sound = s, volume = Config.MUSIC_VOLUME * track.volume, level = 0, time = 0, waited = 0 }
end

local function step(dt)
	local target = (player:GetAttribute("SirenOn") or player:GetAttribute("EndingOn")) and 0.2 or 1
	loud = loud + math.clamp(target - loud, -dt * 1.5, dt * 0.5)

	if not current then
		if failed >= #Config.MUSIC then return end -- 모든 곡을 못 불러오면 그만둔다
		start()
	end
	local c = current
	if not c.sound.IsLoaded then
		-- 불러오지 못하는 곡은 건너뛴다
		c.waited = c.waited + dt
		if c.waited > 10 then
			c.sound:Destroy()
			current = nil
			failed = failed + 1
		end
	else
		failed = 0
		c.time = c.time + dt
		c.level = math.min(1, c.level + dt / FADE)
		c.sound.Volume = c.volume * c.level * loud
		if c.time >= math.min(Config.MUSIC_SECONDS, c.sound.TimeLength - FADE) then
			table.insert(leaving, c)
			current = nil
		end
	end
	for i = #leaving, 1, -1 do
		local old = leaving[i]
		old.level = old.level - dt / FADE
		if old.level <= 0 then
			old.sound:Destroy()
			table.remove(leaving, i)
		else
			old.sound.Volume = old.volume * old.level * loud
		end
	end
end

RunService.Heartbeat:Connect(step)
