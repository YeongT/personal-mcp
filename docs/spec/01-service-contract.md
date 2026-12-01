# 서비스 계약

| Field | Value |
|-------|-------|
| Type | technical-design |
| Audience | maintainers / operators / reviewers |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-02 |

## Requirement

한 기계에서 Claude Code, opencode, Codex 처럼 여러 에이전트 클라이언트를 함께 쓰는 사람이 있다. 메일과 캘린더 MCP 서버를 모든 클라이언트에서 쓰고 싶지만 세션이 열릴 때마다 서버가 하나씩 더 뜨는 건 원하지 않는다.

그래서 서버는 하나씩만 돈다. 서버는 기계나 로그인 세션과 함께 시작하고, 죽으면 다시 뜬다. 같은 기계에서만 닿는다.

같은 서버 묶음을 Linux 와 Windows 에서 릴리스 압축 파일 하나로 설치할 수 있어야 한다. 설치는 스크립트 하나를 실행하면 끝나고 업그레이드는 새 릴리스의 같은 스크립트를 다시 실행하면 된다.

## Contract

### 매니페스트

`servers.json` 이 서버 묶음을 정의한다. 항목마다 다음 필드를 갖는다.

| 필드 | 뜻 |
|---|---|
| `id` | 짧은 이름. 상태 폴더와 로그 폴더 이름이 된다 |
| `service` | 두 플랫폼 공통의 서비스 이름. Windows 에서는 가상 계정 `NT SERVICE\<service>` 의 이름이기도 하다 |
| `display_name` | 사람이 읽는 서비스 이름 |
| `client_name` | 클라이언트 설정에 쓰는 MCP 서버 이름. 도구 이름이 여기서 나오므로 릴리스가 바뀌어도 그대로 둔다 |
| `project` | `servers/` 아래 폴더 이름. 그 폴더의 `pyproject.toml` 과 `uv.lock` 이 실행 환경을 정한다 |
| `command` | 그 환경 안의 콘솔 스크립트 |
| `args` | 명령 인자 |
| `port` | `127.0.0.1` 의 TCP 포트 |
| `env` | 프로세스 환경변수 |
| `import` | 첫 설치 때 복사해 올 상태. 키는 상태 폴더 안의 이름이고 값은 원본 경로다. 값의 `~` 는 가져오기 기준 폴더로 바뀐다 |

`args` 와 `env` 값에는 자리표시자 `{port}` · `{state}` · `{logs}` 를 쓸 수 있고 설치할 때 실제 값으로 바뀐다. 경로는 `/` 로 적는다. Windows 설치 스크립트가 치환한 경로의 `/` 를 `\` 로 고친다.

`toolchain.json` 은 Python 마이너 버전, `uv` 버전과 플랫폼별 파일의 SHA-256, WinSW 버전과 그 SHA-256 을 고정한다.

`VERSION` 은 릴리스 버전을 `X.Y.Z` 로 담는다. 릴리스 태그는 `vX.Y.Z` 이고 뒤에 사전 릴리스 접미사가 붙을 수 있다. 태그의 숫자 부분은 `VERSION` 과 같아야 한다.

### 실행 환경

`servers/` 아래 폴더는 모두 `package = false` 인 uv 가상 프로젝트다. `pyproject.toml` 은 업스트림 서버를 정확히 한 버전으로, `requires-python` 을 마이너 버전 하나로 고정한다. `uv.lock` 은 전이 의존성 전부를 파일 해시까지 고정한다.

설치 스크립트는 `uv sync --frozen` 으로 설치한다. 잠금 파일과 정확히 같은 환경이 만들어지지 않으면 설치는 실패한다.

`project` 가 같은 서버들은 실행 환경 하나를 함께 쓴다.

### 네트워크

- 모든 서버는 매니페스트 포트로 `127.0.0.1` 에 바인딩한다. 다른 주소에 바인딩하면 계약 위반이고 설치 스크립트가 검증 단계에서 실패한다
- 포트는 고정이다. 옆 포트로 넘어가는 폴백은 없다
- Google OAuth 는 `http://localhost:<port>/oauth2callback` 으로 리디렉트한다. OAuth 클라이언트에는 Google 서버 포트마다 이 URI 가 등록돼 있어야 한다
- 주소는 streamable HTTP 의 `/mcp` 다. MCP 단의 인증은 없다. 경계는 루프백 인터페이스 하나다
- WSL 은 WSL 안에서 루프백에 열린 포트를 Windows 의 `127.0.0.1` 로 중계한다. 반대 방향은 중계하지 않는다. WSL 이 있는 Windows PC 에서는 WSL 에 설치한 서비스를 Windows 클라이언트도 같은 주소로 쓰고 Windows 에는 설치하지 않는다

### Linux 배치

| 경로 | 내용 | 권한 |
|---|---|---|
| `$XDG_DATA_HOME/personal-mcp` | `uv`, 관리형 Python, 실행 환경 | 사용자 |
| `$XDG_STATE_HOME/personal-mcp/<id>` | 가져온 자격증명, 토큰, 첨부파일 | 폴더 `0700`, 파일 `0600` |
| `$XDG_STATE_HOME/personal-mcp/logs/<id>` | 서버 로그 | `0700` |
| `$XDG_CONFIG_HOME/systemd/user/<service>.service` | 생성된 유닛 | 사용자 |

