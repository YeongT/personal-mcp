# personal-mcp

메일과 캘린더처럼 개인 계정에 붙는 MCP 서버를 서버마다 하나씩 상주 서비스로 띄운다. 에이전트 클라이언트가 세션마다 서버를 새로 띄우지 않고 이미 떠 있는 프로세스 하나에 같이 붙는다.

업스트림 서버 코드는 고치지 않는다. 이 레포가 갖는 것은 버전 조합, 서비스 정의, 파일 권한, 클라이언트 연결 방법이다. 클라이언트의 요청은 각 서버로 바로 가고 이 레포는 그 경로에 끼지 않는다.

| 서버 | 업스트림 패키지 | 서비스 | 주소 |
|---|---|---|---|
| Gmail | `workspace-mcp` | `personal-mcp-gmail` | `http://127.0.0.1:18100/mcp` |
| Google Calendar | `workspace-mcp` | `personal-mcp-calendar` | `http://127.0.0.1:18200/mcp` |
| 네이버 메일 | `mcp-email-server` | `personal-mcp-naver-mail` | `http://127.0.0.1:9557/mcp` |

모든 주소는 `127.0.0.1` 에서만 열리고 MCP 단의 인증이 없다. 같은 기계에서 도는 프로세스라면 누구든 호출할 수 있다.

## 플랫폼

| 플랫폼 | 실행 방식 | 설치 |
|---|---|---|
| Linux x86_64, WSL 포함 | 내 계정의 systemd 사용자 유닛 | `linux/install.sh` |
| Windows x64 | Windows 서비스. 서버마다 전용 가상 계정 | 관리자 PowerShell 에서 `windows/install.ps1` |

두 설치 스크립트 모두 버전이 고정된 `uv` 를 내려받아 체크섬을 검증하고 해시가 박힌 잠금 파일로 각 서버를 설치한다. 미리 깔아 둘 것은 없다.

WSL 이 있는 Windows PC 라면 WSL 에만 설치한다. WSL 이 루프백 포트를 Windows 의 `127.0.0.1` 로 중계하기 때문에, Windows 클라이언트도 같은 주소로 WSL 의 서버에 붙는다. 이때 Windows 에도 설치하면 포트가 겹쳐서 설치가 실패한다.

## 빠른 시작

Linux:

```bash
./linux/install.sh
```

Windows, 관리자 PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1
```

처음 설치할 때 `~/.google-mcp` 와 `~/.naver-mcp` 에 있는 자격증명을 복사해 온다. 끝나면 서버마다 한 줄씩 결과를 찍는다. 다시 실행하면 그 자리에서 업그레이드되고 이미 가져온 상태는 그대로 남는다.

그다음 클라이언트를 이 주소로 연결한다. 연결 방법, 첫 로그인, 업그레이드는 런북에 있다.

## 문서

[docs/README.md](docs/README.md) 에서 시작한다.

## 라이선스

MIT. 업스트림 서버는 각자의 라이선스를 따른다. 이 레포는 그 패키지를 재배포하지 않는다. 설치할 때 PyPI 에서 직접 받는다.
