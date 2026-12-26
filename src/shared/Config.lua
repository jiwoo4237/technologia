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
-- 날아다니기와 재난 경보
---------------------------------------------------------------------
Config.FLY_SPEED = 60
Config.FLY_HEIGHT = 130          -- 땅에서 이 높이까지 난다
Config.FLY_RANGE = 170           -- 행성 가운데에서 이 거리까지 난다 (행성 반지름 120)
Config.FLY_START_HEIGHT = 15     -- 날기를 켜면 이 높이까지 저절로 떠오른다
Config.CLICK_DISTANCE = 320      -- 날면서도 자원과 탐험지를 누를 수 있는 거리

Config.SIREN_SECONDS = 4.5
Config.SIREN_PULSES_PER_SECOND = 0.7 -- 빛에 민감한 사람을 위해 1보다 크게 올리지 않는다
Config.SIREN_SOUND = 0           -- 직접 올린 사이렌 소리 번호. 0이면 Roblox 기본 효과음을 쓴다

---------------------------------------------------------------------
-- 소리: 모두 Roblox 크리에이터 스토어에 공개된 음원
--   효과음은 Pro Sound Effects(ProSoundEffects 계정), 음악은 APM Music(APMOfficial 계정)
-- seconds: 이만큼 들려준 뒤 줄인다 (없으면 끝까지)
---------------------------------------------------------------------
-- volume: 음원마다 녹음 크기가 달라서, 게임에서 비슷한 크기로 들리게 맞춘 값
Config.SOUNDS = {
	click  = { id = 9119717523, volume = 0.22 },               -- Switch Click On Or Off Toggle Button 2
	crowd  = { id = 9120973900, volume = 0.34, seconds = 1.8 }, -- Wrestling Crowd 2
	fire   = { id = 9112780438, volume = 3, seconds = 2.2 },  -- Fireplace Constant Burning Flame 2
	chisel = { id = 9118579978, volume = 0.21 },                -- Rock Chiseling 13
	dig    = { id = 9114083537, volume = 0.54 },                -- Dirt Dig Dirt Throws From Shovel 6
	page   = { id = 9118835414, volume = 0.77 },                -- Scrapbook Open And Turn Pages 2
	anvil  = { id = 9113447467, volume = 0.26 },               -- Blacksmith Anvil Hammer Hits 16
	water  = { id = 9126198438, volume = 3.5, seconds = 2 },    -- Water Pour Leaf Small Stream Dripping Splatt
	glass  = { id = 9113559637, volume = 1.1 },                -- Bowl Tap Hitting Whisk On Glass 1
	steam  = { id = 9116495722, volume = 1.1, seconds = 2 },   -- Medium Pressure Air Release 2
	gears  = { id = 9118047781, volume = 0.43 },                -- Ratchet Wrench Gear Winding 3
	zap    = { id = 9114277757, volume = 0.75 },                -- Electric Zaps 12
	radio  = { id = 9118026602, volume = 0.49 },               -- Radio Static 1
	blast  = { id = 9120503525, volume = 0.16 },                -- Water Burst Boom Blast Some Whirring Hum 1
	beep   = { id = 9126201538, volume = 0.45, seconds = 1.2 },  -- Wavering Tone Fast Chirp High Pitch Constant
	energy = { id = 9116939319, volume = 0.7, seconds = 2.2 },  -- Missile Air Constant Phasey Synth 2
	servo  = { id = 9118329245, volume = 1.1 },                -- Robot Servo 6
}

Config.MUSIC = {
	{ id = 1837474061, volume = 1.8, name = "짐노페디 1번", composer = "사티" },
	{ id = 1842148154, volume = 0.8, name = "아이네 클라이네 나흐트무지크 1악장", composer = "모차르트" },
	{ id = 1837474332, volume = 1.8, name = "달빛", composer = "드뷔시" },
	{ id = 1846627783, volume = 0.5, name = "호두까기 인형: 갈대 피리의 춤", composer = "차이콥스키" },
	{ id = 1837626326, volume = 0.5, name = "엘리제를 위하여", composer = "베토벤" },
	{ id = 1842150841, volume = 1, name = "페르 귄트: 산왕의 궁전에서", composer = "그리그" },
}
Config.MUSIC_VOLUME = 0.22
Config.DEFAULT_VOLUME = { music = 0.35, effects = 0.4 } -- 처음 소리 크기 (0~1). 게임 안에서 각자 조절한다
Config.MUSIC_SECONDS = 80            -- 한 곡을 이만큼 들려주고 다음 곡으로
Config.MUSIC_FADE = 4                -- 곡이 겹치며 바뀌는 시간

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
	explore = 2,
	wonder = 2,
	gift = 1,
}

