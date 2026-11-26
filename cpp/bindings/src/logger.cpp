#include <optional>
#include <utility>

#include <pybind11/functional.h>
#include <pybind11/stl.h>
#include <quant_finance/logger.hpp>

#include "logger.hpp"

void add_logger(py::module_& parent)
{
    const py::module_ logger = parent.def_submodule("logger", "Logger");

    // Register the enum before any function that uses it, so their signatures
    // name the Python type rather than the raw C++ type.
    py::enum_<qf::logger::level>(logger, "level")
        .value("TRACE", qf::logger::level::TRACE)
        .value("DEBUG", qf::logger::level::DEBUG)
        .value("INFO", qf::logger::level::INFO)
        .value("WARN", qf::logger::level::WARN)
        .value("ERR", qf::logger::level::ERR)
        .value("CRITICAL", qf::logger::level::CRITICAL)
        .value("OFF", qf::logger::level::OFF)
        .export_values();

    py::class_<qf::logger>(logger, "logger")
        .def_static("get", &qf::logger::get, py::return_value_policy::reference)
        .def("set_level", &qf::logger::set_level, py::arg("log_level"))
        .def("get_level", &qf::logger::get_level)
        // pybind11 acquires the GIL whenever the C++ side invokes the callback.
        // std::optional makes the signature (and stubs) accept None.
        .def(
            "set_callback",
            [](qf::logger& self, std::optional<qf::logger::callback> cb)
            {
                self.set_callback(std::move(cb).value_or(qf::logger::callback {}));
            },
            py::arg("callback")
        )
        .def("flush", &qf::logger::flush)
        .def("trace", &qf::logger::trace, py::arg("msg"))
        .def("debug", &qf::logger::debug, py::arg("msg"))
        .def("info", &qf::logger::info, py::arg("msg"))
        .def("warn", &qf::logger::warn, py::arg("msg"))
        .def("error", &qf::logger::error, py::arg("msg"))
        .def("critical", &qf::logger::critical, py::arg("msg"));

    // The C++ logger is a static that outlives the interpreter. Drop any Python
    // callback before finalisation so it is not destroyed without the GIL.
    py::module_::import("atexit").attr("register")(py::cpp_function(
        []
        {
            qf::logger::get().set_callback({});
        }
    ));
}
