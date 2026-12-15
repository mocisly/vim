add_library(xdiff STATIC ${xdiff})
target_include_directories(xdiff PRIVATE "${vim_src}/proto")
target_compile_options(xdiff PRIVATE /FIstdint.h)
add_library(libvterm STATIC ${vterm})
target_compile_definitions(libvterm PRIVATE INLINE= VSNPRINTF=vim_vsnprintf SNPRINTF=vim_snprintf
    IS_COMBINING_FUNCTION=utf_iscomposing_uint WCWIDTH_FUNCTION=utf_uint2cells
    GET_SPECIAL_PTY_TYPE_FUNCTION=get_special_pty_type _CRT_SECURE_NO_WARNINGS)
target_include_directories(libvterm PUBLIC "${vim_src}/libvterm/include")

file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/generated/$<CONFIG>/pathdef.c"
    INPUT "${CMAKE_CURRENT_LIST_DIR}/pathdef.c.in")
add_executable(vim WIN32 ${vim_sources} "${gui_source}" "${vim_src}/vim.rc"
    "${CMAKE_CURRENT_BINARY_DIR}/generated/$<CONFIG>/pathdef.c")
set_target_properties(vim PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/$<CONFIG>/vim")
target_include_directories(vim PRIVATE "${vim_src}" "${vim_src}/proto")
target_link_libraries(vim PRIVATE libvterm xdiff version comctl32 ws2_32 netapi32)
target_compile_options(vim PRIVATE "$<$<COMPILE_LANGUAGE:C,CXX>:/MP;/source-charset:utf-8>")
target_link_options(vim PRIVATE /MANIFEST:NO /STACK:8388608)
target_compile_definitions(vim PRIVATE
    WIN32 WINVER=0x0601 _WIN32_WINNT=0x0601 HAVE_STDINT_H HAVE_PATHDEF
    _CRT_NONSTDC_NO_DEPRECATE _CRT_SECURE_NO_WARNINGS _WINSOCK_DEPRECATED_NO_WARNINGS
    FEAT_GUI_MSWIN FEAT_BIG FEAT_PROFILE FEAT_JOB_CHANNEL FEAT_TERMINAL
    FEAT_DIRECTX DYNAMIC_DIRECTX FEAT_DIRECTX_COLOR_EMOJI DYNAMIC_ICONV DYNAMIC_GETTEXT
    VSNPRINTF=vim_vsnprintf SNPRINTF=vim_snprintf)

file(READ "${vim_src}/version.c" version)
if(version MATCHES "included_patches\\[\\][^0-9]*([0-9]+)")
    set_source_files_properties("${vim_src}/vim.rc" PROPERTIES
        COMPILE_DEFINITIONS "VIM_VERSION_PATCHLEVEL=${CMAKE_MATCH_1}")
endif()

if(VIM_ENABLE_PYTHON3)
    find_package(Python3 3.8 COMPONENTS Development.Module)
    if(Python3_Development.Module_FOUND)
        set(vim_python ON)
        target_sources(vim PRIVATE "${vim_src}/if_python3.c")
        target_include_directories(vim PRIVATE ${Python3_INCLUDE_DIRS})
        target_compile_definitions(vim PRIVATE FEAT_PYTHON3 DYNAMIC_PYTHON3
            DYNAMIC_PYTHON3_STABLE_ABI DYNAMIC_PYTHON3_DLL="python3.dll"
            Py_LIMITED_API=0x03080000 Py_NO_ENABLE_SHARED)
    endif()
endif()
