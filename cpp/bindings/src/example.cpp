#include <pybind11/eigen.h>
#include <quant_finance/example.hpp>

#include "bindings.hpp"

void add_example(py::module_& parent)
{
    py::module_ example = parent.def_submodule("example", "Example module");
    // Arguments are converted (and the result returned) with the GIL held; only
    // the C++ computation itself runs with it released.
    // noconvert(): accept only arrays C++ can view in place (C-contiguous
    // float64). Anything else raises TypeError instead of being silently copied.
    // The result is returned by value, which moves its buffer into the numpy
    // array, so it is not copied either.
    example.def(
        "scale_matrix",
        &qf::example::scale_matrix,
        py::arg("mat").noconvert(),
        py::arg("scale"),
        py::call_guard<py::gil_scoped_release>()
    );
}
