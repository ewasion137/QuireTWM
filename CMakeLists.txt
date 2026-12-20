cmake_minimum_required(VERSION 3.20)
project(QuireTWM VERSION 1.1.0 LANGUAGES CXX C)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Статический рантайм для Release/RelWithDebInfo — запускается на любой чистой Windows без VCRUNTIME DLL
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

if(MSVC)
  add_compile_options(/permissive- /utf-8 /EHsc /D_CRT_SECURE_NO_WARNINGS /wd5321 /wd4100)
endif()

file(GLOB LUA_RAW_SOURCES "third_party/lua/*.c")
set(LUA_SOURCES "")
foreach(SRC ${LUA_RAW_SOURCES})
  if(NOT SRC MATCHES "(lua|luac)\\.c$")
    list(APPEND LUA_SOURCES ${SRC})
  endif()
endforeach()

add_library(lua_lib STATIC ${LUA_SOURCES})
target_compile_definitions(lua_lib PRIVATE LUA_OPNAMES)
target_include_directories(lua_lib PUBLIC third_party/lua)

if(MSVC)
  target_compile_options(lua_lib PRIVATE /W0)
endif()

add_subdirectory(core)

add_executable(QuireTWM
    core/src/main.cpp
    core/src/app.rc
)
target_include_directories(QuireTWM PRIVATE third_party third_party/lua)
target_compile_definitions(QuireTWM PRIVATE $<$<CONFIG:RelWithDebInfo>:QUIRE_TRACE>)

if(MSVC)
  target_compile_options(QuireTWM PRIVATE /W4)
endif()

target_link_libraries(QuireTWM PRIVATE
    core_lib
    lua_lib
    user32
    dwmapi
    dcomp
    d2d1
    dwrite
    shell32
    winmm
    advapi32
)

add_custom_target(sync_scripts ALL
    COMMAND ${CMAKE_COMMAND} -E copy_directory
    "${CMAKE_CURRENT_SOURCE_DIR}/scripts"
    "$<TARGET_FILE_DIR:QuireTWM>/scripts"
)

add_dependencies(QuireTWM sync_scripts)

add_executable(debug_watchdog core/src/debug_watchdog.c)
target_link_libraries(debug_watchdog PRIVATE dbghelp)
