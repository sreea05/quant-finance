set shell := ["bash", "-euo", "pipefail", "-c"]

cpp_dir := "cpp"
py_dir := "python"
venv_bin := justfile_directory() / py_dir / ".venv" / "bin"
cmake_exe := venv_bin / "cmake"
ctest_exe := venv_bin / "ctest"

# List available recipes
default:
    @"{{ just_executable() }}" --justfile "{{ justfile() }}" --list --unsorted

# Install all dependencies (uses $VCPKG_ROOT/vcpkg, never a vcpkg found on PATH)
[group("setup")]
install:
    cd {{ py_dir }} && uv sync --locked
    cd {{ cpp_dir }} && "${VCPKG_ROOT:?set VCPKG_ROOT to your vcpkg directory (see README)}/vcpkg" install --x-feature=tests
    uv run --project {{ py_dir }} pre-commit install

# Build the C++ library, its tests and the Python extension (preset: release, debug, asan or tsan)
[group("build and test")]
cpp-build preset="release":
    cd {{ cpp_dir }} && "{{ cmake_exe }}" --preset {{ preset }}
    cd {{ cpp_dir }} && "{{ cmake_exe }}" --build --preset {{ preset }}

# Writes the results to cpp/build/<preset>/test-results/<all|unit|integration>
# .xml and .html; the HTML is written even when tests fail.
[doc("Build, then run the C++ tests (preset: release, debug, asan or tsan; kind: unit, integration or both)")]
[group("build and test")]
cpp-test preset="release" kind="": (cpp-build preset)
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{ cpp_dir }}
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

# Run C++ tests with coverage report (output: cpp/coverage/html/)
[group("build and test")]
cpp-test-coverage: (cpp-build "debug")
    find {{ cpp_dir }}/build/debug -name '*.gcda' -delete
    cd {{ cpp_dir }} && "{{ ctest_exe }}" --preset debug --output-junit test-results/all.xml
    mkdir -p {{ cpp_dir }}/coverage/html
    cd {{ cpp_dir }} && "{{ venv_bin }}/gcovr" --config gcovr/gcovr.cfg --root . --filter 'lib/src/' --filter 'lib/inc/' \
        --exclude-unreachable-branches --exclude-throw-branches --decisions \
        --html-template-dir gcovr/templates \
        --print-summary --html-details coverage/html/index.html --txt \
        --fail-under-line 100 --fail-under-branch 100 --fail-under-decision 100

# Writes the results to python/test-results/<all|unit|integration>.xml and
# .html; the HTML is written even when tests fail.
[doc("Build (release), then run the Python tests (kind: unit, integration or both)")]
[group("build and test")]
py-test kind="": cpp-build
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{ py_dir }}
    results=test-results/{{ if kind == "" { "all" } else { kind } }}
    rm -f "$results.xml" "$results.html"
    status=0
    uv run pytest {{ if kind == "" { "tests/unit/ tests/integration/" } else { "tests/" + kind + "/" } }} -v \
        -o junit_logging=all --junitxml="$results.xml" || status=$?
    if [[ -f "$results.xml" ]]; then
        "{{ venv_bin }}/python" "{{ justfile_directory() }}/tools/test_report.py" "$results.xml" "$results.html" \
            "Python tests · {{ if kind == "" { "all" } else { kind } }}"
        echo "Test report: {{ py_dir }}/$results.html"
    fi
    exit "$status"

# Run Python tests with coverage (output: python/coverage/html/)
[group("build and test")]
py-test-coverage: cpp-build
    cd {{ py_dir }} && uv run pytest tests/unit/ tests/integration/ -v --cov=quant_finance --cov-branch --cov-report=term-missing --cov-report=html:coverage/html --cov-fail-under=100

# The debug build (coverage) runs before the release build, so the Python
# tests use the release extension.
[doc("Run every check CI runs; do this before opening a pull request")]
[group("checks")]
check: cpp-format-check py-format-check py-lint-check py-type-check cpp-test-coverage cpp-test cpp-tidy py-stubs-check py-test py-test-coverage cpp-package (cpp-test "asan") (cpp-test "tsan") cpp-docs py-docs

# Format C++ code (clang-format)
[group("checks")]
cpp-format:
    "{{ venv_bin }}/clang-format" -i -style=file:{{ cpp_dir }}/.clang-format \
        $(git ls-files '{{ cpp_dir }}/*.cpp' '{{ cpp_dir }}/*.hpp')

# Check C++ formatting (clang-format)
[group("checks")]
cpp-format-check:
    "{{ venv_bin }}/clang-format" --dry-run --Werror -style=file:{{ cpp_dir }}/.clang-format \
        $(git ls-files '{{ cpp_dir }}/*.cpp' '{{ cpp_dir }}/*.hpp')

