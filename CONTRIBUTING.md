# Contributing

Start with [docs/developing.md](docs/developing.md).

## Before opening a pull request

Run the checks listed in [docs/infrastructure.md](docs/infrastructure.md#checks).
CI runs them all on every pull request. Once branch protection is enabled
(see [one-time setup](docs/maintenance.md#one-time-setup)), a pull request
cannot be merged until they pass.

## Conventions

- **Commits:** one change per commit, with the subject prefixed by its area:
  `C++:`, `Python:`, `workflows:`, `just:`, `docs:`.
- **C++:** public code lives in namespace `qf`, and every public symbol has a
  Doxygen comment (see [cpp/docs/WRITING_DOCS.md](cpp/docs/WRITING_DOCS.md)).
- **Python:** public functions have type hints and docstrings.
- **Bindings:** name every argument with `py::arg`, and run `just py-stubs`
  after any change.
- **Changelog:** every user-visible change gets a line in
  [CHANGELOG.md](CHANGELOG.md).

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
