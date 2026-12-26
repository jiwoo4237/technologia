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

-- 늘 같은 값을 주는 주사위 (0에 가까우면 성공, 1에 가까우면 실패)
local function fixedRng(x)
	return {
		NextNumber = function(_) return x end,
		NextInteger = function(_, a, b) return a + math.floor(x * (b - a + 1)) end,
	}
end

local function fresh(seed)
	local p = GameLogic.newPlayer(100, "t", Config.PLANETS[1], newRng(seed or 1))
	p.day, p.ap = 1, 10
	return p
end

do -- 데이터가 서로 맞는지
	check(#Config.AUGMENT_ORDER == 15, "증강 카드 15장")
	for _, id in ipairs(Config.AUGMENT_ORDER) do check(Config.AUGMENTS[id] and #Config.AUGMENTS[id].stats >= 1, "카드 데이터: " .. id) end
	check(#Config.TECH_ORDER == 24, "기술 24개")
	local techs = 0
	for id, t in pairs(Config.TECHS) do
		techs = techs + 1
		check(Config.ERA_NAMES[t.era], "기술 시대: " .. id)
		if t.era >= 2 then check(t.cost.wood or t.cost.stone, "높은 단계도 나무나 돌이 든다: " .. id) end
		local kinds = 0
		for _ in pairs(t.cost) do kinds = kinds + 1 end
		check(kinds <= 4, "비용은 한 줄에 들어가게 네 가지까지: " .. id)
	end
	check(techs == #Config.TECH_ORDER, "순서에 빠진 기술이 없다")
	local known = {}
	for _, id in ipairs(Config.TECH_ORDER) do
		for _, req in ipairs(Config.TECHS[id].requires) do check(known[req], "선행 기술이 앞에 온다: " .. id) end
		known[id] = true
	end
	-- 연구 장소: 서로 겹치지 않고, 이어지는 기술끼리는 멀리 떨어져 있어야 움직이게 된다
	for i, a in ipairs(Config.TECH_ORDER) do
		local ax, az = GameLogic.techSpot(a)
		for j = i + 1, #Config.TECH_ORDER do
			local bx, bz = GameLogic.techSpot(Config.TECH_ORDER[j])
			local gap = math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
			check(gap > 12, "연구 장소가 겹치지 않는다: " .. a .. " " .. Config.TECH_ORDER[j])
			if j == i + 1 then check(gap > Config.RESEARCH_RANGE * 2, "다음 연구는 다른 곳에서: " .. a) end
		end
	end
	check(GameLogic.techSpot("nothing") == nil, "없는 기술은 자리도 없다")
	check(Config.SIREN_PULSES_PER_SECOND <= 1, "붉은 화면은 1초에 한 번 이하로 깜빡인다")
	for _, id in ipairs(Config.ENDING_ORDER) do check(Config.ENDINGS[id] and Config.BADGES[id], "결말 데이터: " .. id) end
	for _, d in ipairs(Config.RANDOM_DISASTERS) do check(Config.TECHS[Config.DISASTERS[d.kind].counter], "대비 기술: " .. d.kind) end
	for _, id in ipairs(Config.EVENT_ORDER) do
		local e = Config.EVENTS[id]
		local last = e.choices[#e.choices]
		check(not last.cost and not last.ap and not last.chance, "사건 마지막 선택지는 공짜: " .. id)
		for i, c in ipairs(e.choices) do
			-- 모든 선택지를 성공·실패 두 가지로 실행해 본다
			for _, x in ipairs({ 0, 0.99 }) do
				local p = fresh()
				p.event, p.ap = id, 10
				for _, r in ipairs(Config.RESOURCES) do p.res[r] = 100 end
				local ok = GameLogic.chooseEvent(p, i, fixedRng(x))
				check(ok and p.event == nil and p.pop >= 1, "사건 선택: " .. id .. " " .. i)
				check((c.chance ~= nil) == (c.fail ~= nil), "확률 선택지에는 fail: " .. id .. " " .. i)
			end
		end
	end
end

do -- 사건
	local p = fresh()
	p.event, p.res.food = "wanderers", 5
	check(not GameLogic.chooseEvent(p, 1, fixedRng(0)), "식량이 모자라면 못 고른다")
	check(not GameLogic.chooseEvent(p, 9, fixedRng(0)), "없는 선택지")
	p.res.food = 30
	check(GameLogic.chooseEvent(p, 1, fixedRng(0)) and p.pop == 8 and p.res.food == 20, "떠돌이 부족: 인구 +3, 식량 -10")
	p.event = "wanderers"
	GameLogic.endDay(p, 1, fixedRng(0.99))
	check(p.event == nil, "안 고른 사건은 밤에 정해진다")
	local q = fresh()
	q.day, q.event = 15, "signal"
	GameLogic.chooseEvent(q, 1, fixedRng(0.99))
	check(q.disasters[#q.disasters].kind == "alien" and q.disasters[#q.disasters].day == 18, "신호 실패: 3일 뒤 외계인")
end

do -- 탐험
	local p = fresh()
	local id = p.sites[1].id
	check(not GameLogic.explore(p, id, fixedRng(0)), "발견 전에는 탐험 불가")
	GameLogic.startDay(p, Config.SITE_DAYS[1], newRng(1))
	p.ap = 10
	check(p.sites[1].found and not p.sites[2].found, "정해진 날에 탐험지 발견")
	check(GameLogic.explore(p, id, fixedRng(0)) and p.ap == 8, "탐험은 AP 2")
	check(not GameLogic.explore(p, id, fixedRng(0)), "같은 곳은 한 번만")
	local seen = {}
	for _, s in ipairs(p.sites) do seen[s.id] = true end
	for _, sid in ipairs(Config.SITE_ORDER) do check(seen[sid], "모든 탐험지가 나온다: " .. sid) end
end

do -- 하늘탑과 황금 문명
	local p = fresh()
	for _, r in ipairs(Config.RESOURCES) do p.res[r] = 999 end
	check(not GameLogic.buildWonder(p), "석조 건축 없이 하늘탑 불가")
	p.techs.masonry = true
	local cap = GameLogic.popCap(p)
	for i = 1, 4 do check(GameLogic.buildWonder(p) and p.wonder == i, "하늘탑 " .. i .. "단계") end
	check(not GameLogic.buildWonder(p), "완성 뒤에는 더 못 짓는다")
	check(GameLogic.popCap(p) == cap + 5 and GameLogic.maxAP(p) == 6, "하늘탑 보너스")
	p.disasters = {}
	GameLogic.endDay(p, Config.TOTAL_DAYS, newRng(1))
	check(p.ending == "golden", "하늘탑 완성 + 30일 = 황금 문명")
end

do -- 새 재난
	local function hit(kind, tech)
		local p = fresh()
		p.pop, p.res.food, p.res.stone = 10, 110, 100
		p.disasters = { { kind = kind, day = 1 } }
		if tech then p.techs[tech] = true end
		GameLogic.endDay(p, 1, newRng(1))
		check(p.struck[1] == kind, "연출용 재난 기록: " .. kind)
		return p
	end
	check(hit("earthquake").res.stone == 70, "지진: 자원 -30%")
	check(hit("earthquake", "masonry").res.stone == 92, "석조 건축이면 지진 피해 1/4")
	check(hit("alien").pop == 8, "외계인: 인구 -20%")
	check(hit("alien", "rocket").pop == 9 or hit("alien", "rocket").pop == 10, "로켓이면 외계인 피해 1/4")
end

do -- 새 카드
	local p = fresh()
	local cap = GameLogic.popCap(p)
	p.augments.forest, p.augments.shelter, p.augments.artisan, p.augments.explorer = true, true, true, true
	check(GameLogic.gatherAmount(p, "wood") == 6 and GameLogic.gatherAmount(p, "food") == 6, "숲의 은총: 나무만 +2")
	check(GameLogic.popCap(p) == cap + 10, "지하 도시")
	check(GameLogic.workerYield(p, "metal") == 2, "장인 정신")
	check(GameLogic.exploreAP(p) == 1, "탐험가의 피")
	p.augmentOffer = { "stardust" }
	GameLogic.pickAugment(p, "stardust")
	check(p.res.metal == 5 and p.res.wood == 25, "별똥별 조각")
end

do -- 보급 로켓
	local a, b = fresh(1), fresh(2)
	a.res.food = 30
	check(not GameLogic.gift(a, b, "food"), "무선통신 없이 보급 불가")
	a.techs.radio = true
	check(not GameLogic.gift(a, a, "food"), "자기에게 보급 불가")
	local before = b.res.food
	check(GameLogic.gift(a, b, "food") and b.res.food == before + 10 and a.res.food == 20, "보급 10")
	check(not GameLogic.gift(a, b, "food"), "보급은 하루 한 번")
end

do -- 조사
	check(GameLogic.josa("지진", "이", "가") == "지진이" and GameLogic.josa("언어", "을", "를") == "언어를" and GameLogic.josa("식량 10", "을", "를") == "식량 10을", "받침에 맞는 조사")
end

do -- 날이 갈수록 세지는 재난, 방어막, 사람이 많을 때의 불만
	check(GameLogic.severity(Config.SEVERITY_FROM) == 1 and GameLogic.severity(30) > 1.5, "재난은 날마다 세진다")
	local function plague(shield)
		local p = fresh()
		p.pop, p.res.food, p.day = 40, 200, 30
		p.techs.shield = shield
		table.insert(p.disasters, { kind = "plague", day = 29, warned = true })
		p.day = 29
		GameLogic.endDay(p, 29, newRng(3))
		return p.pop
	end
	check(plague(true) > plague(nil), "행성 방어막은 재난 피해를 줄인다")
	local p = fresh()
	p.pop = 10
	local small = GameLogic.nightlyUnrest(p)
	p.pop = 30
	check(GameLogic.nightlyUnrest(p) == small + 5, "사람이 많으면 불만이 오른다")
	p.techs.station = true
	check(GameLogic.popCap(p) == Config.BASE_POP_CAP + Config.STATION_POP_CAP, "우주 정거장은 인구 상한을 늘린다")
	p.augments.wall = true
	check(GameLogic.snapshot(p).spentAugments.wall == true, "쓴 방벽은 사용함으로 보인다")
end

do -- 점수
	local p = fresh()
	local low = GameLogic.score(p)
	p.techs.fire = true
	check(GameLogic.score(p) == low + Config.SCORE.tech, "기술 하나에 점수")
end

-- 재난 대비 퀘스트
do
	local p = fresh(3)
	p.techs.radar, p.techs.rocket = nil, nil
	local tasks = GameLogic.disasterTasks(p, "asteroid")
	check(#tasks == 2 and not tasks[1].done and not tasks[2].done, "소행성 할 일은 레이더와 미사일 둘")
	check(tasks[1].first ~= nil and tasks[1].first ~= tasks[1].name, "먼저 할 연구를 알려 준다")
	p.techs.radar = true
	tasks = GameLogic.disasterTasks(p, "asteroid")
	check(tasks[1].done and tasks[1].first == nil and not tasks[2].done, "하나만 하면 하나만 체크된다")
	p.techs.rocket = true
	p.disasters = { { kind = "asteroid", day = p.day + 1 } }
	check(GameLogic.visibleWarnings(p)[1].prepared, "둘 다 하면 대비 완료")
	for kind, info in pairs(Config.DISASTERS) do
		check(#GameLogic.disasterTasks(p, kind) >= 1 and info.alert, "재난마다 할 일과 설명이 있다: " .. kind)
	end
end

-- 소리
for _, id in ipairs(Config.TECH_ORDER) do
	check(Config.SOUNDS[Config.TECHS[id].sound] ~= nil, "기술마다 연구 소리가 있다: " .. id)
end

print(("단위 테스트: %d 통과, %d 실패"):format(passed, failed))

---------------------------------------------------------------------
-- 밸런스 시뮬레이션: 단순한 봇이 30일을 버티는지
---------------------------------------------------------------------
local PRIORITY = {
	"fire", "farming", "stone_tools", "language", "bronze", "irrigation", "writing",
	"masonry", "steel", "medicine", "steam", "electricity", "radio", "radar", "rocket",
	"computer", "machinery", "fertilizer", "robotics", "fusion", "satellite", "genetics", "shield", "station",
}

-- slow: 하루 AP 2를 허비하고, 사건을 안 고르고, 탐험·하늘탑을 모르는 초보
local function botPlay(p, day, rng, slow, noWonder)
	if p.augmentOffer then GameLogic.pickAugment(p, p.augmentOffer[1]) end
	if slow then
		p.ap = math.max(0, p.ap - 2)
	else
		if p.event then
			for i = 1, #Config.EVENTS[p.event].choices do
				if GameLogic.canChooseEvent(p, i) then GameLogic.chooseEvent(p, i, rng) break end
			end
		end
		for _, s in ipairs(p.sites) do
			if s.found and not s.explored then GameLogic.explore(p, s.id, rng) end
		end
	end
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
	-- 소행성을 막을 수 있게 되면 하늘탑이 먼저
	local stage = p.techs.radar and p.techs.rocket and not slow and not noWonder and Config.WONDER.stages[p.wonder + 1]
	if stage then
		target, needs = nil, {}
		GameLogic.buildWonder(p)
		for r, amount in pairs(stage.cost) do
			if p.res[r] < amount then table.insert(needs, r) end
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

local function simulate(title, slow, noWonder)
	local results, techDays = {}, {}
	local early, techCount, most, deaths = 0, 0, 0, {}
	for seed = 1, 200 do
		local rng = newRng(seed * 7919)
		local planet = Config.PLANETS[(seed % #Config.PLANETS) + 1]
		local p = GameLogic.newPlayer(seed, "bot", planet, rng)
		local doneDay
		for day = 1, Config.TOTAL_DAYS do
			GameLogic.startDay(p, day, rng)
			botPlay(p, day, rng, slow, noWonder)
			GameLogic.endDay(p, day, rng)
			if not doneDay and p.techs.radar and p.techs.rocket then doneDay = day end
			if not p.alive then break end
		end
		if not Config.ENDINGS[p.ending].win then
			table.insert(deaths, p.day)
			if p.day <= 10 then early = early + 1 end
		end
		local n = 0
		for _ in pairs(p.techs) do n = n + 1 end
		techCount, most = techCount + n, math.max(most, n)
		local key = planet.name .. " / " .. (p.ending or "?")
		results[key] = (results[key] or 0) + 1
		table.insert(techDays, doneDay or 99)
	end
	table.sort(techDays)
	local keys = {}
	for k in pairs(results) do table.insert(keys, k) end
	table.sort(keys)
	print("\n" .. title .. " 200판 결과 (행성 / 결말):")
	for _, k in ipairs(keys) do print(("  %-28s %d"):format(k, results[k])) end
	print(("레이더+미사일 완성일: 하위 25%% Day %d, 중앙값 Day %d, 상위 25%% Day %d (99 = 30일 안에 못 함)"):format(techDays[50], techDays[100], techDays[150]))
	print(("패배 %d판 (Day 10 안에 %d판), 끝났을 때 배운 기술 평균 %.1f개, 최대 %d개 / %d개"):format(#deaths, early, techCount / 200, most, #Config.TECH_ORDER))
end

simulate("능숙한 봇", false)
simulate("연구만 하는 능숙한 봇", false, true)
simulate("서툰 봇", true)

if failed > 0 then os.exit(1) end
