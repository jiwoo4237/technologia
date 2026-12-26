-- 테크놀로지아 게임 서버
-- 로비 → 30일 진행(낮 행동, 밤 정산) → 결말 → 다시 로비

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameLogic = require(Shared:WaitForChild("GameLogic"))
GameLogic.init(Config)
local PlanetBuilder = require(script.Parent:WaitForChild("PlanetBuilder"))
local LobbyBuilder = require(script.Parent:WaitForChild("LobbyBuilder"))
local SaveStore = require(script.Parent:WaitForChild("SaveStore"))
LobbyBuilder.build()
LobbyBuilder.setMood("lobby")

---------------------------------------------------------------------
-- 클라이언트와 통신할 RemoteEvent
---------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function makeRemote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local ActionRemote = makeRemote("Action") -- 클라이언트 → 서버
local StateRemote = makeRemote("State")   -- 서버 → 클라이언트 (내 문명 상태)
local LogRemote = makeRemote("Log")       -- 서버 → 클라이언트 (알림 한 줄)
local FxRemote = makeRemote("Fx")         -- 서버 → 클라이언트 (재난·결말 연출: 종류, 행성 위치)
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------------
-- 게임 상태
---------------------------------------------------------------------
local rng = Random.new()
local phase = "lobby"       -- lobby | running | ended
local dayPhase = "day"      -- day | night
local states = {}           -- [Player] = GameLogic 플레이어 상태
local slots = {}            -- [Player] = 행성 번호(1~4)
local ready = {}            -- [Player] = true (하루 마치기 누름)
local isMulti = false
local startRequested = false
local newEnding = {}        -- [Player] = true (이번에 처음 본 결말)
local onSiteClick           -- 아래에서 정의

local function setAttr(name, value)
	ReplicatedStorage:SetAttribute(name, value)
end

local function sendLog(player, text)
	LogRemote:FireClient(player, text)
end

local function sendLogs(player, msgs)
	if type(msgs) ~= "table" then return end
	for _, m in ipairs(msgs) do
		sendLog(player, m)
	end
end

local function announce(text)
	LogRemote:FireAllClients(text)
end

local function playerByUserId(userId)
	for player in pairs(states) do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

-- 다른 행성 정보. 레이더가 있어야 인구가 보인다.
local function othersInfo(viewer)
	local list = {}
	local mine = states[viewer]
	for player, st in pairs(states) do
		if player ~= viewer then
			table.insert(list, {
				userId = player.UserId,
				name = st.name,
				planetName = st.planetName,
				alive = st.alive,
				ending = st.ending,
				pop = (mine and mine.techs.radar) and st.pop or nil,
				slot = slots[player],
			})
		end
	end
	table.sort(list, function(a, b) return a.slot < b.slot end)
	return list
end

local function pushState(player)
	local st = states[player]
	if not st then
		StateRemote:FireClient(player, { spectator = phase == "running", profile = SaveStore.get(player) })
		return
	end
	PlanetBuilder.update(slots[player], st, Config, onSiteClick)
	local snap = GameLogic.snapshot(st)
	snap.others = othersInfo(player)
	snap.isMulti = isMulti
	snap.ready = ready[player] == true
	snap.profile = SaveStore.get(player)
	snap.newEnding = newEnding[player] == true
	StateRemote:FireClient(player, snap)
end

local function pushAll()
	for _, player in ipairs(Players:GetPlayers()) do
		pushState(player)
	end
end

---------------------------------------------------------------------
-- 탈락과 승리 처리
---------------------------------------------------------------------
-- left: 나간 플레이어는 도감에 남기지 않는다
local function onEliminated(player, left)
	local st = states[player]
	if not st or st.alive then return end
	local ending = Config.ENDINGS[st.ending]
	announce(st.planetName .. "(" .. st.name .. "): " .. ending.name)
	PlanetBuilder.onEnding(slots[player], st.ending)
	if ending.win then
		FxRemote:FireAllClients("fireworks", PlanetBuilder.surface(slots[player]))
	end
	if not left then
		newEnding[player] = SaveStore.record(player, st.ending, GameLogic.score(st))
	end
end

