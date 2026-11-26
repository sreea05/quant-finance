# Contributing

## Where to start

| You want to… | Read |
|--------------|------|
| Write code: architecture, daily loop, adding a feature end to end | [docs/developing.md](docs/developing.md) |
| Know what tooling exists and what each check does | [docs/infrastructure.md](docs/infrastructure.md) |
| Maintain the tooling: releases, dependency bumps, Python versions, CI breakage | [docs/maintenance.md](docs/maintenance.md) |

Quick setup:

```bash
export VCPKG_ROOT=/path/to/vcpkg   # any checkout; versions are pinned by cpp/vcpkg.json
just install                       # Python venv, C++ packages, pre-commit hook
just cpp-test-release py-test-release
```

## Before opening a pull request

The pre-commit hook checks formatting and lint on every commit. Before pushing,
run the checks CI runs. The command is in
[step 9 of the development walkthrough](docs/developing.md#9-final-check-and-commit),
and the full list is under
[quality gates](docs/infrastructure.md#quality-gates).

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

Releases and dependency updates are covered in
[docs/maintenance.md](docs/maintenance.md).
