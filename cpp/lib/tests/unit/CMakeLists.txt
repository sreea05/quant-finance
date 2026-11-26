add_executable(unit_tests
    test_example.cpp
    test_logger.cpp
)

# test_logger.cpp includes spdlog headers directly, so it must link spdlog
# itself to pick up SPDLOG_COMPILED_LIB / SPDLOG_FMT_EXTERNAL. Without them the
# test compiles a header-only spdlog with a separate registry (ODR violation).
find_package(spdlog CONFIG REQUIRED)

target_link_libraries(unit_tests
    PRIVATE
        quant_finance
        spdlog::spdlog
        qf_warnings
        GTest::gtest
        GTest::gtest_main
)

gtest_discover_tests(unit_tests
    DISCOVERY_MODE PRE_TEST
    PROPERTIES LABELS unit
)
