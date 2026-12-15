set(vim_src "${VIM_UPSTREAM_SOURCE_DIR}/src")
set(vim_makefile "${vim_src}/Make_mvc.mak")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${vim_makefile}" "${vim_src}/version.c")

# Join NMake continuations, then read only the first assignment of each
# object list. Optional features and the EXE entry point are selected below.
file(READ "${vim_makefile}" makefile)
string(REPLACE "\\\n" " " makefile "${makefile}")
function(vim_object_sources variable result)
    string(REGEX MATCH "\n${variable}[ \t]*=[ \t]*([^\n]+)" line "${makefile}")
    string(REGEX MATCHALL "[A-Za-z0-9_]+\\.obj" objects "${CMAKE_MATCH_1}")
    if(NOT objects)
        message(FATAL_ERROR "Cannot read ${variable} from ${vim_makefile}")
    endif()
    list(TRANSFORM objects REPLACE "\\.obj$" ".c")
    set(${result} "${objects}" PARENT_SCOPE)
endfunction()

vim_object_sources(OBJ core)
vim_object_sources(GUI_OBJ gui)
vim_object_sources(XDIFF_OBJ xdiff)
vim_object_sources(TERM_OBJ vterm)
list(REMOVE_ITEM core pathdef.c)
list(REMOVE_ITEM vterm terminal.c)
list(REMOVE_ITEM gui gui_w32.c)
list(TRANSFORM xdiff PREPEND "${vim_src}/xdiff/")
list(TRANSFORM vterm PREPEND "${vim_src}/libvterm/src/")
set(vim_sources ${core} ${gui} os_w32exe.c version.c gui_dwrite.cpp job.c channel.c terminal.c)
list(TRANSFORM vim_sources PREPEND "${vim_src}/")

# Each patch has one output. Only that file needs a build-tree copy.
function(vim_patch patch relative output)
    find_package(Git REQUIRED)
    set(root "${CMAKE_CURRENT_BINARY_DIR}/patch-work")
    set(input "${VIM_UPSTREAM_SOURCE_DIR}/${relative}")
    set(diff "${CMAKE_CURRENT_SOURCE_DIR}/patches/vim/${patch}")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${diff}")
    get_filename_component(directory "${relative}" DIRECTORY)
    file(MAKE_DIRECTORY "${root}/${directory}")
    if(EXISTS "${input}")
        # Normalize CRLF checkouts to the LF context used by the patches.
        set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${input}")
        file(READ "${input}" content)
        file(CONFIGURE OUTPUT "${root}/${relative}" CONTENT "@content@" @ONLY NEWLINE_STYLE UNIX)
    else()
        file(REMOVE "${root}/${relative}")
    endif()
    # Prevent git apply from resolving paths against the enclosing checkout.
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -E env "GIT_CEILING_DIRECTORIES=${CMAKE_CURRENT_BINARY_DIR}"
            "${GIT_EXECUTABLE}" -c core.autocrlf=false apply --whitespace=nowarn "${diff}"
        WORKING_DIRECTORY "${root}" RESULT_VARIABLE status)
    if(NOT status EQUAL 0 OR NOT EXISTS "${root}/${relative}")
        message(FATAL_ERROR "Cannot apply ${patch} to ${VIM_UPSTREAM_SOURCE_DIR}")
    endif()
    # Preserve timestamps when reconfiguring with identical inputs.
    set(result "${CMAKE_CURRENT_BINARY_DIR}/vim-source/${relative}")
    configure_file("${root}/${relative}" "${result}" COPYONLY)
    set(${output} "${result}" PARENT_SCOPE)
endfunction()

set(gui_source "${vim_src}/gui_w32.c")
if(VIM_ENABLE_DARK_TITLE_BAR)
    vim_patch(0001-dark-title-bar.patch src/gui_w32.c gui_source)
endif()
if(VIM_ENABLE_VIM_PLUG)
    vim_patch(0002-vim-plug.patch runtime/autoload/plug.vim plug_source)
endif()
