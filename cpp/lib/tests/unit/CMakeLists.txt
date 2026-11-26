add_executable(unit_tests
    test_example.cpp
    test_logger.cpp
    test_version.cpp
)

find_package(Threads REQUIRED)

target_link_libraries(unit_tests
    PRIVATE
        quant_finance
        qf_warnings
        Threads::Threads
        GTest::gtest
        GTest::gtest_main
)

gtest_discover_tests(unit_tests
    DISCOVERY_MODE PRE_TEST
    PROPERTIES LABELS unit
)
