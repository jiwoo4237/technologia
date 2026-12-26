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
- 테크트리 24개(5시대), 연구하면 기술마다 다른 모양의 건물이 행성에 생김. 높은 단계에도 나무·돌이 든다
- 왼쪽 아이콘 줄(채집, 직업, 연구, 탐험, 행성): 누르면 창이 열리고 다시 누르면 닫힌다. 할 일이 있으면 금색 점이 뜬다
- 연구는 직접 가서: 연구 창에서 고르면 그 자리에 빛기둥이 서고, 가까이 가서 E로 연구한다 (서버가 거리를 확인)
- 자원과 인구가 늘면 아이콘이 위쪽 칸으로 날아가고 숫자가 올라가는 연출
- 증강 카드 15장 (3일마다 3장 중 1장, 리롤 1회). 그동안 고른 카드는 위쪽 바 아래에 늘 보이고, 누르면 설명이 열린다
- 재난 5종 (가뭄, 역병, 지진, 외계인 침공, 소행성) + 대비 퀘스트(체크 목록), 화면 연출
- 클래식 메들리 배경음, 버튼 소리, 기술 분야마다 다른 연구 소리 (스피커 버튼에서 크기를 따로 조절)
- 선택 사건 10종 (4일마다 하나, 대가와 확률이 있는 답 고르기)
- 탐험지 5곳 (유적, 동굴, 샘, 운석 구덩이, 우주선. 판마다 나타나는 순서와 보상이 다름)
- 하늘탑 4단계 (끝까지 올리고 30일을 버티면 황금 문명 결말)
- 인구·직업·시대에 따라 바뀌는 주민이 행성을 돌아다님, 낮밤 변화
- 다음에 할 일을 알려 주는 조언 한 줄
- 튜토리얼: 첫 판에 따라 하는 5단계 안내, 언제든 볼 수 있는 게임 방법 4쪽
- 행성 위 날아다니기 (F 키 또는 날기 버튼, Space 위로, C 아래로)
- 재난 경보: 내 행성에 재난이 오면 붉은 화면과 사이렌 (게임 방법 창에서 각각 끌 수 있음)
- 결말 도감, 문명 점수와 최고 점수 저장 (DataStore)
- 결말 5종 (황금 문명, 개인 생존 승리, 멀티 승리, 행성 소멸, 문명 멸종)
- 멀티: 각자 행성 하나, 레이더로 다른 행성 탐지, 미사일 공격, 라디오 방송, 보급 로켓
- 행성 프리셋 3종 (아르케아, 볼칸, 글라시아) 무작위 배정

## 폴더 구조

```
src/
  shared/      → ReplicatedStorage.Shared
    Config.lua       게임 데이터 (숫자, 기술, 카드, 재난). 밸런스는 여기서만 고친다
    GameLogic.lua    규칙 (행동, 밤 정산, 결말). Roblox API 없음
    Shapes.lua       건물과 오브젝트 모양 데이터 (행성과 화면 그림이 함께 쓴다)
  server/      → ServerScriptService.Server
    GameServer.server.lua   게임 진행, 통신
    PlanetBuilder.lua       행성·건물·탐험지·하늘탑 만들기
    LobbyBuilder.lua        우주 대기실, 낮밤
    SaveStore.lua           결말 도감 저장, 배지
  client/      → StarterPlayer.StarterPlayerScripts.Client
    HUD.client.lua          화면
    World.client.lua        주민과 재난 연출
    Fly.client.lua          날아다니기
    Siren.client.lua        재난 경보 화면과 소리
    Ending.client.lua       승리·패배 화면 연출과 소리
    Research.client.lua     연구 장소 표시와 길 안내
    Gains.lua               자원이 늘어날 때의 연출
    Volume.lua              배경음과 효과음 크기
    Sfx.lua                 버튼 소리와 연구 소리
    Music.client.lua        배경음 (클래식 메들리)
    Icons.lua               아이콘 (UI 도형으로 직접 그림)
    Art.lua                 일러스트 (3D 모형을 화면에 그림: 사건, 카드, 결말)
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
| src/server/LobbyBuilder.lua | ServerScriptService › Server(Folder) | ModuleScript | LobbyBuilder |
| src/shared/Shapes.lua | ReplicatedStorage › Shared(Folder) | ModuleScript | Shapes |
| src/client/Icons.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | ModuleScript | Icons |
| src/client/Art.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | ModuleScript | Art |
| src/server/SaveStore.lua | ServerScriptService › Server(Folder) | ModuleScript | SaveStore |
| src/client/World.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | World |
| src/client/Fly.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | Fly |
| src/client/Siren.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | Siren |
| src/client/Ending.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | Ending |
| src/client/Research.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | Research |
| src/client/Gains.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | ModuleScript | Gains |
| src/client/Volume.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | ModuleScript | Volume |
| src/client/Sfx.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | ModuleScript | Sfx |
| src/client/Music.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | Music |
| src/client/HUD.client.lua | StarterPlayer › StarterPlayerScripts › Client(Folder) | LocalScript | HUD |

이름이 정확히 같아야 `require`가 찾는다.

## 테스트

- **빠른 테스트:** `Config.lua`에서 `Config.FAST_TEST = true`로 바꾸면 하루가 15초가 된다. 공개 전에 다시 `false`로.
- **혼자:** Studio에서 Play.
- **멀티:** Studio 테스트 탭 › Clients and Servers › 플레이어 2명 › Start.
- **규칙 테스트:** Lua 5.1 이상이 있으면 프로젝트 루트에서 `lua tests/test_logic.lua`.

## 밸런스 메모

`tests/test_logic.lua`가 봇으로 200판씩 돌린 결과다.

| 봇 | 생존 | 황금 문명 | 레이더+미사일 완성(중앙값) |
| --- | --- | --- | --- |
| 능숙한 봇 | 93% | 36% | Day 20 |
| 서툰 봇 (AP를 허비하고 탐험을 모름) | 54% | 없음 | Day 26 |

소행성은 Day 20–28에 온다. Day 10 전에 지는 판은 없다. 사람이 하면 다를 수 있으니 직접 해 보고 조정한다.
너무 어렵거나 쉬우면 `Config.lua`의 4시대 기술 비용부터, 재난 세기는 `SEVERITY_PER_DAY`, 불만은 `CROWD_PER`, 황금 문명 난이도는 `Config.WONDER`의 비용으로 조정한다.

## 사이렌 소리 바꾸기

기본은 Roblox에 들어 있는 효과음을 높낮이만 바꿔 쓴다. 다른 소리를 쓰려면 크리에이터 허브에 오디오를 올리고 번호를 `Config.SIREN_SOUND`에 넣는다.

## 음원 출처

모두 Roblox 크리에이터 스토어에 공개된 음원이고 번호는 `Config.MUSIC`과 `Config.SOUNDS`에 있다. Roblox 게임 안에서만 쓴다.

- 음악: APM Music (`APMOfficial`). 사티 짐노페디 1번, 모차르트 아이네 클라이네 나흐트무지크 1악장, 드뷔시 달빛, 차이콥스키 갈대 피리의 춤, 베토벤 엘리제를 위하여, 그리그 산왕의 궁전에서
- 효과음: Pro Sound Effects (`ProSoundEffects`)

## 배지 켜기

Roblox 크리에이터 허브에서 배지를 만든 뒤 번호를 `Config.BADGES`에 넣는다. 0이면 배지를 주지 않는다.

## 나중에 추가할 것

- 일일 보상, 펫 자동화, 평화모드, 행성 전쟁 확장
