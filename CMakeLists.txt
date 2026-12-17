cmake_minimum_required(VERSION 3.21)
project(MediaCenterUpdater LANGUAGES NONE)

option(MCU_DEV "Use isolated settings, a non-elevated manifest and check-only mode" OFF)
option(BUILD_TESTING "Build the C test harness for the assembly core" ON)

if(NOT WIN32)
    message(FATAL_ERROR "Media Center Updater requires the Windows x64 build tools.")
endif()
if(BUILD_TESTING)
    enable_language(C)
    if(NOT MSVC OR NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
        message(FATAL_ERROR "Use the Microsoft x64 tools for the test harness.")
    endif()
    set(CMAKE_C_STANDARD 11)
    set(CMAKE_C_STANDARD_REQUIRED ON)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

# CMake otherwise defaults to the 32-bit assembler when C is disabled.
if(NOT CMAKE_ASM_MASM_COMPILER AND NOT CMAKE_GENERATOR MATCHES "Visual Studio")
    set(CMAKE_ASM_MASM_COMPILER ml64)
endif()
enable_language(ASM_MASM RC)
set(CMAKE_LINK_LIBRARY_FLAG "")
set(CMAKE_ASM_MASM_LINK_EXECUTABLE
    "<CMAKE_LINKER> /nologo /out:<TARGET> <LINK_FLAGS> <OBJECTS> <LINK_LIBRARIES>")

# Keep resources, visible version strings and setup on the same version declaration.
set(version_header "${CMAKE_CURRENT_SOURCE_DIR}/src/version.h")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${version_header}")
file(STRINGS "${version_header}" declaration REGEX "^#define APP_VERSION ")
if(NOT declaration MATCHES "^#define APP_VERSION \"([0-9]+\\.[0-9]+\\.[0-9]+)\"$")
    message(FATAL_ERROR "Invalid APP_VERSION in src/version.h")
endif()
set(version_include "${CMAKE_CURRENT_BINARY_DIR}/version.inc")
file(CONFIGURE OUTPUT "${version_include}" CONTENT
    "version_chars MACRO\n    wide \"${CMAKE_MATCH_1}\"\nENDM\n" @ONLY)

add_compile_options("$<$<COMPILE_LANGUAGE:ASM_MASM>:/nologo;/W3;/WX>")
add_compile_definitions(UNICODE _UNICODE)
if(MCU_DEV)
    add_compile_definitions(MCU_DEV)
endif()

set(core_sources
    src/runtime.asm src/text.asm src/format.asm src/util.asm
    src/json.asm src/xml.asm src/http.asm src/system.asm src/models.asm
    src/settings.asm src/coordinator.asm src/discovery.asm
    src/providers.asm src/selfupdate.asm)
set(window_sources src/main.asm src/mainwindow.asm src/ui.asm src/integration.asm)
set_property(SOURCE ${core_sources} ${window_sources} APPEND PROPERTY
    OBJECT_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/src/native.inc")
set_property(SOURCE src/mainwindow.asm APPEND PROPERTY OBJECT_DEPENDS "${version_include}")

add_library(core OBJECT ${core_sources})
target_include_directories(core PUBLIC src)
target_link_libraries(core PUBLIC kernel32 winhttp crypt32 bcrypt wintrust shell32 advapi32 user32
    ole32 oleaut32 wbemuuid)

add_executable(MediaCenterUpdater WIN32 ${window_sources} src/app.rc)
target_include_directories(MediaCenterUpdater PRIVATE "${CMAKE_CURRENT_BINARY_DIR}" "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(MediaCenterUpdater PRIVATE core comctl32 uxtheme dwmapi gdiplus gdi32 taskschd)
set_property(TARGET MediaCenterUpdater PROPERTY LINKER_LANGUAGE ASM_MASM)
target_link_options(MediaCenterUpdater PRIVATE
    /MACHINE:X64 /SUBSYSTEM:WINDOWS /ENTRY:start /NODEFAULTLIB /MANIFEST:NO
    /DYNAMICBASE /HIGHENTROPYVA /NXCOMPAT /OPT:REF /OPT:ICF /INCREMENTAL:NO)

if(BUILD_TESTING)
    enable_testing()
    add_executable(tests Tests/tests.c)
    target_link_libraries(tests PRIVATE ws2_32)
    add_executable(benchmark EXCLUDE_FROM_ALL Tests/benchmark.c)
    foreach(harness tests benchmark)
        target_compile_options(${harness} PRIVATE /W4 /utf-8 /wd4100 /wd4204)
        target_link_libraries(${harness} PRIVATE core)
    endforeach()
    target_compile_definitions(tests PRIVATE MCU_INSTALL_SCRIPT=L"${CMAKE_CURRENT_SOURCE_DIR}/Installer/MediaCenterUpdater.iss")
    add_test(NAME updater COMMAND tests)
endif()
