#pragma once

#include <cstdint>

#if (defined(__GNUC__) || defined(__clang__)) && (defined(__i386__) || defined(__x86_64__) || defined(__aarch64__))
inline constexpr bool reader_padding_supported = true;
#else
inline constexpr bool reader_padding_supported = false;
#endif

// Client-side work after a successful read.
template <unsigned Count> inline void reader_padding() noexcept
{
#if (defined(__GNUC__) || defined(__clang__)) && (defined(__i386__) || defined(__x86_64__) || defined(__aarch64__))
    if constexpr (Count == 16)
        asm volatile(".rept 16\n\tnop\n\t.endr");
    else if constexpr (Count != 0)
        asm volatile(".rept %c0\n\tnop\n\t.endr" : : "i"(Count));
#endif
}

namespace runtime_reader_padding
{
inline constexpr unsigned max_nops = 1024;

#if (defined(__GNUC__) || defined(__clang__)) && (defined(__x86_64__) || defined(__aarch64__))
inline constexpr bool supported = true;
#else
inline constexpr bool supported = false;
#endif

// Jump into the NOP sequence so each call retires exactly nops NOPs plus the
// dispatch instructions, including at zero. Callers check nops <= max_nops.
inline void pad(unsigned nops) noexcept
{
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
    std::uintptr_t dest;
    asm volatile("lea 1f(%%rip),%0\n\tsub %1,%0\n\tjmp *%0\n\t.rept %c2\n\tnop\n\t.endr\n1:"
                 : "=&r"(dest) : "r"(static_cast<std::uintptr_t>(nops)), "i"(max_nops) : "cc");
#elif (defined(__GNUC__) || defined(__clang__)) && defined(__aarch64__)
    std::uintptr_t dest;
    asm volatile("adr %0,1f\n\tsub %0,%0,%1,lsl #2\n\tbr %0\n\t.rept %c2\n\tnop\n\t.endr\n1:"
                 : "=&r"(dest) : "r"(static_cast<std::uintptr_t>(nops)), "i"(max_nops));
#else
    (void)nops;
#endif
}
} // namespace runtime_reader_padding
