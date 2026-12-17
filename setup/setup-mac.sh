#!/usr/bin/env bash
# 테크놀로지아 개발 환경 설치 (macOS)
# 실행: bash setup-mac.sh
set -e
REPO_URL="https://github.com/jiwoo4237/technologia.git"
PROJECT_DIR="$HOME/technologia"
step() { printf "\n\033[36m== %s\033[0m\n" "$1"; }

step "Git 확인"
if ! command -v git >/dev/null; then
  xcode-select --install || true
  echo "Git(Xcode 명령어 도구) 설치 창이 뜨면 설치를 마친 뒤 이 스크립트를 다시 실행하세요."
  exit 1
fi

step "VS Code"
if ! command -v code >/dev/null; then
  if command -v brew >/dev/null; then
    brew install --cask visual-studio-code
  else
    echo "VS Code를 https://code.visualstudio.com 에서 설치하고, VS Code에서 'Shell Command: Install code command in PATH'를 실행하세요."
  fi
fi

step "Roblox Studio"
if [ ! -d "/Applications/RobloxStudio.app" ]; then
  echo "Roblox Studio 다운로드 페이지를 엽니다. 설치 후 로그인하세요."
  open "https://create.roblox.com/landing"
fi

step "Rokit 설치"
if ! command -v rokit >/dev/null && [ ! -x "$HOME/.rokit/bin/rokit" ]; then
  curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
fi
export PATH="$HOME/.rokit/bin:$PATH"

step "프로젝트 내려받기 -> $PROJECT_DIR"
if [ -d "$PROJECT_DIR/.git" ]; then git -C "$PROJECT_DIR" pull; else git clone "$REPO_URL" "$PROJECT_DIR"; fi
cd "$PROJECT_DIR"

step "Rojo 설치 (rokit install) - 신뢰 여부를 물으면 y"
rokit install

step "Roblox Studio용 Rojo 플러그인 설치"
rojo plugin install

step "VS Code 확장 설치"
if command -v code >/dev/null; then
  code --install-extension evaera.vscode-rojo
  code --install-extension JohnnyMorganz.luau-lsp
  code "$PROJECT_DIR"
fi

step "완료"
cat <<'MSG'
다음 순서로 시작하세요.
 1. Roblox Studio를 열고 로그인 -> 새로 만들기 -> Baseplate
 2. VS Code에서 Cmd+Shift+B  (rojo serve 실행)
 3. Studio 상단 플러그인 탭 -> Rojo -> Connect
 4. Studio에서 Play
MSG
