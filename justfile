cpp_dir   := "cpp"
py_dir    := "python"
venv_bin  := justfile_directory() / py_dir / ".venv" / "bin"
cmake_exe := venv_bin / "cmake"
ctest_exe := venv_bin / "ctest"

# List available recipes
default:
    @just --list

# ── Dependencies ──────────────────────────────────────────────────────────────

# Install all dependencies (uses $VCPKG_ROOT/vcpkg, never a vcpkg found on PATH)
install:
    cd {{py_dir}} && uv sync --locked
    cd {{cpp_dir}} && "${VCPKG_ROOT:?set VCPKG_ROOT to your vcpkg directory (see README)}/vcpkg" install --x-feature=tests
    uv run --project {{py_dir}} pre-commit install

# ── All checks ────────────────────────────────────────────────────────────────

# The debug build (coverage) runs before the release build, so the Python
# tests use the release extension.
[doc("Run every check CI runs; do this before opening a pull request")]
check: cpp-format-check py-format-check py-lint-check py-typecheck cpp-test-coverage cpp-test-release cpp-tidy py-stubs-check py-test-release py-test-coverage cpp-test-install cpp-test-asan cpp-test-tsan cpp-docs py-docs

# ── C++ build ─────────────────────────────────────────────────────────────────

# Build the C++ library and pybind11 bindings (debug)
cpp-build-debug:
    cd {{cpp_dir}} && "{{cmake_exe}}" --preset debug
    cd {{cpp_dir}} && "{{cmake_exe}}" --build --preset debug

# Build the C++ library and pybind11 bindings (release)
cpp-build-release:
    cd {{cpp_dir}} && "{{cmake_exe}}" --preset release
    cd {{cpp_dir}} && "{{cmake_exe}}" --build --preset release

# ── Testing ───────────────────────────────────────────────────────────────────

# Run C++ unit tests (debug)
cpp-test-unit-debug: cpp-build-debug
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset debug -L unit --output-junit test-results/unit.xml

# Run C++ unit tests (release)
cpp-test-unit-release: cpp-build-release
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset release -L unit --output-junit test-results/unit.xml

# Run C++ integration tests (debug)
cpp-test-integration-debug: cpp-build-debug
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset debug -L integration --output-junit test-results/integration.xml

# Run C++ integration tests (release)
cpp-test-integration-release: cpp-build-release
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset release -L integration --output-junit test-results/integration.xml

# Run all C++ tests (debug)
cpp-test-debug: cpp-test-unit-debug cpp-test-integration-debug

# Run all C++ tests (release)
cpp-test-release: cpp-test-unit-release cpp-test-integration-release

# Run C++ tests with coverage report (output: cpp/coverage/html/)
cpp-test-coverage: cpp-build-debug
    find {{cpp_dir}}/build/debug -name '*.gcda' -delete
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset debug --output-junit test-results/all.xml
    mkdir -p {{cpp_dir}}/coverage/html
    cd {{cpp_dir}} && "{{venv_bin}}/gcovr" --config gcovr/gcovr.cfg --root . --filter 'lib/src/' --filter 'lib/inc/' \
        --exclude-unreachable-branches --exclude-throw-branches --decisions \
        --html-template-dir gcovr/templates \
        --print-summary --html-details coverage/html/index.html --txt \
        --fail-under-line 100 --fail-under-branch 100 --fail-under-decision 100

# Run C++ tests under AddressSanitizer + UndefinedBehaviorSanitizer
cpp-test-asan:
    cd {{cpp_dir}} && "{{cmake_exe}}" --preset asan
    cd {{cpp_dir}} && "{{cmake_exe}}" --build --preset asan
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset asan --output-junit test-results/all.xml

# Run C++ tests under ThreadSanitizer
cpp-test-tsan:
    cd {{cpp_dir}} && "{{cmake_exe}}" --preset tsan
    cd {{cpp_dir}} && "{{cmake_exe}}" --build --preset tsan
    cd {{cpp_dir}} && "{{ctest_exe}}" --preset tsan --output-junit test-results/all.xml

# Build the C++ package (headers, static library, CMake config) into cpp/dist/ (local testing only)
cpp-build-pkg: cpp-build-release
    rm -rf {{cpp_dir}}/dist
    "{{cmake_exe}}" --install {{cpp_dir}}/build/release --component dev --prefix {{cpp_dir}}/dist

# Install the C++ library to a temp prefix and build cpp/test_package against it
cpp-test-install: cpp-build-release
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{cpp_dir}}
    triplet=$(sed -n 's/^VCPKG_TARGET_TRIPLET:STRING=//p' build/release/CMakeCache.txt)
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    "{{cmake_exe}}" --install build/release --component dev --prefix "$tmp/prefix"
    "{{cmake_exe}}" -S test_package -B "$tmp/build" -G Ninja \
        -DCMAKE_MAKE_PROGRAM="{{venv_bin}}/ninja" \
        -DCMAKE_PREFIX_PATH="$tmp/prefix;$PWD/vcpkg_installed/${triplet:?no VCPKG_TARGET_TRIPLET in build/release/CMakeCache.txt}"
    "{{cmake_exe}}" --build "$tmp/build"
    "$tmp/build/test_package"

# Run Python unit tests (debug)
py-test-unit-debug: cpp-build-debug
    cd {{py_dir}} && uv run pytest tests/unit/ -v

