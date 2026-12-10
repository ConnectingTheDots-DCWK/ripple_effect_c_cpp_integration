# Releasing

Cutting a release of the bindings, which `.github/workflows/release.yml` does. Root: `../CLAUDE.md`.

A version is the contract's `MAJOR.MINOR` and its own `PATCH`, in
`project(VERSION)` in `CMakeLists.txt`.

- Pin the engine: `tool/pin-engine.sh <engine version>`, which verifies
  the signed manifest and writes every C archive's digest; commit
  `engine.json`.
- Run the presets on Linux, macOS and Windows locally — CI's matrix is the
  same — and the ASan one.
- Head `CHANGELOG.md`'s section `## <version>`, then dispatch **Release** on
  `main`. It refuses a version already tagged, one with no section and a pin
  that is not a signed release, builds and tests on the three platforms,
  then tags `v<version>` and creates the GitHub release with the source
  tarball and its `SHA256SUMS`. Nothing is published elsewhere.
