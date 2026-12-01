# Adding a feature

A walkthrough, from the C++ function to the pull request. It adds
`intrinsic_value(spot, strike)` (the intrinsic value of a call option,
`max(spot - strike, 0)`) to a new area called `pricing`, in a new header for
option payoffs. Replace the names with your own; if the area or the header
already exists, add to it instead of creating it.

Read [architecture.md](architecture.md) first. Every step follows the rules in
[CONTRIBUTING.md](../CONTRIBUTING.md#conventions).

## 1. Write the C++ function

Files go in a folder per area, one header per concept
([rule](../CONTRIBUTING.md#c)).

- **Header:** `cpp/lib/inc/quant_finance/pricing/payoff.hpp`. Declare the
  function in `namespace qf::pricing`, with a Doxygen comment that puts it in
  a group (`@ingroup qf_functions`). `pricing` is a new namespace, so also
  document the namespace itself, once
  ([how](writing-docs.md#c-doxygen)): without that, the function is missing
  from its namespace's page, and the docs build does not warn.
- **Source:** `cpp/lib/src/pricing/payoff.cpp`. Add it to the
  `add_library(quant_finance ...)` list in `cpp/lib/CMakeLists.txt`.

Throw `std::invalid_argument` for invalid inputs; Python users get a
`ValueError`. Take vectors and matrices as `const qf::math::vector_cref&` /
`const qf::math::matrix_cref&` and return them by value
([why](architecture.md#passing-arrays-between-c-and-python)).

## 2. Test it in C++

- **Test file:** `cpp/lib/tests/unit/pricing/test_payoff.cpp`. Add
  `pricing/test_payoff.cpp` to the `add_executable(unit_tests ...)` list in
  `cpp/lib/tests/unit/CMakeLists.txt`.
- Compare results with `EXPECT_NEAR` against reference values from a trusted
  source, noted in a comment, and test every error case.
- Tests that combine several features (for example, building a curve and then
  pricing with it) go in `cpp/lib/tests/integration/` instead, added to
  `add_executable(integration_tests ...)` in its `CMakeLists.txt`.

```bash
just cpp-test
just cpp-test-coverage    # must stay at 100%
```

## 3. Expose it to Python

- **Declare it:** add `void add_pricing(py::module_& parent);` to
  `cpp/bindings/inc/bindings.hpp`.
- **Binding:** `cpp/bindings/src/pricing.cpp`:

  ```cpp
  #include <quant_finance/pricing/payoff.hpp>

  #include "bindings.hpp"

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

  If the function takes or returns vectors or matrices, also
  `#include <pybind11/eigen.h>` and mark each such argument `.noconvert()`,
  for example `py::arg("rates").noconvert()`. If it is slow, add
  `py::call_guard<py::gil_scoped_release>()` so other Python threads keep
  running. `cpp/bindings/src/example.cpp` does both.
- **Register it:** call `add_pricing(m);` in `cpp/bindings/src/main.cpp`, and
  add `src/pricing.cpp` to `pybind11_add_module(...)` in
  `cpp/bindings/CMakeLists.txt`.
- **Type stubs:** build (`just cpp-build`); it regenerates
  `python/src/quant_finance/_core/pricing.pyi`. Commit it
  ([what it is](architecture.md#type-stubs)).

## 4. Write the Python wrapper

Each bound name gets a typed, documented wrapper in the module of the same
name. How to wrap depends on what is bound:

| Bound from C++ | Python wrapper | Example |
|----------------|----------------|---------|
| Function | A function with type hints and a docstring that calls the binding | `example.scale_matrix` |
| Class | A class that holds the C++ object, with a typed, documented method for each bound method | `logger.Logger` |
| Enum | An `enum.IntEnum` with the same names and values, converted when calling C++, and a test that they match | `logger.Level`, `test_level_mirrors_the_cpp_enum` |
| Constant | Re-exported by the package and listed in `python/docs/api.rst` | `__version__` |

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

Type vector and matrix arguments as `npt.NDArray[np.float64]` and pass them on
unchanged. Then add `pricing` to the imports and `__all__` in
`python/src/quant_finance/__init__.py`.

## 5. Test it in Python

Create `python/tests/unit/test_pricing.py`. Check that the function returns the
right value and raises `ValueError` on bad input; detailed numerical tests
belong in C++.

```bash
just py-test-coverage     # must stay at 100%
just py-type-check
```

## 6. Document it

- Add `.. autofunction:: quant_finance.pricing.intrinsic_value` to
  `python/docs/api.rst`. Sphinx documents only what is listed there.
- Add a line under `Unreleased` in `CHANGELOG.md`.

## 7. Commit and open a pull request

Commit in three parts, so that every commit passes the checks:

| Commit | Steps | Example subject |
|--------|-------|-----------------|
| The C++ function and its tests | 1–2 | `C++: Add pricing.intrinsic_value` |
| The binding, wrapper, stubs and Python tests | 3–5 | `C++ & Python: Expose pricing.intrinsic_value` |
| The docs and changelog | 6 | `docs: Document pricing.intrinsic_value` |

The binding and its wrapper must be in the same commit:
`python/tests/unit/test_bindings.py` fails if a binding has no wrapper.

Then run `just check` and open a pull request
([CONTRIBUTING.md](../CONTRIBUTING.md#making-a-change)).