# Run Python unit tests (release)
py-test-unit-release: cpp-build-release
    cd {{py_dir}} && uv run pytest tests/unit/ -v

# Run Python integration tests (debug)
py-test-integration-debug: cpp-build-debug
    cd {{py_dir}} && uv run pytest tests/integration/ -v

# Run Python integration tests (release)
py-test-integration-release: cpp-build-release
    cd {{py_dir}} && uv run pytest tests/integration/ -v

# Run all Python tests (debug)
py-test-debug: py-test-unit-debug py-test-integration-debug

# Run all Python tests (release)
py-test-release: py-test-unit-release py-test-integration-release

# Run Python tests with coverage (output: python/coverage/html/)
py-test-coverage: cpp-build-release
    cd {{py_dir}} && uv run pytest tests/unit/ tests/integration/ -v --cov=quant_finance --cov-branch --cov-report=term-missing --cov-report=html:coverage/html --cov-fail-under=100

# ── Python package ───────────────────────────────────────────────────────────

# Build a Python wheel for this machine into python/dist/ (local testing only)
py-build-pkg:
    rm -rf {{py_dir}}/dist
    cd {{py_dir}} && uv build --wheel --python .venv/bin/python

# ── Type stubs ────────────────────────────────────────────────────────────────

stub_cmd := "uv run pybind11-stubgen quant_finance._core --exit-code"

# Regenerate the _core type stubs (src/quant_finance/_core/*.pyi)
py-stubs: cpp-build-release
    cd {{py_dir}} && rm -rf src/quant_finance/_core && PYTHONPATH=src {{stub_cmd}} -o src
    cd {{py_dir}} && uv run ruff format src/quant_finance/_core

# Check the committed _core type stubs match the compiled extension
py-stubs-check: cpp-build-release
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{py_dir}}
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    PYTHONPATH=src {{stub_cmd}} -o "$tmp"
    uv run ruff format --quiet "$tmp/quant_finance/_core"
    diff -ru src/quant_finance/_core "$tmp/quant_finance/_core" \
        || { echo "Stubs are out of date: run 'just py-stubs'"; exit 1; }

# Build portable wheels for this platform with cibuildwheel into wheelhouse/ (local testing only)
py-build-wheels *args:
    uvx cibuildwheel@4.3.5 {{args}} {{py_dir}}

# ── Lint / Format ─────────────────────────────────────────────────────────────

# Format Python code and sort imports (ruff)
py-format:
    cd {{py_dir}} && uv run ruff check --select I --fix src/ tests/
    cd {{py_dir}} && uv run ruff format src/ tests/

# Check Python formatting and import order (ruff)
py-format-check:
    cd {{py_dir}} && uv run ruff format --check src/ tests/
    cd {{py_dir}} && uv run ruff check --select I src/ tests/

# Fix Python lint issues (ruff)
py-lint-fix:
    cd {{py_dir}} && uv run ruff check --fix src/ tests/

# Check Python linting (ruff)
py-lint-check:
    cd {{py_dir}} && uv run ruff check src/ tests/

# Run Python type checker (mypy)
py-typecheck:
    cd {{py_dir}} && uv run mypy src/ tests/

# Format C++ code (clang-format)
cpp-format:
    "{{venv_bin}}/clang-format" -i -style=file:{{cpp_dir}}/.clang-format \
        $(git ls-files '{{cpp_dir}}/*.cpp' '{{cpp_dir}}/*.hpp')

# Check C++ formatting (clang-format)
cpp-format-check:
    "{{venv_bin}}/clang-format" --dry-run --Werror -style=file:{{cpp_dir}}/.clang-format \
        $(git ls-files '{{cpp_dir}}/*.cpp' '{{cpp_dir}}/*.hpp')

# Run clang-tidy on all C++ sources (uses the release compile_commands.json)
cpp-tidy: cpp-build-release
    cd {{cpp_dir}} && "{{venv_bin}}/clang-tidy" -p build/release --quiet $(git ls-files '*.cpp' ':!:test_package/*')

# ── Documentation ────────────────────────────────────────────────────────────

# Generate C++ API documentation (output: cpp/docs/build/)
cpp-docs:
    cd {{cpp_dir}} && doxygen docs/Doxyfile

# Generate Python API documentation (output: python/docs/build/)
py-docs:
    cd {{py_dir}} && uv run sphinx-build -W --keep-going -b html docs docs/build

# ── Clean ─────────────────────────────────────────────────────────────────────

# Remove everything the build and tools create (run `just install` afterwards)
clean:
    rm -rf {{cpp_dir}}/build {{cpp_dir}}/coverage {{cpp_dir}}/dist {{cpp_dir}}/docs/build {{cpp_dir}}/docs/xml {{cpp_dir}}/vcpkg_installed
    rm -rf {{py_dir}}/.venv {{py_dir}}/build {{py_dir}}/dist {{py_dir}}/coverage {{py_dir}}/.coverage {{py_dir}}/docs/build
    rm -rf {{py_dir}}/.mypy_cache {{py_dir}}/.pytest_cache {{py_dir}}/.ruff_cache {{py_dir}}/src/quant_finance/_core.*.so wheelhouse
    find {{py_dir}} -name __pycache__ -type d -prune -exec rm -rf {} +
