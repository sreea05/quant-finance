# Tooling

The commands, the checks a change must pass, and the tools behind them.

## Commands

Every command is a [just](https://github.com/casey/just) recipe, defined in
the `justfile` at the repository root. Run `just` to list them all. The ones
you use every day:

```bash
just cpp-test            # build, then run the C++ tests
just py-test             # build, then run the Python tests
just cpp-format py-format
just check               # everything CI checks; run before a pull request
```

Apart from `install`, `check` and `clean`, recipe names start with the
language (`cpp-` or `py-`). Formatting and lint come in pairs: the `-check`
recipe only reports (`just cpp-format-check`), the other one fixes the code
(`just cpp-format`, `just py-format`, `just py-lint-fix`).

Recipes that need the compiled code (tests, `cpp-tidy`, `py-stubs-check`,
packages) build it first, so they never run against stale code. The build and
test recipes take optional arguments:

| Command | Runs |
|---------|------|
| `just cpp-build [preset]` | Builds with a [preset](#build-configurations): `release` (default), `debug`, `asan` or `tsan` |
| `just cpp-test [preset] [unit\|integration]` | Builds, then runs the C++ tests: all of them by default. For example, `just cpp-test debug unit` or `just cpp-test asan` |
| `just py-test [unit\|integration]` | Builds (release), then runs the Python tests |

Run commands that take arguments one per `just` call: `just cpp-test py-test`
would pass `py-test` to `cpp-test` as its preset.

The test recipes (`cpp-test`, `py-test` and the two coverage recipes) also
write their results to an HTML page (and `.xml`), even when tests fail:

- `cpp/build/<preset>/test-results/<all|unit|integration>.html`
- `python/test-results/<all|unit|integration>.html`

Open it in a browser for each test's result and output, with a tab each for
unit and integration tests. CI attaches the same files to each run.

## Dependencies

### `just install`

Run it once after cloning, and again after pulling a change to
`python/uv.lock` or `cpp/vcpkg.json`. VS Code runs it for you each time you
open the folder ([vscode.md](vscode.md#setup)). It:

1. Creates `python/.venv` with Python and every dev tool, at the exact
   versions in `python/uv.lock`.
2. Builds the C++ libraries listed in `cpp/vcpkg.json` into
   `cpp/vcpkg_installed/`, using the vcpkg at `$VCPKG_ROOT`. The first run can
   take several minutes; later runs reuse vcpkg's cache.
3. Installs the pre-commit git hook.

If the `builtin-baseline` in `cpp/vcpkg.json` changed, first move your vcpkg to
it with `tools/install-vcpkg.sh "$VCPKG_ROOT"`.

### Adding a dependency

Only add versions that are at least two weeks old
([rule](../CONTRIBUTING.md#dependencies)).

**A C++ library:**

1. Add its vcpkg port name to `dependencies` in `cpp/vcpkg.json` (under
   `features.tests` if only the tests need it). Its version comes from the
   pinned `builtin-baseline`.
2. Run `just install`.
3. In `cpp/lib/CMakeLists.txt`, add `find_package(<Package> CONFIG REQUIRED)`
   and link its target to `quant_finance`: `PUBLIC` if its headers appear in
   our public headers, otherwise `PRIVATE`. (vcpkg prints both lines when it
   installs the library.)
4. Add `find_dependency(<Package> @<Package>_VERSION@ EXACT CONFIG)` to
   `cpp/cmake/quant_financeConfig.cmake.in`, even for a `PRIVATE` library:
   `quant_finance` is a static library, so projects that use it link its
   dependencies too, at the version it was built against. List it in
   `cpp/cmake/USAGE.txt.in` too.
5. Run `just cpp-package` to check that the C++ package zip still works.

**A Python package** (from `python/`; commit both files it changes,
`pyproject.toml` and `uv.lock`):

| Needed by | Command | Version style |
|-----------|---------|---------------|
| Users of the package | `uv add 'numpy>=2.4'` | A minimum (`>=`), so users can upgrade |
| Development only (a tool) | `uv add --dev 'ruff==0.15.7'` | Exact (`==`), so everyone runs the same tool |

## Checks

Every check below must pass before a pull request is merged. **`just check`
runs them all**; CI runs them too, and pre-commit runs the ✓ ones on each
commit. To fix a single failure, run its own command.

| Check | Command | pre-commit |
|-------|---------|:----------:|
| C++ formatting | `just cpp-format-check` (fix: `just cpp-format`) | ✓ |
| Python formatting | `just py-format-check` (fix: `just py-format`) | ✓ |
| Python lint | `just py-lint-check` (fix: `just py-lint-fix`) | ✓ |
| Python types | `just py-type-check` | |
| C++ static analysis | `just cpp-tidy` | |
| Type stubs up to date | `just py-stubs-check` (fix: build, then commit the stubs) | |
| uv lockfile matches `pyproject.toml` | `just py-lock-check` (fix: `cd python && uv lock`) | |
| C++ tests | `just cpp-test` | |
| Python tests | `just py-test` | |
| C++ coverage 100% | `just cpp-test-coverage` | |
| Python coverage 100% | `just py-test-coverage` | |
| Sanitizers | `just cpp-test asan`, `just cpp-test tsan` | |
| C++ package zip works in another project | `just cpp-package` | |
| Python wheel builds | `just py-package` | |
| Docs build without warnings | `just cpp-docs`, `just py-docs` | |

Compiler warnings are errors in the development builds (the `release`,
`debug`, `asan` and `tsan` presets), so also in CI. Package builds
(`just py-package`, `just cpp-package`) keep them as warnings, so a newer
compiler cannot break a package build.

## CI

GitHub Actions runs one workflow, `.github/workflows/ci.yml`, on every pull
request to `main`, every push to `main`, and by hand (**Actions → CI → Run
workflow**). A new push to a pull request cancels its older run. The jobs run
in parallel, each running `just` recipes:

| Job | Runs |
|-----|------|
| **Lint** | The C++ and Python formatting, clang-tidy, ruff, mypy, the type stubs and the uv lockfile checks |
| **C++ (GCC)**, **C++ (Clang)** | With each compiler: the C++ tests in a release and a debug build (with the coverage report on GCC), and the package zip check |
| **C++ sanitizers** | The C++ tests under AddressSanitizer with UndefinedBehaviorSanitizer, then under ThreadSanitizer |
| **Python 3.12**, **Python 3.13**, **Python 3.14** | With each version: the bindings from the C++ release build, the Python tests with the coverage report, and the wheel |
| **Docs** | The C++ and Python API docs (warnings fail the build) |
| **CI passed** | Succeeds only if every job above did; a pull request needs it to merge |

Nothing is published. The C++, sanitizer and Python jobs attach their test and
coverage reports to the run on GitHub, for 14 days. All jobs share the setup in
`.github/actions/setup/action.yml`.

## Build configurations

C++ builds use the CMake presets in `cpp/CMakePresets.json`. Each writes to
`cpp/build/<preset>/`.

| Preset | Used for |
|--------|----------|
| `release` | Normal development and tests |
| `debug` | Debugging and coverage |
| `asan` / `tsan` | Sanitizer runs (C++ only, no Python module) |
| `package` | The C++ package zip (`just cpp-package`): the library alone, Release and Debug in one folder (Ninja Multi-Config) |

## Tools

| Tool | What it does here | Configured in |
|------|-------------------|---------------|
| **CMake** + Ninja | Builds the C++ library, tests and Python extension | `cpp/CMakeLists.txt`, `cpp/CMakePresets.json` |
| **CPack** | Builds the C++ package zip from the Release and Debug builds | `cpp/cmake/Packaging.cmake` |
| **vcpkg** | Downloads and builds the C++ libraries (Eigen, spdlog, gtest) | `cpp/vcpkg.json` |
| **uv** | Creates `python/.venv` with Python and every dev tool | `python/pyproject.toml`, `python/uv.lock` |
| **pybind11** | Turns the C++ library into the Python module `quant_finance._core` | `cpp/bindings/` |
| **scikit-build-core** | Builds the Python wheel by running CMake | `python/pyproject.toml` |
| **Google Test**, **pytest** | C++ and Python tests | `cpp/lib/tests/`, `python/tests/` |
| **gcovr**, **pytest-cov** | Test coverage (100% required) | `justfile`, `cpp/gcovr/gcovr.cfg` |
| **`tools/test_report.py`** | Turns the C++ and Python test results into an HTML report (our own script) | `tools/test_report.py` |
| **clang-format**, **ruff** | Formatting (C++, Python) | `cpp/.clang-format`, `python/ruff.toml` |
| **clang-tidy**, **ruff**, **mypy** | Static analysis (C++, Python lint, Python types) | `cpp/.clang-tidy`, `python/ruff.toml`, `python/mypy.ini` |
| **Sanitizers** (ASan, UBSan, TSan) | Find memory errors, undefined behaviour and data races in C++ | `cpp/CMakePresets.json` |
| **pybind11-stubgen** | Generates Python type hints (`.pyi`) for the C++ module, on every C++ build | `cpp/bindings/CMakeLists.txt` |
| **Doxygen**, **Sphinx** | API documentation (C++, Python) | `cpp/docs/Doxyfile`, `python/docs/` |
| **pre-commit** | Checks formatting and lint on every `git commit` | `.pre-commit-config.yaml` |
| **cibuildwheel** | Not run; configured for portable Linux wheels (manylinux) if ever needed (see the `py-package` comment in the `justfile`) | `python/pyproject.toml` |
| **GitHub Actions** | CI: checks, tests, package builds, docs builds | `.github/workflows/` |
| **Dependabot** | Opens weekly PRs to update Actions and Python packages | `.github/dependabot.yml` |
