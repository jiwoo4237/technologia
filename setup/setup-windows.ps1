# 테크놀로지아 개발 환경 설치 (Windows 10/11)
# 실행: PowerShell에서  powershell -ExecutionPolicy Bypass -File setup-windows.ps1
# 설치하는 것: Git, VS Code, Roblox Studio, Rokit, Rojo(+Studio 플러그인), VS Code 확장

$RepoUrl = "https://github.com/jiwoo4237/technologia.git"
$ProjectDir = Join-Path $env:USERPROFILE "technologia"

function Step($msg) { Write-Host "`n== $msg" -ForegroundColor Cyan }
function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                [Environment]::GetEnvironmentVariable("Path", "User") + ";" +
                (Join-Path $env:USERPROFILE ".rokit\bin")
}
function Install-App($id, $name) {
    Step "$name 설치"
    winget list --id $id -e --accept-source-agreements | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Host "$name 은(는) 이미 설치되어 있습니다"; return }
    winget install --id $id -e --accept-package-agreements --accept-source-agreements
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "winget이 없습니다. Microsoft Store에서 '앱 설치 관리자(App Installer)'를 설치한 뒤 다시 실행하세요." -ForegroundColor Red
    exit 1
}

Install-App "Git.Git" "Git"
Install-App "Microsoft.VisualStudioCode" "VS Code"
Install-App "Roblox.RobloxStudio" "Roblox Studio"
Refresh-Path

Step "Rokit 설치 (Rojo 버전 관리 도구)"
if (Get-Command rokit -ErrorAction SilentlyContinue) {
    Write-Host "Rokit 은(는) 이미 설치되어 있습니다"
} else {
    Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
}
Refresh-Path

Step "프로젝트 내려받기 -> $ProjectDir"
if (Test-Path (Join-Path $ProjectDir ".git")) {
    git -C $ProjectDir pull
} else {
    git clone $RepoUrl $ProjectDir
}
if (-not (Test-Path $ProjectDir)) {
    Write-Host "내려받기에 실패했습니다. GitHub 로그인 창이 떴다면 로그인한 뒤 다시 실행하세요." -ForegroundColor Red
    exit 1
}
Set-Location $ProjectDir

Step "Rojo 설치 (rokit install) - 신뢰 여부를 물으면 y"
rokit install
Refresh-Path

Step "Roblox Studio용 Rojo 플러그인 설치"
rojo plugin install

Step "VS Code 확장 설치 (Rojo, Luau)"
code --install-extension evaera.vscode-rojo
code --install-extension JohnnyMorganz.luau-lsp

Step "완료"
Write-Host @"
다음 순서로 시작하세요.
 1. Roblox Studio를 열고 로그인 -> 새로 만들기 -> Baseplate
 2. VS Code에서 Ctrl+Shift+B  (rojo serve 실행)
 3. Studio 상단 플러그인 탭 -> Rojo -> Connect
 4. Studio에서 Play
"@ -ForegroundColor Green
code $ProjectDir
