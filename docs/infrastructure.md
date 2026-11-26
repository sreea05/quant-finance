# Infrastructure reference

What tooling exists in this repository, what each piece does, where it is
configured, and when it runs. For *how to develop*, see
[developing.md](developing.md). For *keeping the tooling healthy*, see
[maintenance.md](maintenance.md).

## At a glance

| Area | What you get | Configured in |
|------|--------------|---------------|
| Task runner | Every command is a `just` recipe (`just` lists them) | `justfile` |
| C++ build | CMake + Ninja, presets for release/debug/asan/tsan | `cpp/CMakeLists.txt`, `cpp/CMakePresets.json` |
| C++ dependencies | vcpkg manifest, pinned to one vcpkg commit | `cpp/vcpkg.json` |
| Python environment | uv-managed venv with all dev tools pinned | `python/pyproject.toml`, `python/uv.lock` |
| Python bindings | pybind11 extension `quant_finance._core` | `cpp/bindings/` |
| Formatting | clang-format (C++), ruff format (Python) | `cpp/.clang-format`, `python/ruff.toml` |
| Static analysis | Compiler warnings as errors, clang-tidy, ruff lint, mypy strict | `cpp/cmake/CompilerWarnings.cmake`, `cpp/.clang-tidy`, `python/ruff.toml`, `python/mypy.ini` |
| Tests | Google Test via CTest, pytest | `cpp/lib/tests/`, `python/tests/` |
| Coverage | 100% line/branch/decision (C++), 100% line/branch (Python) | `justfile`, `cpp/gcovr/gcovr.cfg` |
| Sanitizers | ASan + UBSan, TSan | `cpp/CMakePresets.json` |
| Type stubs | Generated `.pyi` for `_core`, checked against the build | `python/src/quant_finance/_core/` |
| Docs | Doxygen (C++), Sphinx (Python), published to GitHub Pages | `cpp/docs/Doxyfile`, `python/docs/` |
| Git hooks | pre-commit runs format and lint checks | `.pre-commit-config.yaml` |
| CI | Lint, test matrix, sanitizers, wheels, docs | `.github/workflows/` |
| Packaging | Wheels via scikit-build-core and cibuildwheel; CMake package for C++ users | `python/pyproject.toml`, `cpp/lib/CMakeLists.txt` |
| Releases | Tag `vX.Y.Z` publishes to PyPI and GitHub Releases | `.github/workflows/wheels.yml` |
| Dependency updates | Dependabot for Actions and Python packages | `.github/dependabot.yml` |
| Editor | VS Code settings for CMake, tests, debugging, formatting | `.vscode/` |

## Build system

### CMake presets

All presets build into `cpp/build/<preset>/`, use the venv's CMake and Ninja,
and treat compiler warnings as errors.

| Preset | Build type | Extras | Python bindings | Used by |
|--------|-----------|--------|-----------------|---------|
| `release` | Release | | Yes | `just cpp-build-release`, `*-release` test recipes, clang-tidy |
| `debug` | Debug | gcov instrumentation | Yes | `just cpp-build-debug`, coverage |
| `asan` | Debug | AddressSanitizer + UndefinedBehaviorSanitizer | No | `just cpp-test-asan` |
| `tsan` | Debug | ThreadSanitizer | No | `just cpp-test-tsan` |

Each preset has matching build and test presets
(`ctest --preset release` and so on).

### CMake options

| Option | Default | Meaning |
|--------|---------|---------|
| `BUILD_TESTING` | `ON` | Build the Google Test executables. Off for wheel builds. |
| `QF_BUILD_BINDINGS` | `ON` | Build the `_core` Python extension. Off for sanitizer presets. |
| `QF_WARNINGS_AS_ERRORS` | `OFF` (`ON` in presets) | Turn the `qf_warnings` flags into errors. Off for wheel builds so a newer compiler cannot break installation. |

### Targets

| Target | Kind | Notes |
|--------|------|-------|
| `quant_finance` (alias `quant_finance::quant_finance`) | Static library | All C++ logic. Links Eigen publicly and spdlog privately. |
| `_core` | pybind11 module | Thin bindings over `quant_finance`. |
| `unit_tests`, `integration_tests` | Executables | Registered with CTest, labelled `unit` / `integration`. |
| `qf_warnings` | Interface | Warning flags. Linked privately to first-party targets only. |
| `copy_core_binding` | Custom | Copies the built `_core` into `python/src/quant_finance/` (dev builds only). |

