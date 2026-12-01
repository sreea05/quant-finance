# The C++ package zip (`just cpp-package`): quant_finance's "dev" install
# component, plus the libraries it needs from vcpkg (added by
# PackageDependencies.cmake), so another CMake project only has to add the
# unzipped folder to CMAKE_PREFIX_PATH.

# Shipped in the zip next to the library.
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
# Only the "dev" component: not the Python extension or anything else.
set(CPACK_INSTALL_CMAKE_PROJECTS "${PROJECT_BINARY_DIR};quant_finance;dev;/")

# Passed to PackageDependencies.cmake, which CPack runs before zipping.
cmake_path(GET CMAKE_TOOLCHAIN_FILE PARENT_PATH _qf_vcpkg_buildsystems)
cmake_path(GET _qf_vcpkg_buildsystems PARENT_PATH _qf_vcpkg_scripts)
cmake_path(GET _qf_vcpkg_scripts PARENT_PATH CPACK_QF_VCPKG_ROOT)
set(CPACK_QF_VCPKG_MANIFEST_DIR "${PROJECT_SOURCE_DIR}")
set(CPACK_QF_VCPKG_TRIPLET "${VCPKG_TARGET_TRIPLET}")
set(CPACK_QF_DEPENDENCIES_DIR "${PROJECT_BINARY_DIR}/package-dependencies")
set(CPACK_PRE_BUILD_SCRIPTS "${PROJECT_SOURCE_DIR}/cmake/PackageDependencies.cmake")

include(CPack)
