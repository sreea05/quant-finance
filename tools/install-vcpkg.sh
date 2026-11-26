#!/usr/bin/env bash
# Install vcpkg at the commit pinned by "builtin-baseline" in cpp/vcpkg.json.
#
# Usage: tools/install-vcpkg.sh <destination>
#
# Used by CI and by cibuildwheel (inside the manylinux container) so every
# build resolves exactly the same dependency versions.
set -euo pipefail

dest=${1:?usage: install-vcpkg.sh <destination>}
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
baseline=$(sed -n 's/.*"builtin-baseline": *"\([0-9a-f]*\)".*/\1/p' "$repo_root/cpp/vcpkg.json")

if [[ -z "$baseline" ]]; then
    echo "error: no builtin-baseline found in cpp/vcpkg.json" >&2
    exit 1
fi

if [[ ! -d "$dest/.git" ]]; then
    git clone --quiet https://github.com/microsoft/vcpkg.git "$dest"
fi
git -C "$dest" fetch --quiet origin "$baseline"
git -C "$dest" checkout --quiet "$baseline"

case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*) (cd "$dest" && cmd //c bootstrap-vcpkg.bat -disableMetrics) ;;
    *) "$dest/bootstrap-vcpkg.sh" -disableMetrics ;;
esac

echo "vcpkg ready at $dest (baseline $baseline)"
