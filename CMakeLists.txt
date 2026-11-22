cmake_minimum_required(VERSION 3.23)
project(bring-bench VERSION 0.1.0 LANGUAGES CXX)

include(CTest)
set(BRING_SOURCE_DIR "${PROJECT_SOURCE_DIR}/deps/bring" CACHE PATH "Bring library checkout")
if(NOT EXISTS "${BRING_SOURCE_DIR}/cpp/CMakeLists.txt")
  message(FATAL_ERROR "Initialize deps/bring with git submodule update --init deps/bring or set BRING_SOURCE_DIR.")
endif()
# The benchmark suite owns its tests and targets. This also supports older Bring revisions.
set(BRING_BUILD_TESTS OFF)
set(BRING_BUILD_BENCHMARKS OFF)
add_subdirectory("${BRING_SOURCE_DIR}/cpp" _deps/bring EXCLUDE_FROM_ALL)

option(BRING_BENCHMARKS_ENABLE_WARNINGS "Enable warnings for benchmark targets" ON)
function(bring_bench_warnings target)
  if(BRING_BENCHMARKS_ENABLE_WARNINGS)
    target_compile_options(${target} PRIVATE
      $<$<CXX_COMPILER_ID:MSVC>:/W4>
      $<$<COMPILE_LANG_AND_ID:CXX,AppleClang,Clang,GNU>:-Wall;-Wextra;-Wpedantic>)
  endif()
endfunction()

find_package(Python3 REQUIRED COMPONENTS Interpreter)
function(bring_record_provenance target)
  add_custom_command(TARGET ${target} POST_BUILD
    COMMAND "${Python3_EXECUTABLE}" -B "${PROJECT_SOURCE_DIR}/cpp/provenance.py"
      --binary "$<TARGET_FILE:${target}>" --bring-source "${BRING_SOURCE_DIR}"
    COMMENT "Recording build inputs for ${target}"
    VERBATIM)
endfunction()

add_subdirectory(cpp)