-- 멀티에서 한 명만 남으면 그 사람이 멀티 승리
local function checkMultiWin()
	if not isMulti then return end
	local alive = {}
	for player, st in pairs(states) do
		if st.alive then
			table.insert(alive, player)
		end
	end
	if #alive == 1 then
		local winner = alive[1]
		local msgs = {}
		GameLogic.eliminate(states[winner], "multi_win", nil, msgs)
		sendLogs(winner, msgs)
		onEliminated(winner)
	end
end

local function anyAlive()
	for _, st in pairs(states) do
		if st.alive then return true end
	end
	return false
end

local function allReady()
	local count = 0
	for player, st in pairs(states) do
		if st.alive then
			count = count + 1
			if not ready[player] then return false end
		end
	end
	return count > 0
end

---------------------------------------------------------------------
-- 캐릭터 위치: 게임 중이면 자기 행성, 로비나 관전 중이면 우주 대기실
---------------------------------------------------------------------
local function moveToPlanet(player)
	local character = player.Character
	if not character then return end
	local slot = slots[player]
	if phase ~= "lobby" and slot then
		character:PivotTo(PlanetBuilder.spawnCFrame(slot))
	else
		character:PivotTo(LobbyBuilder.spawnCFrame())
	end
end

---------------------------------------------------------------------
-- 행동 처리
---------------------------------------------------------------------
local function handleGather(player, resource)
	local st = states[player]
	local ok, result = GameLogic.gather(st, resource)
	if ok then sendLogs(player, result) else sendLog(player, result) end
	pushState(player)
end

local function onPlanetClick(player, slot, resource)
	if phase ~= "running" or dayPhase ~= "day" then return end
	if slots[player] ~= slot then
		sendLog(player, "다른 사람의 행성에서는 채집할 수 없습니다")
		return
	end
	handleGather(player, resource)
end

-- 연구할 자리 가까이에 캐릭터가 있는지
local function nearSpot(player, techId)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local x, z = GameLogic.techSpot(techId)
	local spot = PlanetBuilder.surface(slots[player]) + Vector3.new(x, 0, z)
	return (root.Position - spot).Magnitude <= Config.RESEARCH_RANGE + 6 -- 날면서 생기는 통신 지연만큼 봐준다
end

local function handleExplore(player, siteId)
	local st = states[player]
	local ok, result = GameLogic.explore(st, siteId, rng)
	if ok then sendLogs(player, result) else sendLog(player, result) end
	pushState(player)
end

onSiteClick = function(player, slot, siteId)
	if phase ~= "running" or dayPhase ~= "day" then return end
	if slots[player] ~= slot then
		sendLog(player, "다른 사람의 행성은 탐험할 수 없습니다")
		return
	end
	handleExplore(player, siteId)
end

local function filterText(player, text)
	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(text, player.UserId)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	if ok then return result end
	return nil
end

