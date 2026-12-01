# Packages

How to build the library as a package and use it from another project.
Packages are built locally only; nothing is published to PyPI or anywhere
else.

| Package | Command | Output |
|---------|---------|--------|
| Python wheel for this machine | `just py-build-pkg` | `python/dist/` |
| Portable Python wheels (manylinux, x86_64 and aarch64) | `just py-build-wheels` (needs Docker) | `wheelhouse/` |
| C++ zip for another CMake project | `just cpp-package` | `cpp/dist/quant_finance-<version>-linux-<arch>.zip` |

## Python

Supports CPython 3.12–3.14. Install the wheel into any environment that uses
the same Python version as `python/.venv`:

```bash
just py-build-pkg
pip install python/dist/quant_finance-*.whl
```

Functions take C-contiguous `float64` numpy arrays (numpy's default) and
reject anything else, because matrices pass between Python and C++ without
being copied.

## C++

`just cpp-package` builds one zip that another CMake project can use on its
own. It holds quant_finance (headers, static library, CMake config) and the
libraries it needs: Eigen, spdlog and fmt, in release and debug builds. Give
the zip to whoever needs it; `USAGE.txt` inside repeats the steps below.

To use it, unzip it anywhere, add the unzipped folder to `CMAKE_PREFIX_PATH`
(for example `-DCMAKE_PREFIX_PATH=/path/to/quant_finance-0.1.0-linux-x86_64`),
then:

```cmake
find_package(quant_finance CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

The other project needs C++20, the same Linux architecture, and a GCC or
Clang whose standard library is the same as or newer than the one the zip was
built with (`USAGE.txt` names it).

CPack builds the zip (`cpp/cmake/Packaging.cmake`). Then `just cpp-package`
checks it: it unzips it into an empty folder and builds `cpp/test_package/`
against those files alone, failing if any package is found elsewhere on the
machine.
