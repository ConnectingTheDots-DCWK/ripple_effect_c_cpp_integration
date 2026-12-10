# ripple_effect_c_cpp_integration

The C and C++ bindings of the Ripple Effect engine: a CMake project that
fetches the engine's C ABI as a released binary and adds a header-only C++17
layer over it. **The engine is not built here.** It is released from the
private `ripple_effect` repository as `engine-v<version>` in the public
`ripple_engine_releases`, and this repository pins one (`engine.json`). Why
the C ABI is shaped as it is lives in that repository, as ADR
*the-engine-speaks-c* and *docs/internals/integrating-a-host.md* §11; neither
is repeated here.

| | |
| --- | --- |
| `include/ripple/ripple.hpp` | The C++17 layer, header-only: handles, `Value`, the `Effect` variant, errors or `Result<T>`, `Speaker`, `SoundscapeDriver`, `Player`. *ripple/ripple.h* is not here: it comes with the engine archive. |
| `cmake/RippleEngine.cmake` | Where the engine comes from: the pinned release (verified by digest), `RIPPLE_ENGINE_DIR`, or `RIPPLE_ENGINE_TREE` (cargo, UNVERIFIED). Picks the triple from the toolchain. |
| `cmake/RippleImport.cmake` | `Ripple::engine` from an unpacked archive, shared by the build tree and the installed config — the one file that knows the archive's layout. |
| `cmake/RippleInstall.cmake`, `RippleEffectConfig.cmake.in` | `cmake --install` and `find_package(RippleEffect 1.6)`. |
| `engine.json`, `engine-signing.pub` | The pin — the version, the key and every C archive's digest — and the key the manifest is checked against, a copy of *packages/ripple_native/native/engine-signing.pub* there. |
| `tool/pin-engine.sh` | Writes the pin from a release's signed manifest, or (`--verify`) checks the committed one is one. |
| `tests/` | The conformance suite through `Session` and `Player`, a C99 program, the no-exceptions build, the soundscape driver, the Player's own clock, the values. |
| `examples/` | Terminal players in C and in C++ over any bundle folder. |
| `docs/speaker.md`, `docs/consuming.md` | The public speaker contract, and the three ways a project takes this one. |
| `tool/check.sh` | The one definition of green: the hooks, every CI leg and a person run it. |

Read before working there:
- `include/ripple/CLAUDE.md` (mandatory for the C++ layer): the decisions behind `ripple.hpp`, its traps, and what is deliberately left out.
- `tests/CLAUDE.md` (mandatory before calling a change done): the presets to run, and what the suite proves.
- `cmake/CLAUDE.md` (mandatory for CMake and platform work): the platform traps (Emscripten, iOS, presets).
- `.github/CLAUDE.md` (maintainers): cutting a release.

## Environment

A C99/C++17 compiler: GCC or Clang on Linux, Apple Clang, MSVC (from a
developer prompt, for the presets' Ninja). Every other tool is pinned in
`mise.toml` — CMake, Ninja, clang-format, cmake-format, TruffleHog,
pre-commit — and `mise install` puts the lot on a machine; `ctd-doctor` and
`mise run doctor` (`tool/doctor.sh`) check one and say how to fix what it
lacks. CMake's *floor* is not that pin: it is `cmake_minimum_required`
(3.24), what a consumer needs, and the platform floors are
`CMakePresets.json`'s.

A configure downloads the pinned engine
(`engine.json`) and checks its digest. `RIPPLE_ENGINE_TREE=<a ripple_effect
checkout>` is for an engine not yet released: it builds the engine's
`ripple-capi` in that tree with `cargo`, the one time cargo is needed, and
marks the result UNVERIFIED; the presets read it from the environment.

A commit pays for the secret scan (TruffleHog; a clone needs the binary),
codespell, and the clang-format and cmake-format checks — checked, never
applied. A push builds and tests on this machine's preset
(`tool/pre_push.json`) when there is an engine to build against.

- **clang-format 18 has no `Language: C`**: one style formats both, Allman.
