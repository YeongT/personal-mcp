# 클라이언트 연결

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | operators |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-02 |

## Purpose

에이전트 클라이언트가 서버 프로세스를 직접 띄우지 않고 이미 떠 있는 서비스에 붙게 한다.

## Preconditions

- 설치 스크립트가 모든 서버에 `ok` 를 찍었다
- 클라이언트가 서비스와 같은 기계에서 돈다. WSL 이 있는 Windows PC 는 WSL 과 Windows 를 같은 기계로 본다. WSL 이 루프백 포트를 Windows 의 `127.0.0.1` 로 중계하므로 Windows 클라이언트도 아래 주소를 그대로 쓴다

## Inputs And Access

`servers.json` 에 정의된 서버별 주소:

| 클라이언트 이름 | URL |
|---|---|
| `google-gmail` | `http://127.0.0.1:18100/mcp` |
| `google-calendar` | `http://127.0.0.1:18200/mcp` |
| `naver-mail` | `http://127.0.0.1:9557/mcp` |

클라이언트 이름은 표에 적힌 그대로 쓴다. 클라이언트는 이 이름으로 도구 이름을 만들고 권한 허용 목록도 그 도구 이름으로 매칭한다.

## Procedure

이름이 같은 `command` 방식 항목이 있으면 아래 항목으로 바꾼다. 예전 항목에 붙어 있던 `env` 블록은 지운다. 거기 든 경로와 비밀값은 이제 클라이언트에 필요 없다.

### Claude Code

서버마다 사용자 범위로:

```bash
claude mcp remove <client-name> -s user
claude mcp add --transport http --scope user <client-name> <url>
```

### opencode

전역 `opencode.json` 의 `mcp` 키 아래:

```json
"google-gmail": { "type": "remote", "url": "http://127.0.0.1:18100/mcp" }
```

### Codex

`config.toml`:

```toml
[mcp_servers.google-gmail]
url = "http://127.0.0.1:18100/mcp"
```

## Verification

- Claude Code: `claude mcp get <client-name>` 이 `Connected` 를 보여 준다
- opencode: `opencode mcp list` 에서 서버가 연결됨으로 나온다
- 어느 클라이언트든 새 세션에서 서버의 도구 목록이 보인다. 바꾸기 전에 열어 둔 세션은 다시 시작할 때까지 예전 설정을 쓴다

## Rollback

예전 항목을 되살린다. 서비스를 그대로 둔 채 `command` 방식 항목을 되살리면, 로그인할 때 둘이 같은 포트를 두고 부딪힌다. 서비스를 지우거나 둘 중 하나만 남긴다.

## Failure Modes

| 증상 | 원인 | 조치 |
|---|---|---|
| 연결 거부 | 서비스가 멈춰 있다 | [install.md](install.md) 대로 서비스 상태를 본다 |
| Windows 클라이언트만 연결 거부 | WSL 이 아직 안 떴다 | WSL 을 한 번 열거나, Windows 로그인 때 WSL 을 깨우는 예약 작업을 둔다 |
| 열어 둔 세션에서 도구가 안 보인다 | 바꾸기 전에 연 세션이다 | 새 세션을 연다 |
