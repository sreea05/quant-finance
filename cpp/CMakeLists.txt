cmake_minimum_required(VERSION 3.20)

# vcpkg toolchain must be set before project()
if(NOT DEFINED CMAKE_TOOLCHAIN_FILE)
    if(DEFINED ENV{VCPKG_ROOT})
        set(CMAKE_TOOLCHAIN_FILE "$ENV{VCPKG_ROOT}/scripts/buildsystems/vcpkg.cmake"
            CACHE STRING "vcpkg toolchain file")
    elseif(EXISTS "/usr/local/share/vcpkg/scripts/buildsystems/vcpkg.cmake")
        set(CMAKE_TOOLCHAIN_FILE "/usr/local/share/vcpkg/scripts/buildsystems/vcpkg.cmake"
            CACHE STRING "vcpkg toolchain file")
    endif()
endif()

# The single source of truth for the version (also read by python/pyproject.toml).
project(quant_finance VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")
include(GNUInstallDirs)
include(CMakePackageConfigHelpers)
include(CompilerWarnings)

option(BUILD_TESTING "Build tests" ON)
option(QF_BUILD_BINDINGS "Build the _core Python extension module" ON)

if(BUILD_TESTING)
    enable_testing()
    find_package(GTest CONFIG REQUIRED)
    include(GoogleTest)
endif()

# --- Subdirectories ---
add_subdirectory(lib)
if(QF_BUILD_BINDINGS)
    add_subdirectory(bindings)
endif()

# The C++ package zip (cpack). Not for wheel builds, which scikit-build-core
# packages itself.
if(NOT DEFINED SKBUILD)
    include(Packaging)
endif()
