-- 결말 도감과 최고 점수 저장, 배지 지급
-- 저장소를 쓸 수 없는 곳(게시 전 Studio 등)에서는 접속해 있는 동안만 기억한다.

local DataStoreService = game:GetService("DataStoreService")
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local SaveStore = {}

local profiles = {} -- [userId] = { endings = { [결말] = 횟수 }, best = 점수, games = 판 수, saved = 저장 가능 여부 }
local pending = 0

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("technologia_profile_v1")
	end)
	if ok then store = result end
end

local function normalize(data)
	data = type(data) == "table" and data or {}
	return {
		endings = type(data.endings) == "table" and data.endings or {},
		best = tonumber(data.best) or 0,
		games = tonumber(data.games) or 0,
	}
end

local function addResult(data, endingId, score)
	data.endings[endingId] = (data.endings[endingId] or 0) + 1
	data.best = math.max(data.best, score)
	data.games = data.games + 1
	return data
end

function SaveStore.get(player)
	return profiles[player.UserId]
end

-- 서버에 들어왔을 때 부른다. 기다릴 수 있다.
function SaveStore.load(player)
	local ok, data = false, nil
	if store then
		ok, data = pcall(function()
			return store:GetAsync("u" .. player.UserId)
		end)
	end
	local profile = normalize(ok and data or nil)
	profile.saved = ok
	profiles[player.UserId] = profile
end

-- 결말 하나를 기록한다. 처음 본 결말이면 true를 바로 돌려주고, 저장은 뒤에서 한다.
function SaveStore.record(player, endingId, score)
	local userId = player.UserId
	local profile = profiles[userId]
	if not profile then
		profile = normalize(nil)
		profile.saved = false
		profiles[userId] = profile
	end
	local isNew = (profile.endings[endingId] or 0) == 0
	addResult(profile, endingId, score)

	pending = pending + 1
	task.spawn(function()
		if store then
			-- 저장된 값에 더하기 때문에, 불러오기에 실패했어도 예전 기록을 덮어쓰지 않는다
			local ok, err = pcall(function()
				store:UpdateAsync("u" .. userId, function(old)
					return addResult(normalize(old), endingId, score)
				end)
			end)
			profile.saved = ok
			if not ok then warn("도감 저장 실패: " .. tostring(err)) end
		end
		local badgeId = Config.BADGES[endingId] or 0
		if badgeId > 0 then
			local ok, err = pcall(function()
				BadgeService:AwardBadge(userId, badgeId)
			end)
			if not ok then warn("배지 지급 실패: " .. tostring(err)) end
		end
		pending = pending - 1
	end)
	return isNew
end

function SaveStore.forget(player)
	profiles[player.UserId] = nil
end

-- 서버가 닫힐 때 저장이 끝나기를 잠깐 기다린다
game:BindToClose(function()
	local waited = 0
	while pending > 0 and waited < 10 do
		waited = waited + task.wait(0.2)
	end
end)

return SaveStore
