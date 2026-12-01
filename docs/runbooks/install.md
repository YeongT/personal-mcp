# 설치 · 업그레이드 · 제거

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | operators |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-02 |

## Purpose

한 기계에 개인 MCP 서비스를 설치하거나, 새 릴리스로 올리거나, 지운다. 업그레이드는 새 릴리스에서 설치 절차를 그대로 다시 밟는 것이다.

## Preconditions

- systemd 사용자 세션이 도는 Linux x86_64, 또는 Windows x64
- `github.com` 과 `pypi.org` 에 접속할 수 있어야 한다
- Linux 에는 `curl` · `tar` · `sha256sum` · `systemctl` 이 있어야 한다
- Windows 는 관리자 PowerShell 에서 실행한다. Windows PowerShell 5.1 이면 된다
- 매니페스트의 포트를 다른 프로세스가 잡고 있으면 안 된다. 예전에 쓰던 같은 서버가 있으면 먼저 멈춘다. 클라이언트가 세션마다 직접 띄우는 서버도 여기 포함된다
- WSL 이 있는 Windows PC 는 WSL 에만 설치한다. Windows 클라이언트는 WSL 의 localhost 중계로 같은 주소에 붙는다. Windows 에도 설치하면 포트가 겹쳐 실패한다

## Inputs And Access

| 입력 | 기본 위치 | 바꾸는 법 |
|---|---|---|
| Google OAuth 클라이언트 | `~/.google-mcp/client_secret.json` | 가져오기 기준 폴더 |
| Gmail 토큰 | `~/.google-mcp/creds-gmail` | 가져오기 기준 폴더 |
| Calendar 토큰 | `~/.google-mcp/creds-calendar` | 가져오기 기준 폴더 |
| 네이버 계정 설정 | `~/.naver-mcp/config.toml` | 가져오기 기준 폴더 |
| 가져오기 기준 폴더 | 설치를 실행한 사용자의 홈 | Linux 는 `PERSONAL_MCP_IMPORT_HOME`, Windows 는 `-ImportHome` |
| Windows 루트 | `%ProgramData%\personal-mcp` | `-Root` |

입력은 서버마다 첫 설치 때만 읽는다. 그 뒤로는 서버가 이미 가진 상태를 그대로 쓴다.

## Procedure

### Linux

1. 릴리스에서 `personal-mcp-<version>.tar.gz` 와 `SHA256SUMS` 를 받고 압축 파일을 검사한다: `sha256sum -c --ignore-missing SHA256SUMS`
2. 압축을 풀고 푼 폴더에서 `./linux/install.sh` 를 실행한다. `sudo` 없이 평소 계정으로 실행한다
3. 마지막 줄들을 읽는다. 서버마다 주소와 함께 `ok` 가 찍히거나, `FAIL` 과 이유가 찍힌다

### Windows

1. `personal-mcp-<version>.zip` 과 `SHA256SUMS` 를 받는다. `Get-FileHash .\personal-mcp-<version>.zip` 의 값을 `SHA256SUMS` 의 해당 줄과 비교한다
2. 압축을 풀고 푼 폴더에서 관리자 PowerShell 을 연다
3. `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1` 을 실행한다
4. Linux 와 같은 방식으로 마지막 줄들을 읽는다

### 첫 설치 뒤

1. 클라이언트를 주소에 연결한다: [client-setup.md](client-setup.md)
2. 상태가 없다고 나온 서버는 로그인한다. Google 은 [google-oauth.md](google-oauth.md) 를 따른다. 네이버는 출력에 나온 상태 폴더에 `config.toml` 을 넣고 설치를 다시 실행한다
3. 모든 클라이언트가 주소로 잘 붙으면, 가져오기 기준 폴더의 원본 자격증명을 지운다. 설치 스크립트가 이미 복사해 갔고 다시는 읽지 않는다
4. WSL 이 있는 Windows PC 라면, Windows 에 로그인할 때 배포판을 깨우는 예약 작업을 둔다. 동작은 `wsl.exe -d <배포판> --exec /bin/true` 하나면 되고 관리자 권한은 필요 없다. WSL 에 `loginctl enable-linger` 가 켜져 있어야 배포판이 뜰 때 사용자 유닛도 같이 뜬다

## Verification

- Linux: `systemctl --user status 'personal-mcp-*'` 에서 모든 유닛이 `active (running)` 이다
- Windows: `Get-Service personal-mcp-*` 에서 모든 서비스가 `Running` 이다
- 클라이언트에서 서버의 도구 목록이 보이고 메일 폴더 목록이나 캘린더 목록처럼 읽기만 하는 도구를 불러 결과를 받는다

## Rollback

이전 릴리스로 돌아가려면 이전 릴리스 압축 파일에서 설치 스크립트를 실행한다. 상태는 버전이 바뀌어도 남는다.

서비스를 지우려면:

1. Linux 는 `./linux/uninstall.sh`, Windows 는 관리자 PowerShell 에서 `.\windows\uninstall.ps1` 을 실행한다
2. 클라이언트 항목을 예전 설정으로 되돌린다
3. **되돌릴 수 없음:** Linux 의 `--purge`, Windows 의 `-Purge` 를 붙이면 상태 폴더까지 지운다. 상태 폴더에는 갱신된 토큰과 네이버 비밀번호가 들어 있고 다른 곳에 사본이 없을 수 있다. 지우기 전에 원본이 남아 있는지 확인한다

## Failure Modes

| 증상 | 원인 | 조치 |
|---|---|---|
| `FAIL ... not listening` | 서버가 시작하다 죽었거나, 다른 프로세스가 포트를 잡고 있다 | 로그 폴더의 서버 로그를 본다. 포트를 잡은 프로세스는 `ss -ltnp` 나 `Get-NetTCPConnection -LocalPort <port>` 로 찾는다 |
| Windows 에서 세 포트를 모두 `wslrelay` 가 잡고 있다 | WSL 에 이미 설치돼 있다 | Windows 설치를 멈추고 WSL 설치를 같이 쓴다 |
| `FAIL ... listening beyond 127.0.0.1` | 업스트림 기본값이 바뀌었거나, `env` 를 손으로 바꿨다 | `servers.json` 의 바인딩 주소를 되돌리고 다시 설치한다 |
| `uv checksum mismatch` | 내려받다 깨졌거나, 파일이 바뀌었다 | 다시 실행한다. 계속 나오면 체크섬을 고치지 말고 알린다 |
| `systemd user session is not running` | lingering 이 꺼진 기계에서 로그인 셸이 아닌 곳에서 실행했다 | `loginctl enable-linger $USER` 후 다시 로그인한다 |
| Windows 에서 네이버 서버가 DACL 이나 소유자 오류로 끝난다 | 관리자 권한 없이 상태 파일을 고치거나 바꿨다 | 설치를 다시 실행한다. 소유자와 ACL 을 다시 맞춘다 |
| Google 도구가 인증 URL 을 돌려준다 | 토큰이 없거나 취소됐다 | [google-oauth.md](google-oauth.md) |
