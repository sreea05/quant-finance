set shell := ["bash", "-euo", "pipefail", "-c"]

cpp_dir := "cpp"
py_dir := "python"
venv_bin := justfile_directory() / py_dir / ".venv" / "bin"
cmake_exe := venv_bin / "cmake"
ctest_exe := venv_bin / "ctest"

# List the recipes
default:
    @"{{ just_executable() }}" --justfile "{{ justfile() }}" --list --unsorted

# Install the Python tools and C++ libraries (uses $VCPKG_ROOT/vcpkg)
[group("setup")]
install:
    cd {{ py_dir }} && uv sync --locked
    cd {{ cpp_dir }} && "${VCPKG_ROOT:?set VCPKG_ROOT to your vcpkg directory (see README)}/vcpkg" install --x-feature=tests
    uv run --project {{ py_dir }} pre-commit install
    @echo "Installed: {{ py_dir }}/.venv/ (Python and dev tools), {{ cpp_dir }}/vcpkg_installed/ (C++ libraries)"

# Build the C++ library, tests and Python extension (preset: release, debug, asan or tsan)
[group("build and test")]
cpp-build preset="release":
    cd {{ cpp_dir }} && "{{ cmake_exe }}" --preset {{ preset }}
    cd {{ cpp_dir }} && "{{ cmake_exe }}" --build --preset {{ preset }}
    @echo "Build: {{ cpp_dir }}/build/{{ preset }}/"
    @if grep -q '^QF_BUILD_BINDINGS:BOOL=ON' {{ cpp_dir }}/build/{{ preset }}/CMakeCache.txt; then \
        echo "Python extension and type stubs: {{ py_dir }}/src/quant_finance/"; fi

# Build and run the C++ tests (preset: release, debug, asan or tsan; kind: unit or integration)
[group("build and test")]
cpp-test preset="release" kind="": (cpp-build preset)
    #!/usr/bin/env bash
    set -euo pipefail
    # The HTML report is written even when tests fail.
    cd {{ cpp_dir }}
    # Start the coverage counts (debug build only) from zero.
    find build/{{ preset }} -name '*.gcda' -delete
    results=build/{{ preset }}/test-results/{{ if kind == "" { "all" } else { kind } }}
    rm -f "$results.xml" "$results.html"
    status=0
    "{{ ctest_exe }}" --preset {{ preset }} \
        {{ if kind == "" { "" } else { "-L '^" + kind + "$'" } }} \
        --output-junit "$PWD/$results.xml" || status=$?
    if [[ -f "$results.xml" ]]; then
        "{{ venv_bin }}/python" "{{ justfile_directory() }}/tools/test_report.py" "$results.xml" "$results.html" \
            "C++ tests · {{ preset }} · {{ if kind == "" { "all" } else { kind } }}"
        echo "Test report: {{ cpp_dir }}/$results.html"
    fi
    exit "$status"

# Run the C++ tests (debug) with a coverage report (coverage must be 100%)
[group("build and test")]
cpp-test-coverage: (cpp-test "debug")
    #!/usr/bin/env bash
    set -euo pipefail
    # The report is written even when coverage is below 100%.
    cd {{ cpp_dir }}
    # Delete the objects and coverage notes of deleted sources, which gcovr
    # would otherwise report as uncovered.
    "{{ venv_bin }}/ninja" -C build/debug -t cleandead >/dev/null
    find build/debug -name '*.gcno' | while read -r f; do [[ -f "${f%.gcno}.o" ]] || rm -f "$f"; done
    rm -rf coverage/html && mkdir -p coverage/html
    status=0
    "{{ venv_bin }}/gcovr" --config gcovr/gcovr.cfg --root . --filter 'lib/src/' --filter 'lib/inc/' \
        --exclude-unreachable-branches --exclude-throw-branches --decisions \
        --html-template-dir gcovr/templates \
        --print-summary --html-details coverage/html/index.html --txt \
        --fail-under-line 100 --fail-under-branch 100 --fail-under-decision 100 || status=$?
    echo "Coverage report: {{ cpp_dir }}/coverage/html/index.html"
    exit "$status"