앞의 두 루트는 `PERSONAL_MCP_DATA` 와 `PERSONAL_MCP_STATE` 로 바꿀 수 있다. 유닛은 `Restart=on-failure`, `UMask=0077`, `NoNewPrivileges=yes` 로 돌고 `default.target` 에 걸린다.

### Windows 배치

모든 것이 루트 하나 아래에 있다. 기본 루트는 `%ProgramData%\personal-mcp` 다.

| 경로 | 소유자 | 권한 |
|---|---|---|
| 루트 | Administrators | 상속을 끊는다. Administrators 와 SYSTEM 은 모든 권한. 서비스 계정마다 이 폴더에만 특성 읽기 · 사용 권한 읽기 · 동기화 |
| `app` | Administrators | 루트에서 상속하고 서비스 계정마다 읽기 · 실행을 더한다. `uv`, Python, 실행 환경, WinSW 가 들어 있다 |
| `state` | Administrators | 루트에서 상속하고 서비스 계정마다 이 폴더에만 특성 읽기 · 사용 권한 읽기 · 동기화 |
| `logs\<id>` | Administrators | 그 서버의 계정에만 수정 권한을 더한다 |
| `state\<id>` 와 그 아래 모든 항목 | 그 서버의 계정 | 항목마다 상속을 끊는다. 그 계정과 Administrators, SYSTEM 은 모든 권한 |

- `app` 아래 어떤 경로도 Everyone · Authenticated Users · Users 에 쓰기 권한을 주지 않는다. 설치 스크립트가 ACL 을 다시 읽어 확인하고 하나라도 있으면 실패한다
- 각 서비스는 `NT SERVICE\<service>` 계정으로 돌고 서비스 SID 종류는 unrestricted 다. 이 계정은 비밀번호가 없고 사용자 프로필에 접근하지 못한다
- `state\<id>` 는 서비스 계정이 소유하고 그 아래 항목마다 보호된 DACL 을 건다. `mcp-email-server` 는 다른 주체가 소유하거나 쓸 수 있는 설정 파일을 읽지 않는다
- `mcp-email-server` 는 설정 파일까지 가는 경로의 폴더를 하나씩 열어 소유자와 DACL 을 확인한다. 그래서 루트와 `state` 에 위의 세 권한이 필요하다. `CreateFile` 은 동기화 권한을 늘 함께 요청하므로, 특성 읽기와 사용 권한 읽기만으로는 거부된다
- `TEMP` 와 `TMP` 는 `state\<id>\tmp` 를 가리킨다
- WinSW 가 서버마다 붙는다. 서버가 죽으면 10초 뒤에 다시 띄우고 부팅할 때 자동으로 시작한다

### 가져오기

설치할 때 `import` 항목마다 상태 폴더에 대상이 아직 없으면 원본을 복사한다. 이미 있는 대상은 덮어쓰지 않는다. 실행 중인 서버가 갱신한 토큰이 재설치 뒤에도 남는 이유다.

원본이 없으면 그 사실을 출력하고 넘어간다. 그 서버는 해당 상태 없이 뜨고 로그인을 요청한다.

가져오기 기준 폴더는 설치를 실행한 사용자의 홈이다. Linux 는 `PERSONAL_MCP_IMPORT_HOME`, Windows 는 `-ImportHome` 으로 바꾼다.

원본 파일은 그 자리에 남는다.

### 설치 스크립트 동작

- 몇 번을 다시 실행해도 결과가 같다. 실행할 때마다 지금 매니페스트를 적용하고 유닛이나 서비스 정의를 다시 쓰고 모든 서버를 다시 시작한다
- Windows 에서는 실행 환경을 맞추기 전에 서비스를 먼저 멈춘다. 실행 중인 프로그램의 파일은 잠겨 있다
- 내려받은 파일은 쓰기 전에 `toolchain.json` 의 체크섬과 대조한다. 다르면 설치를 멈춘다
- 마지막에 매니페스트의 모든 포트가 `127.0.0.1` 에서만 열려 있는지, MCP `initialize` 요청에 HTTP 200 으로 답하는지 확인한다. 하나라도 아니면 0 이 아닌 코드로 끝난다
- 제거하면 서비스와 실행 환경을 지우고 상태는 남긴다. Linux 는 `--purge`, Windows 는 `-Purge` 를 붙이면 상태까지 지운다

### 버전 규칙

릴리스 버전은 이전 릴리스를 설치해 둔 사람을 기준으로 SemVer 를 따른다.

| 바뀐 것 | 올리는 자리 |
|---|---|
| 업스트림 패치 릴리스, 의존성 보안 갱신 | PATCH |
| 서버 추가, 새 설치 매개변수, 업스트림의 새 도구 | MINOR |
| 포트 · 서비스 이름 · `client_name` · 매개변수 이름 변경, 업스트림 도구 삭제 | MAJOR |

`1.0.0` 전에는 깨지는 변경도 MINOR 를 올린다.

## Boundary

- 한 기계에서 설치 · 업그레이드 · 제거하는 절차 → [runbooks/install.md](../runbooks/install.md)
- 클라이언트 설정 → [runbooks/client-setup.md](../runbooks/client-setup.md)
- Google OAuth 클라이언트와 첫 로그인 → [runbooks/google-oauth.md](../runbooks/google-oauth.md)
- 고정 버전 올리기와 릴리스 → [runbooks/release.md](../runbooks/release.md)
- 도구 동작과 계정의 의미는 업스트림 서버가 갖는다