### Generated files

- `quant_finance/version.hpp` is generated from `version.hpp.in` using
  `project(VERSION ...)`. It lives in the build tree and is installed with the
  headers.
- `compile_commands.json` is written to each preset's build directory. clang-tidy
  and editors use it.

### Version

The version is defined once, in `project(quant_finance VERSION x.y.z)` in
`cpp/CMakeLists.txt`. From there it flows into:

- the wheel metadata, through scikit-build-core's regex provider;
- `qf::version` in C++;
- `quant_finance.__version__` in Python;
- the generated type stubs.

## Dependencies

| What | Pinned by | Installed by |
|------|-----------|--------------|
| C++ libraries (Eigen, spdlog, fmt; gtest with the `tests` feature) | `builtin-baseline` in `cpp/vcpkg.json` | `just install` (`vcpkg install --x-feature=tests`) into `cpp/vcpkg_installed/` |
| Python runtime dependency (numpy) | Lower bound in `pyproject.toml`, exact in `uv.lock` | `just install` (`uv sync`) |
| Dev tools: CMake, Ninja, pybind11, clang-format, clang-tidy, gcovr, ruff, mypy, pytest, Sphinx, pybind11-stubgen, pre-commit | Exact versions in `[dependency-groups] dev` | `just install` into `python/.venv/` |
| Build backend (scikit-build-core, pybind11) for wheels | Lower bounds in `[build-system]` | The build frontend, in an isolated environment |
| just | `rust-just==…` in the CI setup action and `docs.yml` | `uv tool install` in CI. Locally, your own install. |
| cibuildwheel | Action SHA in `wheels.yml`; version in the `py-build-wheels` recipe | Runs on demand |
| GitHub Actions | Full commit SHAs in the workflows | GitHub |
| Doxygen, Graphviz | Not pinned (system packages) | `apt` in `docs.yml`. Locally, your own install. |

The project itself is **not** installed into the venv (`[tool.uv] package = false`).
Imports resolve from `python/src/`, where dev builds copy the extension. That
way Python always tests the C++ code you just built.

## Quality gates

Every check, where it is configured, and which stage enforces it:

| Check | Local command | pre-commit | CI job |
|-------|---------------|:----------:|--------|
| C++ formatting | `just cpp-format-check` (fix: `just cpp-format`) | ✓ | `lint` |
| Python formatting + import order | `just py-format-check` (fix: `just py-format`) | ✓ | `lint` |
| Python lint | `just py-lint-check` (fix: `just py-lint-fix`) | ✓ | `lint` |
| Python types (strict, includes `_core` via stubs) | `just py-typecheck` | | `lint` |
| clang-tidy | `just cpp-tidy` | | `lint` |
| Stubs match the extension | `just py-stubs-check` (fix: `just py-stubs`) | | `lint` |
| `uv.lock` matches `pyproject.toml` | `cd python && uv lock --check` | | `lint` |
| Compiler warnings | any build with a preset | | every build |
| C++ tests | `just cpp-test-release` / `cpp-test-debug` | | `test` |
| Python tests | `just py-test-release` / `py-test-debug` | | `test` |
| C++ coverage = 100% | `just cpp-test-coverage` | | `test` (GCC, Python 3.13) |
| Python coverage = 100% | `just py-test-coverage` | | `test` (GCC, Python 3.13) |
| Installed CMake package works | `just cpp-test-install` | | `test` |
| ASan + UBSan / TSan | `just cpp-test-asan` / `cpp-test-tsan` | | `sanitizers` |
| Docs build without warnings | `just cpp-docs` / `just py-docs` | | `Docs` workflow |
| Wheels build and pass tests on all platforms | `just py-build-wheels` | | `Wheels` workflow |

### Coverage exclusions

`cpp/gcovr/gcovr.cfg` excludes two known false positives: lines with only `}`,
and the guard branches of function-local statics. gcovr is also run with
`--exclude-unreachable-branches --exclude-throw-branches`. Anything else needs
an explicit `GCOVR_EXCL_*` marker with a justification in the code.

### clang-tidy

Checks are configured in `cpp/.clang-tidy`, and every finding is an error.
`cpp/lib/tests/.clang-tidy` relaxes cognitive complexity for test bodies.
Suppress a finding with `// NOLINTNEXTLINE(check-name): reason` only when the
code is intentionally unusual.

## Testing

