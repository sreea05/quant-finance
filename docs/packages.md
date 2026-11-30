# Packages

How to build the library as a package and use it from another project.
Packages are built locally only; nothing is published to PyPI or anywhere
else.

| Package | Command | Output |
|---------|---------|--------|
| Python wheel for this machine | `just py-build-pkg` | `python/dist/` |
| Portable Python wheels (manylinux, x86_64 and aarch64) | `just py-build-wheels` (needs Docker) | `wheelhouse/` |
| C++ (headers, static library, CMake config) | `just cpp-build-pkg` | `cpp/dist/` |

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

Add both `cpp/dist` and `cpp/vcpkg_installed/<triplet>` (for Eigen and
spdlog) to `CMAKE_PREFIX_PATH`, then:

```cmake
find_package(quant_finance CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

`just cpp-test-install` checks that this works, by building
`cpp/test_package/` against the installed package.
