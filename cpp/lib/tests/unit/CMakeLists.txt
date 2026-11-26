add_executable(unit_tests
    test_example.cpp
    test_logger.cpp
)

target_link_libraries(unit_tests
    PRIVATE
        quant_finance
        qf_warnings
        GTest::gtest
        GTest::gtest_main
)

gtest_discover_tests(unit_tests
    DISCOVERY_MODE PRE_TEST
    PROPERTIES LABELS unit
)
