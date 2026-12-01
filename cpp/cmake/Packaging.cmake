# The C++ package zip (`just cpp-package`), configured by the package preset
# (Ninja Multi-Config): the "dev" install component of its Release and Debug
# builds, in one folder. It holds quant_finance only; the other
# project provides Eigen, spdlog and fmt, at the exact versions its CMake
# config requires.

# For USAGE.txt: the vcpkg baseline that gives exactly those versions.
file(READ "${PROJECT_SOURCE_DIR}/vcpkg.json" _qf_vcpkg_manifest)
string(JSON QF_VCPKG_BASELINE GET "${_qf_vcpkg_manifest}" builtin-baseline)
configure_file(
    "${PROJECT_SOURCE_DIR}/cmake/USAGE.txt.in"
    "${PROJECT_BINARY_DIR}/USAGE.txt"
    @ONLY
)
install(FILES
    "${PROJECT_SOURCE_DIR}/../LICENSE"
    "${PROJECT_BINARY_DIR}/USAGE.txt"
    DESTINATION .
    COMPONENT dev
)

set(CPACK_GENERATOR ZIP)
set(CPACK_PACKAGE_NAME quant_finance)
set(CPACK_PACKAGE_FILE_NAME
    "quant_finance-${PROJECT_VERSION}-linux-${CMAKE_SYSTEM_PROCESSOR}")
# CPack works in the build folder; only the finished zip goes to cpp/dist/.
set(CPACK_PACKAGE_DIRECTORY "${PROJECT_BINARY_DIR}/cpack")
set(CPACK_OUTPUT_FILE_PREFIX "${PROJECT_SOURCE_DIR}/dist")
set(CPACK_INCLUDE_TOPLEVEL_DIRECTORY ON)
# Only the "dev" component (not the Python extension); the package preset
# installs it for both Release and Debug.
set(CPACK_INSTALL_CMAKE_PROJECTS "${PROJECT_BINARY_DIR};quant_finance;dev;/")

include(CPack)
