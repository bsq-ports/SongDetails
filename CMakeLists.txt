cmake_minimum_required(VERSION 3.22)

file(READ "${CMAKE_CURRENT_LIST_DIR}/qpm2.json" QPM_MANIFEST)
string(JSON PACKAGE_VERSION GET "${QPM_MANIFEST}" version)

if(EXISTS "${CMAKE_CURRENT_LIST_DIR}/ndkpath.txt")
    file(STRINGS "${CMAKE_CURRENT_LIST_DIR}/ndkpath.txt" ANDROID_NDK_PATH LIMIT_COUNT 1)
elseif(DEFINED ENV{ANDROID_NDK_HOME})
    set(ANDROID_NDK_PATH "$ENV{ANDROID_NDK_HOME}")
else()
    message(FATAL_ERROR "Run qpm2 ndk resolve before configuring")
endif()
file(TO_CMAKE_PATH "${ANDROID_NDK_PATH}" ANDROID_NDK_PATH)
set(CMAKE_TOOLCHAIN_FILE "${ANDROID_NDK_PATH}/build/cmake/android.toolchain.cmake")
set(ANDROID_PLATFORM 24)
set(ANDROID_ABI arm64-v8a)
set(ANDROID_STL c++_static)
set(ANDROID_USE_LEGACY_TOOLCHAIN_FILE OFF)

if(NOT EXISTS "$ENV{VCPKG_ROOT}/scripts/buildsystems/vcpkg.cmake")
    message(FATAL_ERROR "Set VCPKG_ROOT to your vcpkg checkout")
endif()
# vcpkg's Android triplet must use the NDK selected by QPM2.
set(ENV{ANDROID_NDK_HOME} "${ANDROID_NDK_PATH}")
set(ENV{ANDROID_NDK_ROOT} "${ANDROID_NDK_PATH}")
set(VCPKG_TARGET_TRIPLET arm64-android)
set(VCPKG_CHAINLOAD_TOOLCHAIN_FILE "${CMAKE_TOOLCHAIN_FILE}")
set(VCPKG_INSTALLED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/vcpkg_installed" CACHE PATH "vcpkg installation")
file(TO_CMAKE_PATH "$ENV{VCPKG_ROOT}/scripts/buildsystems/vcpkg.cmake" CMAKE_TOOLCHAIN_FILE)

project(songdetails LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)
set(CMAKE_VISIBILITY_INLINES_HIDDEN ON)

include(cmake/qpm-toolchain.cmake)
file(GLOB_RECURSE sources CONFIGURE_DEPENDS src/*.c src/*.cpp src/*.cc)
add_library(songdetails SHARED ${sources})
target_include_directories(songdetails PRIVATE include shared src)
target_compile_definitions(songdetails PRIVATE VERSION="${PACKAGE_VERSION}")
target_compile_options(songdetails PRIVATE -frtti -fexceptions)
target_link_options(songdetails PRIVATE -Wl,--exclude-libs,ALL -Wl,--no-undefined)
set_target_properties(songdetails PROPERTIES
    INTERPROCEDURAL_OPTIMIZATION_RELEASE ON
    INTERPROCEDURAL_OPTIMIZATION_RELWITHDEBINFO ON
    INTERPROCEDURAL_OPTIMIZATION_MINSIZEREL ON
)
find_package(unofficial-brotli CONFIG REQUIRED)
find_package(Protobuf CONFIG REQUIRED)

# Generate with the host protoc from the same vcpkg baseline as the Android runtime.
add_custom_command(
    OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/SongProto.pb.cc" "${CMAKE_CURRENT_BINARY_DIR}/SongProto.pb.h"
    COMMAND "${Protobuf_PROTOC_EXECUTABLE}"
            "--cpp_out=${CMAKE_CURRENT_BINARY_DIR}"
            "--proto_path=${CMAKE_CURRENT_SOURCE_DIR}/include"
            "${CMAKE_CURRENT_SOURCE_DIR}/include/SongProto.proto"
    DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/include/SongProto.proto" "${Protobuf_PROTOC_EXECUTABLE}"
    VERBATIM
)
target_sources(songdetails PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/SongProto.pb.cc")
target_include_directories(songdetails PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")

target_link_libraries(songdetails PRIVATE log z unofficial::brotli::brotlidec protobuf::libprotobuf)
qpm_apply_toolchain(songdetails)

add_custom_command(TARGET songdetails POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_FILE_DIR:songdetails>/debug"
    COMMAND ${CMAKE_COMMAND} -E copy "$<TARGET_FILE:songdetails>" "$<TARGET_FILE_DIR:songdetails>/debug/"
    COMMAND "${CMAKE_STRIP}" --strip-all "$<TARGET_FILE:songdetails>"
    VERBATIM
)
