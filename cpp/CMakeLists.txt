find_package(Threads REQUIRED)

option(BRING_BENCHMARKS_ENABLE_WARNINGS "Enable warnings for benchmark targets" ON)
option(BRING_BENCHMARKS_BUILD_DISRUPTOR "Build the disruptor4cpp comparison benchmark" ON)
option(BRING_BENCHMARKS_BUILD_FOLLY "Build the Folly ProducerConsumerQueue comparison benchmark" ON)
option(BRING_BENCHMARKS_BUILD_BBQ "Build the BBQ SPSC comparison benchmark" ON)

set(BRING_BENCHMARKS_ROOT_DIR "${CMAKE_CURRENT_LIST_DIR}/..")

set(BRING_SOURCE_DIR
    "${BRING_BENCHMARKS_ROOT_DIR}/../bring"
    CACHE PATH "Path to the bring source checkout")

set(BRING_BENCHMARKS_BENCHMARK_SOURCE_DIR
    "${BRING_BENCHMARKS_ROOT_DIR}/contrib/benchmark"
    CACHE PATH "Path to the Google Benchmark source checkout")

set(BRING_BENCHMARKS_DISRUPTOR_SOURCE_DIR
    "${BRING_BENCHMARKS_ROOT_DIR}/contrib/disruptor4cpp"
    CACHE PATH "Path to the disruptor4cpp source checkout")

set(BRING_BENCHMARKS_FOLLY_SOURCE_DIR
    "${BRING_BENCHMARKS_ROOT_DIR}/contrib/folly"
    CACHE PATH "Path to the Folly source checkout")

set(BRING_BENCHMARKS_BBQ_SOURCE_DIR
    "${BRING_BENCHMARKS_ROOT_DIR}/contrib/bbq"
    CACHE PATH "Path to the BBQ source checkout")

if(NOT TARGET bring::bring)
  if(EXISTS "${BRING_SOURCE_DIR}/CMakeLists.txt")
    set(BRING_BUILD_TESTS OFF CACHE BOOL "" FORCE)
    add_subdirectory("${BRING_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/_deps/bring" EXCLUDE_FROM_ALL)
  else()
    message(FATAL_ERROR "BRING_SOURCE_DIR does not point to a bring checkout: ${BRING_SOURCE_DIR}")
  endif()
endif()

find_package(benchmark CONFIG QUIET)
if(NOT benchmark_FOUND)
  if(EXISTS "${BRING_BENCHMARKS_BENCHMARK_SOURCE_DIR}/CMakeLists.txt")
    set(BENCHMARK_ENABLE_TESTING OFF CACHE BOOL "" FORCE)
    set(BENCHMARK_ENABLE_GTEST_TESTS OFF CACHE BOOL "" FORCE)
    set(BENCHMARK_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
    add_subdirectory(
      "${BRING_BENCHMARKS_BENCHMARK_SOURCE_DIR}"
      "${CMAKE_CURRENT_BINARY_DIR}/_deps/benchmark"
      EXCLUDE_FROM_ALL)
  else()
    message(FATAL_ERROR "Google Benchmark was not found and contrib/benchmark is missing")
  endif()
endif()

function(bring_benchmarks_enable_warnings target)
  if(NOT BRING_BENCHMARKS_ENABLE_WARNINGS)
    return()
  endif()

  target_compile_options(
    ${target}
    PRIVATE
      $<$<CXX_COMPILER_ID:MSVC>:/W4>
      $<$<COMPILE_LANG_AND_ID:CXX,AppleClang,Clang,GNU>:-Wall;-Wextra;-Wpedantic>)
endfunction()

function(bring_add_benchmark target source)
  add_executable(${target} ${source})
  target_compile_features(${target} PRIVATE cxx_std_23)
  target_link_libraries(${target} PRIVATE bring::bring benchmark::benchmark Threads::Threads)
  bring_benchmarks_enable_warnings(${target})
endfunction()

add_subdirectory(benchmarks)
