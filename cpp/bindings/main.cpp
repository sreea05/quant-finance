#include <pybind11/pybind11.h>

#include "root.hpp"

PYBIND11_MODULE(_core, m)
{
    m.doc() = "Compiled C++ core of the quant_finance package.";
    add_root(m);
}
