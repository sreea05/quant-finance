# Developing quant_finance

How to write code in this repository: the architecture, the daily loop, and a
complete walkthrough of adding a new feature. For the tooling inventory, see
[infrastructure.md](infrastructure.md).

## Architecture

The code is built in three layers. Logic lives only in the bottom one.

```
  Python users                      C++ users
       │                                 │
       ▼                                 │
┌───────────────────────────────┐        │
│ python/src/quant_finance/     │        │
│   *.py   validation, typing,  │        │
│          docs, numpy handling │        │
└──────────────┬────────────────┘        │
               ▼                         │
┌───────────────────────────────┐        │
│ cpp/bindings/   (_core)       │        │
│   thin pybind11 glue only     │        │
└──────────────┬────────────────┘        │
               ▼                         ▼
┌──────────────────────────────────────────────┐
│ cpp/lib/   quant_finance static library      │
│   inc/quant_finance/  public headers (qf::)  │
│   src/                implementation         │
└──────────────────────────────────────────────┘
```

| Layer | Put here | Don't put here |
|-------|----------|----------------|
| `cpp/lib` | All finance and numerical logic, input checks that protect invariants, logging | Anything that knows about Python |
| `cpp/bindings` | `def`/`class_` calls, argument names, GIL release, conversions | Logic, validation |
| `python/src/quant_finance` | Pythonic signatures, conversion and validation of array-likes, docstrings, re-exports | Numerical work that belongs in C++ |

Every public C++ symbol lives in namespace `qf` (`qf::math`, `qf::example`,
and so on). Each Python submodule `quant_finance.<name>` wraps the bindings in
`quant_finance._core.<name>`.

## Setup

```bash
export VCPKG_ROOT=/path/to/vcpkg   # any vcpkg checkout; versions come from cpp/vcpkg.json
just install                       # venv, C++ packages, pre-commit hook
```

Open the repository in VS Code and install the recommended extensions. CMake
Tools picks up the presets, and C++ TestMate lists the C++ tests.

## Daily loop

```bash
just cpp-test-unit-release     # build, then run C++ unit tests (fastest feedback)
just py-test-release           # rebuild, then run all Python tests against the new extension
just cpp-format py-format      # before committing (pre-commit checks this anyway)
```

Running a single test:

```bash
# C++: by CTest name regex, or directly with a gtest filter
cd cpp && ../python/.venv/bin/ctest --preset release -R black_scholes
cpp/build/release/lib/tests/unit/unit_tests --gtest_filter='black_scholes.*'

# Python (after just cpp-build-release)
cd python && uv run pytest tests/unit/test_pricing.py -k reference -v
```

Interactive Python against your build:

```bash
just cpp-build-release
cd python && PYTHONPATH=src uv run python
```

The project is deliberately not installed into the venv, so `src/` must be on
the path. pytest, mypy and Sphinx already handle this.

## Walkthrough: adding a feature

This example adds a Black–Scholes call price, `qf::pricing::black_scholes_call`,
and exposes it as `quant_finance.pricing.black_scholes_call`. Every step below
has been run end to end against this repository. Use the same steps for any new
functionality. The example code is illustrative; replace it with your own.

### 1. C++ header

`cpp/lib/inc/quant_finance/pricing/black_scholes.hpp`:

```cpp
#pragma once

/// @file black_scholes.hpp
/// @brief Black-Scholes pricing of European options.

namespace qf::pricing
{
    /**
     * @brief Price of a European call option under the Black-Scholes model.
     * @ingroup qf_functions
     *
     * @param spot       Current price of the underlying, > 0.
     * @param strike     Strike price, > 0.
     * @param rate       Continuously compounded risk-free rate.
     * @param volatility Annualised volatility, > 0.
     * @param expiry     Time to expiry in years, > 0.
     * @return           The option price.
     * @throws std::invalid_argument If any positivity requirement is violated.
     */
    [[nodiscard]] double black_scholes_call(double spot, double strike, double rate, double volatility, double expiry);
} // namespace qf::pricing
```

