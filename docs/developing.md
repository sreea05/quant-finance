# Developing

How to write code in this repository.

## How the code is organised

The code has three layers. Each layer only calls the one below it.

```
python/src/quant_finance/   Python package: what Python users import
        │                     converts inputs, adds docstrings and type hints
        ▼
cpp/bindings/               pybind11 glue: makes C++ functions callable from Python
        │                     no logic here
        ▼
cpp/lib/                    C++ library: all the actual logic
                              inc/quant_finance/  headers (namespace qf)
                              src/                implementation
                              tests/              C++ tests
```

**Rule of thumb:** write the logic in C++, expose it with a few lines of
binding code, then wrap it in Python.

## How Python gets the C++ code

Python never reads `cpp/` directly. Each C++ build (`just cpp-build-debug`,
`just cpp-build-release`, or a build from VS Code) compiles the extension
module `_core` and copies it into `python/src/quant_finance/`. Python then
imports the package from `python/src`: pytest is set up to do this, and
elsewhere you set `PYTHONPATH=src`.

This means:

- **Rebuild after changing C++.** The `just py-test-*` recipes build first;
  plain `pytest`, the VS Code Testing panel and an open Python prompt do not.
- **Restart Python after a rebuild.** A running interpreter keeps the
  extension it loaded.
- **The last build wins.** After `just cpp-build-debug`, Python runs the debug
  extension until the next release build.
- **The package is not installed into `python/.venv`.** This is deliberate: an
  installed copy would hide the one you just built.

## Everyday commands

```bash
just install             # once, and after dependency changes
just cpp-test-release    # build, then run the C++ tests
just py-test-release     # build, then run the Python tests
just cpp-format py-format
```

To try your code interactively:

```bash
just cpp-build-release
cd python && PYTHONPATH=src uv run python
```

## Adding a feature

The rules every change must follow are in
[CONTRIBUTING.md](../CONTRIBUTING.md#conventions).

The example adds `price(spot, strike)` to a new area called `pricing`. Replace
the names with your own.

### 1. Write the C++ function

Create these files:

- **Header:** `cpp/lib/inc/quant_finance/pricing/price.hpp`. Declare the
  function in `namespace qf::pricing`, with a Doxygen comment for the function
  and every parameter.
- **Source:** `cpp/lib/src/pricing/price.cpp`. Add it to the
  `add_library(quant_finance ...)` list in `cpp/lib/CMakeLists.txt`.

Check invalid inputs and throw `std::invalid_argument`. Python users then get a
`ValueError` automatically.

### 2. Test it in C++

- **Test file:** `cpp/lib/tests/unit/test_price.cpp`. Add it to the
  `add_executable(unit_tests ...)` list in `cpp/lib/tests/unit/CMakeLists.txt`.
- **Numbers:** compare results with `EXPECT_NEAR` against reference values
  from a trusted source, and note the source in a comment.
- **Errors:** test every error case too.
- **Integration tests:** tests that combine several features (for example,
  building a curve and then pricing with it) go in `cpp/lib/tests/integration/`
  instead. Add them to `cpp/lib/tests/integration/CMakeLists.txt` the same way.

```bash
just cpp-test-release
just cpp-test-coverage    # must stay at 100%
```

### 3. Expose it to Python

- **Header:** `cpp/bindings/inc/pricing.hpp`, declaring
  `void add_pricing(py::module_& parent);`. Copy `example.hpp` as a template.
- **Binding:** `cpp/bindings/src/pricing.cpp`:

  ```cpp
  #include <quant_finance/pricing/price.hpp>

  #include "pricing.hpp"

  void add_pricing(py::module_& parent)
  {
      py::module_ m = parent.def_submodule("pricing", "Option pricing");
      m.def("price", &qf::pricing::price, py::arg("spot"), py::arg("strike"));
  }
  ```

- **Register it:**
  - in `cpp/bindings/src/root.cpp`: `#include "pricing.hpp"` and call
    `add_pricing(parent);`;
  - in `cpp/bindings/CMakeLists.txt`: add `src/pricing.cpp` to
    `pybind11_add_module(...)`.
- **Type stubs:** run `just py-stubs` and commit the new `.pyi` file.

### 4. Write the Python wrapper

Create `python/src/quant_finance/pricing.py`:

```python
"""Option pricing."""

from quant_finance._core import pricing as _pricing


def price(spot: float, strike: float) -> float:
    """Price ... (describe it, its parameters and the errors it raises)."""
    return _pricing.price(spot, strike)
```

Then add `pricing` to the imports and `__all__` in
`python/src/quant_finance/__init__.py`.

### 5. Test it in Python

Create `python/tests/unit/test_pricing.py`. Check that the function returns the
right value and raises `ValueError` on bad input. The detailed numerical tests
belong in C++.

```bash
just py-test-coverage     # must stay at 100%
just py-typecheck
```

### 6. Document it

- **Python docs:** add `.. autofunction:: quant_finance.pricing.price` to
  `python/docs/api.rst`.
- **Changelog:** add a line under `Unreleased` in `CHANGELOG.md`.

### 7. Commit

Commit each step separately, for example `C++: Add pricing.price`. Push and open
a pull request; CI runs every check.

## Debugging

The VS Code steps below are explained in more detail in
[vscode.md](vscode.md).

- **A C++ test:** run `just cpp-build-debug`, then in VS Code's Testing panel
  right-click the test under `[debug]` and choose **Debug Test**.
- **C++ called from Python:**
  1. Run `just cpp-build-debug`.
  2. Start Python: `cd python && PYTHONPATH=src uv run python`.
  3. In VS Code, run **Attach to pybind11 extension** and pick the Python
     process.
- **Crashes or races:** run `just cpp-test-asan` or `just cpp-test-tsan`.
- **C++ log messages:** turn them on from Python:

  ```python
  import logging
  from quant_finance.logger import Level, Logger

  logging.basicConfig(level=logging.DEBUG)
  Logger.get().set_level(Level.DEBUG)
  ```