ActionRemote.OnServerEvent:Connect(function(player, action, arg1, arg2)
	if type(action) ~= "string" then return end

	if action == "hello" then
		pushState(player)
		return
	end
	if action == "start" then
		if phase == "lobby" then startRequested = true end
		return
	end

	local st = states[player]
	if phase ~= "running" or not st then return end
	if not st.alive then
		sendLog(player, "이 문명은 이미 결말을 맞았습니다")
		return
	end
	if dayPhase ~= "day" then
		sendLog(player, "밤에는 행동할 수 없습니다")
		return
	end

	local ok, result, extra
	if action == "gather" and type(arg1) == "string" then
		handleGather(player, arg1)
		return
	elseif action == "assign" and type(arg1) == "string" and type(arg2) == "number" then
		ok, result = GameLogic.assign(st, arg1, arg2)
	elseif action == "research" and type(arg1) == "string" then
		if not Config.TECHS[arg1] then return end
		if nearSpot(player, arg1) then
			ok, result = GameLogic.research(st, arg1)
		else
			ok, result = false, "연구할 자리로 가까이 가야 합니다"
		end
		if ok then
			local tech = Config.TECHS[arg1]
			PlanetBuilder.addBuilding(slots[player], arg1, tech.name)
			announce(st.planetName .. "에서 " .. GameLogic.josa(tech.name, "을", "를") .. " 발명했습니다")
		end
	elseif action == "pickAugment" and type(arg1) == "string" then
		ok, result = GameLogic.pickAugment(st, arg1)
	elseif action == "reroll" then
		ok, result = GameLogic.rerollAugment(st, rng)
	elseif action == "event" and type(arg1) == "number" then
		ok, result = GameLogic.chooseEvent(st, arg1, rng)
	elseif action == "explore" and type(arg1) == "string" then
		handleExplore(player, arg1)
		return
	elseif action == "wonder" then
		ok, result = GameLogic.buildWonder(st)
		if ok then
			announce(st.planetName .. "의 " .. Config.WONDER.name .. "이 " .. st.wonder .. "단계까지 올라갔습니다")
		end
	elseif action == "gift" and type(arg1) == "number" and type(arg2) == "string" then
		local target = playerByUserId(arg1)
		ok, result, extra = GameLogic.gift(st, target and states[target] or nil, arg2)
		if ok then
			sendLogs(target, extra)
			pushState(target)
		end
	elseif action == "attack" and type(arg1) == "number" then
		local target = playerByUserId(arg1)
		local targetState = target and states[target] or nil
		ok, result, extra = GameLogic.attack(st, targetState)
		if ok then
			sendLogs(target, extra)
			PlanetBuilder.missileHit(slots[target])
			onEliminated(target)
			checkMultiWin()
			pushState(target)
		end
	elseif action == "broadcast" and type(arg1) == "string" then
		if not st.techs.radio then
			ok, result = false, "무선통신 연구가 필요합니다"
		elseif st.broadcastDay == st.day then
			ok, result = false, "라디오 방송은 하루에 한 번입니다"
		else
			-- 한글이 중간에서 잘리지 않게 글자 단위로 60자까지
			local cut = utf8.len(arg1) and utf8.offset(arg1, 61)
			local text = cut and string.sub(arg1, 1, cut - 1) or string.sub(arg1, 1, 240)
			local filtered = filterText(player, text)
			if filtered and #filtered > 0 then
				st.broadcastDay = st.day
				announce("[라디오] " .. st.planetName .. "(" .. st.name .. "): " .. filtered)
				ok, result = true, {}
			else
				ok, result = false, "방송을 보낼 수 없습니다"
			end
		end
	elseif action == "ready" then
		ready[player] = not ready[player]
		ok, result = true, {}
	else
		return
	end

	if ok then sendLogs(player, result) else sendLog(player, result) end
	pushState(player)
end)

---------------------------------------------------------------------
-- 게임 진행
---------------------------------------------------------------------
local function shuffledPlanets()
	local list = {}
	for _, planet in ipairs(Config.PLANETS) do
		table.insert(list, planet)
	end
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