- Document every parameter, including its **units and conventions** (rates
  continuously compounded or not? time in years under which day count?).
  Doxygen fails the docs build if a parameter is undocumented.
- Add `@ingroup` with one of the groups in `groups.hpp` (`qf_functions`,
  `qf_classes`, `qf_types`), or define a new group there.
- Use `qf::math::vector` and `qf::math::matrix` (`math/types.hpp`) for
  linear-algebra arguments. Pass them as `const Eigen::Ref<const qf::math::matrix>&`.

### 2. C++ implementation

`cpp/lib/src/pricing/black_scholes.cpp`:

```cpp
#include <cmath>
#include <numbers>
#include <stdexcept>

#include "quant_finance/pricing/black_scholes.hpp"

namespace
{
    double normal_cdf(const double x)
    {
        return 0.5 * std::erfc(-x / std::numbers::sqrt2);
    }
} // namespace

namespace qf::pricing
{
    double black_scholes_call(
        const double spot, const double strike, const double rate, const double volatility, const double expiry
    )
    {
        if (!(spot > 0.0) || !(strike > 0.0) || !(volatility > 0.0) || !(expiry > 0.0))
        {
            throw std::invalid_argument("spot, strike, volatility and expiry must be positive");
        }
        const double sqrt_t = std::sqrt(expiry);
        const double d1 =
            (std::log(spot / strike) + (rate + 0.5 * volatility * volatility) * expiry) / (volatility * sqrt_t);
        const double d2 = d1 - volatility * sqrt_t;
        return spot * normal_cdf(d1) - strike * std::exp(-rate * expiry) * normal_cdf(d2);
    }
} // namespace qf::pricing
```

Then add the source file to `cpp/lib/CMakeLists.txt`:

```cmake
add_library(quant_finance STATIC
    src/example.cpp
    src/logger.cpp
    src/pricing/black_scholes.cpp
)
```

Headers need no CMake change: everything under `inc/quant_finance/` is on the
include path and is installed automatically.

### 3. C++ tests

`cpp/lib/tests/unit/test_black_scholes.cpp`:

```cpp
#include <stdexcept>

#include <gtest/gtest.h>

#include "quant_finance/pricing/black_scholes.hpp"

using qf::pricing::black_scholes_call;

// Reference: the standard at-the-money benchmark (S=K=100, r=5%, vol=20%, T=1) = 10.4506,
// cross-checked independently (e.g. against QuantLib or a separate implementation).
TEST(black_scholes, call_matches_reference_value)
{
    EXPECT_NEAR(black_scholes_call(100.0, 100.0, 0.05, 0.2, 1.0), 10.450583572185565, 1e-12);
}

TEST(black_scholes, deep_in_the_money_call_approaches_forward_intrinsic)
{
    EXPECT_NEAR(black_scholes_call(1000.0, 1.0, 0.0, 0.2, 1.0), 999.0, 1e-9);
}

TEST(black_scholes, rejects_non_positive_inputs)
{
    EXPECT_THROW(static_cast<void>(black_scholes_call(0.0, 100.0, 0.05, 0.2, 1.0)), std::invalid_argument);
    EXPECT_THROW(static_cast<void>(black_scholes_call(100.0, -1.0, 0.05, 0.2, 1.0)), std::invalid_argument);
    EXPECT_THROW(static_cast<void>(black_scholes_call(100.0, 100.0, 0.05, 0.0, 1.0)), std::invalid_argument);
    EXPECT_THROW(static_cast<void>(black_scholes_call(100.0, 100.0, 0.05, 0.2, 0.0)), std::invalid_argument);
}
```

Add it to `cpp/lib/tests/unit/CMakeLists.txt` (`add_executable(unit_tests ...)`).
CTest discovers the new tests automatically. Then:

