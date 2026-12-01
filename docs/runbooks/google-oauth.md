# Google OAuth

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | operators |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-02 |

## Purpose

Gmail 서버와 Calendar 서버가 쓰는 Google OAuth 클라이언트를 준비하고 처음 로그인하거나 다시 로그인한다.

## Preconditions

- Gmail API 와 Google Calendar API 를 켠 Google Cloud 프로젝트가 있다
- OAuth 클라이언트 유형이 **웹 애플리케이션** 이다

## Inputs And Access

| 입력 | 두는 곳 |
|---|---|
| OAuth 클라이언트 JSON | 첫 설치 전에는 `~/.google-mcp/client_secret.json`. 그 뒤로는 서버의 상태 폴더 |
| 승인된 리디렉션 URI | Cloud Console 의 OAuth 클라이언트 |

## Procedure

1. Cloud Console 에서 Google 서버 포트마다 승인된 리디렉션 URI 를 하나씩 추가하고 저장한다.

   ```text
   http://localhost:18100/oauth2callback
   http://localhost:18200/oauth2callback
   ```

   콘솔 안내대로 반영까지 5분에서 몇 시간이 걸릴 수 있다.
2. 클라이언트 JSON 을 내려받아 [install.md](install.md) 의 가져오기 경로에 두고 설치한다
3. 클라이언트에서 로그인한다. 서버의 `start_google_auth` 도구를 부르거나, 아무 도구나 불러서 돌려받은 인증 URL 을 따라간다. URL 은 서비스가 도는 기계의 브라우저에서 연다. Google 이 서버 자신의 포트로 리디렉트하고 서버가 토큰을 상태 폴더에 저장한다
4. 나머지 Google 서버도 같은 순서로 한다. 서버마다 토큰을 따로 갖기 때문에 Gmail 과 Calendar 를 서로 다른 Google 계정으로 쓸 수 있다

다시 로그인할 때도 순서는 같다. 토큰 갱신은 리디렉션 URI 를 쓰지 않으므로, 포트를 바꿔도 영향은 다음 로그인에만 있다.

## Verification

로그인한 계정 주소로 Gmail 라벨 목록이나 캘린더 목록처럼 읽기만 하는 도구를 불러 본다.

## Rollback

Google 계정의 보안 설정에서 이 앱의 접근 권한을 취소한다. 그러면 다음 호출부터 서버가 인증 URL 을 돌려준다.

## Failure Modes

| 증상 | 원인 | 조치 |
|---|---|---|
| `redirect_uri_mismatch` | 포트가 등록되지 않았거나, 콘솔 변경이 아직 반영되지 않았다 | 1단계의 URI 를 정확히 등록하고 기다린다 |
| 브라우저가 `localhost:<port>` 에 닿지 않는다 | 다른 기계의 브라우저에서 열었거나, 서비스가 멈춰 있다 | 서비스가 도는 기계의 브라우저에서 로그인한다 |
| 다른 계정으로 로그인됐다 | 브라우저가 지금 로그인된 Google 세션을 골랐다 | 권한을 취소하고 계정을 직접 골라 다시 로그인한다 |