local function startGame()
	phase = "running"
	setAttr("Phase", phase)
	LobbyBuilder.setMood("game")
	states, slots, ready, newEnding = {}, {}, {}, {}

	local players = Players:GetPlayers()
	local planets = shuffledPlanets()
	for i, player in ipairs(players) do
		if i > Config.MAX_PLAYERS then break end
		local planet = planets[(i - 1) % #planets + 1]
		states[player] = GameLogic.newPlayer(player.UserId, player.DisplayName, planet, rng)
		slots[player] = i
		PlanetBuilder.build(i, planet, player.DisplayName, Config.RESOURCE_NAMES, onPlanetClick)
		moveToPlanet(player)
		player:SetAttribute("Home", PlanetBuilder.surface(i)) -- 클라이언트의 날기와 재난 경보가 읽는다
		sendLog(player, "당신의 행성은 " .. planet.name .. "입니다. " .. planet.desc)
	end
	isMulti = #players >= 2
	announce(isMulti and "멀티 게임 시작! 마지막까지 살아남는 문명이 승리합니다." or "싱글 게임 시작! 30일을 버티세요.")
end

local function runDays()
	for day = 1, Config.TOTAL_DAYS do
		dayPhase = "day"
		ready = {}
		setAttr("Day", day)
		setAttr("DayPhase", dayPhase)
		for player, st in pairs(states) do
			sendLogs(player, GameLogic.startDay(st, day, rng))
		end
		pushAll()

		for t = Config.DAY_SECONDS, 1, -1 do
			setAttr("TimeLeft", t)
			LobbyBuilder.setSun(1 - t / Config.DAY_SECONDS)
			task.wait(1)
			-- 모두 준비했거나, 공격·퇴장으로 승부가 났으면 남은 시간을 기다리지 않는다
			if allReady() or not anyAlive() then break end
		end
		setAttr("TimeLeft", 0)

		dayPhase = "night"
		setAttr("DayPhase", dayPhase)
		LobbyBuilder.setSun(nil)
		for player, st in pairs(states) do
			local wasAlive = st.alive
			sendLogs(player, GameLogic.endDay(st, day, rng))
			for _, kind in ipairs(st.struck) do
				-- 소행성은 막았는지 맞았는지에 따라 연출이 다르다
				local fx = kind == "asteroid" and st.ending ~= "destroyed" and "intercept" or kind
				FxRemote:FireAllClients(fx, PlanetBuilder.surface(slots[player]))
			end
			if wasAlive and not st.alive then
				onEliminated(player)
			end
		end
		checkMultiWin()
		pushAll()

		if not anyAlive() then break end
		task.wait(Config.NIGHT_SECONDS)
	end
end

local function resetToLobby()
	PlanetBuilder.clearAll()
	states, slots, ready, newEnding = {}, {}, {}, {}
	isMulti = false
	startRequested = false
	phase = "lobby"
	setAttr("Phase", phase)
	setAttr("Day", 0)
	LobbyBuilder.setMood("lobby")
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("Home", nil)
		-- 불러오는 사이에 나간 플레이어가 있어도 메인 루프가 멈추지 않게 한다
		task.spawn(function()
			pcall(function() player:LoadCharacter() end)
		end)
	end
	pushAll()
end

---------------------------------------------------------------------
-- 입장과 퇴장
---------------------------------------------------------------------
local function onPlayerAdded(player)
	task.spawn(function()
		SaveStore.load(player)
		if player.Parent then
			pushState(player)
		else
			SaveStore.forget(player) -- 불러오는 사이에 나갔다
		end
	end)
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		moveToPlanet(player)
	end)
	if phase == "running" then
		task.delay(3, function()
			sendLog(player, "게임이 진행 중입니다. 우주 대기실에서 다음 판을 기다리세요.")
		end)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- 스크립트보다 먼저 들어온 플레이어 (Studio 테스트에서 생길 수 있음)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	local st = states[player]
	if st and st.alive and phase == "running" then
		local msgs = {}
		GameLogic.eliminate(st, "extinction", "문명을 이끌던 창조주가 떠났다.", msgs)
		onEliminated(player, true)
		checkMultiWin()
	end
	states[player] = nil
	slots[player] = nil
	ready[player] = nil
	newEnding[player] = nil
	SaveStore.forget(player)
	pushAll() -- 남은 사람에게 바로 알린다 (멀티 승리 화면, 행성 목록)
end)

---------------------------------------------------------------------
-- 메인 루프
---------------------------------------------------------------------
setAttr("Phase", phase)
setAttr("Day", 0)
setAttr("TimeLeft", 0)

while true do
	-- 로비: 첫 사람이 들어오면 카운트다운, "지금 시작"을 누르면 바로 시작
	while #Players:GetPlayers() == 0 do
		task.wait(1)
	end
	if Config.FAST_TEST then
		-- 테스트 모드: Studio 멀티 테스트 창이 늦게 떠도 다 모일 때까지 "지금 시작"을 기다린다
		setAttr("LobbyTimeLeft", -1)
		while not startRequested do
			setAttr("LobbyCount", #Players:GetPlayers())
			task.wait(0.5)
		end
	else
		for t = Config.LOBBY_SECONDS, 1, -1 do
			setAttr("LobbyTimeLeft", t)
			setAttr("LobbyCount", #Players:GetPlayers())
			if startRequested then break end
			task.wait(1)
		end
	end
	setAttr("LobbyTimeLeft", 0)

	if #Players:GetPlayers() > 0 then
		startGame()
		pushAll()
		runDays()
		phase = "ended"
		setAttr("Phase", phase)
		announce("게임이 끝났습니다. 20초 뒤 로비로 돌아갑니다.")
		pushAll()
		task.wait(20)
	end
	resetToLobby()
end