Config.START_POPULATION = 5
Config.BASE_POP_CAP = 10
Config.FOOD_PER_PERSON = 1       -- 1명이 밤마다 먹는 식량
Config.STARVE_UNREST = 10        -- 굶주린 밤마다 오르는 불만
Config.FED_UNREST = -2           -- 배부른 밤마다 바뀌는 불만
Config.CROWD_FROM = 10           -- 인구가 이보다 많으면 밤마다 불만이 오른다
Config.CROWD_PER = 4             -- 넘친 사람 몇 명마다 불만 +1인지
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
-- 테크트리 (24개)
-- era: 1 원시, 2 고대, 3 산업, 4 현대·우주, 5 미래
-- 높은 단계에도 나무와 돌이 든다. 금속·에너지만 모아서는 앞으로 갈 수 없게
---------------------------------------------------------------------
Config.TECH_ORDER = {
	"language", "fire", "stone_tools", "farming",
	"writing", "bronze", "masonry", "irrigation",
	"medicine", "steel", "steam", "machinery", "fertilizer", "electricity",
	"radio", "radar", "rocket", "computer", "satellite",
	"genetics", "fusion", "robotics", "shield", "station",
}

Config.ERA_NAMES = { "원시", "고대", "산업", "현대·우주", "미래" }

