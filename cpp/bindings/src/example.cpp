#include <pybind11/eigen.h>
#include <quant_finance/example.hpp>

#include "example.hpp"

void add_example(py::module_& parent)
{
    py::module_ example = parent.def_submodule("example", "Example module");
    // Arguments are converted (and the result returned) with the GIL held; only
    // the C++ computation itself runs with it released.
    example.def(
        "scale_matrix",
        &qf::example::scale_matrix,
        py::arg("mat"),
        py::arg("scale"),
        py::call_guard<py::gil_scoped_release>()
    );
}
