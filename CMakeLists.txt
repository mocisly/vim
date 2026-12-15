cmake_minimum_required(VERSION 3.26)
project(vim LANGUAGES C CXX)

if(NOT WIN32 OR NOT MSVC)
    message(FATAL_ERROR "This integration targets Windows with MSVC.")
endif()

set(VIM_UPSTREAM_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/upstream/vim"
    CACHE PATH "Unmodified Vim checkout")
cmake_path(IS_PREFIX VIM_UPSTREAM_SOURCE_DIR "${CMAKE_BINARY_DIR}" NORMALIZE inside_vim)
if(inside_vim OR CMAKE_SOURCE_DIR STREQUAL CMAKE_BINARY_DIR)
    message(FATAL_ERROR "Use a separate build directory outside the Vim source tree.")
endif()
option(VIM_ENABLE_PYTHON3 "Enable dynamic Python 3 support when headers are available" ON)
option(VIM_ENABLE_DARK_TITLE_BAR "Apply the my-fork dark title bar patch" OFF)
option(VIM_ENABLE_VIM_PLUG "Include the my-fork copy of vim-plug" OFF)

include(cmake/VimSource.cmake)
include(cmake/VimCore.cmake)
include(cmake/VimAssets.cmake)
set_property(DIRECTORY PROPERTY VS_STARTUP_PROJECT vim)

include(CTest)
if(BUILD_TESTING)
    add_test(NAME vim_smoke COMMAND vim -f -Nu NONE -U NONE -i NONE -n -es
        -S "${CMAKE_CURRENT_SOURCE_DIR}/tests/smoke.vim")
    set_tests_properties(vim_smoke PROPERTIES
        TIMEOUT 30
        ENVIRONMENT "EXPECT_PLUG=$<BOOL:${VIM_ENABLE_VIM_PLUG}>;EXPECT_PYTHON=$<BOOL:${vim_python}>"
        ENVIRONMENT_MODIFICATION "VIM=unset:;VIMRUNTIME=unset:")
endif()
