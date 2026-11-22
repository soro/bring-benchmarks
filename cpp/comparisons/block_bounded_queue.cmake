# This opt-in benchmark uses the RETRY_NEW path of martin-r-georgiev/block-bounded-queue.
# The upstream checkout stays untouched. Pin the exact header on which the repairs were reviewed.
set(BRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR "" CACHE PATH "Path to block-bounded-queue at 38a90ca258df3e924d803f284b4c0d6e944a201d")
if(NOT BRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR)
  return()
endif()

set(upstream "${BRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR}/src/queue/include/queue/bbq.h")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${upstream}")
file(SHA256 "${upstream}" digest)
if(NOT digest STREQUAL "6f352c09934b9ee4bc154c75f1c0fdc2e838e47bb6278caf775b855e5885e24a")
  message(FATAL_ERROR "Unexpected block-bounded-queue header. Use upstream commit 38a90ca258df3e924d803f284b4c0d6e944a201d.")
endif()

file(READ "${upstream}" header)
# Release a slot only after reading its payload. A writer may immediately reuse the block.
string(REPLACE
  "entry.block->consumed.fetch_add(1, std::memory_order_release);\n\n            T data = std::move(entry.block->entries[entry.offset]);"
  "T data = std::move(entry.block->entries[entry.offset]);\n            entry.block->consumed.fetch_add(1, std::memory_order_release);"
  header "${header}")
# A producer paused between the precheck and fetch_add may claim a different block generation.
# Acquire the reset that authorized reuse of the generation actually claimed.
string(REPLACE "blk->allocated.fetch_add(1, std::memory_order_relaxed)"
               "blk->allocated.fetch_add(1, std::memory_order_acquire)" header "${header}")

set(patched_include "${CMAKE_CURRENT_BINARY_DIR}/block-bounded-queue/include")
file(GENERATE OUTPUT "${patched_include}/queue/bbq.h" CONTENT "${header}")
add_library(bring_block_bounded_queue INTERFACE)
target_include_directories(bring_block_bounded_queue SYSTEM INTERFACE "${patched_include}")
target_compile_definitions(bring_block_bounded_queue INTERFACE BRING_HAS_BLOCK_BOUNDED_QUEUE=1)
