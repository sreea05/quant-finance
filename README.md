# quant-finance

[![CI](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml)
[![Wheels](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml)
[![Docs](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml)

A quantitative finance library written in C++ and usable from Python.

- **C++ library** (`cpp/lib`): all the logic.
- **Python package** (`quant_finance`): the same functions, exposed through
  [pybind11](https://github.com/pybind/pybind11).

## Getting started

Development is supported on **Linux**; on Windows, use WSL. macOS is untested for
development (coverage needs GCC's gcov). The library itself is tested on Linux,
macOS and Windows through the wheel builds in CI.

Install these yourself:

- a C++20 compiler (GCC or Clang)
- [uv](https://docs.astral.sh/uv/)
- [vcpkg](https://vcpkg.io/en/getting-started)
- [just](https://github.com/casey/just#installation)

Everything else (CMake, Ninja, clang-format, pytest, …) is installed for you
into `python/.venv`.

```bash
export VCPKG_ROOT=/path/to/vcpkg   # where you installed vcpkg

just install             # install all dependencies
just cpp-test-release    # build and run the C++ tests
just py-test-release     # run the Python tests
```

Run `just` on its own to list every available command.

## Usage

Python:

```python
from quant_finance.example import scale_matrix

scale_matrix([[1.0, 2.0], [3.0, 4.0]], 2.0)   # array([[2., 4.], [6., 8.]])
```

C++ (build the package with `just cpp-build-pkg`, then add `cpp/dist` to `CMAKE_PREFIX_PATH`):

```cmake
find_package(quant_finance CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

Tested on CPython 3.12–3.14 on Linux (x86_64, aarch64), macOS (arm64, x86_64)
and Windows (x64). Packages are not published; build them locally (see
[packaging](docs/infrastructure.md#packaging)).

## Documentation

| I want to… | Read |
|------------|------|
| Write code in this repository | [docs/developing.md](docs/developing.md) |
| Understand the tooling (build, checks, CI) | [docs/infrastructure.md](docs/infrastructure.md) |
| Keep the repository healthy (updates, versions) | [docs/maintenance.md](docs/maintenance.md) |
| Know the conventions and versioning rules | [CONTRIBUTING.md](CONTRIBUTING.md) |
| See what changed | [CHANGELOG.md](CHANGELOG.md) |
| Report a security issue | [SECURITY.md](SECURITY.md) |

## License

[MIT](LICENSE)
