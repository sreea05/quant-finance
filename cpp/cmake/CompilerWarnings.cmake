# Interface target carrying the project's compiler warning flags.
# Link it PRIVATE to first-party targets only, so the flags never propagate to
# consumers of the library.

option(QF_WARNINGS_AS_ERRORS "Treat compiler warnings as errors" OFF)

add_library(qf_warnings INTERFACE)

if(MSVC)
    target_compile_options(qf_warnings INTERFACE
        /W4
        /permissive-
        $<$<BOOL:${QF_WARNINGS_AS_ERRORS}>:/WX>
    )
else()
    target_compile_options(qf_warnings INTERFACE
        -Wall
        -Wextra
        -Wpedantic
        -Wshadow
        -Wconversion
        -Wsign-conversion
        -Wold-style-cast
        -Wcast-align
        -Wnon-virtual-dtor
        -Woverloaded-virtual
        -Wnull-dereference
        -Wdouble-promotion
        -Wformat=2
        -Wimplicit-fallthrough
        $<$<BOOL:${QF_WARNINGS_AS_ERRORS}>:-Werror>
    )
endif()
