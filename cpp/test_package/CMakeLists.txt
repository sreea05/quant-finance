# Minimal downstream project verifying the installed CMake package works:
#   find_package(quant_finance) + link quant_finance::quant_finance.
cmake_minimum_required(VERSION 3.20)
project(quant_finance_test_package CXX)

find_package(quant_finance 0 CONFIG REQUIRED)

add_executable(test_package main.cpp)
target_link_libraries(test_package PRIVATE quant_finance::quant_finance)
