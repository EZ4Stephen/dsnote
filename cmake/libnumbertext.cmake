set(libnumbertext_source_url "https://github.com/Numbertext/libnumbertext/archive/a4b0225813b015a0f796754bc6718be20dd9943c.zip")
set(libnumbertext_checksum "eb4f91e4c97bb47f8cb7a31d80fdd500024bd9160c9045cdd8dff28beeac4b7a")

if (WIN32)
    set(_libnumbertext_cmakelists "${CMAKE_BINARY_DIR}/libnumbertext_CMakeLists.txt")
    file(WRITE ${_libnumbertext_cmakelists}
"cmake_minimum_required(VERSION 3.10)
project(libnumbertext CXX)

set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(NUMBERTEXT_VERSION \"1.0.11\")
set(NUMBERTEXT_MAJOR_VERSION 1)
set(NUMBERTEXT_MINOR_VERSION 0)
set(NUMBERTEXT_MICRO_VERSION 11)
set(NUMBERTEXT_BOOST \"\")
configure_file(src/numbertext-version.h.in \${CMAKE_CURRENT_BINARY_DIR}/numbertext-version.h @ONLY)

add_library(numbertext-1.0 STATIC
    src/Soros.cxx
    src/Numbertext.cxx)
target_include_directories(numbertext-1.0
    PUBLIC
        $<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}/src>
        $<BUILD_INTERFACE:\${CMAKE_CURRENT_BINARY_DIR}>
        $<INSTALL_INTERFACE:include>)
target_compile_definitions(numbertext-1.0 PRIVATE VERBOSE)

install(TARGETS numbertext-1.0 ARCHIVE DESTINATION lib LIBRARY DESTINATION lib)
install(FILES
    src/Soros.hxx
    src/Numbertext.hxx
    \${CMAKE_CURRENT_BINARY_DIR}/numbertext-version.h
    DESTINATION include/libnumbertext)
")

    ExternalProject_Add(libnumbertext
        SOURCE_DIR ${external_dir}/libnumbertext
        BINARY_DIR ${PROJECT_BINARY_DIR}/external/libnumbertext
        INSTALL_DIR ${PROJECT_BINARY_DIR}/external
        URL ${libnumbertext_source_url}
        URL_HASH SHA256=${libnumbertext_checksum}
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE
        CONFIGURE_COMMAND ${CMAKE_COMMAND} -E copy_directory <SOURCE_DIR> <BINARY_DIR>
            COMMAND ${CMAKE_COMMAND} -E copy ${_libnumbertext_cmakelists} <BINARY_DIR>/CMakeLists.txt
            COMMAND ${CMAKE_COMMAND} -S <BINARY_DIR> -B <BINARY_DIR>/build
                -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
                -DCMAKE_INSTALL_LIBDIR=lib
                -DCMAKE_POLICY_DEFAULT_CMP0091=NEW
                -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>DLL
        BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR>/build --config $<CONFIG>
        INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR>/build --config $<CONFIG>
        BUILD_ALWAYS False
    )
else()
    if(${autoconf_bin} MATCHES "-NOTFOUND$")
       message(FATAL_ERROR "autoconf not found but it is required to build libnumbertext")
    endif()
    if(${automake_bin} MATCHES "-NOTFOUND$")
       message(FATAL_ERROR "automake not found but it is required to build libnumbertext")
    endif()
    if(${libtool_bin} MATCHES "-NOTFOUND$")
       message(FATAL_ERROR "libtool not found but it is required to build libnumbertext")
    endif()

    ExternalProject_Add(libnumbertext
        SOURCE_DIR ${external_dir}/libnumbertext
        BINARY_DIR ${PROJECT_BINARY_DIR}/external/libnumbertext
        INSTALL_DIR ${PROJECT_BINARY_DIR}/external
        URL ${libnumbertext_source_url}
        URL_HASH SHA256=${libnumbertext_checksum}
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE
        CONFIGURE_COMMAND cp -r --no-target-directory <SOURCE_DIR> <BINARY_DIR> && autoreconf -i &&
            <BINARY_DIR>/configure --prefix=<INSTALL_DIR> --libdir=<INSTALL_DIR>/lib
            --enable-shared=false --enable-static=true --with-pic=yes
        BUILD_COMMAND ${MAKE}
        BUILD_ALWAYS False
        INSTALL_COMMAND make DESTDIR=/ install
    )
endif()

if(WIN32)
    list(APPEND deps_libs "${external_lib_dir}/numbertext-1.0.lib")
else()
    list(APPEND deps_libs "${external_lib_dir}/libnumbertext-1.0.a")
endif()
list(APPEND deps libnumbertext)
