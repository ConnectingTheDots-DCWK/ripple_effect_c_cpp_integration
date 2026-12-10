#!/usr/bin/env bash
# The one definition of green, run by the hooks, by CI and by hand.
#
#   bash tool/check.sh                 format, then build and test on this machine's preset
#   bash tool/check.sh format          clang-format and cmake-format, checked, never applied
#   bash tool/check.sh pin             engine.json is a signed release (tool/pin-engine.sh --verify)
#   bash tool/check.sh test [preset]   configure, build and ctest one preset (default: this machine's)
#   bash tool/check.sh build <preset>  configure and build only, for the cross-compiled legs
#   bash tool/check.sh tidy <preset>   clang-tidy over the tests and examples of a built preset
#
# Locally every tool is mise.toml's, through tool/hook.sh (mise's shims first).
# In CI (`CI` set) the workflow has installed the same pins with mise-action,
# and the tools are the ones on PATH.
#
# A build needs an engine: the release engine.json pins, or RIPPLE_ENGINE_TREE
# naming a checkout. With neither, the build is skipped with a notice.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Every tool runs as `"${r[@]}" <tool>`. `env` rather than an empty array in
# CI: an empty array under `set -u` is an error in the bash 3.2 macOS ships.
if [[ -n "${CI:-}" ]]; then r=(env); else r=(bash tool/hook.sh); fi

die() {
  echo "check: $*" >&2
  exit 1
}

host_preset() {
  case "$(uname -s)" in
    Darwin) echo macos-clang ;;
    MINGW* | MSYS* | CYGWIN*) echo windows-msvc ;;
    *) echo linux-clang ;;
  esac
}

has_engine() {
  [[ -n "${RIPPLE_ENGINE_TREE:-}" ]] && return 0
  [[ "$("${r[@]}" jq -r '.archives.conformance.sha256' engine.json)" != null ]]
}

format() {
  git ls-files -z '*.c' '*.h' '*.cpp' '*.hpp' | xargs -0 "${r[@]}" clang-format --dry-run --Werror
  git ls-files -z 'CMakeLists.txt' '*/CMakeLists.txt' '*.cmake' | xargs -0 "${r[@]}" cmake-format --check
}

# Says so and fails when there is no engine to build against; callers skip.
engine_or_notice() {
  has_engine && return 0
  echo "::notice::engine.json pins no release and RIPPLE_ENGINE_TREE is unset; skipped the $1 build."
  return 1
}

configure_and_build() {
  local preset=$1
  "${r[@]}" cmake --preset "$preset" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON > /dev/null
  "${r[@]}" cmake --build --preset "$preset"
}

test_preset() {
  local preset=${1:-$(host_preset)}
  engine_or_notice "$preset" || return 0
  configure_and_build "$preset"
  "${r[@]}" ctest --preset "$preset"
}

# mise.toml's clang-tidy, never a system one: a newer LLVM reports more.
tidy() {
  local preset=${1:?usage: check.sh tidy <preset>}
  [[ -f "out/build/$preset/compile_commands.json" ]] || die "build $preset first: bash tool/check.sh test $preset"
  git ls-files -z 'tests/*.cpp' 'tests/*.c' 'examples/*.cpp' 'examples/*.c' \
    | xargs -0 "${r[@]}" mise exec -- clang-tidy -p "out/build/$preset" --quiet
}

case "${1:-all}" in
  all)
    format
    test_preset
    ;;
  format) format ;;
  pin) bash tool/pin-engine.sh --verify ;;
  test) test_preset "${2:-}" ;;
  build)
    preset=${2:?usage: check.sh build <preset>}
    if engine_or_notice "$preset"; then configure_and_build "$preset"; fi
    ;;
  tidy) tidy "${2:-}" ;;
  *) die "unknown step '$1'; see the header of tool/check.sh" ;;
esac
