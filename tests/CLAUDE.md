# Verifying a change

How a change is shown to work: the presets, and what the suite in `tests/` proves. Root: `../CLAUDE.md`.

```sh
cmake --preset linux-clang && cmake --build --preset linux-clang && ctest --preset linux-clang
cmake --preset linux-asan  && cmake --build --preset linux-asan  && ctest --preset linux-asan
# and linux-gcc, linux-static, linux-no-python; macos-clang; windows-msvc
# iOS, on a Mac: the device leg only links; the simulator leg runs the suite on
# a booted simulator (xcrun simctl boot <a device>, then the preset's emulator):
cmake --preset ios-arm64     && cmake --build --preset ios-arm64
cmake --preset ios-simulator && cmake --build --preset ios-simulator && ctest --preset ios-simulator
# the web, from an activated emsdk (4.0 or later), run under node:
cmake --preset emscripten && cmake --build --preset emscripten && ctest --preset emscripten
# and emscripten-no-python
```

The suite plays every conformance fixture of the pinned release through
`Session` and through `Player`, in the configured variant: 33 with Python,
27 without, skipping 6 — counts asserted, and the engine asked, not the
configuration. The C99 program plays three: one to its end, one whose first
countdown it runs out, one that asks before it begins. Nineteen tests in all. **A test has to be able to fail**: the
suite was seen red with a passage's title written into its text, which
fails every fixture through both hosts.

**The soundscape driver is tested against a speaker that writes down what it
is told**, on a clock that is a number (`tests/driver/`): the fade-in rising,
a late voice starting later in its file by the latency times the rate, a
handover fading the old out over its own two seconds before the new opens, a
reported end letting a voice go while a stopped voice's late end is ignored,
mute, pause. Nothing here makes a sound, so **a speaker of somebody's own is
heard, not only tested**, with `examples/cpp_player`.

`clang-tidy` (`.clang-tidy`, trimmed, every warning an error) runs in CI on
the Clang leg over the tests and examples, which is where `ripple.hpp` is
instantiated.
