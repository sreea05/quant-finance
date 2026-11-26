# Contributing

## Development setup

Prerequisites are listed in the [README](README.md#prerequisites). Then:

```bash
export VCPKG_ROOT=/path/to/vcpkg   # any checkout; versions are pinned by cpp/vcpkg.json
just install                       # Python venv, C++ packages, pre-commit hook
just cpp-test-release              # build + C++ tests
just py-test-release               # Python tests against the fresh extension
```

The project itself is not installed into `python/.venv`. Python imports resolve
from `python/src/`, where `just cpp-build-*` copies the compiled extension. For
an ad-hoc interpreter use `cd python && PYTHONPATH=src uv run python`.

## Before opening a pull request

The pre-commit hook checks formatting and lint on every commit. CI additionally
runs the following; run them locally when you touch the relevant code:

| Check | Command |
|-------|---------|
| C++ tests (release + debug) | `just cpp-test-release`, `just cpp-test-debug` |
| C++ coverage (100% line/branch/decision) | `just cpp-test-coverage` |
| Python coverage (100% line/branch) | `just py-test-coverage` |
| Sanitizers | `just cpp-test-asan`, `just cpp-test-tsan` |
| clang-tidy | `just cpp-tidy` |
| Type checking | `just py-typecheck` |
| Type stubs match the extension | `just py-stubs-check` |
| Installed CMake package works | `just cpp-test-install` |
| Docs build without warnings | `just cpp-docs`, `just py-docs` |

Compiler warnings are errors in the CMake presets.

## Conventions

- **Commits**: one logical change per commit, subject prefixed with the area,
  e.g. `C++: ...`, `Python: ...`, `workflows: ...`, `just: ...`.
- **C++**: everything public lives in namespace `qf`. Document every public
  symbol with Doxygen (see [cpp/docs/WRITING_DOCS.md](cpp/docs/WRITING_DOCS.md)).
  Tests that touch the `qf::logger` singleton use the `logger_test` fixture.
- **Python**: public functions are fully typed and documented. Validate inputs in
  the Python wrapper and raise `ValueError` / `TypeError` with a clear message.
- **Bindings** (`cpp/bindings/`):
  - name every argument with `py::arg`;
  - register enums and classes before the functions that use them, or their
    signatures show raw C++ types;
  - release the GIL (`py::call_guard<py::gil_scoped_release>()`) around
    non-trivial computation that does not touch Python objects;
  - run `just py-stubs` afterwards and commit the regenerated `.pyi` files.

## Versioning and deprecation policy

The project follows [Semantic Versioning](https://semver.org/). The version is
defined once, in `project(quant_finance VERSION x.y.z)` in `cpp/CMakeLists.txt`,
and flows into the wheel metadata, `quant_finance.__version__` and
`qf::version`.

- **Public API** means everything under `cpp/lib/inc/quant_finance/` and every
  Python name not starting with an underscore (so `quant_finance._core` is
  private).
- **Before 1.0**: minor releases (`0.y`) may contain breaking changes; patch
  releases (`0.y.z`) never do.
- **From 1.0**: breaking changes only in major releases.
- **Deprecation**: mark the old API deprecated (`[[deprecated("use X")]]` in C++,
  `warnings.warn(..., DeprecationWarning, stacklevel=2)` in Python), list it in
  the changelog, and keep it for at least one minor release before removal.

## Releasing

1. Bump `project(... VERSION ...)` in `cpp/CMakeLists.txt`.
2. Run `just py-stubs` (the stubs record `__version__`).
3. Move the `Unreleased` entries in [CHANGELOG.md](CHANGELOG.md) under the new
   version and date.
4. Merge to `main`, then tag: `git tag vX.Y.Z && git push origin vX.Y.Z`.

The `Wheels` workflow checks the tag matches the project version, builds wheels
for all platforms, publishes them to PyPI and creates the GitHub release.

One-time repository setup for releases and docs:

- PyPI: add a [trusted publisher](https://docs.pypi.org/trusted-publishers/) for
  this repository, workflow `wheels.yml`, environment `pypi`.
- GitHub: create the `pypi` environment; set **Settings → Pages → Source** to
  **GitHub Actions**; enable private vulnerability reporting.

## Updating dependencies

- **Python** packages and **GitHub Actions** are updated by Dependabot.
- **vcpkg** packages are pinned by `builtin-baseline` in `cpp/vcpkg.json`.
  To update, set it to a newer commit of
  [microsoft/vcpkg](https://github.com/microsoft/vcpkg) (at least two weeks old),
  run `just install` and the full test suite, and note the update in the
  changelog.