| Layer | Framework | Location | Notes |
|-------|-----------|----------|-------|
| C++ unit | Google Test | `cpp/lib/tests/unit/` | One function or class at a time. Label `unit`. |
| C++ integration | Google Test | `cpp/lib/tests/integration/` | Several components together. Label `integration`. |
| Python unit | pytest | `python/tests/unit/` | Python wrappers and bindings. |
| Python integration | pytest | `python/tests/integration/` | Module-level workflows. |

Test infrastructure:

- **Singleton isolation.** The C++ `logger_test` fixture
  (`test_logger.cpp`) and the Python autouse `reset_logger` fixture
  (`python/tests/conftest.py`) reset the logger before and after each test.
- **JUnit reports** go to `cpp/build/<preset>/test-results/*.xml`. CI uploads
  them as artifacts.
- **Wheel tests.** cibuildwheel runs the Python suite against each installed
  wheel from a temporary directory, so `python/src` is never on the path.

## Python bindings and packaging

- `cpp/bindings/main.cpp` defines the module. `root.cpp` calls one
  `add_<submodule>()` per file in `bindings/src/`.
- **Logging.** C++ log output goes through a callback into Python's `logging`
  module (logger `"quant_finance"`). An `atexit` hook clears the callback before
  interpreter shutdown.
- **Dev builds** copy the extension into `python/src/quant_finance/`.
- **Wheel builds** go through scikit-build-core and CMake's `python` install
  component. That component installs the extension, the `.py` and `.pyi` files
  and `py.typed`, but never other files in `src/`.
- **Development wheel:** `just py-build-pkg` (output: `python/dist/`).
- **Release wheels:** `just py-build-wheels`, which uses cibuildwheel and
  writes to `wheelhouse/`. Linux needs Docker; vcpkg is installed inside the
  manylinux container by `tools/install-vcpkg.sh`.
- **No sdist** is published (the C++ sources live outside `python/`).

### C++ package

`cmake --install <build> --component dev` installs the headers, the static
library and `quant_financeConfig.cmake`, so other CMake projects can use
`find_package(quant_finance)`. `cpp/test_package/` is the consumer that
`just cpp-test-install` builds against a fresh install.

## CI/CD (GitHub Actions)

All workflows run on pull requests and pushes to `main`.
`.github/actions/setup` is the shared setup. It installs uv (with cache) and
just, installs vcpkg at the pinned baseline with a cached binary package
store, then runs `just install`.

| Workflow | Job | What it does |
|----------|-----|--------------|
| `ci.yml` | `lint` | Lockfile, formatting, ruff, mypy, clang-tidy, stub check |
| | `test` | GCC/Clang × Python 3.12/3.13/3.14: release tests, coverage (one combination), installed-package check, JUnit upload |
| | `sanitizers` | ASan+UBSan and TSan builds of the C++ tests |
| `wheels.yml` | `build` | cibuildwheel on Linux x86_64 and aarch64, macOS arm64 and x86_64, and Windows |
| | `release` | On `v*` tags only: checks the tag matches the version, publishes to PyPI (trusted publishing), creates the GitHub release |
| `docs.yml` | `build` | Doxygen + Sphinx (warnings are errors), assembled with `docs/index.html` |
| | `deploy` | On `main` only: deploys to GitHub Pages |

Security posture: workflows default to `contents: read`, only the release and
deploy jobs get extra permissions, and every action is pinned to a commit SHA.

## Editor and debugging (VS Code)

`.vscode/` is preconfigured. The recommended extensions are listed in
`extensions.json`.

- **CMake Tools** uses the CMake presets and the venv's CMake.
- **C++ TestMate** discovers `cpp/build/{debug,release}/**/*_tests`. It can
  run or debug a single test from the editor, with gdb and the Eigen pretty
  printers loaded.
- **Attach to pybind11 extension** (`launch.json`) attaches gdb to a running
  Python process, so you can break inside C++ called from Python.
- **`cpp/gdb/eigen_printers.py`** shows Eigen matrices readably in gdb.
- **Format on save** uses the venv's clang-format and ruff. Python testing uses
  pytest from `python/`.

## Repository policies

- [CONTRIBUTING.md](../CONTRIBUTING.md): conventions, versioning and
  deprecation policy.
- [SECURITY.md](../SECURITY.md): how to report vulnerabilities.
- [CHANGELOG.md](../CHANGELOG.md): user-visible changes, in Keep a Changelog
  format.
