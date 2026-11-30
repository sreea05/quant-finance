#!/usr/bin/env bash
# Doxygen input filter for lib/inc/quant_finance/version.hpp.in: replaces the
# CMake @PROJECT_VERSION*@ placeholders with the version in cpp/CMakeLists.txt,
# so the docs show the real values without needing a CMake build.
set -euo pipefail

cmake_lists="$(dirname "${BASH_SOURCE[0]}")/../CMakeLists.txt"
version=$(sed -n 's/^project(quant_finance VERSION \([0-9]*\.[0-9]*\.[0-9]*\).*/\1/p' "$cmake_lists")
IFS=. read -r major minor patch <<<"$version"

sed -e "s/@PROJECT_VERSION_MAJOR@/$major/" \
    -e "s/@PROJECT_VERSION_MINOR@/$minor/" \
    -e "s/@PROJECT_VERSION_PATCH@/$patch/" \
    -e "s/@PROJECT_VERSION@/$version/" \
    "$1"