Config.TECHS = {
	language    = { name = "언어", sound = "crowd",       era = 1, requires = {},              cost = { food = 12 },              desc = "매일 불만 -2" },
	fire        = { name = "불", sound = "fire",         era = 1, requires = {},              cost = { wood = 8 },               desc = "식량 일꾼 생산 +1" },
	stone_tools = { name = "석기 도구", sound = "chisel",  era = 1, requires = {},              cost = { wood = 5, stone = 5 },    desc = "채집량 +1" },
	farming     = { name = "농업", sound = "dig",       era = 1, requires = {},              cost = { food = 10, wood = 8 },    desc = "식량 일꾼 생산 +1" },

	writing     = { name = "문자", sound = "page",       era = 2, requires = { "language" },  cost = { food = 20, stone = 15 },  desc = "연구 자원 비용 -20%" },
	bronze      = { name = "청동기", sound = "anvil",     era = 2, requires = { "fire" },      cost = { wood = 20, stone = 20 },  desc = "금속 채집·일꾼 해금" },
	masonry     = { name = "석조 건축", sound = "chisel",  era = 2, requires = { "stone_tools" }, cost = { wood = 10, stone = 30 }, desc = "인구 상한 +15 (지진 대비)" },
	irrigation  = { name = "관개", sound = "water",       era = 2, requires = { "farming" },   cost = { wood = 25, stone = 20 },  desc = "가뭄 피해 크게 감소" },

	medicine    = { name = "의학", sound = "glass",       era = 3, requires = { "writing" },   cost = { food = 40, wood = 25 },   desc = "역병 피해 크게 감소, 매일 불만 -3" },
	steel       = { name = "철강", sound = "anvil",       era = 3, requires = { "bronze" },    cost = { wood = 25, stone = 30, metal = 25 }, desc = "금속 일꾼 생산 +1, 인구 상한 +15" },
	steam       = { name = "증기기관", sound = "steam",   era = 3, requires = { "steel" },     cost = { wood = 50, stone = 30, metal = 40 }, desc = "에너지 채집·일꾼 해금" },
	machinery   = { name = "기계 공학", sound = "gears",  era = 3, requires = { "steam" },     cost = { wood = 45, stone = 45, metal = 35 }, desc = "나무·돌 일꾼 생산 +1" },
	fertilizer  = { name = "화학 비료", sound = "dig",  era = 3, requires = { "medicine", "steam" }, cost = { food = 50, wood = 35, energy = 15 }, desc = "식량 일꾼 생산 +1" },
	electricity = { name = "전기", sound = "zap",       era = 3, requires = { "steam" },     cost = { wood = 45, stone = 30, metal = 45, energy = 20 }, desc = "에너지 일꾼 생산 +2, 매일 AP +1" },

	radio       = { name = "무선통신", sound = "radio",   era = 4, requires = { "electricity" }, cost = { wood = 50, metal = 40, energy = 40 }, desc = "전 행성 라디오 방송, 보급 로켓" },
	radar       = { name = "레이더", sound = "radio",     era = 4, requires = { "radio" },     cost = { stone = 60, metal = 55, energy = 55 }, desc = "다른 행성 좌표 탐지, 소행성 요격 조건" },
	rocket      = { name = "로켓·요격 미사일", sound = "blast", era = 4, requires = { "steel" }, cost = { wood = 60, stone = 50, metal = 75, energy = 65 }, desc = "레이더와 함께 소행성 요격, 미사일 공격" },
	computer    = { name = "컴퓨터", sound = "beep",     era = 4, requires = { "radio" },     cost = { stone = 60, metal = 70, energy = 70 }, desc = "매일 AP +1" },
	satellite   = { name = "인공위성", sound = "beep",   era = 4, requires = { "radar", "rocket" }, cost = { wood = 70, metal = 100, energy = 100 }, desc = "재난 예고가 2일 빨라짐" },

	genetics    = { name = "유전 공학", sound = "glass",  era = 5, requires = { "medicine", "computer" }, cost = { food = 100, wood = 80, energy = 80 }, desc = "인구가 매일 1명 더 늘어남" },
	fusion      = { name = "핵융합", sound = "energy",     era = 5, requires = { "computer" },  cost = { stone = 120, metal = 120, energy = 100 }, desc = "에너지 일꾼 생산 +3" },
	robotics    = { name = "로봇 공학", sound = "servo",  era = 5, requires = { "machinery", "computer" }, cost = { wood = 100, stone = 100, metal = 150 }, desc = "모든 일꾼 생산 +1" },
	shield      = { name = "행성 방어막", sound = "energy", era = 5, requires = { "satellite", "fusion" }, cost = { stone = 160, metal = 180, energy = 200 }, desc = "모든 재난 피해 절반 (소행성 제외)" },
	station     = { name = "우주 정거장", sound = "blast", era = 5, requires = { "satellite", "robotics" }, cost = { wood = 150, stone = 150, metal = 220, energy = 220 }, desc = "인구 상한 +20" },
}
-- 연구 장소: 기술마다 마을 고리의 정해진 자리에서만 연구한다
Config.TECH_RING = 48                -- 행성 가운데에서 자리까지의 거리
Config.TECH_STRIDE = 7               -- 이웃한 기술을 몇 자리씩 떨어뜨리는지 (24와 서로소라야 겹치지 않는다)
Config.RESEARCH_RANGE = 26           -- 자리에서 이 거리 안에 있어야 연구할 수 있다

Config.SATELLITE_WARN = 2
Config.SHIELD_FACTOR = 0.5
Config.STATION_POP_CAP = 20

---------------------------------------------------------------------
-- 증강 카드 (15장)
-- 3일마다(Day 1, 4, 7 ...) 3장 중 1장을 고른다. 리롤 1회.
---------------------------------------------------------------------
Config.AUGMENT_EVERY = 3
Config.AUGMENT_CHOICES = 3
Config.AUGMENT_REROLLS = 1

