# TODO

## Priority

### High

- [ ] **Windows install smoke**: run the install smoke workflow and get it green on the Windows runner
  - Scope: windows / CI
  - Done when: `Install smoke` workflow passes both jobs, then the "has not completed a run" sentence in the service contract is removed
- [ ] **Windows host install**: run the installer on the maintainer's Windows host and switch its Claude Code, opencode and Codex entries to the endpoints
  - Scope: ops
  - Done when: every client on the host lists the three servers' tools from a new session

### Medium

- [ ] **First release**: tag `v0.1.0` once the Windows smoke is green
  - Done when: the release lists the zip, the tarball and `SHA256SUMS`
- [ ] **Skip push checks on tags**: the release workflow reruns CI even when the tagged commit already passed it on `master`
  - Done when: the release run skips the CI jobs for a commit with a green `CI` run and still runs the install smoke

### Low

- [ ] **arm64**: installers reject anything but x86_64
  - Done when: Linux and Windows arm64 assets are pinned in `toolchain.json` and covered by the smoke workflow

---

## Notes

- **Playwright**: stays outside this repository. It is a general browser tool without a personal account
