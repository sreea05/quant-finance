#pragma once

#include <pybind11/pybind11.h>

namespace py = pybind11;

// Each function adds one submodule to quant_finance._core; src/main.cpp calls
// them all.

void add_example(py::module_& parent);
void add_logger(py::module_& parent);
