-- 테크놀로지아 핵심 규칙
-- Roblox API를 쓰지 않는 순수 Lua 모듈이라 Studio 밖에서도 테스트할 수 있다.
-- rng는 Roblox Random 객체(NextNumber, NextInteger)를 받는다.

local GameLogic = {}
GameLogic.__index = GameLogic

local Config

function GameLogic.init(config)
	Config = config
end

---------------------------------------------------------------------
-- 작은 도우미
---------------------------------------------------------------------
local function contains(list, value)
	for _, v in ipairs(list) do
		if v == value then
			return true
		end
	end
	return false
end

local function clamp(x, lo, hi)
	if x < lo then return lo end
	if x > hi then return hi end
	return x
end

local function round(x)
	return math.floor(x + 0.5)
end

local function pickRandom(list, rng)
	if #list == 0 then return nil end
	return list[rng:NextInteger(1, #list)]
end

-- 받침에 맞는 조사를 붙인다: josa("지진", "이", "가") → "지진이"
function GameLogic.josa(word, withFinal, withoutFinal)
	local a, b, c = string.byte(word, -3, -1)
	local final = false
	if a and a >= 234 and a <= 237 then -- 한글 글자(UTF-8 3바이트)
		local code = (a - 224) * 4096 + (b - 128) * 64 + (c - 128)
		final = (code - 44032) % 28 ~= 0
	elseif string.find(word, "[013678]$") then -- 영, 일, 삼, 육, 칠, 팔
		final = true
	end
	return word .. (final and withFinal or withoutFinal)
end
local josa = GameLogic.josa

local function say(msgs, text)
	table.insert(msgs, text)
end

---------------------------------------------------------------------
-- 플레이어 생성
---------------------------------------------------------------------
function GameLogic.newPlayer(userId, name, planet, rng)
	local p = {
		userId = userId,
		name = name,
		planetId = planet.id,
		planetName = planet.name,
		alive = true,
		ending = nil,
		endingReason = nil,
		day = 0,
		res = {},
		pop = Config.START_POPULATION,
		ap = 0,
		unrest = 0,
		jobs = {},
		techs = {},
		augments = {},
		augmentOffer = nil,
		rerollsLeft = 0,
		geniusReady = false,
		wallReady = false,
		droughtDaysLeft = 0,
		droughtPenalty = 0,
		disasters = {},
		broadcastDay = -1,
		giftDay = -1,
		event = nil,        -- 답을 기다리는 사건 id
		eventsSeen = {},
		sites = {},         -- { id, day, found, explored }
		wonder = 0,         -- 하늘탑 단계
		struck = {},        -- 어젯밤 일어난 재난 (화면 연출용)
	}
	for _, r in ipairs(Config.RESOURCES) do
		p.res[r] = (Config.START_RESOURCES[r] or 0) + ((planet.startBonus or {})[r] or 0)
		p.jobs[r] = 0
	end
	-- 행성마다 소행성이 한 번 반드시 온다
	table.insert(p.disasters, {
		kind = "asteroid",
		day = rng:NextInteger(Config.ASTEROID_DAY_MIN, Config.ASTEROID_DAY_MAX),
		warned = false,
	})
	-- 탐험지가 나타나는 순서는 판마다 다르다
	local pool = {}
	for _, id in ipairs(Config.SITE_ORDER) do table.insert(pool, id) end
	for _, day in ipairs(Config.SITE_DAYS) do
		if #pool == 0 then break end
		local id = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(p.sites, { id = id, day = day, found = false, explored = false })
	end
	return p
end

function GameLogic.getPlanet(planetId)
	for _, planet in ipairs(Config.PLANETS) do
		if planet.id == planetId then
			return planet
		end
	end
	return Config.PLANETS[1]
end

---------------------------------------------------------------------
-- 계산 값
---------------------------------------------------------------------
function GameLogic.popCap(p)
	local cap = Config.BASE_POP_CAP
	if p.techs.masonry then cap = cap + 15 end
	if p.techs.steel then cap = cap + 15 end
	if p.techs.station then cap = cap + Config.STATION_POP_CAP end
	if p.wonder >= 1 then cap = cap + Config.WONDER_POP_CAP end
	if p.augments.shelter then cap = cap + Config.SHELTER_POP_CAP end
	return cap
end

function GameLogic.maxAP(p)
	local ap = Config.BASE_AP
	if p.techs.electricity then ap = ap + 1 end
	if p.techs.computer then ap = ap + 1 end
	if p.augments.gambler then ap = ap + 3 end
	if p.wonder >= 3 then ap = ap + Config.WONDER_AP end
	return ap
end

function GameLogic.isResourceUnlocked(p, r)
	local need = Config.RESOURCE_REQUIRES[r]
	return need == nil or p.techs[need] == true
end

function GameLogic.gatherAmount(p, r)
	local planet = GameLogic.getPlanet(p.planetId)
	local amount = Config.GATHER_AMOUNT[r] + ((planet.gatherBonus or {})[r] or 0)
	if p.techs.stone_tools then amount = amount + 1 end
	if p.augments.forest and (r == "wood" or r == "stone") then amount = amount + Config.FOREST_GATHER end
	return math.max(1, amount)
end

function GameLogic.workerYield(p, r)
	local y = Config.WORKER_YIELD[r]
	if r == "food" then
		if p.techs.fire then y = y + 1 end
		if p.techs.farming then y = y + 1 end
		if p.techs.fertilizer then y = y + 1 end
	elseif r == "wood" or r == "stone" then
		if p.techs.machinery then y = y + 1 end
	elseif r == "metal" then
		if p.techs.steel then y = y + 1 end
	elseif r == "energy" then
		if p.techs.electricity then y = y + 2 end
		if p.techs.fusion then y = y + 3 end
	end
	if p.techs.robotics then y = y + 1 end
	if p.augments.division then y = y + 1 end
	if p.augments.artisan and (r == "metal" or r == "energy") then y = y + 1 end
	return y
end

-- 밤마다 바뀌는 불만 (배부름과 굶주림은 빼고). 사람이 많으면 오르고 기술과 카드로 내린다
function GameLogic.nightlyUnrest(p)
	local n = math.floor(math.max(0, p.pop - Config.CROWD_FROM) / Config.CROWD_PER)
	if p.techs.language then n = n - 2 end
	if p.techs.medicine then n = n - 3 end
	if p.wonder >= 2 then n = n + Config.WONDER_UNREST end
	if p.augments.peace then n = n + Config.PEACE_UNREST end
	if p.augments.mobilize then n = n + Config.MOBILIZE_UNREST end
	return n
end

function GameLogic.assignedWorkers(p)
	local n = 0
	for _, r in ipairs(Config.RESOURCES) do
		n = n + p.jobs[r]
	end
	return n
end

function GameLogic.researchAP(p)
	local ap = Config.AP_COST.research
	if p.augments.curiosity then ap = ap - 1 end
	return math.max(0, ap)
end

function GameLogic.researchCost(p, techId)
	local tech = Config.TECHS[techId]
	local planet = GameLogic.getPlanet(p.planetId)
	local discount = planet.researchDiscount or 0
	if p.techs.writing then discount = discount + 0.2 end
	local cost = {}
	for r, amount in pairs(tech.cost) do
		if p.geniusReady then
			cost[r] = 0
		else
			cost[r] = math.ceil(amount * (1 - discount))
		end
	end
	return cost
end

local function canAfford(p, cost)
	for r, amount in pairs(cost) do
		if (p.res[r] or 0) < amount then
			return false, Config.RESOURCE_NAMES[r] .. " 부족"
		end
	end
	return true
end

local function pay(p, cost)
	for r, amount in pairs(cost) do
		p.res[r] = p.res[r] - amount
	end
end

-- 사건·탐험·카드가 함께 쓰는 결과 적용. scale은 얻는 자원에만 곱한다
local function applyEffects(p, effects, msgs, scale)
	local parts = {}
	local function note(label, n)
		if n ~= 0 then table.insert(parts, label .. (n > 0 and " +" or " ") .. n) end
	end
	for _, r in ipairs(Config.RESOURCES) do
		local n = effects.res and effects.res[r] or 0
		if n > 0 then n = math.floor(n * (scale or 1)) end
		local before = p.res[r]
		p.res[r] = math.max(0, before + n)
		note(Config.RESOURCE_NAMES[r], p.res[r] - before)
	end
	if effects.pop then
		-- 상한을 넘겨 늘지 않고, 사건만으로 멸종하지도 않는다
		local before = p.pop
		if effects.pop > 0 then
			p.pop = math.max(before, math.min(GameLogic.popCap(p), before + effects.pop))
			if p.pop == before then say(msgs, "살 곳이 모자라 인구가 늘지 못했습니다") end
		else
			p.pop = math.max(math.min(before, 1), before + effects.pop)
			GameLogic.trimJobs(p)
		end
		note("인구", p.pop - before)
	end
	if effects.unrest then
		local before = p.unrest
		p.unrest = clamp(before + effects.unrest, 0, Config.MAX_UNREST)
		note("불만", p.unrest - before)
	end
	if effects.genius then
		p.geniusReady = true
		table.insert(parts, "다음 연구 무료")
	end
	if effects.disaster then
		local day = p.day + Config.EVENT_DISASTER_DELAY
		if day <= Config.TOTAL_DAYS then
			table.insert(p.disasters, { kind = effects.disaster, day = day, warned = true })
			say(msgs, "경고: " .. josa(Config.DISASTERS[effects.disaster].name, "이", "가") .. " " .. Config.EVENT_DISASTER_DELAY .. "일 뒤 (Day " .. day .. ")에 옵니다.")
		end
	end
	if #parts > 0 then say(msgs, table.concat(parts, ", ")) end
end

function GameLogic.techStatus(p, techId)
	if p.techs[techId] then return "done" end
	for _, req in ipairs(Config.TECHS[techId].requires) do
		if not p.techs[req] then
			return "locked"
		end
	end
	return "available"
end

---------------------------------------------------------------------
-- 증강 카드
---------------------------------------------------------------------
local function availableAugments(p, exclude)
	local list = {}
	for _, id in ipairs(Config.AUGMENT_ORDER) do
		if not p.augments[id] and not (exclude and contains(exclude, id)) then
			table.insert(list, id)
		end
	end
	return list
end

local function drawOffer(p, rng, exclude)
	local pool = availableAugments(p, exclude)
	if #pool < Config.AUGMENT_CHOICES then
		pool = availableAugments(p, nil)
	end
	local offer = {}
	while #offer < Config.AUGMENT_CHOICES and #pool > 0 do
		local i = rng:NextInteger(1, #pool)
		table.insert(offer, pool[i])
		table.remove(pool, i)
	end
	return offer
end

local function applyAugment(p, id, msgs)
	p.augments[id] = true
	p.augmentOffer = nil
	if id == "genius" then
		p.geniusReady = true
	elseif id == "wall" then
		p.wallReady = true
	end
	say(msgs, "증강 획득: " .. Config.AUGMENTS[id].name .. " (" .. Config.AUGMENTS[id].desc .. ")")
	if id == "stardust" then
		applyEffects(p, { res = Config.STARDUST }, msgs)
	end
end

---------------------------------------------------------------------
-- 재난 예약과 예고
---------------------------------------------------------------------
local function warnDays(p, kind)
	local d = Config.DISASTERS[kind].warnDays
	if p.augments.prophet then d = d + 2 end
	if p.techs.satellite then d = d + Config.SATELLITE_WARN end
	return d
end

local function hasPendingRandomDisaster(p)
	for _, d in ipairs(p.disasters) do
		if d.kind ~= "asteroid" and not d.done then
			return true
		end
	end
	return false
end

local function scheduleDisasters(p, day, rng)
	if day < Config.FIRST_DISASTER_DAY or hasPendingRandomDisaster(p) then
		return
	end
	local chance = Config.DISASTER_BASE_CHANCE + Config.DISASTER_DAILY_GROWTH * day
	if rng:NextNumber() < chance then
		local when = day + 3 + rng:NextInteger(0, 2)
		local kinds = {}
		for _, d in ipairs(Config.RANDOM_DISASTERS) do
			if when >= d.minDay then table.insert(kinds, d.kind) end
		end
		local kind = pickRandom(kinds, rng)
		if when <= Config.TOTAL_DAYS then
			table.insert(p.disasters, { kind = kind, day = when, warned = false })
		end
	end
end

-- techId를 배우려면 지금 무엇부터 연구해야 하는지
local function nextStep(p, techId)
	for _, req in ipairs(Config.TECHS[techId].requires) do
		if not p.techs[req] then return nextStep(p, req) end
	end
	return techId
end

-- 재난에 대비하는 할 일 목록: { name, done, first = 먼저 할 연구 }
function GameLogic.disasterTasks(p, kind)
	local list = {}
	for _, id in ipairs(kind == "asteroid" and { "radar", "rocket" } or { Config.DISASTERS[kind].counter }) do
		local done = p.techs[id] == true
		local first = not done and nextStep(p, id) or nil
		table.insert(list, { name = Config.TECHS[id].name, done = done, first = first and first ~= id and Config.TECHS[first].name or nil })
	end
	return list
end

function GameLogic.visibleWarnings(p)
	local list = {}
	for _, d in ipairs(p.disasters) do
		if not d.done and d.day - p.day <= warnDays(p, d.kind) then
			local info = Config.DISASTERS[d.kind]
			local tasks = GameLogic.disasterTasks(p, d.kind)
			local prepared, names = true, {}
			for _, t in ipairs(tasks) do
				prepared = prepared and t.done
				table.insert(names, t.name)
			end
			table.insert(list, {
				kind = d.kind,
				name = info.name,
				counter = table.concat(names, " + "),
				tasks = tasks,
				prepared = prepared,
				day = d.day,
				daysLeft = d.day - p.day,
			})
		end
	end
	table.sort(list, function(a, b) return a.day < b.day end)
	return list
end

---------------------------------------------------------------------
-- 선택 사건
---------------------------------------------------------------------
local function rollEvent(p, day, rng, msgs)
	if day < Config.EVENT_FIRST_DAY or (day - Config.EVENT_FIRST_DAY) % Config.EVENT_EVERY ~= 0 then return end
	local pool = {}
	for _, id in ipairs(Config.EVENT_ORDER) do
		if not p.eventsSeen[id] and day >= Config.EVENTS[id].minDay then table.insert(pool, id) end
	end
	local id = pickRandom(pool, rng)
	if not id then return end
	p.event = id
	p.eventsSeen[id] = true
	say(msgs, "사건: " .. Config.EVENTS[id].name .. ". 오늘 안에 답을 고르세요.")
end

-- 고를 수 있으면 true, 아니면 false와 이유
function GameLogic.canChooseEvent(p, index)
	if not p.alive then return false, "탈락한 문명입니다" end
	local choice = p.event and Config.EVENTS[p.event].choices[index]
	if not choice then return false, "고를 수 있는 답이 아닙니다" end
	if p.ap < (choice.ap or 0) then return false, "AP 부족" end
	return canAfford(p, choice.cost or {})
end

function GameLogic.chooseEvent(p, index, rng)
	local ok, why = GameLogic.canChooseEvent(p, index)
	if not ok then return false, why end
	local event = Config.EVENTS[p.event]
	local choice = event.choices[index]
	p.event = nil
	p.ap = p.ap - (choice.ap or 0)
	pay(p, choice.cost or {})
	local msgs = { event.name .. ": " .. choice.label }
	local effects = choice.effects
	if choice.chance and rng:NextNumber() >= choice.chance then
		effects = choice.fail
		say(msgs, "일이 잘 풀리지 않았습니다...")
	end
	applyEffects(p, effects, msgs)
	return true, msgs
end

---------------------------------------------------------------------
-- 탐험지와 불가사의
---------------------------------------------------------------------
local function findSite(p, id)
	for _, s in ipairs(p.sites) do
		if s.id == id then return s end
	end
	return nil
end

function GameLogic.exploreAP(p)
	return Config.AP_COST.explore - (p.augments.explorer and 1 or 0)
end

function GameLogic.explore(p, id, rng)
	if not p.alive then return false, "탈락한 문명입니다" end
	local site = findSite(p, id)
	if not site or not site.found then return false, "아직 발견하지 못한 곳입니다" end
	if site.explored then return false, "이미 탐험한 곳입니다" end
	local cost = GameLogic.exploreAP(p)
	if p.ap < cost then return false, "AP 부족" end
	p.ap = p.ap - cost
	site.explored = true
	local info = Config.SITES[id]
	local outcome = pickRandom(info.outcomes, rng)
	local msgs = { info.name .. " 탐험: " .. outcome.text }
	applyEffects(p, outcome.effects, msgs, p.augments.explorer and Config.EXPLORER_BONUS or 1)
	return true, msgs
end

function GameLogic.canBuildWonder(p)
	if not p.alive then return false, "탈락한 문명입니다" end
	local stage = Config.WONDER.stages[p.wonder + 1]
	if not stage then return false, "하늘탑이 이미 완성됐습니다" end
	if not p.techs[Config.WONDER.requires] then
		return false, Config.TECHS[Config.WONDER.requires].name .. " 연구가 필요합니다"
	end
	local ok, why = canAfford(p, stage.cost)
	if not ok then return false, why end
	if p.ap < Config.AP_COST.wonder then return false, "AP 부족" end
	return true
end

function GameLogic.buildWonder(p)
	local ok, why = GameLogic.canBuildWonder(p)
	if not ok then return false, why end
	local stage = Config.WONDER.stages[p.wonder + 1]
	pay(p, stage.cost)
	p.ap = p.ap - Config.AP_COST.wonder
	p.wonder = p.wonder + 1
	return true, { Config.WONDER.name .. " " .. stage.name .. " 완성 (" .. stage.desc .. ")" }
end

---------------------------------------------------------------------
-- 하루 시작
---------------------------------------------------------------------
function GameLogic.startDay(p, day, rng)
	local msgs = {}
	if not p.alive then return msgs end
	p.day = day
	p.ap = GameLogic.maxAP(p)

	if (day - 1) % Config.AUGMENT_EVERY == 0 and #availableAugments(p, nil) > 0 then
		p.augmentOffer = drawOffer(p, rng, nil)
		p.rerollsLeft = Config.AUGMENT_REROLLS
		say(msgs, "증강 카드를 고르세요. 오늘 안에 안 고르면 무작위로 정해집니다.")
	end

	rollEvent(p, day, rng, msgs)

	for _, site in ipairs(p.sites) do
		if not site.found and day >= site.day then
			site.found = true
			say(msgs, "탐험지 발견: " .. Config.SITES[site.id].name .. ". 왼쪽 탐험 창이나 행성에서 살펴보세요.")
		end
	end

	scheduleDisasters(p, day, rng)

	for _, d in ipairs(p.disasters) do
		if not d.done and not d.warned and d.day - day <= warnDays(p, d.kind) then
			d.warned = true
			local info = Config.DISASTERS[d.kind]
			local left = d.day - day
			local when = left == 0 and "오늘 밤" or (left .. "일 뒤 (Day " .. d.day .. ")")
			local stronger = ""
			if d.kind ~= "asteroid" and GameLogic.severity(d.day) > 1 then
				stronger = (" (%.1f배로 세짐)"):format(GameLogic.severity(d.day))
			end
			say(msgs, "경고: " .. josa(info.name, "이", "가") .. " " .. when .. "에 옵니다. " .. info.desc .. stronger)
		end
	end
	return msgs
end

---------------------------------------------------------------------
-- 플레이어 행동
-- 성공하면 true, 메시지 목록을 돌려준다. 실패하면 false, 이유를 돌려준다.
---------------------------------------------------------------------
local function spendAP(p, amount)
	if p.ap < amount then
		return false
	end
	p.ap = p.ap - amount
	return true
end

function GameLogic.gather(p, r)
	if not p.alive then return false, "탈락한 문명입니다" end
	if not Config.GATHER_AMOUNT[r] then return false, "알 수 없는 자원" end
	if not GameLogic.isResourceUnlocked(p, r) then
		return false, josa(Config.RESOURCE_NAMES[r], "은", "는") .. " " .. Config.TECHS[Config.RESOURCE_REQUIRES[r]].name .. " 연구가 필요합니다"
	end
	if not spendAP(p, Config.AP_COST.gather) then return false, "AP 부족" end
	local amount = GameLogic.gatherAmount(p, r)
	p.res[r] = p.res[r] + amount
	return true, { Config.RESOURCE_NAMES[r] .. " +" .. amount }
end

function GameLogic.assign(p, r, delta)
	if not p.alive then return false, "탈락한 문명입니다" end
	if not Config.WORKER_YIELD[r] then return false, "알 수 없는 직업" end
	if delta ~= 1 and delta ~= -1 then return false, "잘못된 값" end
	if delta == 1 then
		if not GameLogic.isResourceUnlocked(p, r) then return false, "아직 배치할 수 없는 직업" end
		if GameLogic.assignedWorkers(p) >= p.pop then return false, "쉬고 있는 원시인이 없습니다" end
	elseif p.jobs[r] <= 0 then
		return false, "배치된 일꾼이 없습니다"
	end
	p.jobs[r] = p.jobs[r] + delta
	return true, {}
end

-- 기술을 연구하고 건물이 서는 자리. 행성 표면 가운데에서 잰 x, z
function GameLogic.techSpot(techId)
	local n = #Config.TECH_ORDER
	for i, id in ipairs(Config.TECH_ORDER) do
		if id == techId then
			local angle = (i * Config.TECH_STRIDE % n) / n * math.pi * 2
			return math.cos(angle) * Config.TECH_RING, math.sin(angle) * Config.TECH_RING
		end
	end
	return nil
end

function GameLogic.research(p, techId)
	if not p.alive then return false, "탈락한 문명입니다" end
	local tech = Config.TECHS[techId]
	if not tech then return false, "알 수 없는 기술" end
	local status = GameLogic.techStatus(p, techId)
	if status == "done" then return false, "이미 연구했습니다" end
	if status == "locked" then return false, "선행 기술이 필요합니다" end
	local cost = GameLogic.researchCost(p, techId)
	local ok, why = canAfford(p, cost)
	if not ok then return false, why end
	if p.ap < GameLogic.researchAP(p) then return false, "AP 부족" end
	spendAP(p, GameLogic.researchAP(p))
	pay(p, cost)
	local msgs = {}
	if p.geniusReady then
		p.geniusReady = false
		say(msgs, "천재가 " .. josa(tech.name, "을", "를") .. " 공짜로 완성했습니다!")
	end
	p.techs[techId] = true
	say(msgs, "연구 완료: " .. tech.name .. " (" .. tech.desc .. ")")
	return true, msgs
end

function GameLogic.pickAugment(p, id)
	if not p.alive then return false, "탈락한 문명입니다" end
	if not p.augmentOffer or not contains(p.augmentOffer, id) then
		return false, "고를 수 있는 카드가 아닙니다"
	end
	local msgs = {}
	applyAugment(p, id, msgs)
	return true, msgs
end

function GameLogic.rerollAugment(p, rng)
	if not p.augmentOffer then return false, "고를 카드가 없습니다" end
	if p.rerollsLeft <= 0 then return false, "리롤을 이미 썼습니다" end
	p.rerollsLeft = p.rerollsLeft - 1
	p.augmentOffer = drawOffer(p, rng, p.augmentOffer)
	return true, { "카드를 다시 뽑았습니다" }
end

function GameLogic.canAttack(attacker, target)
	if not attacker.alive then return false, "탈락한 문명입니다" end
	if not target or not target.alive then return false, "공격할 수 없는 행성입니다" end
	if attacker == target then return false, "자기 행성은 공격할 수 없습니다" end
	if not attacker.techs.radar then return false, "레이더가 있어야 좌표를 알 수 있습니다" end
	if not attacker.techs.rocket then return false, "로켓·요격 미사일 연구가 필요합니다" end
	if attacker.ap < Config.AP_COST.attack then return false, "AP 부족" end
	return canAfford(attacker, Config.ATTACK_COST)
end

-- 공격자 메시지 목록, 피격자 메시지 목록을 돌려준다
function GameLogic.attack(attacker, target)
	local ok, why = GameLogic.canAttack(attacker, target)
	if not ok then return false, why end
	spendAP(attacker, Config.AP_COST.attack)
	pay(attacker, Config.ATTACK_COST)

	local factor = target.techs.rocket and Config.ATTACK_DEFENDED_FACTOR or 1
	local popLoss = math.max(1, round(target.pop * Config.ATTACK_POP_LOSS * factor))
	target.pop = math.max(0, target.pop - popLoss)
	for _, r in ipairs(Config.RESOURCES) do
		target.res[r] = math.floor(target.res[r] * (1 - Config.ATTACK_RES_LOSS * factor))
	end
	GameLogic.trimJobs(target)

	local attackerMsgs = { target.planetName .. "(" .. target.name .. ")에 미사일 명중! 인구 -" .. popLoss }
	local targetMsgs = { attacker.planetName .. "(" .. attacker.name .. ")의 미사일 공격! 인구 -" .. popLoss }
	if factor < 1 then
		table.insert(targetMsgs, "요격 미사일 덕분에 피해가 절반으로 줄었습니다")
	end
	GameLogic.checkCollapse(target, targetMsgs, "미사일 공격")
	return true, attackerMsgs, targetMsgs
end

-- 보급 로켓: 보낸 쪽 메시지, 받은 쪽 메시지를 돌려준다
function GameLogic.gift(p, target, r)
	if not p.alive then return false, "탈락한 문명입니다" end
	if not target or not target.alive or target == p then return false, "보급을 보낼 수 없는 행성입니다" end
	if not Config.GATHER_AMOUNT[r] then return false, "알 수 없는 자원" end
	if not p.techs.radio then return false, "무선통신 연구가 필요합니다" end
	if p.giftDay == p.day then return false, "보급 로켓은 하루에 한 번입니다" end
	local cost = { [r] = Config.GIFT_AMOUNT }
	local ok, why = canAfford(p, cost)
	if not ok then return false, why end
	if not spendAP(p, Config.AP_COST.gift) then return false, "AP 부족" end
	pay(p, cost)
	p.giftDay = p.day
	target.res[r] = target.res[r] + Config.GIFT_AMOUNT
	p.unrest = clamp(p.unrest + Config.GIFT_SENDER_UNREST, 0, Config.MAX_UNREST)
	local what = Config.RESOURCE_NAMES[r] .. " " .. Config.GIFT_AMOUNT
	return true,
		{ target.planetName .. "(" .. target.name .. ")에 " .. josa(what, "을", "를") .. " 보냈습니다" },
		{ p.planetName .. "(" .. p.name .. ")에서 보급 로켓이 왔습니다! " .. what }
end

---------------------------------------------------------------------
-- 탈락 판정
---------------------------------------------------------------------
function GameLogic.trimJobs(p)
	local over = GameLogic.assignedWorkers(p) - p.pop
	local i = #Config.RESOURCES
	while over > 0 and i >= 1 do
		local r = Config.RESOURCES[i]
		local take = math.min(over, p.jobs[r])
		p.jobs[r] = p.jobs[r] - take
		over = over - take
		i = i - 1
	end
end

function GameLogic.eliminate(p, endingId, reason, msgs)
	if not p.alive then return end
	p.alive = false
	p.ending = endingId
	p.endingReason = reason
	p.augmentOffer = nil
	p.event = nil
	local e = Config.ENDINGS[endingId]
	say(msgs, "결말: " .. e.name .. " - " .. (reason or e.desc))
end

function GameLogic.checkCollapse(p, msgs, cause)
	if not p.alive then return end
	if p.unrest >= Config.MAX_UNREST then
		p.pop = 0
		GameLogic.eliminate(p, "extinction", "불만이 폭발해 내전이 일어났고 지성체가 모두 사라졌다.", msgs)
	elseif p.pop <= 0 then
		p.pop = 0
		GameLogic.eliminate(p, "extinction", (cause or "재난") .. "으로 지성체가 모두 사라졌다.", msgs)
	end
end

---------------------------------------------------------------------
-- 재난 발생
---------------------------------------------------------------------
-- 오늘 재난이 처음보다 몇 배 센지
function GameLogic.severity(day)
	return 1 + math.max(0, day - Config.SEVERITY_FROM) * Config.SEVERITY_PER_DAY
end

local function damageFactor(p, counterTech, msgs)
	local f = GameLogic.severity(p.day)
	if counterTech and p.techs[counterTech] then
		f = f * Config.COUNTER_FACTOR
		say(msgs, Config.TECHS[counterTech].name .. " 덕분에 피해가 크게 줄었습니다")
	end
	if p.techs.shield then
		f = f * Config.SHIELD_FACTOR
		say(msgs, "행성 방어막이 피해를 절반으로 막았습니다")
	end
	if p.wallReady then
		p.wallReady = false
		f = f * Config.WALL_FACTOR
		say(msgs, "방벽이 피해를 절반으로 막았습니다")
	end
	return f
end

local function strike(p, d, msgs)
	d.done = true
	table.insert(p.struck, d.kind)
	local info = Config.DISASTERS[d.kind]
	if d.kind == "asteroid" then
		if p.techs.radar and p.techs.rocket then
			say(msgs, "레이더가 소행성을 포착했고 요격 미사일이 격추했습니다!")
		else
			say(msgs, "소행성이 충돌했습니다...")
			GameLogic.eliminate(p, "destroyed", nil, msgs)
		end
	elseif d.kind == "drought" then
		local f = damageFactor(p, info.counter, msgs)
		p.droughtDaysLeft = Config.DROUGHT_DAYS
		p.droughtPenalty = math.min(Config.LOSS_MAX, Config.DROUGHT_PENALTY * f)
		say(msgs, "가뭄이 시작됐습니다. " .. Config.DROUGHT_DAYS .. "일간 식량 생산 -" .. round(p.droughtPenalty * 100) .. "%")
	elseif d.kind == "plague" then
		local f = damageFactor(p, info.counter, msgs)
		local loss = round(p.pop * math.min(Config.LOSS_MAX, Config.PLAGUE_LOSS * f))
		p.pop = math.max(0, p.pop - loss)
		GameLogic.trimJobs(p)
		say(msgs, "역병이 돌았습니다. 인구 -" .. loss)
		GameLogic.checkCollapse(p, msgs, "역병")
	elseif d.kind == "earthquake" then
		local f = damageFactor(p, info.counter, msgs)
		if p.augments.shelter then f = f * Config.SHELTER_QUAKE_FACTOR end
		for _, r in ipairs(Config.RESOURCES) do
			p.res[r] = p.res[r] - round(p.res[r] * Config.QUAKE_RES_LOSS * f)
		end
		local unrest = round(Config.QUAKE_UNREST * f)
		p.unrest = clamp(p.unrest + unrest, 0, Config.MAX_UNREST)
		say(msgs, "땅이 갈라졌습니다. 자원 -" .. round(Config.QUAKE_RES_LOSS * f * 100) .. "%, 불만 +" .. unrest)
		GameLogic.checkCollapse(p, msgs, "지진")
	elseif d.kind == "alien" then
		local f = damageFactor(p, info.counter, msgs)
		local loss = round(p.pop * Config.ALIEN_POP_LOSS * f)
		p.pop = math.max(0, p.pop - loss)
		for _, r in ipairs(Config.RESOURCES) do
			p.res[r] = p.res[r] - round(p.res[r] * Config.ALIEN_RES_LOSS * f)
		end
		GameLogic.trimJobs(p)
		say(msgs, "외계인이 다녀갔습니다. 인구 -" .. loss .. ", 자원 -" .. round(Config.ALIEN_RES_LOSS * f * 100) .. "%")
		GameLogic.checkCollapse(p, msgs, "외계인 침공")
	end
end

---------------------------------------------------------------------
-- 밤 정산
---------------------------------------------------------------------
function GameLogic.endDay(p, day, rng)
	local msgs = {}
	p.struck = {}
	if not p.alive then return msgs end

	-- 답하지 않은 사건은 마지막 선택지로
	if p.event then
		local _, result = GameLogic.chooseEvent(p, #Config.EVENTS[p.event].choices, rng)
		for _, m in ipairs(result) do say(msgs, m) end
	end

	-- 고르지 않은 증강 카드는 무작위로
	if p.augmentOffer then
		applyAugment(p, pickRandom(p.augmentOffer, rng), msgs)
	end

	-- 1. 일꾼 생산 (자동화)
	local produced = {}
	for _, r in ipairs(Config.RESOURCES) do
		local workers = p.jobs[r]
		if workers > 0 and GameLogic.isResourceUnlocked(p, r) then
			local amount = workers * GameLogic.workerYield(p, r)
			if r == "food" then
				if p.augments.harvest then amount = amount * 1.3 end
				if p.droughtDaysLeft > 0 then amount = amount * (1 - p.droughtPenalty) end
			end
			if p.augments.mobilize then amount = amount * Config.MOBILIZE_YIELD end
			amount = math.floor(amount)
			p.res[r] = p.res[r] + amount
			if amount > 0 then
				table.insert(produced, Config.RESOURCE_NAMES[r] .. " +" .. amount)
			end
		end
	end
	if #produced > 0 then
		say(msgs, "일꾼 생산: " .. table.concat(produced, ", "))
	end
	if p.droughtDaysLeft > 0 then
		p.droughtDaysLeft = p.droughtDaysLeft - 1
	end

	-- 2. 식량 소비와 인구 변화
	local need = p.pop * Config.FOOD_PER_PERSON
	if p.res.food >= need then
		p.res.food = p.res.food - need
		p.unrest = p.unrest + Config.FED_UNREST
		local cap = GameLogic.popCap(p)
		if p.res.food >= 5 and p.pop < cap then
			local growth = 1 + (p.techs.genetics and 1 or 0)
			if p.augments.fertility then growth = growth * 2 end
			p.pop = math.min(cap, p.pop + growth)
			say(msgs, "인구가 늘었습니다 (" .. p.pop .. "명)")
		end
	else
		local shortage = need - p.res.food
		p.res.food = 0
		local lost = math.max(1, math.ceil(shortage / 3))
		p.pop = math.max(0, p.pop - lost)
		p.unrest = p.unrest + Config.STARVE_UNREST
		say(msgs, "식량이 모자랍니다! 인구 -" .. lost .. ", 불만 +" .. Config.STARVE_UNREST)
	end

	-- 3. 인구, 기술, 카드에 따른 불만 변화
	p.unrest = clamp(p.unrest + GameLogic.nightlyUnrest(p), 0, Config.MAX_UNREST)

	-- 4. 도박꾼 카드
	if p.augments.gambler and rng:NextNumber() < 0.1 then
		local owned = {}
		for _, r in ipairs(Config.RESOURCES) do
			if p.res[r] > 0 then table.insert(owned, r) end
		end
		local r = pickRandom(owned, rng)
		if r then
			local lost = math.ceil(p.res[r] * 0.2)
			p.res[r] = p.res[r] - lost
			say(msgs, "도박꾼의 저주: " .. Config.RESOURCE_NAMES[r] .. " -" .. lost)
		end
	end

	GameLogic.trimJobs(p)
	GameLogic.checkCollapse(p, msgs, "굶주림")

	-- 5. 오늘 밤 예정된 재난
	for _, d in ipairs(p.disasters) do
		if p.alive and not d.done and d.day == day then
			strike(p, d, msgs)
		end
	end

	-- 6. 마지막 날을 버텼으면 생존 승리
	if p.alive and day >= Config.TOTAL_DAYS then
		local golden = p.wonder >= #Config.WONDER.stages
		GameLogic.eliminate(p, golden and "golden" or "survival", nil, msgs)
	end
	return msgs
end

---------------------------------------------------------------------
-- 문명 점수와 조언
---------------------------------------------------------------------
function GameLogic.score(p)
	local w = Config.SCORE
	local techs, sites = 0, 0
	for _ in pairs(p.techs) do techs = techs + 1 end
	for _, s in ipairs(p.sites) do
		if s.explored then sites = sites + 1 end
	end
	local total = p.day * w.day + p.pop * w.pop + techs * w.tech + sites * w.site + p.wonder * w.wonder
	if p.ending and Config.ENDINGS[p.ending].win then total = total + w.win end
	return total
end

-- 처음 하는 사람이 다음에 할 일을 알 수 있게 한 줄로 알려 준다
function GameLogic.advice(p)
	local income = p.jobs.food * GameLogic.workerYield(p, "food")
	local need = p.pop * Config.FOOD_PER_PERSON
	if p.res.food + income < need then
		return "오늘 밤 식량이 모자랍니다. 식량을 채집하거나 식량 일꾼을 늘리세요"
	end
	if p.unrest >= 60 then return "불만이 높습니다. 100이 되면 문명이 무너집니다" end
	if p.unrest >= 25 and GameLogic.nightlyUnrest(p) + Config.FED_UNREST > 0 then
		return p.techs.medicine and "사람이 많아 불만이 쌓입니다. 하늘탑 돌기둥이나 축제로 달래세요" or "사람이 많아 불만이 쌓입니다. 언어와 의학이 불만을 낮춥니다"
	end
	for _, w in ipairs(GameLogic.visibleWarnings(p)) do
		if not w.prepared then return w.name .. "에 대비하려면: " .. w.counter .. " 연구" end
	end
	if p.pop > GameLogic.assignedWorkers(p) then return "왼쪽 직업 창에서 쉬는 원시인을 배치하면 밤마다 자원이 쌓입니다" end
	for _, s in ipairs(p.sites) do
		if s.found and not s.explored then return josa(Config.SITES[s.id].name, "을", "를") .. " 탐험해 보세요" end
	end
	if not (p.techs.radar and p.techs.rocket) then
		return "Day " .. Config.ASTEROID_DAY_MIN .. "부터 소행성이 옵니다. 그 전에 레이더와 로켓을 연구하세요"
	end
	if p.wonder < #Config.WONDER.stages then return "하늘탑을 끝까지 올리면 황금 문명 결말을 봅니다" end
	for _, id in ipairs(Config.TECH_ORDER) do
		if not p.techs[id] then return "남은 기술에 도전해 보세요. 배울수록 점수가 오릅니다" end
	end
	return "이제 마지막 날까지 버티기만 하면 됩니다"
end

---------------------------------------------------------------------
-- 클라이언트에 보낼 스냅숏
---------------------------------------------------------------------
function GameLogic.snapshot(p)
	local techs = {}
	for _, id in ipairs(Config.TECH_ORDER) do
		table.insert(techs, {
			id = id,
			status = GameLogic.techStatus(p, id),
			cost = GameLogic.researchCost(p, id),
		})
	end
	local gather = {}
	local yields = {}
	local unlocked = {}
	for _, r in ipairs(Config.RESOURCES) do
		gather[r] = GameLogic.gatherAmount(p, r)
		yields[r] = GameLogic.workerYield(p, r)
		unlocked[r] = GameLogic.isResourceUnlocked(p, r)
	end
	local augments = {}
	for _, id in ipairs(Config.AUGMENT_ORDER) do
		if p.augments[id] then table.insert(augments, id) end
	end
	local sites = {}
	for _, site in ipairs(p.sites) do
		if site.found then table.insert(sites, { id = site.id, explored = site.explored }) end
	end
	return {
		event = p.event,
		sites = sites,
		exploreAP = GameLogic.exploreAP(p),
		wonder = p.wonder,
		canWonder = p.techs[Config.WONDER.requires] == true,
		giftUsed = p.giftDay == p.day,
		score = GameLogic.score(p),
		advice = GameLogic.advice(p),
		name = p.name,
		planetId = p.planetId,
		planetName = p.planetName,
		alive = p.alive,
		ending = p.ending,
		endingReason = p.endingReason,
		day = p.day,
		res = p.res,
		pop = p.pop,
		popCap = GameLogic.popCap(p),
		idle = p.pop - GameLogic.assignedWorkers(p),
		ap = p.ap,
		maxAP = GameLogic.maxAP(p),
		researchAP = GameLogic.researchAP(p),
		unrest = p.unrest,
		unrestNightly = GameLogic.nightlyUnrest(p) + Config.FED_UNREST, -- 배불리 먹었을 때
		jobs = p.jobs,
		gather = gather,
		yields = yields,
		unlocked = unlocked,
		techs = techs,
		augments = augments,
		-- 한 번 쓰면 끝나는 카드 가운데 이미 쓴 것
		spentAugments = { genius = p.augments.genius and not p.geniusReady or nil, wall = p.augments.wall and not p.wallReady or nil },
		augmentOffer = p.augmentOffer,
		rerollsLeft = p.rerollsLeft,
		warnings = GameLogic.visibleWarnings(p),
		asteroidTasks = GameLogic.disasterTasks(p, "asteroid"),
		droughtDaysLeft = p.droughtDaysLeft,
		canRadio = p.techs.radio == true,
		hasRadar = p.techs.radar == true,
		canAttack = p.techs.radar == true and p.techs.rocket == true,
	}
end

return GameLogic