```bash
just cpp-format
just cpp-test-unit-release
just cpp-test-coverage      # must stay at 100% line/branch/decision
just cpp-tidy
```

Testing numerical code:

- **Reference values.** Compare against an independent source (textbook
  tables, published papers, QuantLib) and cite it in a comment.
- **Explicit tolerances.** Use `EXPECT_NEAR` with a tolerance justified by the
  algorithm, never `EXPECT_EQ` on computed doubles.
- **Properties and limits.** Test put–call parity, monotonicity, boundary and
  asymptotic behaviour, and symmetry.
- **Every validation branch.** Coverage requires each `throw` to be exercised.
- **Integration tests** (`tests/integration/`) are for workflows that combine
  several components, e.g. building a curve and then pricing off it.

### 4. Python bindings

Each submodule gets a header and a source file.

`cpp/bindings/inc/pricing.hpp`:

```cpp
#pragma once

#include <pybind11/pybind11.h>

namespace py = pybind11;

void add_pricing(py::module_& parent);
```

`cpp/bindings/src/pricing.cpp`:

```cpp
#include <quant_finance/pricing/black_scholes.hpp>

#include "pricing.hpp"

void add_pricing(py::module_& parent)
{
    py::module_ pricing = parent.def_submodule("pricing", "Option pricing");
    pricing.def(
        "black_scholes_call",
        &qf::pricing::black_scholes_call,
        py::arg("spot"),
        py::arg("strike"),
        py::arg("rate"),
        py::arg("volatility"),
        py::arg("expiry")
    );
}
```

Register it in `cpp/bindings/src/root.cpp` (`#include "pricing.hpp"` and
`add_pricing(parent);`), and add `src/pricing.cpp` to `pybind11_add_module(...)`
in `cpp/bindings/CMakeLists.txt`.

Binding rules:

- Name every argument with `py::arg`. That gives keyword arguments and
  readable signatures.
- Register enums and classes **before** any function that uses them.
  Otherwise the signatures and stubs show raw C++ types.
- For heavy computation, add `py::call_guard<py::gil_scoped_release>()` (see
  `bindings/src/example.cpp`). Only do this when the function touches no
  Python objects.
- Let C++ exceptions propagate. pybind11 translates them:

  | C++ exception | Python exception |
  |---------------|------------------|
  | `std::invalid_argument`, `std::domain_error`, `std::length_error`, `std::range_error` | `ValueError` |
  | `std::out_of_range` | `IndexError` |
  | `std::overflow_error` | `OverflowError` |
  | `std::bad_alloc` | `MemoryError` |
  | any other `std::exception` | `RuntimeError` |

### 5. Type stubs

```bash
just py-stubs      # writes python/src/quant_finance/_core/pricing.pyi
```

Commit the generated `.pyi` files. CI fails if they are out of date.

### 6. Python wrapper

`python/src/quant_finance/pricing.py`:

```python
"""Option pricing."""

from quant_finance._core import pricing as _pricing


def black_scholes_call(
    spot: float, strike: float, rate: float, volatility: float, expiry: float
) -> float:
    """Price a European call option under the Black-Scholes model.

    :param spot: Current price of the underlying, > 0.
    :param strike: Strike price, > 0.
    :param rate: Continuously compounded risk-free rate.
    :param volatility: Annualised volatility, > 0.
    :param expiry: Time to expiry in years, > 0.
    :return: The option price.
    :raises ValueError: If any positivity requirement is violated.
    """
    return _pricing.black_scholes_call(spot, strike, rate, volatility, expiry)
```

Export it from `python/src/quant_finance/__init__.py`:

```python
from quant_finance import example, logger, pricing
...
__all__ = ["__version__", "example", "logger", "pricing"]
```

The wrapper is where array-like inputs get converted and checked (see
`example.py`: `np.asarray(..., dtype=np.float64)` plus a shape check), and
where Python-only conveniences go. Even when it only forwards, keep it: it
gives users a stable, documented, typed API, independent of the binding
layout.

