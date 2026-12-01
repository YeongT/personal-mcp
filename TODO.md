# TODO

## Priority

### High

- [ ] **Windows install smoke**: run the install smoke workflow and get it green on the Windows runner
  - 변경 범위: windows / CI
  - 완료 기준: `Install smoke` workflow passes both jobs, then the "has not completed a run" sentence in the service contract is removed
- [ ] **Windows host install**: run the installer on the maintainer's Windows host and switch its Claude Code, opencode and Codex entries to the endpoints
  - 변경 범위: ops
  - 완료 기준: every client on the host lists the three servers' tools from a new session

### Medium

- [ ] **First release**: tag `v0.1.0` once the Windows smoke is green
  - 완료 기준: the release lists the zip, the tarball and `SHA256SUMS`
- [ ] **Skip push checks on tags**: the release workflow reruns CI even when the tagged commit already passed it on `master`
  - 완료 기준: the release run skips the CI jobs for a commit with a green `CI` run and still runs the install smoke

### Low

- [ ] **arm64**: installers reject anything but x86_64
  - 완료 기준: Linux and Windows arm64 assets are pinned in `toolchain.json` and covered by the smoke workflow

---

## Notes

- **Playwright**: stays outside this repository. It is a general browser tool without a personal account