-- stats는 카드에 아이콘과 함께 보이는 값: { 아이콘, 글자, 좋은 변화인지 }
Config.AUGMENTS = {
	harvest   = { name = "풍년",       kind = "생산", desc = "식량 생산 +30%", stats = { { "food", "+30%", true } } },
	division  = { name = "분업",       kind = "생산", desc = "일꾼 1명당 생산 +1", stats = { { "jobs", "+1", true } } },
	fertility = { name = "다산",       kind = "생산", desc = "인구 증가 속도 2배", stats = { { "people", "×2", true } } },
	genius    = { name = "천재 탄생",  kind = "연구", desc = "다음 연구 1개의 자원 비용 무료", stats = { { "research", "무료", true } } },
	curiosity = { name = "호기심",     kind = "연구", desc = "연구 AP 비용 -1", stats = { { "ap", "-1", true } } },
	wall      = { name = "방벽",       kind = "방어", desc = "다음 재난 피해 -50% (소행성 제외)", stats = { { "drought", "-50%", true } } },
	prophet   = { name = "예언자",     kind = "방어", desc = "재난 예고가 2일 빨라짐", stats = { { "advice", "2일 빨리", true } } },
	gambler   = { name = "도박꾼",     kind = "위험 감수", desc = "매일 AP +3, 대신 매일 10% 확률로 자원 손실", stats = { { "ap", "+3", true }, { "stone", "가끔 손실", false } } },

	forest    = { name = "숲의 은총",   kind = "생산", desc = "나무·돌 채집량 +2", stats = { { "wood", "+2", true }, { "stone", "+2", true } } },
	artisan   = { name = "장인 정신",   kind = "생산", desc = "금속·에너지 일꾼 생산 +1", stats = { { "metal", "+1", true }, { "energy", "+1", true } } },
	stardust  = { name = "별똥별 조각", kind = "생산", desc = "즉시 식량·나무·돌 +15, 금속 +5", stats = { { "food", "+15", true }, { "wood", "+15", true }, { "stone", "+15", true }, { "metal", "+5", true } } },
	explorer  = { name = "탐험가의 피", kind = "탐험", desc = "탐험 AP 비용 -1, 탐험으로 얻는 자원 +50%", stats = { { "explore", "+50%", true } } },
	peace     = { name = "평화의 노래", kind = "안정", desc = "매일 불만 -4", stats = { { "unrest", "-4", true } } },
	shelter   = { name = "지하 도시",   kind = "방어", desc = "인구 상한 +10, 지진 피해 절반", stats = { { "people", "+10", true }, { "earthquake", "-50%", true } } },
	mobilize  = { name = "총동원",      kind = "위험 감수", desc = "일꾼 생산 +30%, 대신 매일 불만 +5", stats = { { "jobs", "+30%", true }, { "unrest", "+5", false } } },
}

-- 카드 효과 숫자
Config.FOREST_GATHER = 2
Config.EXPLORER_BONUS = 1.5
Config.STARDUST = { food = 15, wood = 15, stone = 15, metal = 5 }
Config.PEACE_UNREST = -4
Config.SHELTER_POP_CAP = 10
Config.SHELTER_QUAKE_FACTOR = 0.5
Config.MOBILIZE_YIELD = 1.3
Config.MOBILIZE_UNREST = 5

Config.AUGMENT_ORDER = { "harvest", "division", "fertility", "genius", "curiosity", "wall", "prophet", "gambler",
	"forest", "artisan", "stardust", "explorer", "peace", "shelter", "mobilize" }

---------------------------------------------------------------------
-- 재난 (5종)
---------------------------------------------------------------------
Config.DISASTERS = {
	drought  = { name = "가뭄",        warnDays = 2, alert = "며칠 동안 식량 생산이 크게 줄어요", counter = "irrigation", desc = "3일간 식량 생산 -50%" },
	plague   = { name = "역병",        warnDays = 2, alert = "병이 퍼져 사람들이 쓰러져요", counter = "medicine",   desc = "인구 -30%" },
	earthquake = { name = "지진",      warnDays = 1, alert = "땅이 갈라져 자원을 잃고 불만이 올라요", counter = "masonry",    desc = "자원 -30%, 불만 +12" },
	alien    = { name = "외계인 침공", warnDays = 3, alert = "외계인이 사람과 자원을 빼앗아 가요", counter = "rocket",     desc = "인구 -20%, 자원 -20%" },
	asteroid = { name = "소행성 충돌", warnDays = 3, alert = "행성에 부딪히면 문명이 사라져요", desc = "레이더와 로켓·요격 미사일이 없으면 행성 소멸" },
}

-- 무작위로 오는 재난과, 그 재난이 올 수 있는 첫날
Config.RANDOM_DISASTERS = {
	{ kind = "drought", minDay = 1 },
	{ kind = "plague", minDay = 1 },
	{ kind = "earthquake", minDay = 8 },
	{ kind = "alien", minDay = 16 },
}

