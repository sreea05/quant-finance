# Developing

How to write code in this repository.

## How the code is organised

The code has three layers. Each layer only calls the one below it.

```
python/src/quant_finance/   Python package: what Python users import
        │                     adds docstrings, type hints and simple checks
        ▼
cpp/bindings/               pybind11 glue: builds the private module quant_finance._core
        │                     no logic here; only the Python package calls it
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

The example adds `intrinsic_value(spot, strike)` (the intrinsic value of a
call option, `max(spot - strike, 0)`) to a new area called `pricing`. Replace
the names with your own.

### 1. Write the C++ function

Create these files:

- **Header:** `cpp/lib/inc/quant_finance/pricing/intrinsic_value.hpp`.
  Declare the function in `namespace qf::pricing`, with a Doxygen comment
  for the function and every parameter.
- **Source:** `cpp/lib/src/pricing/intrinsic_value.cpp`. Add it to the
  `add_library(quant_finance ...)` list in `cpp/lib/CMakeLists.txt`.

Check invalid inputs and throw `std::invalid_argument`. Python users then get a
`ValueError` automatically.

If the function takes vectors or matrices, take them as
`const qf::math::vector_cref&` / `const qf::math::matrix_cref&` and return
results by value, so they are not copied (see
[Passing arrays](#passing-arrays-between-c-and-python)).

### 2. Test it in C++

- **Test file:** `cpp/lib/tests/unit/test_intrinsic_value.cpp`. Add it to the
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
  `void add_pricing(py::module_& parent);`. Copy
  `cpp/bindings/inc/example.hpp` as a template.
- **Binding:** `cpp/bindings/src/pricing.cpp`:

  ```cpp
  #include <quant_finance/pricing/intrinsic_value.hpp>

  #include "pricing.hpp"

  void add_pricing(py::module_& parent)
  {
      py::module_ m = parent.def_submodule("pricing", "Option pricing");
      m.def(
          "intrinsic_value",
          &qf::pricing::intrinsic_value,
          py::arg("spot"),
          py::arg("strike")
      );
  }
  ```

  Mark each vector or matrix argument `.noconvert()`, for example
  `py::arg("rates").noconvert()`; otherwise pybind11 silently copies arrays
  that do not fit (see [Passing arrays](#passing-arrays-between-c-and-python)).
- **Register it:**
  - in `cpp/bindings/src/root.cpp`: `#include "pricing.hpp"` and call
    `add_pricing(parent);`;
  - in `cpp/bindings/CMakeLists.txt`: add `src/pricing.cpp` to
    `pybind11_add_module(...)`.
- **Type stubs:** run `just py-stubs` and commit the new `.pyi` file.

### 4. Write the Python wrapper

Python code never calls the bindings (`quant_finance._core`) directly: each
bound name gets a wrapper, typed and documented, in the module of the same name.
How to wrap depends on what is bound:

| Bound from C++ | Python wrapper | Example |
|----------------|----------------|---------|
| Function | A function with type hints and a docstring that calls the binding | `example.scale_matrix` |
| Class | A class that holds the C++ object, with a typed, documented method for each bound method | `logger.Logger` |
| Enum | An `enum.IntEnum` with the same names and values, converted when calling C++ | `logger.Level` |
| Constant | Re-exported by the package and listed in `python/docs/api.rst` | `__version__` |

ruff rejects imports of `quant_finance._core` outside `python/src/quant_finance/`,
and `tests/unit/test_bindings.py` fails if a bound name is not used by its
wrapper module.

Create `python/src/quant_finance/pricing.py`:

```python
"""Option pricing."""

from quant_finance._core import pricing as _pricing


def intrinsic_value(spot: float, strike: float) -> float:
    """Return the intrinsic value of a call option, ``max(spot - strike, 0)``.

    :param spot: Spot price, in currency units.
    :param strike: Strike price, in the same units as *spot*.
    :return: The intrinsic value, in the same units as *spot*.
    :raises ValueError: If *spot* or *strike* is not positive.
    """
    return _pricing.intrinsic_value(spot, strike)
```

Type vector and matrix arguments as `npt.NDArray[np.float64]`, state in the
docstring that they must be C-contiguous, and pass them on unchanged:
converting them would hide a copy.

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

Comments and docstrings follow [writing-docs.md](writing-docs.md).

- **Python docs:** add
  `.. autofunction:: quant_finance.pricing.intrinsic_value` to
  `python/docs/api.rst`.
- **Changelog:** add a line under `Unreleased` in `CHANGELOG.md`.

### 7. Commit

Commit in three parts, so that every commit passes the checks:

| Commit | Steps | Example subject |
|--------|-------|-----------------|
| The C++ function and its tests | 1–2 | `C++: Add pricing.intrinsic_value` |
| The binding, wrapper, stubs and Python tests | 3–5 | `C++ & Python: Expose pricing.intrinsic_value` |
| The docs and changelog | 6 | `docs: Document pricing.intrinsic_value` |

The binding and its wrapper must be in the same commit:
`tests/unit/test_bindings.py` fails if a binding has no wrapper.

Then push and open a pull request; CI runs every check.

## Passing arrays between C++ and Python

Vectors and matrices cross between C++ and Python **without being copied**:

| Direction | How | Result |
|-----------|-----|--------|
| Python → C++ | The function takes `const qf::math::matrix_cref&` (or `vector_cref`); the binding marks the argument `.noconvert()` | C++ reads the numpy array's memory in place |
| C++ → Python | The function returns `qf::math::matrix` (or `vector`) by value | The numpy array takes over the buffer C++ allocated |

This works because `qf::math::matrix` is row-major, the same layout as a numpy
array. The conditions:

- **Python callers pass C-contiguous `float64` numpy arrays.** That is numpy's
  default (`np.array(...)`, `np.zeros(...)`, row slices like `a[1:3]`). Lists,
  other dtypes, Fortran-ordered arrays, transposes and column slices like
  `a[:, 1:3]` raise `TypeError`, because passing them would need a copy.
  `np.ascontiguousarray(a, dtype=np.float64)` converts them, as an explicit
  copy.
- **Without `.noconvert()`, pybind11 silently copies** any array that does not
  fit, so every vector and matrix argument needs it.
- **Inputs are read-only views.** A function that releases the GIL reads the
  array while other Python threads run, so callers must not modify it during
  the call.

To give Python a view of a matrix that a C++ object keeps (rather than a new
result), return a `const` reference with
`py::return_value_policy::reference_internal`. numpy then shows the C++ memory
read-only, and keeps the object alive while the array exists:

```cpp
.def("weights", &portfolio::weights, py::return_value_policy::reference_internal)
```

`python/tests/unit/test_quant_finance.py` tests both directions for
`scale_matrix`; copy its zero-copy tests for new functions.

## Debugging

- **In VS Code** (C++ tests, C++ called from Python, viewing Eigen matrices):
  see [vscode.md](vscode.md#running-tests).
- **Crashes or races:** run `just cpp-test-asan` or `just cpp-test-tsan`.
- **C++ log messages:** turn them on from Python:

  ```python
  import logging
  from quant_finance.logger import Level, Logger

  logging.basicConfig(level=logging.DEBUG)
  Logger.get().set_level(Level.DEBUG)
  ```
