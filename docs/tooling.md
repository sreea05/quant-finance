# Tooling

The tooling in this repository: what each tool is for and how to run it.

Every command goes through [just](https://github.com/casey/just). Run `just` to
list them all. Each recipe is defined in the `justfile` at the repository root.

## Recipe names

Recipes start with the language (`cpp-` or `py-`). Then:

- **`-check` only checks; without it, the recipe fixes.** `just cpp-format`
  reformats the code; `just cpp-format-check` reports what would change.
- **Test recipes name the tests and the build:**
  `<cpp|py>-test[-unit|-integration]-<debug|release>`. For example,
  `just cpp-test-unit-debug` runs only the C++ unit tests, in a debug build.
  Leave out `-unit` / `-integration` to run both. `cpp-test-coverage`,
  `cpp-test-asan` and `cpp-test-tsan` use their own builds.
- **Test and package recipes build first**, so you never run tests against stale
  code.

## `just install`

Run it once after cloning, and again after pulling a change to
`python/uv.lock` or `cpp/vcpkg.json`. VS Code runs it for you each time you
open the folder (see [vscode.md](vscode.md#setup)). It:

1. Creates `python/.venv` with Python and every dev tool, at the exact
   versions in `python/uv.lock`.
2. Builds the C++ libraries listed in `cpp/vcpkg.json` into
   `cpp/vcpkg_installed/`, using the vcpkg at `$VCPKG_ROOT`. The first run can
   take several minutes; later runs reuse vcpkg's cache.
3. Installs the pre-commit git hook.

If the `builtin-baseline` in `cpp/vcpkg.json` changed, first move your vcpkg to
it with `tools/install-vcpkg.sh "$VCPKG_ROOT"`.

## Adding a dependency

Only add versions that are at least two weeks old.

**A C++ library:**

1. Add its vcpkg port name to `dependencies` in `cpp/vcpkg.json` (under
   `features.tests` if only the tests need it). Its version comes from the
   pinned `builtin-baseline`.
2. Run `just install`.
3. In `cpp/lib/CMakeLists.txt`, add `find_package(<Package> CONFIG REQUIRED)`
   and link its target to `quant_finance`: `PUBLIC` if its headers appear in
   our public headers, otherwise `PRIVATE`. (vcpkg prints both lines when it
   installs the library.)
4. Add `find_dependency(<Package> CONFIG)` to
   `cpp/cmake/quant_financeConfig.cmake.in`, even for a `PRIVATE` library:
   `quant_finance` is a static library, so projects that use it link its
   dependencies too.
5. Run `just cpp-test-install` to check that the installed package still works.

**A Python package** (from `python/`; commit both files it changes,
`pyproject.toml` and `uv.lock`):

| Needed by | Command | Version style |
|-----------|---------|---------------|
| Users of the package | `uv add 'numpy>=2.4'` | A minimum (`>=`), so users can upgrade |
| Development only (a tool) | `uv add --dev 'ruff==0.15.7'` | Exact (`==`), so everyone runs the same tool |

## Tools

| Tool | What it does here | Configured in |
|------|-------------------|---------------|
| **CMake** + Ninja | Builds the C++ library, tests and Python extension | `cpp/CMakeLists.txt`, `cpp/CMakePresets.json` |
| **vcpkg** | Downloads and builds the C++ libraries (Eigen, spdlog, gtest) | `cpp/vcpkg.json` |
| **uv** | Creates `python/.venv` with Python and every dev tool | `python/pyproject.toml`, `python/uv.lock` |
| **pybind11** | Turns the C++ library into the Python module `quant_finance._core` | `cpp/bindings/` |
| **scikit-build-core** | Builds the Python wheel by running CMake | `python/pyproject.toml` |
| **Google Test**, **pytest** | C++ and Python tests | `cpp/lib/tests/`, `python/tests/` |
| **gcovr**, **pytest-cov** | Test coverage (100% required) | `justfile`, `cpp/gcovr/gcovr.cfg` |
| **clang-format**, **ruff** | Formatting (C++, Python) | `cpp/.clang-format`, `python/ruff.toml` |
| **clang-tidy**, **ruff**, **mypy** | Static analysis (C++, Python lint, Python types) | `cpp/.clang-tidy`, `python/ruff.toml`, `python/mypy.ini` |
| **Sanitizers** (ASan, UBSan, TSan) | Find memory errors, undefined behaviour and data races in C++ | `cpp/CMakePresets.json` |
| **pybind11-stubgen** | Generates Python type hints (`.pyi`) for the C++ module | `justfile` |
| **Doxygen**, **Sphinx** | API documentation (C++, Python) | `cpp/docs/Doxyfile`, `python/docs/` |
| **pre-commit** | Checks formatting and lint on every `git commit` | `.pre-commit-config.yaml` |
| **cibuildwheel** | Builds portable Linux wheels (manylinux) | `python/pyproject.toml` |
| **GitHub Actions** | CI: checks, tests, wheel builds, docs builds | `.github/workflows/` |
| **Dependabot** | Opens weekly PRs to update Actions and Python packages | `.github/dependabot.yml` |

## Checks

Every check below must pass before merging. **`just check` runs them all**;
CI runs them too, and pre-commit runs the ✓ ones on each commit. To fix a
single failure, run its own command.

| Check | Command | pre-commit |
|-------|---------|:----------:|
| C++ formatting | `just cpp-format-check` (fix: `just cpp-format`) | ✓ |
| Python formatting | `just py-format-check` (fix: `just py-format`) | ✓ |
| Python lint | `just py-lint-check` (fix: `just py-lint-fix`) | ✓ |
| Python types | `just py-typecheck` | |
| C++ static analysis | `just cpp-tidy` | |
| Type stubs up to date | `just py-stubs-check` (fix: `just py-stubs`) | |
| C++ tests | `just cpp-test-release` | |
| Python tests | `just py-test-release` | |
| C++ coverage 100% | `just cpp-test-coverage` | |
| Python coverage 100% | `just py-test-coverage` | |
| Sanitizers | `just cpp-test-asan`, `just cpp-test-tsan` | |
| C++ package installs and links | `just cpp-test-install` | |
| Docs build without warnings | `just cpp-docs`, `just py-docs` | |

Compiler warnings are also errors in every `just` build and in `ci.yml`. Wheel
builds (`just py-build-pkg`, `just py-build-wheels`, `wheels.yml`) keep them as
warnings, so a newer compiler cannot break a package build.

## CI

| Workflow | Runs | Does |
|----------|------|------|
| `ci.yml` | Every PR and push to `main` | Formatting, lint, types, clang-tidy and stubs once; tests and the package check with GCC and Clang on Python 3.12, 3.13 and 3.14; coverage once (GCC, Python 3.13); both sanitizers |
| `wheels.yml` | Every PR and push to `main` | Builds manylinux wheels (x86_64, aarch64) and runs the Python tests against each one. Nothing is uploaded. |
| `docs.yml` | Every PR and push to `main` | Builds the C++ and Python docs (warnings fail the build). Nothing is published. |

## Build configurations

C++ builds use CMake presets. Each writes to `cpp/build/<preset>/`.

| Preset | Used for |
|--------|----------|
| `release` | Normal development and tests |
| `debug` | Debugging and coverage |
| `asan` / `tsan` | Sanitizer runs (C++ only, no Python module) |

## Packaging

Packages can be built locally for testing. Nothing is published to PyPI or any
other repository.

| Package | Command | Output |
|---------|---------|--------|
| C++ (headers, static library, CMake config) | `just cpp-build-pkg` | `cpp/dist/` |
| Python wheel for this machine | `just py-build-pkg` | `python/dist/` |
| Portable Python wheels (manylinux etc.) | `just py-build-wheels` (needs Docker) | `wheelhouse/` |

`just cpp-test-install` checks that the C++ package works, by building
`cpp/test_package/` against it.

## Editor (VS Code)

The repository includes VS Code settings in `.vscode/`. See
[vscode.md](vscode.md) for setup, running and debugging tests (C++ TestMate),
and inspecting Eigen matrices in the debugger.

## When something fails

| You see | Fix |
|---------|-----|
| `VCPKG_ROOT: set VCPKG_ROOT to your vcpkg directory`, or CMake: `Could not find a package configuration file provided by "GTest"` | `VCPKG_ROOT` is not set in this shell. Export it (see [Getting started](../README.md#getting-started)). |
| `The lockfile at uv.lock needs to be updated` | `python/pyproject.toml` changed without re-locking. Run `cd python && uv lock`, then commit `uv.lock`. |
| A commit is refused: `C++ format …Failed` or `Python format …Failed` | Run `just cpp-format` / `just py-format` (and `just py-lint-fix` for lint), `git add` the changes, and commit again. |
| `Failed minimum line coverage (got …)`, or `Required test coverage of 100% not reached` | Add tests for the uncovered lines. The report lists them: open `cpp/coverage/html/index.html` or `python/coverage/html/index.html`. |
| `Stubs are out of date: run 'just py-stubs'` | A binding changed. Run `just py-stubs` and commit the stubs. |
| `bound in _core.<name> but not used by <name>.py` | A binding has no Python wrapper; write one ([step 4](developing.md#4-write-the-python-wrapper)). |
| ruff: `` `quant_finance._core` is banned `` | Use the public wrapper in `quant_finance` instead of the bindings. |
| `is not documented` from `just cpp-docs` | Add a Doxygen comment ([writing-docs.md](writing-docs.md#c-doxygen)). |
| `TypeError: …incompatible function arguments` when passing an array | The array would need a copy; pass a C-contiguous `float64` numpy array ([Passing arrays](developing.md#passing-arrays-between-c-and-python)). |
| `ImportError: cannot import name … from 'quant_finance._core'` | The extension is not built. Run `just cpp-build-release`. |
| Python does not see a C++ change | Rebuild, then restart Python ([How Python gets the C++ code](developing.md#how-python-gets-the-c-code)). |
| `ThreadSanitizer: unexpected memory mapping` | Your kernel uses more address randomisation than TSan supports. Run `sudo sysctl vm.mmap_rnd_bits=28` (until reboot), as CI does. |
| `python/.venv` or `cpp/vcpkg_installed` is gone after `just clean` | `just clean` deletes everything git ignores. Run `just install` again. |
