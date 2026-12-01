add_library(quant_finance STATIC
    src/example.cpp
    src/logger.cpp
)
add_library(quant_finance::quant_finance ALIAS quant_finance)

find_package(Eigen3 CONFIG REQUIRED)
target_link_libraries(quant_finance PUBLIC Eigen3::Eigen)

find_package(spdlog CONFIG REQUIRED)
target_link_libraries(quant_finance PRIVATE spdlog::spdlog $<BUILD_INTERFACE:qf_warnings>)

configure_file(
    inc/quant_finance/version.hpp.in
    ${CMAKE_CURRENT_BINARY_DIR}/generated/quant_finance/version.hpp
    @ONLY
)

target_include_directories(quant_finance PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/inc>
    $<BUILD_INTERFACE:${CMAKE_CURRENT_BINARY_DIR}/generated>
    $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

target_compile_features(quant_finance PUBLIC cxx_std_20)
set_target_properties(quant_finance PROPERTIES
    POSITION_INDEPENDENT_CODE ON
    # libquant_financed.a, so the debug and release libraries can share one
    # package folder.
    DEBUG_POSTFIX d
)

# --- Install (component "dev"; wheel builds install only "python") ---
set(_qf_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/quant_finance")

install(TARGETS quant_finance
    EXPORT quant_finance_targets
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT dev
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} COMPONENT dev
    INCLUDES DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
)
install(DIRECTORY inc/quant_finance
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
    COMPONENT dev
    FILES_MATCHING
        PATTERN "*.hpp"
        PATTERN "groups.hpp" EXCLUDE
)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/generated/quant_finance/version.hpp
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/quant_finance
    COMPONENT dev
)
install(EXPORT quant_finance_targets
    NAMESPACE quant_finance::
    FILE quant_financeTargets.cmake
    DESTINATION ${_qf_cmake_dir}
    COMPONENT dev
)

configure_package_config_file(
    ${PROJECT_SOURCE_DIR}/cmake/quant_financeConfig.cmake.in
    ${CMAKE_CURRENT_BINARY_DIR}/quant_financeConfig.cmake
    INSTALL_DESTINATION ${_qf_cmake_dir}
)
write_basic_package_version_file(
    ${CMAKE_CURRENT_BINARY_DIR}/quant_financeConfigVersion.cmake
    COMPATIBILITY SameMajorVersion
)
install(FILES
    ${CMAKE_CURRENT_BINARY_DIR}/quant_financeConfig.cmake
    ${CMAKE_CURRENT_BINARY_DIR}/quant_financeConfigVersion.cmake
    DESTINATION ${_qf_cmake_dir}
    COMPONENT dev
)

if(BUILD_TESTING)
    add_subdirectory(tests)
endif()

# The C++ package zip (the package preset). Here, not in the top-level
# CMakeLists.txt, because it needs the dependency versions found above.
if(QF_PACKAGE)
    include(Packaging)
endif()
