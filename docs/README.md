# 문서

| 문서 | 소유 범위 |
|---|---|
| [spec/01-service-contract.md](spec/01-service-contract.md) | 매니페스트 필드, 포트와 바인딩, 플랫폼별 파일 배치와 권한, 가져오기와 설치 스크립트 동작, 버전 규칙 |
| [runbooks/install.md](runbooks/install.md) | 한 기계에 설치 · 업그레이드 · 제거 |
| [runbooks/client-setup.md](runbooks/client-setup.md) | Claude Code · opencode · Codex 를 주소에 연결 |
| [runbooks/google-oauth.md](runbooks/google-oauth.md) | Google OAuth 클라이언트, 리디렉션 URI, 로그인 |
| [runbooks/release.md](runbooks/release.md) | 고정 버전 올리기와 릴리스 게시 |

버전 · 포트 · 실행 환경의 원본은 `servers.json`, `toolchain.json`, `servers/` 아래의 잠금 파일이다. 문서는 이것들을 설명할 뿐이고 절차에 필요한 만큼만 값을 옮겨 적는다.
