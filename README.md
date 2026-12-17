# 테크놀로지아 (Technologia)

원시 행성에서 창조주 시점으로 문명을 키우며 재난을 버티는 1–4인 Roblox 문명 게임.

레포: https://github.com/jiwoo4237/technologia

```
git clone https://github.com/jiwoo4237/technologia.git
cd technologia
rojo serve
```

## 지금 들어 있는 것

- 로비 → 30일 진행 → 결말 → 다시 로비
- 하루 루프: 60초 동안 모두 동시에 행동(AP 5), 시간이 끝나거나 모두 "하루 마치기"를 누르면 밤 정산
- 자원 5종 채집 (버튼 또는 행성 위 덤불·나무·바위·광석·수정 클릭)
- 원시인 직업 배치 → 밤마다 자동 생산 (자동화)
- 테크트리 15개, 연구하면 행성에 건물이 생김
- 증강 카드 8장 (3일마다 3장 중 1장, 리롤 1회)
- 재난 3종 (가뭄, 역병, 소행성) + 예고
- 결말 4종 (개인 생존 승리, 멀티 승리, 행성 소멸, 문명 멸종)
- 멀티: 각자 행성 하나, 레이더로 다른 행성 탐지, 미사일 공격, 라디오 방송
- 행성 프리셋 3종 (아르케아, 볼칸, 글라시아) 무작위 배정

## 폴더 구조

```
src/
  shared/      → ReplicatedStorage.Shared
    Config.lua       게임 데이터 (숫자, 기술, 카드, 재난). 밸런스는 여기서만 고친다
    GameLogic.lua    규칙 (행동, 밤 정산, 결말). Roblox API 없음
  server/      → ServerScriptService.Server
    GameServer.server.lua   게임 진행, 통신
    PlanetBuilder.lua       행성·건물·폭발 만들기
  client/      → StarterPlayer.StarterPlayerScripts.Client
    HUD.client.lua          화면
tests/
  test_logic.lua   규칙 테스트 + 봇 200판 밸런스 시뮬레이션
```

## Studio에 넣는 법

### 방법 1: Rojo (추천)

1. Studio에서 **Baseplate** 템플릿으로 새 게임을 연다.
2. Rojo를 설치한다. VS Code를 쓰면 확장 프로그램 "Rojo"를 설치하는 게 가장 쉽다.
3. Studio 플러그인 탭에서 Rojo 플러그인을 설치한다.
4. 이 폴더에서 `rojo serve`를 실행하고, Studio의 Rojo 플러그인에서 **Connect**를 누른다.
5. 코드를 저장할 때마다 Studio에 자동으로 반영된다.

### 방법 2: 직접 붙여넣기

| 파일 | Studio 위치 | 종류 | 이름 |
| --- | --- | --- | --- |
| src/shared/Config.lua | ReplicatedStorage › Shared(Folder) | ModuleScript | Config |
| src/shared/GameLogic.lua | ReplicatedStorage › Shared(Folder) | ModuleScript | GameLogic |
| src/server/GameServer.server.lua | ServerScriptService › Server(Folder) | Script | GameServer |
| src/server/PlanetBuilder.lua | ServerScriptService › Server(Folder) | ModuleScript | PlanetBuilder |
| src/client/HUD.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | HUD |

이름이 정확히 같아야 `require`가 찾는다.

## 테스트

- **빠른 테스트:** `Config.lua`에서 `Config.FAST_TEST = true`로 바꾸면 하루가 15초가 된다. 공개 전에 다시 `false`로.
- **혼자:** Studio에서 Play.
- **멀티:** Studio 테스트 탭 › Clients and Servers › 플레이어 2명 › Start.
- **규칙 테스트:** Lua 5.1 이상이 있으면 프로젝트 루트에서 `lua tests/test_logic.lua`.

## 밸런스 메모

봇 200판 시뮬레이션에서 레이더+미사일 완성은 중앙값 Day 19이고, 소행성은 Day 20–28에 온다.
봇은 실수 없이 플레이하므로 사람은 더 느리다. 너무 어렵거나 쉬우면 `Config.lua`의 4시대 기술 비용부터 조정한다.

## 마감 후에 추가할 것

- 재난 2종 (지진, 외계인 침공), 증강 카드 7장
- 결말 배지 (BadgeService), 결말 도감·일일 보상 저장 (DataStoreService)
- 펫 자동화, 평화모드, 행성 전쟁 확장
