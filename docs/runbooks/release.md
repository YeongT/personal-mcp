# 릴리스

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | maintainers |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-02 |

## Purpose

고정해 둔 버전을 올리고 릴리스 압축 파일을 게시한다.

## Preconditions

- `master` 의 CI 가 초록이다
- 어느 자리를 올릴지 [서비스 계약](../spec/01-service-contract.md#버전-규칙) 의 표로 정했다

## Inputs And Access

- 레포 push 권한. 게시는 릴리스 워크플로가 워크플로 토큰으로 한다
- 다시 잠그기 위한 로컬 `uv`

## Procedure

### 업스트림 서버 올리기

1. 그 프로젝트의 `pyproject.toml` 에서 고정 버전을 고친다
2. 다시 잠근다: `uv lock --project servers/<project>`
3. 로컬에서 Linux 설치를 돌려 모든 서버가 `ok` 를 찍는지 본다
4. `pyproject.toml` 과 `uv.lock` 을 한 커밋에 담는다

잠금 파일 안의 의존성은 Dependabot 이 매주 같은 형태의 PR 을 연다.

### uv 나 WinSW 올리기

1. 나온 지 2주 넘은 릴리스를 고른다
2. 업스트림 릴리스의 체크섬을 `toolchain.json` 에 옮긴다. WinSW 는 체크섬 파일을 내지 않으므로 직접 내려받아 해시를 구한다
3. 커밋한다

### 게시

1. `VERSION` 을 `X.Y.Z` 로 바꾸고 `chore: bump version to vX.Y.Z` 로 커밋한다
2. `master` 를 push 한 다음 태그 `vX.Y.Z` 를 push 한다. `-beta.N` 을 붙이면 사전 릴리스로 나간다
3. 릴리스 워크플로가 태그와 `VERSION` 을 대조하고 CI 와 Linux · Windows 설치 스모크를 돌린 다음, zip · tar.gz · `SHA256SUMS` 를 게시한다

## Verification

태그의 GitHub Release 에 파일 세 개가 있고 내려받은 압축 파일로 `sha256sum -c SHA256SUMS` 가 통과한다.

## Rollback

게시된 태그는 지우거나 옮기지 않는다. 다음 패치 버전으로 고쳐 나간다.

## Failure Modes

| 증상 | 원인 | 조치 |
|---|---|---|
| `VERSION (...) does not match tag` | 버전 커밋보다 태그를 먼저 밀었다 | 게시되지 않은 태그를 지우고 버전 커밋을 push 한 다음 다시 태그한다 |
| `uv lock --check` 실패 | 다시 잠그지 않고 `pyproject.toml` 만 고쳤다 | 다시 잠그고 커밋한다 |
| Windows 스모크 실패 | 설치 스크립트가 퇴보했거나 업스트림이 Windows 에서 바뀌었다 | job 이 찍은 서비스 로그를 읽고 고쳐 나간다 |
