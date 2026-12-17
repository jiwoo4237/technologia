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

## 개발 환경 만들기

Roblox Studio는 따로 설치해야 한다(무료). 아래 스크립트가 Studio까지 한 번에 설치한다.

| 설치되는 것 | 하는 일 |
| --- | --- |
| Roblox Studio | 게임 실행·테스트·공개 |
| Git | 코드 기록, GitHub 업로드 |
| VS Code + Rojo·Luau 확장 | 코드 편집, 자동완성 |
| Rokit + Rojo | VS Code의 파일을 Studio에 실시간 동기화 |
| Rojo Studio 플러그인 | Studio 쪽 연결 버튼 |

### Windows

`setup/setup-windows.ps1`을 받아서 PowerShell에서 실행한다. 프로젝트는 `C:\Users\<이름>\technologia`에 내려받아진다.

```
powershell -ExecutionPolicy Bypass -File "$HOME\Downloads\setup-windows.ps1"
```

### macOS

```
bash setup/setup-mac.sh
```

### 매일 개발할 때

1. Roblox Studio를 열고 **Baseplate** 템플릿으로 새 게임을 연다 (처음 한 번은 저장해 두고 다음부터 그 파일을 연다).
2. VS Code에서 `technologia` 폴더를 열고 `Ctrl+Shift+B` (Mac은 `Cmd+Shift+B`)로 `rojo serve`를 실행한다.
3. Studio 상단 **플러그인** 탭 → **Rojo** → **Connect**.
4. VS Code에서 저장하면 Studio에 바로 반영된다. Studio에서 **Play**로 테스트.
5. 다 했으면 커밋하고 push.

### Rojo 없이 직접 붙여넣기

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
