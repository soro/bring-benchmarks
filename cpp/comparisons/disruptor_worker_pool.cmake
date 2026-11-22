set(BRING_WORKER_POOL_DISRUPTOR_SOURCE_DIR "" CACHE PATH "Path to the pinned Abc-Arbitrage/Disruptor-cpp source tree")
if(NOT BRING_WORKER_POOL_DISRUPTOR_SOURCE_DIR)
  return()
endif()

set(disruptor_dir "${BRING_WORKER_POOL_DISRUPTOR_SOURCE_DIR}/Disruptor")
# Cover the native implementation, including its header-only sequencer and work processor.
# A source archive and a git checkout of the same revision give the same digest.
file(GLOB disruptor_files CONFIGURE_DEPENDS "${disruptor_dir}/*.cpp" "${disruptor_dir}/*.h")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${disruptor_files})
set(disruptor_manifest "")
foreach(path IN LISTS disruptor_files)
  file(SHA256 "${path}" digest)
  get_filename_component(name "${path}" NAME)
  string(APPEND disruptor_manifest "${name} ${digest}\n")
endforeach()
string(SHA256 disruptor_hash "${disruptor_manifest}")
if(NOT disruptor_hash STREQUAL "afa3b87541c03eea33bc5eff17facecb06da71668964ad0a4f505b1191fc557b")
  message(FATAL_ERROR "Expected Abc-Arbitrage/Disruptor-cpp commit 7d5b3c232a2209a3b7cb1d879b50f8aac398ac19")
endif()

# The busy-spin work pool needs Boost headers. Its timed path uses none of the
# compiled Boost libraries used by the upstream blocking waits and schedulers.
find_path(BRING_DISRUPTOR_BOOST_INCLUDE_DIR boost/thread.hpp REQUIRED)
set(disruptor_sources
  BusySpinWaitStrategy.cpp
  FixedSequenceGroup.cpp
  ProcessingSequenceBarrier.cpp
  Sequence.cpp
  SequenceGroups.cpp
  SpinWait.cpp
  TypeInfo.cpp
  Util.cpp)
list(TRANSFORM disruptor_sources PREPEND "${disruptor_dir}/")
add_library(bring_disruptor_worker_pool STATIC ${disruptor_sources})
target_compile_features(bring_disruptor_worker_pool PRIVATE cxx_std_23)
target_include_directories(bring_disruptor_worker_pool SYSTEM PUBLIC
  "${BRING_WORKER_POOL_DISRUPTOR_SOURCE_DIR}" "${BRING_DISRUPTOR_BOOST_INCLUDE_DIR}")
target_link_libraries(bring_disruptor_worker_pool PUBLIC Threads::Threads)
target_compile_definitions(bring_disruptor_worker_pool INTERFACE BRING_HAS_DISRUPTOR_WORKER_POOL=1)
