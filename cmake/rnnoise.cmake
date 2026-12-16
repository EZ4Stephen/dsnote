set(rnnoise_source_url "https://github.com/freedv/rnnoise/archive/fc853c0d8520e7d27d3c4347cd599eb4cc0f4387.zip")
set(rnnoise_checksum "7a7ff55f11f4384c78e816f253571e0e663a36790b7d08e8aac7b138f18ffa34")

# adding prefix rnnoise_ to avoid symbol collision with libopus
set(rnnoise_symbol_defs
    pitch_downsample=rnnoise_pitch_downsample
    pitch_search=rnnoise_pitch_search
    remove_doubling=rnnoise_remove_doubling
    _celt_lpc=rnnoise__celt_lpc
    celt_iir=rnnoise_celt_iir
    _celt_autocorr=rnnoise__celt_autocorr
    compute_gru=rnnoise_compute_gru
    compute_dense=rnnoise_compute_dense)

if (WIN32)
    string(JOIN "\n  " _rnnoise_defs_lines ${rnnoise_symbol_defs})

    # Generates a CMakeLists.txt
    set(_rnnoise_cmakelists "${CMAKE_BINARY_DIR}/rnnoise_CMakeLists.txt")
    file(WRITE ${_rnnoise_cmakelists}
"cmake_minimum_required(VERSION 3.10)
project(rnnoise C)

file(GLOB RNNOISE_SRC src/*.c)

# x86 RTCD
list(APPEND RNNOISE_SRC
    src/x86/x86_dnn_map.c
    src/x86/x86cpu.c
    src/x86/nnet_sse4_1.c
    src/x86/nnet_avx2.c)

add_library(rnnoise STATIC \${RNNOISE_SRC})
target_include_directories(rnnoise PUBLIC include src)

target_compile_definitions(rnnoise PRIVATE
    RNN_ENABLE_X86_RTCD
    CPU_INFO_BY_ASM
    ${_rnnoise_defs_lines})

# Below line is only for MSVC, would need modification if accomodating MinGW/clang.
set_source_files_properties(src/x86/nnet_avx2.c PROPERTIES COMPILE_OPTIONS /arch:AVX2)

install(TARGETS rnnoise ARCHIVE DESTINATION lib)
install(FILES include/rnnoise.h DESTINATION include)
")

    ExternalProject_Add(rnnoise
        SOURCE_DIR ${external_dir}/rnnoise
        BINARY_DIR ${PROJECT_BINARY_DIR}/external/rnnoise
        INSTALL_DIR ${PROJECT_BINARY_DIR}/external
        URL ${rnnoise_source_url}
        URL_HASH SHA256=${rnnoise_checksum}
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE
        CONFIGURE_COMMAND ${CMAKE_COMMAND} -E copy_directory <SOURCE_DIR> <BINARY_DIR>
            COMMAND ${CMAKE_COMMAND} -E copy ${_rnnoise_cmakelists} <BINARY_DIR>/CMakeLists.txt
            COMMAND ${CMAKE_COMMAND} -S <BINARY_DIR> -B <BINARY_DIR>/build
                -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
                -DCMAKE_POLICY_DEFAULT_CMP0091=NEW
                -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL
        BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR>/build --config $<CONFIG>
        INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR>/build --config $<CONFIG>
        BUILD_ALWAYS False
    )

    list(APPEND deps_libs "${external_lib_dir}/rnnoise.lib")
else()
    if(${autoconf_bin} MATCHES "-NOTFOUND$")
       message(FATAL_ERROR "autoconf not found but it is required to build rnnoise")
    endif()
    if(${automake_bin} MATCHES "-NOTFOUND$")
       message(FATAL_ERROR "automake not found but it is required to build rnnoise")
    endif()
    if(${libtool_bin} MATCHES "-NOTFOUND$")
       message(FATAL_ERROR "libtool not found but it is required to build rnnoise")
    endif()

    set(rnnoise_cflags "")
    foreach(_def IN LISTS rnnoise_symbol_defs)
        string(APPEND rnnoise_cflags "-D${_def} ")
    endforeach()
    string(APPEND rnnoise_cflags "-fpie")

    set(rnnoise_opts --enable-rtcd)

    ExternalProject_Add(rnnoise
        SOURCE_DIR ${external_dir}/rnnoise
        BINARY_DIR ${PROJECT_BINARY_DIR}/external/rnnoise
        INSTALL_DIR ${PROJECT_BINARY_DIR}/external
        URL ${rnnoise_source_url}
        URL_HASH SHA256=${rnnoise_checksum}
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE
        PATCH_COMMAND patch --batch --unified -p1 --directory=<SOURCE_DIR> -i ${patches_dir}/rnnoise.patch
        CONFIGURE_COMMAND cp -r --no-target-directory <SOURCE_DIR> <BINARY_DIR> && <BINARY_DIR>/autogen.sh &&
            <BINARY_DIR>/configure --prefix=<INSTALL_DIR> --libdir=<INSTALL_DIR>/lib
            --disable-examples --disable-doc --disable-shared --enable-static --with-pic
            CFLAGS=${rnnoise_cflags}
            ${rnnoise_opts}
        BUILD_COMMAND ${MAKE}
        BUILD_ALWAYS False
        INSTALL_COMMAND make DESTDIR=/ install
    )

    list(APPEND deps_libs "${external_lib_dir}/librnnoise.a")
endif()

list(APPEND deps rnnoise)
