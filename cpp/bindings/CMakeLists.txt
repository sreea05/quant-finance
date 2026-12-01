# --- Dependencies (only needed for the bindings target) ---
# Development.Module (not Development): extension modules must not link libpython,
# which manylinux images deliberately do not provide.
find_package(Python REQUIRED COMPONENTS Interpreter Development.Module)

# pybind11 is installed via `uv sync --group dev` (pip package).
# Resolve its CMake config dir from the Python package.
execute_process(
    COMMAND "${Python_EXECUTABLE}" -m pybind11 --cmakedir
    OUTPUT_VARIABLE pybind11_DIR
    OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY
)
find_package(pybind11 CONFIG REQUIRED)

pybind11_add_module(
    _core
    main.cpp
    src/root.cpp
    src/example.cpp
    src/logger.cpp
)
target_include_directories(_core PRIVATE
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/inc>
)

target_link_libraries(_core PRIVATE quant_finance::quant_finance qf_warnings)

find_package(Eigen3 CONFIG REQUIRED)
target_link_libraries(_core PRIVATE Eigen3::Eigen)

# Copy extension to Python package for development. Skipped during wheel builds
# (scikit-build-core defines SKBUILD), which install it via the python component.
# A custom target marked ALL runs on every build even when _core is up-to-date,
# so switching between Debug and Release always updates the extension.
# copy_if_different avoids touching the file when content hasn't changed.
set(_py_pkg_dir "${PROJECT_SOURCE_DIR}/../python/src/quant_finance")
if(EXISTS "${_py_pkg_dir}" AND NOT DEFINED SKBUILD)
    add_custom_target(copy_core_binding ALL
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            $<TARGET_FILE:_core>
            "${_py_pkg_dir}/$<TARGET_FILE_NAME:_core>"
        COMMENT "Copying _core extension to python/src/quant_finance/"
        VERBATIM
    )
    add_dependencies(copy_core_binding _core)

    # Regenerate the committed type stubs (python/src/quant_finance/_core/*.pyi)
    # from the copied extension whenever _core is rebuilt, so they never go
    # stale. The old stubs are removed first, so a deleted binding module loses
    # its stub. Runs from python/ so ruff uses python/ruff.toml.
    set(_stubs_stamp "${CMAKE_CURRENT_BINARY_DIR}/stubs.stamp")
    add_custom_command(
        OUTPUT "${_stubs_stamp}"
        COMMAND ${CMAKE_COMMAND} -E rm -rf "${_py_pkg_dir}/_core"
        COMMAND ${CMAKE_COMMAND} -E env "PYTHONPATH=${_py_pkg_dir}/.."
            "${Python_EXECUTABLE}" -m pybind11_stubgen quant_finance._core --exit-code
            -o "${_py_pkg_dir}/.."
        COMMAND "${Python_EXECUTABLE}" -m ruff format --quiet "${_py_pkg_dir}/_core"
        COMMAND ${CMAKE_COMMAND} -E touch "${_stubs_stamp}"
        DEPENDS _core
        WORKING_DIRECTORY "${PROJECT_SOURCE_DIR}/../python"
        COMMENT "Generating Python type stubs in python/src/quant_finance/_core/"
        VERBATIM
    )
    add_custom_target(generate_stubs ALL DEPENDS "${_stubs_stamp}")
    add_dependencies(generate_stubs copy_core_binding)
endif()

# Wheel contents (used by scikit-build-core): the extension plus the pure-Python
# package files and type stubs.
install(TARGETS _core LIBRARY DESTINATION quant_finance COMPONENT python)
if(DEFINED SKBUILD)
    install(DIRECTORY "${_py_pkg_dir}/"
        DESTINATION quant_finance
        COMPONENT python
        FILES_MATCHING
            PATTERN "*.py"
            PATTERN "*.pyi"
            PATTERN "py.typed"
            PATTERN "__pycache__" EXCLUDE
    )
endif()
