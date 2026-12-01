# Release

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | maintainers |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-01 |

## Purpose

Raise pinned versions and publish a release archive.

## Preconditions

- `master` is green in CI
- The version part to raise is chosen with the table in [the service contract](../spec/01-service-contract.md#versioning)

## Inputs And Access

- Push access to the repository. The release workflow publishes with the workflow token
- `uv` locally, for re-locking

## Procedure

### Raise an upstream server

1. Edit the exact version in that project's `pyproject.toml`
2. Re-lock: `uv lock --project servers/<project>`
3. Run the Linux install locally and confirm every server prints `ok`
4. Commit `pyproject.toml` and `uv.lock` together

Dependabot opens the same change weekly for dependencies inside each lock.

### Raise uv or WinSW

1. Pick a release that is at least two weeks old
2. Copy the asset checksums from the upstream release into `toolchain.json`. For WinSW, which publishes no checksum file, download the asset and hash it
3. Commit

### Publish

1. Set `VERSION` to `X.Y.Z` and commit it as `chore: bump version to vX.Y.Z`
2. Push `master`, then push the tag `vX.Y.Z`. A `-beta.N` suffix publishes a prerelease
3. The release workflow checks the tag against `VERSION`, runs CI and the install smoke on Linux and Windows, then publishes the zip, the tarball and `SHA256SUMS`

## Verification

The GitHub Release for the tag lists three assets, and `sha256sum -c SHA256SUMS` passes on the downloaded archives.

## Rollback

Do not delete or move a published tag. Fix forward with the next patch version.

## Failure Modes

| Symptom | Cause | Action |
|---|---|---|
| `VERSION (...) does not match tag` | Tag pushed before the version commit | Delete the unpublished tag, push the version commit, tag again |
| `uv lock --check` fails | `pyproject.toml` changed without re-locking | Re-lock and commit |
| Windows smoke fails | Installer regression or an upstream change on Windows | Read the service logs the job prints, then fix forward |
