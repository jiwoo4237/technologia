-- 테크놀로지아 게임 데이터
-- 숫자를 바꾸면 밸런스가 바뀐다. 카드·기술·재난을 추가할 때도 여기만 고치면 된다.

local Config = {}

---------------------------------------------------------------------
-- 시간
---------------------------------------------------------------------
Config.TOTAL_DAYS = 30          -- 30일 생존하면 개인 생존 승리
Config.DAY_SECONDS = 60         -- 하루 행동 시간(초)
Config.NIGHT_SECONDS = 5        -- 밤 정산 결과를 보여주는 시간(초)
Config.LOBBY_SECONDS = 30       -- 첫 플레이어 입장 후 자동 시작까지(초)
Config.MAX_PLAYERS = 4

-- Studio에서 빠르게 테스트할 때 true로 바꾸면 하루가 15초가 된다.
Config.FAST_TEST = false
if Config.FAST_TEST then
	Config.DAY_SECONDS = 15
	Config.NIGHT_SECONDS = 2
	Config.LOBBY_SECONDS = 5 -- 테스트 모드 로비는 "지금 시작"을 누를 때까지 기다린다 (GameServer)
end

---------------------------------------------------------------------
-- 자원
---------------------------------------------------------------------
Config.RESOURCES = { "food", "wood", "stone", "metal", "energy" }

Config.RESOURCE_NAMES = {
	food = "식량",
	wood = "나무",
	stone = "돌",
	metal = "금속",
	energy = "에너지",
}

-- 채집 1회(1 AP)로 얻는 기본량
Config.GATHER_AMOUNT = { food = 4, wood = 4, stone = 3, metal = 2, energy = 2 }

-- 이 기술이 있어야 채집·일꾼 배치가 가능하다
Config.RESOURCE_REQUIRES = { metal = "bronze", energy = "steam" }

-- 일꾼 1명이 밤마다 만드는 기본량
Config.WORKER_YIELD = { food = 2, wood = 2, stone = 1, metal = 1, energy = 1 }

---------------------------------------------------------------------
-- 행동 포인트(AP)와 인구
---------------------------------------------------------------------
Config.BASE_AP = 5
Config.AP_COST = {
	gather = 1,
	research = 2,
	attack = 4,
	assign = 0,
	broadcast = 0,
}

Config.START_POPULATION = 5
Config.BASE_POP_CAP = 10
Config.FOOD_PER_PERSON = 1       -- 1명이 밤마다 먹는 식량
Config.STARVE_UNREST = 10        -- 굶주린 밤마다 오르는 불만
Config.FED_UNREST = -3           -- 배부른 밤마다 바뀌는 불만
Config.MAX_UNREST = 100          -- 불만이 이 값에 닿으면 내부분열로 멸종

Config.START_RESOURCES = { food = 20, wood = 10, stone = 5, metal = 0, energy = 0 }

---------------------------------------------------------------------
-- 행성 프리셋 (스폰 때 무작위 배정)
---------------------------------------------------------------------
Config.PLANETS = {
	{
		id = "arkea",
		name = "아르케아",
		desc = "초원 행성. 식량이 풍부하다.",
		color = { 106, 170, 84 },
		gatherBonus = { food = 2 },
		startBonus = { food = 10 },
	},
	{
		id = "volkan",
		name = "볼칸",
		desc = "화산 행성. 금속이 풍부하지만 식량이 부족하다.",
		color = { 140, 72, 52 },
		gatherBonus = { metal = 1, stone = 1, food = -1 },
		startBonus = { stone = 10, food = 10 },
	},
	{
		id = "glacia",
		name = "글라시아",
		desc = "빙하 행성. 식량은 부족하지만 연구가 빠르다.",
		color = { 170, 205, 230 },
		gatherBonus = { food = -1 },
		researchDiscount = 0.2,
	},
}

---------------------------------------------------------------------
-- 테크트리 (15개)
-- era: 1 원시, 2 고대, 3 산업, 4 현대·우주
---------------------------------------------------------------------
Config.TECH_ORDER = {
	"language", "fire", "stone_tools", "farming",
	"writing", "bronze", "masonry", "irrigation",
	"medicine", "steel", "steam", "electricity",
	"rocket", "radar", "radio",
}

Config.ERA_NAMES = { "원시", "고대", "산업", "현대·우주" }

