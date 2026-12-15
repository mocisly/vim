# Keep assets current even when the executable does not need relinking.
add_custom_target(vim_assets
    COMMAND "${CMAKE_COMMAND}"
        "-Dsource=${VIM_UPSTREAM_SOURCE_DIR}"
        "-Ddestination=$<TARGET_FILE_DIR:vim>"
        "-Dextras=${CMAKE_CURRENT_SOURCE_DIR}/assets/vim"
        "-Dplug=${plug_source}"
        -P "${CMAKE_CURRENT_LIST_DIR}/SyncAssets.cmake"
    VERBATIM)
add_dependencies(vim vim_assets)
