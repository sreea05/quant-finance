# Packages

How to build the library as a package and use it from another project.
Packages are built locally only; nothing is published to PyPI or anywhere
else.

| Package | Command | Output |
|---------|---------|--------|
| Python wheel for this machine | `just py-package` | `python/dist/` |
| C++ zip for another CMake project | `just cpp-package` | `cpp/dist/quant_finance-<version>-linux-<arch>.zip` |

## Python

The package supports CPython 3.12–3.14, but each wheel is for one Python
version. `just py-package` builds one for `python/.venv`'s version (3.13), and
it works on this machine and on Linux systems at least as new. Install it into
any environment with that Python version:

```bash
just py-package
pip install python/dist/quant_finance-*.whl
```

The wheel is built with the development environment (`python/.venv`), so
pybind11, CMake and the other build tools are the versions `uv.lock` pins,
the same ones the tests and type stubs use.

Functions take C-contiguous `float64` numpy arrays (numpy's default) and
reject anything else, because matrices pass between Python and C++ without
being copied.

## C++

`just cpp-package` builds a zip for another CMake project: quant_finance's
headers, its static library in Release and Debug builds
(`libquant_finance.a`, `libquant_financed.a`) and its CMake config, in one
folder. Give the zip to whoever needs it; `USAGE.txt` inside repeats the
steps below.

**The other project provides the dependencies**, as is usual for C++
libraries: Eigen, spdlog and fmt, at exactly the versions quant_finance was
built against (`USAGE.txt` lists them, with the vcpkg baseline that gives
them). quant_finance is a static library whose public API uses Eigen types,
so other versions could compile but misbehave; its CMake config therefore
asks for the exact versions, and a mismatch fails when the other project
runs CMake.

To use the zip, unzip it anywhere, add the unzipped folder to
`CMAKE_PREFIX_PATH` (for example
`-DCMAKE_PREFIX_PATH=/path/to/quant_finance-0.1.0-linux-x86_64`), then:

```cmake
find_package(quant_finance CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

CMake uses the Debug library for Debug builds and the Release library for
the others. The other project needs C++20, the same Linux architecture, and a
GCC or Clang whose standard library is the same as or newer than the one the
zip was built with (`USAGE.txt` names it).

**How it is built:** `just cpp-package` uses the `package` preset in
`cpp/CMakePresets.json` to build the library alone (no tests, no Python
module, no coverage) in Release and Debug, in one multi-config build folder,
and zips both with CPack (`cpp/cmake/Packaging.cmake`). Then it checks the
zip by building `cpp/test_package/` against the unzipped files, in Release and
in Debug.