# Build (release) and run the Python tests (kind: unit or integration)
[group("build and test")]
py-test kind="": (cpp-build "release") (_pytest kind "false")

# Build (release) and run the Python tests with a coverage report (coverage must be 100%)
[group("build and test")]
py-test-coverage: (cpp-build "release") (_pytest "" "true")

# Run pytest (kind: unit, integration or both; coverage: true or false). The
# HTML test report, and the coverage report, are written even when tests fail.
_pytest kind coverage:
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{ py_dir }}
    results=test-results/{{ if kind == "" { "all" } else { kind } }}
    rm -f "$results.xml" "$results.html"
    {{ if coverage == "true" { "rm -rf coverage/html" } else { "" } }}
    status=0
    uv run pytest {{ if kind == "" { "tests/unit/ tests/integration/" } else { "tests/" + kind + "/" } }} -v \
        {{ if coverage == "true" { "--cov=quant_finance --cov-branch --cov-report=term-missing --cov-report=html:coverage/html --cov-fail-under=100" } else { "" } }} \
        -o junit_logging=all --junitxml="$results.xml" || status=$?
    if [[ -f "$results.xml" ]]; then
        "{{ venv_bin }}/python" "{{ justfile_directory() }}/tools/test_report.py" "$results.xml" "$results.html" \
            "Python tests · {{ if kind == "" { "all" } else { kind } }}"
        echo "Test report: {{ py_dir }}/$results.html"
    fi
    if [[ {{ coverage }} == true && -f coverage/html/index.html ]]; then
        echo "Coverage report: {{ py_dir }}/coverage/html/index.html"
    fi
    exit "$status"

# Coverage (a debug build) runs before the release build, so the Python tests
# use the release extension.
[doc("Run every check CI runs; do this before opening a pull request")]
[group("checks")]
check: cpp-format-check py-format-check py-lint-check py-type-check py-lock-check cpp-test-coverage cpp-test cpp-tidy py-stubs-check py-test py-test-coverage cpp-package py-package (cpp-test "asan") (cpp-test "tsan") cpp-docs py-docs

# Format the C++ code (clang-format)
[group("checks")]
cpp-format:
    "{{ venv_bin }}/clang-format" -i -style=file:{{ cpp_dir }}/.clang-format \
        $(git ls-files '{{ cpp_dir }}/*.cpp' '{{ cpp_dir }}/*.hpp')

# Check the C++ formatting (clang-format)
[group("checks")]
cpp-format-check:
    "{{ venv_bin }}/clang-format" --dry-run --Werror -style=file:{{ cpp_dir }}/.clang-format \
        $(git ls-files '{{ cpp_dir }}/*.cpp' '{{ cpp_dir }}/*.hpp')

# Check the C++ code (clang-tidy)
[group("checks")]
cpp-tidy: (cpp-build "release")
    cd {{ cpp_dir }} && "{{ venv_bin }}/clang-tidy" -p build/release --quiet $(git ls-files '*.cpp' ':!:test_package/*')

# Format the Python code and sort imports (ruff)
[group("checks")]
py-format:
    cd {{ py_dir }} && uv run ruff check --select I --fix src/ tests/ ../tools/ ../cpp/gdb/
    cd {{ py_dir }} && uv run ruff format src/ tests/ ../tools/ ../cpp/gdb/

# Check the Python formatting and import order (ruff)
[group("checks")]
py-format-check:
    cd {{ py_dir }} && uv run ruff format --check src/ tests/ ../tools/ ../cpp/gdb/
    cd {{ py_dir }} && uv run ruff check --select I src/ tests/ ../tools/ ../cpp/gdb/

# Fix Python lint findings (ruff)
[group("checks")]
py-lint-fix:
    cd {{ py_dir }} && uv run ruff check --fix src/ tests/ ../tools/ ../cpp/gdb/

