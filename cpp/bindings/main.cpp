#include <string>

#include <pybind11/pybind11.h>
#include <quant_finance/version.hpp>

#include "root.hpp"

PYBIND11_MODULE(_core, m)
{
    m.doc() = "Compiled C++ core of the quant_finance package.";
    m.attr("__version__") = std::string(qf::version);
    add_root(m);
}
