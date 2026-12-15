# The runtime directory belongs to the build. Mirror it so files removed in
# later Vim snapshots (including a disabled plug.vim) do not survive a rebuild.
set(runtime "${destination}/runtime")
file(REAL_PATH "${runtime}" resolved)
cmake_path(IS_PREFIX CMAKE_CURRENT_BINARY_DIR "${resolved}" NORMALIZE in_build)
if(NOT in_build OR NOT IS_ABSOLUTE "${destination}" OR
   NOT EXISTS "${source}/runtime/defaults.vim" OR IS_SYMLINK "${runtime}")
    message(FATAL_ERROR "Invalid runtime source or destination")
endif()
execute_process(COMMAND robocopy "${source}/runtime" "${runtime}"
    /MIR /XJ /MT:8 /R:1 /W:1 /NFL /NDL /NJH /NJS /NP
    RESULT_VARIABLE status)
# Robocopy codes 0..7 indicate success, including copies or extra files.
if(NOT status MATCHES "^[0-7]$")
    message(FATAL_ERROR "Runtime deployment failed (${status})")
endif()
if(plug)
    file(COPY_FILE "${plug}" "${runtime}/autoload/plug.vim" ONLY_IF_DIFFERENT)
endif()
foreach(asset IN ITEMS .vim ctags58 _vimrc)
    if(EXISTS "${extras}/${asset}")
        file(COPY "${extras}/${asset}" DESTINATION "${destination}")
    endif()
endforeach()