Config.QUAKE_RES_LOSS = 0.3
Config.QUAKE_UNREST = 12
Config.ALIEN_POP_LOSS = 0.2
Config.ALIEN_RES_LOSS = 0.2
Config.DROUGHT_DAYS = 3
Config.DROUGHT_PENALTY = 0.5         -- 대비 기술이 없을 때 식량 생산 감소율
Config.PLAGUE_LOSS = 0.3             -- 대비 기술이 없을 때 인구 감소율
Config.COUNTER_FACTOR = 0.25         -- 대비 기술이 있으면 피해에 곱해진다
Config.WALL_FACTOR = 0.5             -- 방벽 카드
Config.SEVERITY_FROM = 10            -- 이 날이 지나면 재난이 날마다 세진다
Config.SEVERITY_PER_DAY = 0.03       -- 하루에 피해 +3% (Day 30이면 1.6배)
Config.LOSS_MAX = 0.8                -- 아무리 세져도 한 번에 이보다 많이 잃지 않는다

Config.FIRST_DISASTER_DAY = 4        -- 이 날 이후부터 무작위 재난이 예약된다
Config.DISASTER_BASE_CHANCE = 0.25   -- 매일 재난이 예약될 기본 확률
Config.DISASTER_DAILY_GROWTH = 0.01  -- 날마다 오르는 확률
Config.ASTEROID_DAY_MIN = 20         -- 행성마다 소행성이 한 번 반드시 온다
Config.ASTEROID_DAY_MAX = 28

---------------------------------------------------------------------
-- 선택 사건: 정해진 날마다 하나씩 생기고, 창조주가 답을 고른다
-- cost: 고를 때 내는 자원, ap: 고를 때 쓰는 AP
-- effects: 바로 생기는 결과. chance가 있으면 그 확률로 effects, 아니면 fail
-- 마지막 선택지는 공짜여야 한다 (안 고르고 밤이 되면 마지막 것으로 정해진다)
-- effects에 쓸 수 있는 것: res, pop, unrest, genius(다음 연구 무료), disaster(재난 예약)
---------------------------------------------------------------------
Config.EVENT_FIRST_DAY = 3
Config.EVENT_EVERY = 4

Config.EVENT_ORDER = {
	"wanderers", "mushroom", "festival", "stargazer", "quarrel",
	"beast", "longnight", "children", "meteorite", "signal",
}

