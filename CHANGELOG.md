# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/) (see
[CONTRIBUTING.md](CONTRIBUTING.md#versioning)).

## [Unreleased]

Nothing has been released yet. This section lists what the first release
will contain.

### Added

- `qf::example::scale_matrix` / `quant_finance.example.scale_matrix`: scales a
  matrix. The Python function takes a 2-D C-contiguous `float64` numpy array
  and releases the GIL while computing. Neither the input nor the result is
  copied between Python and C++; other input raises `TypeError` (or
  `ValueError` if it is not 2-D).
- `qf::math::matrix` is row-major, like numpy arrays, and `qf::math::matrix_cref`
  / `qf::math::vector_cref` are read-only views for passing them without copying.
- `qf::logger` / `quant_finance.logger`: a process-wide logger, off by default.
  In C++ it writes to stderr, or to a callback set with `set_callback`. In
  Python, messages go to the `logging` logger `"quant_finance"`; switch back to
  stderr with `Logger.get().forward_to_python_logging(False)`. Python code can
  also emit messages through it (`Logger.get().info(...)` and so on). An invalid
  level raises `std::invalid_argument` (`ValueError` in Python).
- `qf::version` (`quant_finance/version.hpp`) and `quant_finance.__version__`.
- Type stubs and a `py.typed` marker, so type checkers understand the package.
- A CMake package: `find_package(quant_finance)` and
  `quant_finance::quant_finance`, with the CMake options `QF_BUILD_BINDINGS`
  and `QF_WARNINGS_AS_ERRORS`.
- Local package builds: `just cpp-package` (a zip with the library's Release
  and Debug builds, for another CMake project, which provides Eigen, spdlog
  and fmt at the exact versions the library's CMake config requires),
  `just py-build-pkg` and
  `just py-build-wheels` (manylinux wheels for x86_64 and aarch64,
  CPython 3.12–3.14).
