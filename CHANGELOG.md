# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/) (see
[CONTRIBUTING.md](CONTRIBUTING.md#versioning)).

## [Unreleased]

### Added

- `qf::logger::set_callback` and `qf::logger::flush`; C++ log messages are
  forwarded to Python's `logging` module (logger `"quant_finance"`) by default,
  switchable with `Logger.forward_to_python_logging(False)`.
- `quant_finance.__version__`, `qf::version` (generated `quant_finance/version.hpp`).
- Type stubs for `quant_finance._core` and a `py.typed` marker.
- CMake install rules and `find_package(quant_finance)` support for C++ consumers.
- `QF_BUILD_BINDINGS` and `QF_WARNINGS_AS_ERRORS` CMake options.
- Local package builds: `just cpp-build-pkg`, `just py-build-pkg` and
  `just py-build-wheels` (portable wheels for Linux, macOS and Windows,
  CPython 3.12–3.14). Nothing is published.
- CI: GCC/Clang × Python 3.12–3.14 matrix, ASan/UBSan/TSan, clang-tidy, docs
  build and GitHub Pages deployment, Dependabot.
- `SECURITY.md`, `CONTRIBUTING.md`, this changelog.

### Changed

- **Breaking:** `example::scale_matrix` moved to `qf::example::scale_matrix`.
- **Breaking:** `quant_finance.example.scale_matrix` raises `ValueError` for
  input that is not 2-D (1-D arrays were silently treated as a column).
- **Breaking:** `Logger()` raises `TypeError`; use `Logger.get()`.
- The C++ logger writes to stderr instead of stdout, and no longer registers
  itself in spdlog's global registry.
- `scale_matrix` releases the GIL while computing.
- Python bindings have named (keyword) arguments.
- vcpkg dependencies are pinned with a `builtin-baseline`; gtest is only
  installed with the `tests` feature.
- C++ tests run through CTest and write JUnit reports.
- Git hooks use the pre-commit framework, installed by `just install`.

### Fixed

- Release-build segfault in the C++ logger tests.
- Undefined behaviour when setting an out-of-range log level; it now throws
  `std::invalid_argument` (`ValueError` in Python).
- Data race on the logger level.
- Python tests ran against a stale extension built at `uv sync` time.
- Logger signatures showed the raw C++ type `qf::logger::level`.
- `logger.set_callback` did not advertise accepting `None`.
- Wheel builds overwrote the development extension in `python/src` and could
  package stale extensions from it.
- The extension required libpython, which manylinux images do not provide.

### Removed

- Unused Boost.Math dependency.
