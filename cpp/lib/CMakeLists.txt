add_library(quant_finance STATIC
    src/example.cpp
    src/logger.cpp
)

find_package(Eigen3 CONFIG REQUIRED)
target_link_libraries(quant_finance PUBLIC Eigen3::Eigen)

find_package(spdlog CONFIG REQUIRED)
target_link_libraries(quant_finance PRIVATE spdlog::spdlog qf_warnings)

configure_file(
    inc/quant_finance/version.hpp.in
    ${CMAKE_CURRENT_BINARY_DIR}/generated/quant_finance/version.hpp
    @ONLY
)

target_include_directories(quant_finance PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/inc>
    $<BUILD_INTERFACE:${CMAKE_CURRENT_BINARY_DIR}/generated>
    $<INSTALL_INTERFACE:inc>
)

target_compile_features(quant_finance PUBLIC cxx_std_20)
set_target_properties(quant_finance PROPERTIES POSITION_INDEPENDENT_CODE ON)

if(BUILD_TESTING)
    add_subdirectory(tests)
endif()
