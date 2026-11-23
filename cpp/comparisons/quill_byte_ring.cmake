set(BRING_QUILL_SOURCE_DIR "" CACHE PATH "Path to the Quill v13.1.0 source tree for byte-ring benchmarks")
if(NOT BRING_QUILL_SOURCE_DIR)
  return()
endif()

# BoundedSPSCQueue.h and its complete set of Quill includes at this revision.
# Common.h, in particular, sets the alignment of the shared cursors.
set(quill_manifest "")
foreach(header IN ITEMS Attributes.h BoundedSPSCQueue.h Common.h MathUtilities.h QuillError.h)
  set(path "${BRING_QUILL_SOURCE_DIR}/include/quill/core/${header}")
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${path}")
  file(SHA256 "${path}" digest)
  string(APPEND quill_manifest "${header} ${digest}\n")
endforeach()
string(SHA256 quill_headers_sha256 "${quill_manifest}")
if(NOT quill_headers_sha256 STREQUAL "e75210dbe9efa1c1abfe1b220cea43192452bf517b428b1c0017dd53c5584bcb")
  message(FATAL_ERROR "Unexpected Quill queue headers. Use v13.1.0 at 78c0696c5be589488d882c280796dfa06bdcd492.")
endif()

add_library(bring_quill_byte_ring INTERFACE)
target_include_directories(bring_quill_byte_ring SYSTEM INTERFACE "${BRING_QUILL_SOURCE_DIR}/include")
target_compile_definitions(bring_quill_byte_ring INTERFACE BRING_HAS_QUILL_BYTE_RING=1)
