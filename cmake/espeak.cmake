set(mbrola_source_url "https://github.com/numediart/MBROLA/archive/bf17e9e1416a647979ac683657a536e8ca5d880e.zip")
set(mbrola_checksum "5a7c02a926dc48ab6d1af0e4c8ab53fc191a7e4337de6df57b6706e140fa3087")

set(espeak_source_url "https://github.com/espeak-ng/espeak-ng/archive/fbe4b3764285c35b1f035cb8d09ad9fc19f71c30.zip")
set(espeak_checksum "0879c9daaea2a3777e61a5e2c6c5f2e91b312ab29c562091c99bbfd82d261bee")
set(espeak_so_version "1.52.0.1")

ExternalProject_Add(espeak
    SOURCE_DIR ${external_dir}/espeak
    BINARY_DIR ${PROJECT_BINARY_DIR}/external/espeak
    INSTALL_DIR ${PROJECT_BINARY_DIR}/external
    URL ${espeak_source_url}
    URL_HASH SHA256=${espeak_checksum}
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
    PATCH_COMMAND ${patch_bin} --batch --unified -p1 --directory=<SOURCE_DIR>
                -i ${patches_dir}/espeak.patch ||
                    echo "patch cmd failed, likely already patched"
    CMAKE_ARGS -DCMAKE_BUILD_TYPE=Release
        -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
        -DCMAKE_PREFIX_PATH=<INSTALL_DIR>
        -DCMAKE_INSTALL_LIBDIR=lib
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON
        -DCMAKE_POLICY_DEFAULT_CMP0091=NEW
        -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>DLL
        -DENABLE_TESTS=OFF
        -DBUILD_SHARED_LIBS=ON
        -DBUILD_STATIC_LIBS=ON
        -DUSE_MBROLA=${WITH_MBROLA}
        -DUSE_LIBSONIC=OFF
        -DUSE_LIBPCAUDIO=OFF
        -DUSE_SPEECHPLAYER=OFF
        -DESPEAK_BUILD_MANPAGES=OFF
    BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --config $<CONFIG>
    INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --config $<CONFIG>
    BUILD_ALWAYS False
)

if (WITH_MBROLA)
    if (WIN32)
        set(_mbrola_cmakelists "${CMAKE_BINARY_DIR}/mbrola_CMakeLists.txt")
        file(WRITE ${_mbrola_cmakelists}
    "cmake_minimum_required(VERSION 3.10)
    project(mbrola C)

    set(MBROLA_COMMON_SRCS
        Engine/mbrola.c
        Engine/diphone.c
        Parser/phone.c
        Parser/parser_input.c
        Parser/input_file.c
        Parser/phonbuff.c
        Misc/audio.c
        Misc/vp_error.c
        Misc/mbralloc.c
        Misc/common.c
        Database/database.c
        Database/database_old.c
        Database/diphone_info.c
        Database/little_big.c
        Database/hash_tab.c
        Database/zstring_list.c
        Database/rom_handling.c
        Database/rom_database.c)

    add_executable(mbrola Standalone/synth.c \${MBROLA_COMMON_SRCS})
    target_include_directories(mbrola PRIVATE Parser Standalone Misc LibOneChannel LibMultiChannel Engine Database)
    target_compile_definitions(mbrola PRIVATE ROMDATABASE_STORE ROMDATABASE_INIT)

    target_compile_definitions(mbrola PRIVATE _CRT_SECURE_NO_WARNINGS)

    install(TARGETS mbrola RUNTIME DESTINATION bin)
    ")

        ExternalProject_Add(mbrola
            SOURCE_DIR ${external_dir}/mbrola
            BINARY_DIR ${PROJECT_BINARY_DIR}/external/mbrola
            INSTALL_DIR ${PROJECT_BINARY_DIR}/external
            URL ${mbrola_source_url}
            URL_HASH SHA256=${mbrola_checksum}
            DOWNLOAD_EXTRACT_TIMESTAMP TRUE
            CONFIGURE_COMMAND ${CMAKE_COMMAND} -E copy_directory <SOURCE_DIR> <BINARY_DIR>
                COMMAND ${CMAKE_COMMAND} -E copy ${_mbrola_cmakelists} <BINARY_DIR>/CMakeLists.txt
                COMMAND ${CMAKE_COMMAND} -S <BINARY_DIR> -B <BINARY_DIR>/build
                    -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
                    -DCMAKE_POLICY_DEFAULT_CMP0091=NEW
                    -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>DLL
            BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR>/build --config $<CONFIG>
            INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR>/build --config $<CONFIG>
            BUILD_ALWAYS False
        )
    else()
        ExternalProject_Add(mbrola
            SOURCE_DIR ${external_dir}/mbrola
            BINARY_DIR ${PROJECT_BINARY_DIR}/external/mbrola
            INSTALL_DIR ${PROJECT_BINARY_DIR}/external
            URL ${mbrola_source_url}
            URL_HASH SHA256=${mbrola_checksum}
            DOWNLOAD_EXTRACT_TIMESTAMP TRUE
            CONFIGURE_COMMAND cp -r --no-target-directory <SOURCE_DIR> <BINARY_DIR>
            BUILD_COMMAND ${MAKE}
            BUILD_ALWAYS False
            INSTALL_COMMAND mkdir -p ${external_bin_dir} && cp <BINARY_DIR>/Bin/mbrola ${external_bin_dir}
        )
    endif()

    ExternalProject_Add_StepDependencies(espeak configure mbrola)
endif()

if(WIN32)
    list(APPEND deps_libs
            "${external_lib_dir}/espeak-ng.lib"
            "${external_lib_dir}/ucd.lib")
else()
    list(APPEND deps_libs
            "${external_lib_dir}/libespeak-ng.a"
            "${external_lib_dir}/libucd.a")
endif()

list(APPEND deps espeak)
if(WITH_MBROLA)
    list(APPEND deps mbrola)
endif()