### 7. Python tests

`python/tests/unit/test_pricing.py`:

```python
"""Unit tests for quant_finance.pricing."""

import pytest

from quant_finance.pricing import black_scholes_call


def test_call_matches_reference_value() -> None:
    assert black_scholes_call(100.0, 100.0, 0.05, 0.2, 1.0) == pytest.approx(10.450583572185565, abs=1e-12)


def test_rejects_non_positive_spot() -> None:
    with pytest.raises(ValueError, match="must be positive"):
        black_scholes_call(0.0, 100.0, 0.05, 0.2, 1.0)
```

The C++ tests cover the numerics. The Python tests cover the binding: names,
argument conversion, exception translation, and the wrapper's own logic. Then:

```bash
just py-format
just py-typecheck
just py-test-coverage      # must stay at 100%
```

### 8. Documentation

- **C++:** the Doxygen comments from step 1. Check with `just cpp-docs`;
  warnings are errors.
- **Python:** add the function to `python/docs/api.rst`, then build with
  `just py-docs`:

  ```rst
  Pricing
  -------

  .. autofunction:: quant_finance.pricing.black_scholes_call
  ```

- **Changelog:** add a line under `## [Unreleased]` → `### Added` in
  `CHANGELOG.md`.

### 9. Final check and commit

```bash
just cpp-test-release py-test-release cpp-test-coverage py-test-coverage \
     cpp-tidy py-typecheck py-stubs-check cpp-docs py-docs
```

Add `just cpp-test-asan cpp-test-tsan` if the change involves memory
management, shared state or threads.

Commit in small steps, with the subject prefixed by area. For example:
`C++: Add Black-Scholes call pricing`, `C++: Expose pricing to Python`,
`Python: Add quant_finance.pricing wrapper`. Then open a pull request; CI runs
everything above on Linux, macOS and Windows.

## Design guidelines for library code

- **Validate at the C++ boundary.** Public functions check their
  preconditions and throw `std::invalid_argument` with a message that names
  the offending input. Users of both languages get the same checks.
- **Make conventions explicit.** Day counts, compounding, calendars, units and
  sign conventions belong in types or parameter docs, never in assumptions.
- **Keep functions pure** where possible. Shared state must be thread-safe;
  the logger shows the pattern (atomics, and a lock that is never held while
  calling out).
- **Log sparingly.** `qf::logger::get().debug(...)` is cheap when disabled, but
  the message string is still built. Keep logging out of inner loops.
- **Use Eigen types for vectors and matrices.** pybind11 converts them to and
  from numpy automatically (`#include <pybind11/eigen.h>` in the binding file).
  Fortran-ordered `float64` arrays avoid a copy.
- **Fix what CI reports.** Warnings, clang-tidy findings and coverage gaps
  mostly point at real problems. If you must suppress one, put the
  justification next to the suppression.

## Debugging

- **A C++ test in VS Code:** in the Testing panel (C++ TestMate), right-click
  the test and choose Debug. gdb starts with Eigen pretty printers loaded.
- **C++ called from Python:**
  1. Build debug (`just cpp-build-debug`).
  2. Start Python (e.g. `cd python && PYTHONPATH=src uv run python`) and run
     `import os; os.getpid()`.
  3. In VS Code, run **Attach to pybind11 extension** and pick that process.
  4. Set breakpoints in `cpp/`, then call the function from Python.
- **Memory errors and races:** `just cpp-test-asan` and `just cpp-test-tsan`
  rerun the C++ tests with sanitizers. They report the faulting line.
- **Seeing C++ logs from Python:**

  ```python
  import logging
  from quant_finance.logger import Level, Logger

  logging.basicConfig(level=logging.DEBUG)
  Logger.get().set_level(Level.DEBUG)
  ```
