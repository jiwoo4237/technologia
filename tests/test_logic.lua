-- GameLogic 테스트와 밸런스 시뮬레이션
-- 실행: lua tests/test_logic.lua  (프로젝트 루트에서, Lua 5.1 이상)

local Config = dofile("src/shared/Config.lua")
local GameLogic = dofile("src/shared/GameLogic.lua")
GameLogic.init(Config)

-- Roblox Random 흉내
local function newRng(seed)
	local state = seed
	local function nextRaw()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextNumber = function(_) return nextRaw() end,
		NextInteger = function(_, a, b) return a + math.floor(nextRaw() * (b - a + 1)) end,
	}
end

local passed, failed = 0, 0
local function check(cond, label)
	if cond then
		passed = passed + 1
	else
		failed = failed + 1
		print("FAIL: " .. label)
	end
end

---------------------------------------------------------------------
-- 단위 테스트
---------------------------------------------------------------------
do
	local rng = newRng(1)
	local p = GameLogic.newPlayer(1, "tester", Config.PLANETS[1], rng)
	check(p.res.food == 30, "아르케아 시작 식량 30")
	check(p.pop == 5, "시작 인구 5")

	GameLogic.startDay(p, 1, rng)
	check(p.ap == 5, "AP 5로 시작")
	check(p.augmentOffer ~= nil and #p.augmentOffer == 3, "Day 1에 증강 3장")

	local ok = GameLogic.gather(p, "food")
	check(ok and p.res.food == 36 and p.ap == 4, "식량 채집 +6 (기본 4 + 행성 2)")

	ok = GameLogic.gather(p, "metal")
	check(not ok, "청동기 없이 금속 채집 불가")

	ok = GameLogic.research(p, "writing")
	check(not ok, "언어 없이 문자 연구 불가")

	ok = GameLogic.research(p, "fire")
	check(ok and p.techs.fire and p.res.wood == 2 and p.ap == 2, "불 연구: 나무 8, AP 2 소모")

	ok = GameLogic.assign(p, "food", 1)
	check(ok and p.jobs.food == 1, "식량 일꾼 배치")
	for _ = 1, 10 do GameLogic.assign(p, "wood", 1) end
	check(GameLogic.assignedWorkers(p) == 5, "인구보다 많이 배치 불가")

	local offer = p.augmentOffer
	ok = GameLogic.rerollAugment(p, rng)
	check(ok and p.rerollsLeft == 0, "리롤 1회")
	ok = GameLogic.rerollAugment(p, rng)
	check(not ok, "리롤 2회 불가")
	ok = GameLogic.pickAugment(p, p.augmentOffer[1])
	check(ok and p.augmentOffer == nil, "증강 선택")

	local before = p.res.food
	GameLogic.endDay(p, 1, rng)
	-- 식량 일꾼 1명 × (2 + 불 1) = 3, 5명 소비
	check(p.res.food >= before + 3 - 5 - 1, "밤 정산 식량 계산")
	check(p.alive, "Day 1 생존")
	assert(offer)
end

do -- 굶주림과 멸종
	local rng = newRng(2)
	local p = GameLogic.newPlayer(2, "hungry", Config.PLANETS[1], rng)
	p.res.food = 0
	p.pop = 1
	GameLogic.startDay(p, 2, rng)
	GameLogic.endDay(p, 2, rng)
	check(not p.alive and p.ending == "extinction", "굶어서 멸종")
end

do -- 불만 폭발
	local rng = newRng(3)
	local p = GameLogic.newPlayer(3, "angry", Config.PLANETS[1], rng)
	p.unrest = 95
	p.res.food = 0
	p.pop = 20
	GameLogic.startDay(p, 2, rng)
	GameLogic.endDay(p, 2, rng)
	check(not p.alive and p.ending == "extinction", "불만 100으로 내전 멸종")
end

do -- 소행성
	local rng = newRng(4)
	local p = GameLogic.newPlayer(4, "boom", Config.PLANETS[1], rng)
	local day = p.disasters[1].day
	p.res.food = 999
	GameLogic.startDay(p, day, rng)
	GameLogic.endDay(p, day, rng)
	check(not p.alive and p.ending == "destroyed", "대비 없으면 행성 소멸")

	local q = GameLogic.newPlayer(5, "safe", Config.PLANETS[1], newRng(4))
	q.techs.radar = true
	q.techs.rocket = true
	q.res.food = 999
	GameLogic.startDay(q, day, rng)
	GameLogic.endDay(q, day, rng)
	check(q.alive, "레이더+미사일이면 소행성 요격")
end

do -- 공격
	local rng = newRng(5)
	local a = GameLogic.newPlayer(6, "a", Config.PLANETS[1], rng)
	local b = GameLogic.newPlayer(7, "b", Config.PLANETS[2], rng)
	GameLogic.startDay(a, 10, rng)
	check(not GameLogic.attack(a, b), "레이더 없이 공격 불가")
	a.techs.radar = true
	a.techs.rocket = true
	a.res.metal = 50
	a.res.energy = 50
	b.pop = 10
	local ok = GameLogic.attack(a, b)
	check(ok and b.pop == 6 and a.ap == 1, "미사일 공격: 인구 -4, AP 4 소모")
end

do -- 30일 생존
	local rng = newRng(6)
	local p = GameLogic.newPlayer(8, "survivor", Config.PLANETS[1], rng)
	p.disasters = {}
	p.res.food = 9999
	for day = 1, Config.TOTAL_DAYS do
		GameLogic.startDay(p, day, rng)
		p.disasters = {}
		GameLogic.endDay(p, day, rng)
	end
	check(p.ending == "survival", "30일 버티면 생존 승리")
end

print(("단위 테스트: %d 통과, %d 실패"):format(passed, failed))

---------------------------------------------------------------------
-- 밸런스 시뮬레이션: 단순한 봇이 30일을 버티는지
---------------------------------------------------------------------
local PRIORITY = {
	"fire", "farming", "stone_tools", "language", "bronze", "irrigation", "writing",
	"masonry", "steel", "medicine", "steam", "electricity", "radio", "radar", "rocket",
}

local function botPlay(p, day, rng)
	if p.augmentOffer then GameLogic.pickAugment(p, p.augmentOffer[1]) end
	-- 다음 연구 목표
	local target
	for _, id in ipairs(PRIORITY) do
		if GameLogic.techStatus(p, id) == "available" then target = id break end
	end
	-- 일꾼 재배치: 식량 넉넉히, 나머지는 목표 기술 자원
	for _, r in ipairs(Config.RESOURCES) do p.jobs[r] = 0 end
	local foodWorkers = math.min(p.pop, math.ceil(p.pop / GameLogic.workerYield(p, "food")) + 1)
	p.jobs.food = foodWorkers
	local idle = p.pop - foodWorkers
	local needs = {}
	if target then
		for r, amount in pairs(GameLogic.researchCost(p, target)) do
			if GameLogic.isResourceUnlocked(p, r) and p.res[r] < amount then table.insert(needs, r) end
		end
	end
	if #needs == 0 then needs = { "wood", "stone" } end
	local i = 1
	while idle > 0 do
		local r = needs[(i - 1) % #needs + 1]
		p.jobs[r] = p.jobs[r] + 1
		idle = idle - 1
		i = i + 1
	end
	-- 연구 시도, 남은 AP로 채집
	if target then GameLogic.research(p, target) end
	local guard = 0
	while p.ap > 0 and guard < 20 do
		guard = guard + 1
		if target and GameLogic.research(p, target) then
			target = nil
		else
			GameLogic.gather(p, needs[guard % #needs + 1])
		end
	end
end

local results = {}
local techDays = {}
for seed = 1, 200 do
	local rng = newRng(seed * 7919)
	local planet = Config.PLANETS[(seed % #Config.PLANETS) + 1]
	local p = GameLogic.newPlayer(seed, "bot", planet, rng)
	local doneDay
	for day = 1, Config.TOTAL_DAYS do
		GameLogic.startDay(p, day, rng)
		botPlay(p, day, rng)
		GameLogic.endDay(p, day, rng)
		if not doneDay and p.techs.radar and p.techs.rocket then doneDay = day end
		if not p.alive then break end
	end
	local key = planet.name .. " / " .. (p.ending or "?")
	results[key] = (results[key] or 0) + 1
	table.insert(techDays, doneDay or 99)
end

table.sort(techDays)
local keys = {}
for k in pairs(results) do table.insert(keys, k) end
table.sort(keys)
print("\n봇 200판 결과 (행성 / 결말):")
for _, k in ipairs(keys) do print(("  %-28s %d"):format(k, results[k])) end
print(("레이더+미사일 완성일: 하위 25%% Day %d, 중앙값 Day %d, 상위 25%% Day %d (99 = 30일 안에 못 함)"):format(techDays[50], techDays[100], techDays[150]))

if failed > 0 then os.exit(1) end
