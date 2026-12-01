# Run by CPack after it has installed quant_finance into its staging folder and
# before it zips that folder (see Packaging.cmake). Adds the libraries
# quant_finance needs, from vcpkg, so the zip works on its own.
#
# vcpkg installs the manifest's dependencies (cpp/vcpkg.json) without the
# "tests" feature into a separate folder, so test-only libraries such as
# GoogleTest are left out and nothing has to be listed here. It reuses
# vcpkg's binary cache, so this takes a second or two.

set(_root "${CPACK_QF_DEPENDENCIES_DIR}")
file(REMOVE_RECURSE "${_root}")
execute_process(
    COMMAND "${CPACK_QF_VCPKG_ROOT}/vcpkg" install
        "--triplet=${CPACK_QF_VCPKG_TRIPLET}"
        "--x-install-root=${_root}"
    WORKING_DIRECTORY "${CPACK_QF_VCPKG_MANIFEST_DIR}"
    OUTPUT_QUIET
    COMMAND_ERROR_IS_FATAL ANY
)

set(_deps "${_root}/${CPACK_QF_VCPKG_TRIPLET}")
set(_stage "${CPACK_TEMPORARY_INSTALL_DIRECTORY}")
# Headers and libraries, release and debug (the libraries' CMake configs use
# the debug ones when the other project builds in Debug).
file(COPY "${_deps}/include" "${_deps}/lib" "${_deps}/debug" DESTINATION "${_stage}")
# CMake configs and licences (share/<name>/copyright); vcpkg-* are vcpkg's
# own build helpers.
file(GLOB _ports LIST_DIRECTORIES true "${_deps}/share/*")
foreach(_port IN LISTS _ports)
    cmake_path(GET _port FILENAME _name)
    if(NOT _name MATCHES "^vcpkg-")
        file(COPY "${_port}" DESTINATION "${_stage}/share")
    endif()
endforeach()
