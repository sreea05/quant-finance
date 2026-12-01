# Contributing

New here? Set up with [Getting started](README.md#getting-started), then read
[docs/architecture.md](docs/architecture.md) and
[docs/adding-a-feature.md](docs/adding-a-feature.md).

This file is the single list of rules a change must follow.

## Making a change

1. Create a branch from `main`.
2. Make the change, following the [conventions](#conventions) below.
3. Run `just check`. It runs every check CI runs (listed in
   [docs/tooling.md](docs/tooling.md#checks)), with one compiler and one
   Python version, and takes a few minutes.
   pre-commit also runs the formatting and lint checks on every commit.
4. Push the branch and open a pull request against `main`.

CI runs every check on the pull request, and it can only be merged once CI
passes. Merge it with **Squash and merge** or **Rebase and merge**; merge
commits are not allowed, and nobody can push to `main` directly. These rules
come from `.github/rulesets/main.json` (see
[one-time setup](docs/maintenance.md#one-time-setup)).

## Conventions

### Commits

One change per commit, and every commit passes the checks: a rebase merge
puts each commit on `main` as it is. Start the subject with the area it
changes:

| Prefix | For changes to |
|--------|----------------|
| `C++:` | `cpp/`: the library, bindings, CMake, tests, gdb printers |
| `Python:` | `python/`: the package, tests, packaging config |
| `C++ & Python:` | Both, when they must change together (e.g. a binding and its wrapper) |
| `docs:` | Documentation, and the Doxygen and Sphinx configuration |
| `just:` | `justfile` |
| `workflows:` | `.github/`: workflows, the setup action, Dependabot |
| `tools:` | `tools/` and `.pre-commit-config.yaml` |
| `vscode:` | `.vscode/` |
| `repo:` | Other files at the repository root, such as `.gitignore` and `LICENSE` |

For example: `C++: Add pricing.intrinsic_value`.

### C++

- Public code lives in namespace `qf`, with one nested namespace per area
  (`qf::pricing`, `qf::math`).
- Each area is a folder, holding one header per concept: a model, an
  instrument, or a family of related functions, not one header per function.
  Sources and unit tests mirror the headers:

  | File | Example |
  |------|---------|
  | Header | `cpp/lib/inc/quant_finance/pricing/black_scholes.hpp` |
  | Source | `cpp/lib/src/pricing/black_scholes.cpp` |
  | Unit test | `cpp/lib/tests/unit/pricing/test_black_scholes.cpp` |

  Only what the whole library shares, in namespace `qf` itself, sits at the
  top level (`logger.hpp`, `version.hpp`). `example.hpp` is a placeholder that
  will be removed; don't copy its layout.
- Every public symbol has a Doxygen comment (see
  [docs/writing-docs.md](docs/writing-docs.md)). The docs build fails
  otherwise.
- Check inputs and throw `std::invalid_argument` for invalid ones. Python
  users then get a `ValueError`.
- Document units and conventions (rates, day counts, time) in the header.
- Take vectors and matrices as `const qf::math::vector_cref&` /
  `const qf::math::matrix_cref&`, and return `qf::math::vector` /
  `qf::math::matrix` by value. Neither is then copied between C++ and Python
  (see [zero copy](docs/architecture.md#passing-arrays-between-c-and-python)).

### Bindings

- Bind only what a Python wrapper uses.
- Name every argument with `py::arg`.
- Mark every vector and matrix argument `.noconvert()`, so an array that would
  need a copy is rejected instead of silently copied.
- Release the GIL for slow functions: add
  `py::call_guard<py::gil_scoped_release>()` to the `def`, as in
  `cpp/bindings/src/example.cpp`.
- Build after any change, and commit the type stubs the build regenerates
  ([why](docs/architecture.md#type-stubs)).

### Python

- The compiled bindings (`quant_finance._core`) are private. Only the wrapper
  modules in `python/src/quant_finance/` import them; everything else, tests
  included, uses the wrappers.
- Every bound name has a wrapper, typed and documented, in the wrapper module
  of the same name (`_core.pricing` → `quant_finance/pricing.py`). See
  [how to wrap each kind of binding](docs/adding-a-feature.md#4-write-the-python-wrapper).
- ruff and `python/tests/unit/test_bindings.py` enforce both rules.
- Public functions have type hints and a docstring (see
  [docs/writing-docs.md](docs/writing-docs.md)).
- Type vector and matrix arguments as `npt.NDArray[np.float64]`, and say in the
  docstring that they must be C-contiguous. Don't convert them in Python: that
  would hide a copy.

### Tests

- Coverage stays at 100% for C++ and Python.
- Numerical results are checked against reference values from a trusted
  source, noted in a comment.
- Every error case is tested.

### Checks

Don't silence a failing check (warning, clang-tidy, coverage) without a comment
explaining why.

### Dependencies

- Only adopt versions released at least two weeks ago, for new and updated
  dependencies alike. Dependabot already waits 14 days.
- Python: a minimum version (`>=`) for what users need, an exact version (`==`)
  for dev tools. [How to add one](docs/tooling.md#adding-a-dependency).

### Changelog

Every change users notice gets a line under `Unreleased` in
[CHANGELOG.md](CHANGELOG.md): a change to the C++ or Python API, to behaviour,
or to how the packages are built. Changes to tests, CI and developer tooling
don't get one.

## Versioning

The project uses [Semantic Versioning](https://semver.org/). The version is set
in one place: `project(quant_finance VERSION x.y.z)` in `cpp/CMakeLists.txt`.

- **Public API:** the headers in `cpp/lib/inc/quant_finance/`, and every Python
  name that doesn't start with `_`.
- **Before 1.0:** a minor release (0.**y**) may break the API; a patch release
  (0.y.**z**) may not.
- **From 1.0:** only a major release may break the API.
- **Removing something:** first mark it deprecated (`[[deprecated]]` in C++,
  `DeprecationWarning` in Python), and keep it for at least one minor release.