Config.TECHS = {
	language    = { name = "언어",       era = 1, requires = {},              cost = { food = 12 },              desc = "매일 불만 -2" },
	fire        = { name = "불",         era = 1, requires = {},              cost = { wood = 8 },               desc = "식량 일꾼 생산 +1" },
	stone_tools = { name = "석기 도구",  era = 1, requires = {},              cost = { wood = 5, stone = 5 },    desc = "채집량 +1" },
	farming     = { name = "농업",       era = 1, requires = {},              cost = { food = 10, wood = 8 },    desc = "식량 일꾼 생산 +1" },

	writing     = { name = "문자",       era = 2, requires = { "language" },  cost = { food = 15, stone = 10 },  desc = "연구 자원 비용 -20%" },
	bronze      = { name = "청동기",     era = 2, requires = { "fire" },      cost = { wood = 15, stone = 15 },  desc = "금속 채집·일꾼 해금" },
	masonry     = { name = "석조 건축",  era = 2, requires = { "stone_tools" }, cost = { stone = 25 },           desc = "인구 상한 +15 (지진 대비)" },
	irrigation  = { name = "관개",       era = 2, requires = { "farming" },   cost = { wood = 20, stone = 15 },  desc = "가뭄 피해 크게 감소" },

	medicine    = { name = "의학",       era = 3, requires = { "writing" },   cost = { food = 30, wood = 15 },   desc = "역병 피해 크게 감소, 매일 불만 -3" },
	steel       = { name = "철강",       era = 3, requires = { "bronze" },    cost = { metal = 25, stone = 25 }, desc = "금속 일꾼 생산 +1, 인구 상한 +15" },
	steam       = { name = "증기기관",   era = 3, requires = { "steel" },     cost = { metal = 35, wood = 35 },  desc = "에너지 채집·일꾼 해금" },
	electricity = { name = "전기",       era = 3, requires = { "steam" },     cost = { metal = 40, energy = 15 }, desc = "에너지 일꾼 생산 +2, 매일 AP +1" },

	rocket      = { name = "로켓·요격 미사일", era = 4, requires = { "steel" }, cost = { metal = 70, energy = 60 }, desc = "레이더와 함께 소행성 요격, 미사일 공격" },
	radar       = { name = "레이더",     era = 4, requires = { "radio" },     cost = { metal = 50, energy = 50 }, desc = "다른 행성 좌표 탐지, 소행성 요격 조건" },
	radio       = { name = "무선통신",   era = 4, requires = { "electricity" }, cost = { metal = 35, energy = 35 }, desc = "전 행성 라디오 방송" },
}

---------------------------------------------------------------------
-- 증강 카드 (MVP 8장)
-- 3일마다(Day 1, 4, 7 ...) 3장 중 1장을 고른다. 리롤 1회.
---------------------------------------------------------------------
Config.AUGMENT_EVERY = 3
Config.AUGMENT_CHOICES = 3
Config.AUGMENT_REROLLS = 1

Config.AUGMENTS = {
	harvest   = { name = "풍년",       kind = "생산", desc = "식량 생산 +30%" },
	division  = { name = "분업",       kind = "생산", desc = "일꾼 1명당 생산 +1" },
	fertility = { name = "다산",       kind = "생산", desc = "인구 증가 속도 2배" },
	genius    = { name = "천재 탄생",  kind = "연구", desc = "다음 연구 1개의 자원 비용 무료" },
	curiosity = { name = "호기심",     kind = "연구", desc = "연구 AP 비용 -1" },
	wall      = { name = "방벽",       kind = "방어", desc = "다음 재난 피해 -50% (소행성 제외)" },
	prophet   = { name = "예언자",     kind = "방어", desc = "재난 예고가 2일 빨라짐" },
	gambler   = { name = "도박꾼",     kind = "위험 감수", desc = "매일 AP +3, 대신 매일 10% 확률로 자원 손실" },
}

Config.AUGMENT_ORDER = { "harvest", "division", "fertility", "genius", "curiosity", "wall", "prophet", "gambler" }

---------------------------------------------------------------------
-- 재난 (MVP 3종)
---------------------------------------------------------------------
Config.DISASTERS = {
	drought  = { name = "가뭄",        warnDays = 2, counter = "irrigation", desc = "3일간 식량 생산 -50%" },
	plague   = { name = "역병",        warnDays = 2, counter = "medicine",   desc = "인구 -30%" },
	asteroid = { name = "소행성 충돌", warnDays = 3, desc = "레이더와 로켓·요격 미사일이 없으면 행성 소멸" },
}

Config.DROUGHT_DAYS = 3
Config.DROUGHT_PENALTY = 0.5         -- 대비 기술이 없을 때 식량 생산 감소율
Config.PLAGUE_LOSS = 0.3             -- 대비 기술이 없을 때 인구 감소율
Config.COUNTER_FACTOR = 0.25         -- 대비 기술이 있으면 피해에 곱해진다
Config.WALL_FACTOR = 0.5             -- 방벽 카드

Config.FIRST_DISASTER_DAY = 4        -- 이 날 이후부터 무작위 재난이 예약된다
Config.DISASTER_BASE_CHANCE = 0.15   -- 매일 재난이 예약될 기본 확률
Config.DISASTER_DAILY_GROWTH = 0.01  -- 날마다 오르는 확률
Config.ASTEROID_DAY_MIN = 20         -- 행성마다 소행성이 한 번 반드시 온다
Config.ASTEROID_DAY_MAX = 28

---------------------------------------------------------------------
-- 멀티플레이 공격
---------------------------------------------------------------------
Config.ATTACK_COST = { metal = 20, energy = 20 }
Config.ATTACK_POP_LOSS = 0.4         -- 맞은 행성 인구 감소율
Config.ATTACK_RES_LOSS = 0.3         -- 맞은 행성 자원 감소율
Config.ATTACK_DEFENDED_FACTOR = 0.5  -- 맞은 쪽에 요격 미사일이 있으면 피해 절반

---------------------------------------------------------------------
-- 결말
---------------------------------------------------------------------
Config.ENDINGS = {
	survival   = { name = "개인 생존 승리", win = true,  desc = "30일을 버텨 문명을 지켜냈다." },
	multi_win  = { name = "멀티 승리",      win = true,  desc = "우주에 남은 문명은 당신뿐이다." },
	destroyed  = { name = "행성 소멸",      win = false, desc = "소행성이 행성을 부숴버렸다." },
	extinction = { name = "문명 멸종",      win = false, desc = "지성체가 모두 사라졌다." },
}

return Config
