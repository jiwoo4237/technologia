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
	return cap
end

function GameLogic.maxAP(p)
	local ap = Config.BASE_AP
	if p.techs.electricity then ap = ap + 1 end
	if p.augments.gambler then ap = ap + 3 end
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
	return math.max(1, amount)
end

function GameLogic.workerYield(p, r)
	local y = Config.WORKER_YIELD[r]
	if r == "food" then
		if p.techs.fire then y = y + 1 end
		if p.techs.farming then y = y + 1 end
	elseif r == "metal" then
		if p.techs.steel then y = y + 1 end
	elseif r == "energy" then
		if p.techs.electricity then y = y + 2 end
	end
	if p.augments.division then y = y + 1 end
	return y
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
end

---------------------------------------------------------------------
-- 재난 예약과 예고
---------------------------------------------------------------------
local function warnDays(p, kind)
	local d = Config.DISASTERS[kind].warnDays
	if p.augments.prophet then d = d + 2 end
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
		local kind = pickRandom({ "drought", "plague" }, rng)
		local when = day + 3 + rng:NextInteger(0, 2)
		if when <= Config.TOTAL_DAYS then
			table.insert(p.disasters, { kind = kind, day = when, warned = false })
		end
	end
end

function GameLogic.visibleWarnings(p)
	local list = {}
	for _, d in ipairs(p.disasters) do
		if not d.done and d.day - p.day <= warnDays(p, d.kind) then
			table.insert(list, {
				kind = d.kind,
				name = Config.DISASTERS[d.kind].name,
				day = d.day,
				daysLeft = d.day - p.day,
			})
		end
	end
	table.sort(list, function(a, b) return a.day < b.day end)
	return list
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

	scheduleDisasters(p, day, rng)

	for _, d in ipairs(p.disasters) do
		if not d.done and not d.warned and d.day - day <= warnDays(p, d.kind) then
			d.warned = true
			local info = Config.DISASTERS[d.kind]
			local left = d.day - day
			local when = left == 0 and "오늘 밤" or (left .. "일 뒤 (Day " .. d.day .. ")")
			say(msgs, "경고: " .. info.name .. "이(가) " .. when .. "에 옵니다. " .. info.desc)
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
		return false, Config.RESOURCE_NAMES[r] .. "은(는) " .. Config.TECHS[Config.RESOURCE_REQUIRES[r]].name .. " 연구가 필요합니다"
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
		say(msgs, "천재가 " .. tech.name .. "을(를) 공짜로 완성했습니다!")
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
local function damageFactor(p, counterTech, msgs)
	local f = 1
	if counterTech and p.techs[counterTech] then
		f = f * Config.COUNTER_FACTOR
		say(msgs, Config.TECHS[counterTech].name .. " 덕분에 피해가 크게 줄었습니다")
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
		p.droughtPenalty = Config.DROUGHT_PENALTY * f
		say(msgs, "가뭄이 시작됐습니다. " .. Config.DROUGHT_DAYS .. "일간 식량 생산 -" .. round(p.droughtPenalty * 100) .. "%")
	elseif d.kind == "plague" then
		local f = damageFactor(p, info.counter, msgs)
		local loss = round(p.pop * Config.PLAGUE_LOSS * f)
		p.pop = math.max(0, p.pop - loss)
		GameLogic.trimJobs(p)
		say(msgs, "역병이 돌았습니다. 인구 -" .. loss)
		GameLogic.checkCollapse(p, msgs, "역병")
	end
end

---------------------------------------------------------------------
-- 밤 정산
---------------------------------------------------------------------
function GameLogic.endDay(p, day, rng)
	local msgs = {}
	if not p.alive then return msgs end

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
			local growth = p.augments.fertility and 2 or 1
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

	-- 3. 기술로 불만 감소
	if p.techs.language then p.unrest = p.unrest - 2 end
	if p.techs.medicine then p.unrest = p.unrest - 3 end
	p.unrest = clamp(p.unrest, 0, Config.MAX_UNREST)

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
		GameLogic.eliminate(p, "survival", nil, msgs)
	end
	return msgs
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
	return {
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
		jobs = p.jobs,
		gather = gather,
		yields = yields,
		unlocked = unlocked,
		techs = techs,
		augments = augments,
		augmentOffer = p.augmentOffer,
		rerollsLeft = p.rerollsLeft,
		warnings = GameLogic.visibleWarnings(p),
		droughtDaysLeft = p.droughtDaysLeft,
		canRadio = p.techs.radio == true,
		hasRadar = p.techs.radar == true,
		canAttack = p.techs.radar == true and p.techs.rocket == true,
	}
end

return GameLogic