Config.EVENTS = {
	wanderers = {
		name = "떠돌이 부족", minDay = 1,
		desc = "길 잃은 부족이 모닥불을 보고 찾아왔습니다. 며칠을 굶은 얼굴입니다.",
		choices = {
			{ label = "함께 살자고 한다", hint = "인구 +3", cost = { food = 10 }, effects = { pop = 3 } },
			{ label = "먹을 것만 나눠 준다", hint = "불만 -8", cost = { food = 5 }, effects = { unrest = -8 } },
			{ label = "돌려보낸다", hint = "불만 +5", effects = { unrest = 5 } },
		},
	},
	mushroom = {
		name = "처음 보는 버섯", minDay = 1,
		desc = "숲에 빛나는 버섯이 가득 돋았습니다. 먹어도 되는지는 아무도 모릅니다.",
		choices = {
			{ label = "먹어 본다", hint = "60% 식량 +25 · 40% 인구 -2", chance = 0.6, effects = { res = { food = 25 } }, fail = { pop = -2 } },
			{ label = "말려서 땔감으로 쓴다", hint = "나무 +6", effects = { res = { wood = 6 } } },
		},
	},
	festival = {
		name = "첫 번째 축제", minDay = 1,
		desc = "주민들이 하루만 쉬며 춤추고 싶다고 합니다.",
		choices = {
			{ label = "축제를 연다", hint = "불만 -20", cost = { food = 12 }, effects = { unrest = -20 } },
			{ label = "일을 계속한다", hint = "나무 +8, 돌 +5, 불만 +8", effects = { res = { wood = 8, stone = 5 }, unrest = 8 } },
		},
	},
	stargazer = {
		name = "별을 세는 아이", minDay = 5,
		desc = "한 아이가 밤마다 바위에 별의 자리를 새깁니다.",
		choices = {
			{ label = "연구에만 몰두하게 돕는다", hint = "다음 연구 1개 자원 무료", cost = { food = 20 }, ap = 1, effects = { genius = true } },
			{ label = "이야기꾼으로 키운다", hint = "불만 -6", effects = { unrest = -6 } },
		},
	},
	quarrel = {
		name = "두 족장의 다툼", minDay = 5,
		desc = "사냥터를 두고 두 족장이 맞섰습니다. 모두가 당신의 뜻을 기다립니다.",
		choices = {
			{ label = "화해 잔치를 연다", hint = "불만 -12", cost = { food = 10 }, effects = { unrest = -12 } },
			{ label = "겨루기로 정한다", hint = "50% 돌 +20 · 50% 불만 +15", chance = 0.5, effects = { res = { stone = 20 } }, fail = { unrest = 15 } },
			{ label = "내버려 둔다", hint = "불만 +8", effects = { unrest = 8 } },
		},
	},
	beast = {
		name = "언덕만 한 짐승", minDay = 3,
		desc = "털이 긴 거대한 짐승이 마을 앞을 어슬렁거립니다.",
		choices = {
			{ label = "사냥한다", hint = "65% 식량 +30 · 35% 인구 -2", ap = 1, chance = 0.65, effects = { res = { food = 30 } }, fail = { pop = -2 } },
			{ label = "먹이를 줘 길들인다", hint = "나무 +14, 돌 +14", cost = { food = 8 }, effects = { res = { wood = 14, stone = 14 } } },
			{ label = "지나가길 기다린다", hint = "아무 일도 없음", effects = {} },
		},
	},
	longnight = {
		name = "유난히 긴 밤", minDay = 7,
		desc = "해가 늦게 뜨고 찬바람이 멎지 않습니다.",
		choices = {
			{ label = "밤새 불을 지핀다", hint = "불만 -5", cost = { wood = 14 }, effects = { unrest = -5 } },
			{ label = "서로 붙어 버틴다", hint = "불만 +10", effects = { unrest = 10 } },
		},
	},
	children = {
		name = "아이들의 하루", minDay = 7,
		desc = "일손이 모자라 아이들까지 일터에 보내자는 말이 나옵니다.",
		choices = {
			{ label = "아이들도 일하게 한다", hint = "나무 +15, 돌 +15, 불만 +15", effects = { res = { wood = 15, stone = 15 }, unrest = 15 } },
			{ label = "뛰어놀게 둔다", hint = "불만 -6", effects = { unrest = -6 } },
		},
	},
	meteorite = {
		name = "하늘에서 떨어진 돌", minDay = 10,
		desc = "밭 한가운데에 아직 뜨거운 돌이 박혔습니다.",
		choices = {
			{ label = "쪼개서 연구한다", hint = "금속 +10, 에너지 +5", ap = 2, effects = { res = { metal = 10, energy = 5 } } },
			{ label = "신의 선물로 모신다", hint = "불만 -12", effects = { unrest = -12 } },
		},
	},
	signal = {
		name = "우주에서 온 신호", minDay = 13,
		desc = "하늘에서 같은 박자의 빛이 되풀이됩니다. 누군가 말을 걸고 있습니다.",
		choices = {
			{ label = "불빛으로 답한다", hint = "55% 금속 +15, 에너지 +15 · 45% 외계인 침공", chance = 0.55, effects = { res = { metal = 15, energy = 15 } }, fail = { disaster = "alien" } },
			{ label = "불을 끄고 숨는다", hint = "불만 +4", effects = { unrest = 4 } },
		},
	},
}
Config.EVENT_DISASTER_DELAY = 3      -- 사건으로 부른 재난이 며칠 뒤에 오는지

---------------------------------------------------------------------
-- 탐험지: 정해진 날마다 행성에 하나씩 나타난다 (순서는 판마다 무작위)
-- outcomes 중 하나가 무작위로 나온다
---------------------------------------------------------------------
Config.SITE_DAYS = { 2, 6, 11, 16, 21 }
Config.SITE_ORDER = { "ruins", "cave", "spring", "crater", "wreck" }