# Check the Python code (ruff)
[group("checks")]
py-lint-check:
    cd {{ py_dir }} && uv run ruff check src/ tests/ ../tools/ ../cpp/gdb/

# Check the Python types (mypy)
[group("checks")]
py-type-check:
    cd {{ py_dir }} && uv run mypy src/ tests/ ../tools/

# Check python/uv.lock matches python/pyproject.toml
[group("checks")]
py-lock-check:
    cd {{ py_dir }} && uv lock --check

# Check the committed type stubs match the bindings
[group("checks")]
py-stubs-check: (cpp-build "release")
    #!/usr/bin/env bash
    set -euo pipefail
    # Every C++ build regenerates the stubs, so they are out of date exactly
    # when the build left them different from git.
    changes=$(git status --porcelain -- {{ py_dir }}/src/quant_finance/_core)
    if [[ -n "$changes" ]]; then
        echo "$changes"
        git diff -- {{ py_dir }}/src/quant_finance/_core
        echo "Stubs are out of date: the build regenerated them; commit the changes above"
        exit 1
    fi

# Build the C++ API docs (Doxygen)
[group("docs")]
cpp-docs:
    cd {{ cpp_dir }} && doxygen docs/Doxyfile
    @echo "C++ API docs: {{ cpp_dir }}/docs/build/index.html"

# Build the Python API docs (Sphinx)
[group("docs")]
py-docs:
    cd {{ py_dir }} && uv run sphinx-build -W --keep-going -b html docs docs/build
    @echo "Python API docs: {{ py_dir }}/docs/build/index.html"

# Build the C++ package zip for other CMake projects, and check it works
[group("packages")]
cpp-package:
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{ cpp_dir }}
    # Build the library alone in Release and Debug, then zip both with CPack
    # (see cpp/cmake/Packaging.cmake).
    rm -rf dist
    "{{ cmake_exe }}" --preset package
    "{{ cmake_exe }}" --build build/package --config Release
    "{{ cmake_exe }}" --build build/package --config Debug
    "{{ venv_bin }}/cpack" --config build/package/CPackConfig.cmake -C "Release;Debug"

    # Check: build cpp/test_package against the unzipped package, in both.
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    "{{ cmake_exe }}" -E chdir "$tmp" "{{ cmake_exe }}" -E tar xf "$PWD"/dist/*.zip
    triplet=$(sed -n 's/^VCPKG_TARGET_TRIPLET:STRING=//p' build/package/CMakeCache.txt)
    "{{ cmake_exe }}" -S test_package -B "$tmp/build" -G "Ninja Multi-Config" \
        -DCMAKE_MAKE_PROGRAM="{{ venv_bin }}/ninja" \
        -DCMAKE_PREFIX_PATH="$(echo "$tmp"/quant_finance-*);$PWD/vcpkg_installed/$triplet"
    for config in Release Debug; do
        "{{ cmake_exe }}" --build "$tmp/build" --config "$config"
        "$tmp/build/$config/test_package"
    done
    echo "C++ package: {{ cpp_dir }}/$(ls dist/*.zip)"

# --no-build-isolation builds with python/.venv, so uv.lock pins the build
# tools, as it does for the tests.
#
# The wheel works with the venv's Python version, on Linux systems at least as
# new as this one. For portable (manylinux) wheels, run cibuildwheel from the
# repository root (needs Docker; configured in python/pyproject.toml; last used
# with version 4.3.5):
#     uvx cibuildwheel python
[doc("Build a Python wheel for this machine")]
[group("packages")]
py-package:
    rm -rf {{ py_dir }}/dist
    cd {{ py_dir }} && uv build --wheel --no-build-isolation --python .venv/bin/python
    @echo "Python package: $(ls {{ py_dir }}/dist/*.whl)"

# Also deletes files your global git ignore file matches.
[doc("Delete everything .gitignore lists (then run `just install`)")]
[group("cleanup")]
clean:
    git clean -Xdf
