set(BRING_AERON_SOURCE_DIR "" CACHE PATH "Path to the Aeron 1.53.3 source tree")
if(NOT BRING_AERON_SOURCE_DIR)
  return()
endif()

# Accept either a checkout or a release archive containing the pinned native client.
set(aeron_c "${BRING_AERON_SOURCE_DIR}/aeron-client/src/main/c")
file(GLOB_RECURSE aeron_files RELATIVE "${aeron_c}" CONFIGURE_DEPENDS
  "${aeron_c}/*.c" "${aeron_c}/*.h" "${aeron_c}/CMakeLists.txt")
set(aeron_manifest "")
foreach(file IN LISTS aeron_files)
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${aeron_c}/${file}")
  file(SHA256 "${aeron_c}/${file}" digest)
  string(APPEND aeron_manifest "${file} ${digest}\n")
endforeach()
string(SHA256 aeron_digest "${aeron_manifest}")
if(NOT aeron_digest STREQUAL "0b66cca17598b9ab3e669ceadf9b7f08f5dbaedf662a7b6a9717d886ea2b78b6")
  message(FATAL_ERROR "Expected Aeron 1.53.3, commit 377943bcb8256fa5279fc4e5c6d9f2a076294222")
endif()

enable_language(C)
include(CheckIncludeFile)
# Only the C client is needed. Its error reporter uses the client's global log handler.
add_subdirectory("${aeron_c}" "${CMAKE_CURRENT_BINARY_DIR}/aeron-client" EXCLUDE_FROM_ALL)
target_compile_definitions(aeron_static PRIVATE AERON_VERSION_TXT="1.53.3"
  AERON_VERSION_MAJOR=1 AERON_VERSION_MINOR=53 AERON_VERSION_PATCH=3
  AERON_VERSION_GITSHA="377943bcb8256fa5279fc4e5c6d9f2a076294222")
target_compile_features(aeron_static PRIVATE c_std_11)
add_library(bring_aeron_byte_ring INTERFACE)
target_include_directories(bring_aeron_byte_ring SYSTEM INTERFACE "${aeron_c}")
target_link_libraries(bring_aeron_byte_ring INTERFACE aeron::aeron_static Threads::Threads)
target_compile_definitions(bring_aeron_byte_ring INTERFACE BRING_HAS_AERON_BYTE_RING=1)
