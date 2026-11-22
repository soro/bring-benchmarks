set(BRING_FIREDANCER_SOURCE_DIR "" CACHE PATH "Path to the Firedancer v26.10.8 source tree")
if(NOT BRING_FIREDANCER_SOURCE_DIR)
  return()
endif()
if(NOT CMAKE_SYSTEM_NAME STREQUAL "Linux" OR NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64|AMD64)$")
  message(FATAL_ERROR "The Tango byte benchmark uses Firedancer's native Linux x86-64 publication protocol")
endif()

# Build the unchanged Tango primitives and their diagnostic dependencies.
set(tango_root "${BRING_FIREDANCER_SOURCE_DIR}")
set(tango_sources
  src/tango/dcache/fd_dcache.c src/tango/fctl/fd_fctl.c src/tango/fseq/fd_fseq.c
  src/tango/mcache/fd_mcache.c src/util/cstr/fd_cstr.c src/util/env/fd_env.c
  src/util/fd_util.c src/util/io/fd_io.c src/util/log/fd_backtrace.c
  src/util/log/fd_log.c src/util/tile/fd_tile.c)
file(GLOB_RECURSE tango_headers RELATIVE "${tango_root}" CONFIGURE_DEPENDS
  "${tango_root}/src/tango/*.h" "${tango_root}/src/util/*.h")
list(REMOVE_ITEM tango_headers src/util/fd_version_generated.h)
set(tango_files ${tango_sources} ${tango_headers})
list(SORT tango_files)
set(tango_manifest "")
foreach(file IN LISTS tango_files)
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${tango_root}/${file}")
  file(SHA256 "${tango_root}/${file}" digest)
  string(APPEND tango_manifest "${file} ${digest}\n")
endforeach()
string(SHA256 tango_digest "${tango_manifest}")
if(NOT tango_digest STREQUAL "e706aec34c307a1129f86b338f5db8139725356c98906be5ca9ca1c0f665e23d")
  message(FATAL_ERROR "Expected Firedancer v26.10.8, commit ccf8664261dc8091bc9b97ab1e7a64f91c87d6e2")
endif()

enable_language(C)
list(TRANSFORM tango_sources PREPEND "${tango_root}/")
add_library(bring_tango_byte_ring STATIC ${tango_sources} "${CMAKE_CURRENT_LIST_DIR}/tango_byte_ring.cpp")
target_compile_features(bring_tango_byte_ring PRIVATE c_std_17 cxx_std_23)
target_include_directories(bring_tango_byte_ring SYSTEM PUBLIC "${tango_root}/src")
target_compile_definitions(bring_tango_byte_ring PUBLIC
  FD_HAS_X86=1 FD_HAS_HOSTED=1 FD_HAS_THREADS=1 FD_HAS_ATOMIC=1 BRING_HAS_TANGO_BYTE_RING=1)
option(BRING_TANGO_ATOMIC_AVX "Assume aligned 256-bit stores are atomic on the benchmark CPU" OFF)
if(BRING_TANGO_ATOMIC_AVX)
  target_compile_definitions(bring_tango_byte_ring PUBLIC BRING_TANGO_ATOMIC_AVX=1 FD_HAS_SSE=1 FD_HAS_AVX=1)
  target_compile_options(bring_tango_byte_ring PRIVATE $<$<COMPILE_LANGUAGE:C>:-mavx2>)
else()
  target_compile_definitions(bring_tango_byte_ring PUBLIC BRING_TANGO_ATOMIC_AVX=0)
endif()

# Unused Firedancer diagnostics/boot code refers to the rest of its runtime.
target_compile_options(bring_tango_byte_ring PRIVATE -fwrapv -ffunction-sections -fdata-sections)
target_link_options(bring_tango_byte_ring INTERFACE LINKER:--gc-sections)
target_link_libraries(bring_tango_byte_ring PUBLIC Threads::Threads)
