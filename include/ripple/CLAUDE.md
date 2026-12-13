# The C++ layer

The decisions behind the header-only C++17 layer in `include/ripple/`, and its traps. Root: `../../CLAUDE.md`.

## The decisions

- **The C header is the engine's and ships with it.** `ripple.h` is
  generated in the engine repository and carried in every
  `ripple-engine-c-*` archive; this repository never copies it, so the
  header a host compiles against is always the library's own.
- **The pin is the trust anchor at configure time.** CMake cannot check
  Ed25519, so `tool/pin-engine.sh` checks the manifest's signature when
  the pin moves and CI checks it on every run (`--verify`); a configure
  trusts the committed digests and refuses anything else.
- **`ripple.hpp` copies out of every batch.** An `Effect` owns its strings,
  and the C batch is freed before a verb returns. A host never holds an
  engine pointer through the C++ layer, and the cost is a copy per verb —
  turns, not frames.
- **One header for both error styles.** `Returns<T>` is `T` with exceptions
  and `Result<T>` without, so code reading results that way compiles both
  ways; the test `no_exceptions` builds with `-fno-exceptions` to hold it.
- **The driver and the player own no clock and no thread.** They read a
  `Clock` (steady by default, a number in tests) when the host calls
  `update()`; a game loop is the timer. A voice's reports are the one thing
  that may come from another thread, through `VoiceEvents`' locked inbox.
- **A countdown is the Player's, like a hold** (`campaign-host-api.md` §4b):
  it begins `after_ms` past the `Show` by the player's clock and runs out
  `timeout_ms` past when it was *due* to begin, not when a frame noticed. It
  is keyed on the visit, not the `Show` — `set_locale`, `permit` and
  `begin_countdown` keep it, every other verb and any other Turn drop it.
  The conformance suite turns it off (`countdowns = false`): a fixture's
  moves say when, and a countdown that ran out by itself would only ever
  take the default.
- **The time is pushed, before every verb.** `PlayerHandlers::moment` is
  asked and handed to `set_now` ahead of each verb that can step, because
  within one verb the engine's time does not move and it reads no clock of
  its own (§7a). Answers and stand-ins are not part of a save: a resumed
  session is told them again before it starts, as the suite does.
- **The driver is the host's half of the scheduler, and a speaker is only the
  sound** — ported from the JS binding's `SoundscapeDriver`, itself the
  editor's `SoundscapeMixer`. A new duty goes in the driver, or every
  speaker has to learn it.
- **A callback's handler table is the `Player`'s, host-side**
  (`campaign-host-api.md` §5b): the engine emits a name and an event kind,
  `ripple_callback_kind_name` spells the kind, and the lookup, the miss count
  and absorbing a throwing handler are here. A verb from inside a handler is
  refused (`Code::reentrant`), because the rest of the batch would arrive
  after the new one.
- **Ints are `int64_t`, Floats `double`**, and `Value`'s map is a vector of
  pairs, in order.

## Traps

- **A loop track is a fresh voice per pass.** Only a gapless `auto` bed is
  one looping voice; a test that expects `looping` on a `loop` track is wrong
  about the scheduler, not the driver.
- **A handover waits for the fade-out.** `tavern` fades over two seconds
  before `rain` opens; a check that looks too soon never sees rain at all.
- **`std::optional` checks under clang-tidy**: `bugprone-unchecked-optional-access`
  flags `.value()` too, which is why `Result<void>` keeps a flag rather than an
  optional.

## What is deliberately not here

- **A speaker.** See `docs/speaker.md` for why, and how to write one.
- **A package manager.** vcpkg and Conan are candidates; the package config's
  SameMinorVersion and the archive layout are what a port would build on.
- **Threads.** A handle is used by one caller at a time; a host that wants
  the engine off its main thread moves the handle there.
- **A re-test of the engine's rules.** The fixtures test the spelling.