Config.SITES = {
	ruins = { name = "잊힌 유적", desc = "누가 세웠는지 모르는 돌기둥", outcomes = {
		{ text = "벽화에서 옛 지혜를 읽었습니다. 다음 연구가 무료입니다", effects = { genius = true } },
		{ text = "무너진 돌을 가져왔습니다", effects = { res = { stone = 18 } } },
	} },
	cave = { name = "깊은 동굴", desc = "안쪽에서 바람 소리가 난다", outcomes = {
		{ text = "광맥을 찾았습니다", effects = { res = { stone = 10, metal = 8 } } },
		{ text = "겨울잠 자던 짐승이 깨어났습니다", effects = { pop = -1, res = { food = 12 } } },
	} },
	spring = { name = "따뜻한 샘", desc = "김이 피어오르는 물", outcomes = {
		{ text = "모두 몸을 녹이고 웃음을 되찾았습니다", effects = { unrest = -15 } },
		{ text = "샘가에 살던 사람들이 합류했습니다", effects = { pop = 2 } },
	} },
	crater = { name = "운석 구덩이", desc = "바닥이 희미하게 빛난다", outcomes = {
		{ text = "빛나는 조각을 캤습니다", effects = { res = { metal = 8, energy = 6 } } },
		{ text = "그을린 나무와 돌뿐이었습니다", effects = { res = { wood = 12, stone = 8 } } },
	} },
	wreck = { name = "추락한 우주선", desc = "이 행성의 것이 아닌 금속", outcomes = {
		{ text = "부품을 뜯어냈습니다", effects = { res = { metal = 12, energy = 8 } } },
		{ text = "비상식량 상자를 열었습니다", effects = { res = { food = 25 } } },
	} },
}

---------------------------------------------------------------------
-- 불가사의: 하늘탑. 끝까지 올리고 30일을 버티면 "황금 문명" 결말
---------------------------------------------------------------------
Config.WONDER = {
	name = "하늘탑",
	requires = "masonry",
	stages = {
		{ name = "기단",      cost = { wood = 30, stone = 30 },   desc = "인구 상한 +5" },
		{ name = "돌기둥",    cost = { wood = 40, stone = 50, metal = 20 },  desc = "매일 불만 -3" },
		{ name = "전망대",    cost = { wood = 70, stone = 70, metal = 90, energy = 60 }, desc = "매일 AP +1" },
		{ name = "별의 등불", cost = { wood = 140, stone = 140, metal = 180, energy = 180 }, desc = "30일을 버티면 황금 문명 결말" },
	},
}
Config.WONDER_POP_CAP = 5
Config.WONDER_UNREST = -3
Config.WONDER_AP = 1

---------------------------------------------------------------------
-- 멀티플레이 보급 로켓: 무선통신이 있으면 하루 한 번 다른 행성을 돕는다
---------------------------------------------------------------------
Config.GIFT_AMOUNT = 10
Config.GIFT_SENDER_UNREST = -5       -- 도와주면 우리 주민도 뿌듯하다

---------------------------------------------------------------------
-- 문명 점수 (결말 화면과 도감의 최고 점수)
---------------------------------------------------------------------
Config.SCORE = { day = 10, pop = 5, tech = 20, site = 15, wonder = 50, win = 200 }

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
Config.ENDING_ORDER = { "golden", "survival", "multi_win", "destroyed", "extinction" }
Config.ENDINGS = {
	golden     = { name = "황금 문명",      win = true,  desc = "하늘탑의 등불이 켜졌다. 이 문명은 별들의 이야기로 남는다." },
	survival   = { name = "개인 생존 승리", win = true,  desc = "30일을 버텨 문명을 지켜냈다." },
	multi_win  = { name = "멀티 승리",      win = true,  desc = "우주에 남은 문명은 당신뿐이다." },
	destroyed  = { name = "행성 소멸",      win = false, desc = "소행성이 행성을 부숴버렸다." },
	extinction = { name = "문명 멸종",      win = false, desc = "지성체가 모두 사라졌다." },
}

-- 결말 배지. Roblox 크리에이터 허브에서 배지를 만든 뒤 번호를 넣는다. 0이면 주지 않는다.
Config.BADGES = { golden = 0, survival = 0, multi_win = 0, destroyed = 0, extinction = 0 }

return Config
