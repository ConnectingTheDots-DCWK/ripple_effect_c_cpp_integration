#!/usr/bin/env bash
# `mise run doctor`: this machine against what the repository needs and
# mise.toml does not pin, and the command that fixes each thing it lacks.
# `ctd-doctor` checks the rest: every mise.toml pin at its version, the git
# hooks installed, the Claude settings.
#
# It holds a machine to two tiers. **Required** is what working on this repository at all needs:
# a commit runs the hooks, a push runs the suite. A miss there fails. The rest
# belongs to one group (a platform, a maintainer's task) and only warns.
#
# It probes with mise's shims first on PATH, as the secret-scan hook puts
# them, and with mise's auto-install off: a shim installs a pin it lacks the
# first time it runs, and a check should report that rather than download it.
#
# The part above "This repository" is the same in every binding; below it is
# this one's list.
set -uo pipefail
cd "$(dirname "$0")/.."

shims="${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/shims"
[ -d "$shims" ] && PATH="$shims:$PATH"
export PATH MISE_AUTO_INSTALL=0

failed=0
fixes=()

have() { command -v "$1" > /dev/null 2>&1; }

# The first version-shaped string a command prints, or nothing.
version_of() { "$@" 2>&1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1; }

section() { printf '\n%s\n' "$1"; }

# row <ok 0|1> <required 0|1> <name> <detail> <fix>
row() {
  local mark='✓'
  if [ "$1" != 1 ]; then
    if [ "$2" = 1 ]; then mark='✗' && failed=1; else mark='!'; fi
    fixes+=("$5")
  fi
  printf '  %s %-30s %s\n' "$mark" "$3" "$4"
}

# tool <required> <name> <fix> <command> [args to print a version]
tool() {
  local required=$1 name=$2 fix=$3
  shift 3
  if have "$1"; then
    local found
    found=$(version_of "$@")
    row 1 "$required" "$name" "${found:-present}" "$fix"
  else
    row 0 "$required" "$name" missing "$fix"
  fi
}

# check <required> <name> <fix> <test...>
check() {
  local required=$1 name=$2 fix=$3
  shift 3
  if "$@" > /dev/null 2>&1; then row 1 "$required" "$name" '' "$fix"; else row 0 "$required" "$name" '' "$fix"; fi
}

report() {
  if [ ${#fixes[@]} -eq 0 ]; then
    printf '\nEverything this repository asks for is here.\n'
    return
  fi
  printf '\nTo fix:\n'
  printf '%s\n' "${fixes[@]}" | awk '!seen[$0]++ { print "  " $0 }'
  if [ "$failed" = 1 ]; then
    printf '\n✗ is needed to work on this repository at all; ! only by the group it is in.\n'
  fi
}

windows=0
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) windows=1 ;; esac

# --- This repository ----------------------------------------------------------

section required
if [ "$windows" = 1 ]; then
  tool 1 'MSVC (cl)' 'a Visual Studio developer prompt' cl
else
  tool 1 'C compiler (cc)' 'your package manager: gcc or clang' cc --version
  tool 1 'C++ compiler (c++)' 'your package manager: g++ or clang++' c++ --version
fi
# mise.toml pins pre-commit for unix only: on Windows it is pip's.
if [ "$windows" = 1 ]; then
  tool 1 pre-commit 'pip install pre-commit' pre-commit --version
fi

section 'pinning an engine (tool/pin-engine.sh)'
tool 0 curl 'your package manager: curl' curl --version
tool 0 xxd 'your package manager: xxd (vim-common)' xxd --version
openssl_major=$(have openssl && version_of openssl version | cut -d. -f1)
row "$([ "${openssl_major:-0}" -ge 3 ] && echo 1 || echo 0)" 0 'OpenSSL 3' "${openssl_major:+$(version_of openssl version)}" 'your package manager: openssl 3'

section emscripten
check 0 'an activated emsdk ($EMSDK)' 'source <emsdk>/emsdk_env.sh   (4.0 or later; docs/consuming.md)' have emcc

section android
check 0 'Android NDK ($ANDROID_NDK_HOME)' 'sdkmanager "ndk;<version>", then export ANDROID_NDK_HOME' test -d "${ANDROID_NDK_HOME:-/nonexistent}"

if [ "$(uname -s)" = Darwin ]; then
  section ios
  tool 0 Xcode 'the App Store' xcodebuild -version
fi

section 'an unreleased engine (RIPPLE_ENGINE_TREE)'
tool 0 cargo 'https://rustup.rs' cargo --version

report
exit "$failed"