# Run clang-tidy on all C++ sources (uses the release compile_commands.json)
[group("checks")]
cpp-tidy: cpp-build
    cd {{ cpp_dir }} && "{{ venv_bin }}/clang-tidy" -p build/release --quiet $(git ls-files '*.cpp' ':!:test_package/*')

# Format Python code and sort imports (ruff)
[group("checks")]
py-format:
    cd {{ py_dir }} && uv run ruff check --select I --fix src/ tests/ ../tools/
    cd {{ py_dir }} && uv run ruff format src/ tests/ ../tools/

# Check Python formatting and import order (ruff)
[group("checks")]
py-format-check:
    cd {{ py_dir }} && uv run ruff format --check src/ tests/ ../tools/
    cd {{ py_dir }} && uv run ruff check --select I src/ tests/ ../tools/

# Fix Python lint issues (ruff)
[group("checks")]
py-lint-fix:
    cd {{ py_dir }} && uv run ruff check --fix src/ tests/ ../tools/

# Check Python linting (ruff)
[group("checks")]
py-lint-check:
    cd {{ py_dir }} && uv run ruff check src/ tests/ ../tools/

# Run Python type checker (mypy)
[group("checks")]
py-type-check:
    cd {{ py_dir }} && uv run mypy src/ tests/ ../tools/

# Every C++ build regenerates the stubs (see cpp/bindings/CMakeLists.txt), so
# they are stale exactly when the build leaves them different from git.
[doc("Check the committed _core type stubs match the compiled extension")]
[group("checks")]
py-stubs-check: cpp-build
    #!/usr/bin/env bash
    set -euo pipefail
    changes=$(git status --porcelain -- {{ py_dir }}/src/quant_finance/_core)
    if [[ -n "$changes" ]]; then
        echo "$changes"
        git diff -- {{ py_dir }}/src/quant_finance/_core
        echo "Stubs are out of date: the build regenerated them; commit the changes above"
        exit 1
    fi

# Generate C++ API documentation (output: cpp/docs/build/)
[group("docs")]
cpp-docs:
    cd {{ cpp_dir }} && doxygen docs/Doxyfile

# Generate Python API documentation (output: python/docs/build/)
[group("docs")]
py-docs:
    cd {{ py_dir }} && uv run sphinx-build -W --keep-going -b html docs docs/build

# CPack builds the zip (see cpp/cmake/Packaging.cmake). Then it is checked by
# building cpp/test_package against nothing but the unzipped files.
[doc("Build a C++ package zip for use in another CMake project (cpp/dist/), and check it works")]
[group("packages")]
cpp-package: cpp-build
    #!/usr/bin/env bash
    set -euo pipefail
    cd {{ cpp_dir }}
    rm -rf dist
    "{{ venv_bin }}/cpack" --config build/release/CPackConfig.cmake
    zip=$(ls dist/*.zip)
    name=$(basename "$zip" .zip)

    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    "{{ cmake_exe }}" -E chdir "$tmp" "{{ cmake_exe }}" -E tar xf "$PWD/$zip"
    "{{ cmake_exe }}" -S test_package -B "$tmp/build" -G Ninja \
        -DCMAKE_MAKE_PROGRAM="{{ venv_bin }}/ninja" \
        -DCMAKE_PREFIX_PATH="$tmp/$name" \
        -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF >/dev/null
    for pkg in quant_finance Eigen3 spdlog fmt; do
        dir=$(sed -n "s/^${pkg}_DIR:PATH=//p" "$tmp/build/CMakeCache.txt")
        [[ "$dir" == "$tmp/$name/"* ]] \
            || { echo "error: $pkg was found outside the zip: ${dir:-not found}"; exit 1; }
    done
    "{{ cmake_exe }}" --build "$tmp/build" >/dev/null
    "$tmp/build/test_package"
    echo "C++ package: {{ cpp_dir }}/$zip ($(du -h "$zip" | cut -f1))"

# Build a Python wheel for this machine into python/dist/
[group("packages")]
py-build-pkg:
    rm -rf {{ py_dir }}/dist
    cd {{ py_dir }} && uv build --wheel --python .venv/bin/python

# Build portable manylinux wheels with cibuildwheel into wheelhouse/ (needs Docker)
[group("packages")]
py-build-wheels *args:
    uvx cibuildwheel@4.3.5 {{ args }} {{ py_dir }}

# git clean -X also deletes files ignored by your global git ignore file.
[doc("Delete everything .gitignore lists (run `just install` afterwards)")]
[group("cleanup")]
clean:
    git clean -Xdf
