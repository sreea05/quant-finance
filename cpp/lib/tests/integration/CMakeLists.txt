add_executable(integration_tests test_example.cpp)

target_link_libraries(integration_tests
    PRIVATE
        quant_finance
        qf_warnings
        GTest::gtest
        GTest::gtest_main
)
