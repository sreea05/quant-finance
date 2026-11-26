add_executable(integration_tests test_example.cpp)

target_link_libraries(integration_tests
    PRIVATE
        quant_finance
        qf_warnings
        GTest::gtest
        GTest::gtest_main
)

gtest_discover_tests(integration_tests
    DISCOVERY_MODE PRE_TEST
    PROPERTIES LABELS integration
)
