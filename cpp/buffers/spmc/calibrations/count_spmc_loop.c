// Count user-mode retired instructions between successive visits to an
// instruction address in one program launched by this tool. Linux/x86-64.
#define _GNU_SOURCE
#include <errno.h>
#include <elf.h>
#include <inttypes.h>
#include <limits.h>
#include <linux/perf_event.h>
#include <signal.h>
#include <sched.h>
#include <stddef.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ptrace.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/user.h>
#include <sys/wait.h>
#include <unistd.h>
#include <fcntl.h>

struct probe {
    unsigned long boundary;
    unsigned long marker;
    unsigned long marker_arg;
    unsigned n;
};

// Exactly five retired instructions between visits to counter_test_boundary.
// Child calls this in the forked address space, so its address is known even
// when the counter itself is PIE. The measured benchmark supplies its own PCs.
extern void counter_test(void);
extern char counter_test_boundary[];
__asm__(".text\n"
        ".balign 16\n"
        "counter_test:\n"
        "mov $96,%ecx\n"
        "counter_test_boundary:\n"
        "nop\nnop\nnop\n"
        "dec %ecx\n"
        "jnz counter_test_boundary\n"
        "ret\n");

static void error(const char *what)
{
    perror(what);
    exit(EXIT_FAILURE);
}

static unsigned long number(const char *value)
{
    char *end;
    errno = 0;
    unsigned long result = strtoul(value, &end, 0);
    if (errno || value == end || *end || value[0] == '-') {
        fprintf(stderr, "invalid unsigned value: %s\n", value);
        exit(EXIT_FAILURE);
    }
    return result;
}

static void debug_register(pid_t child, unsigned reg, unsigned long value)
{
    if (ptrace(PTRACE_POKEUSER, child, offsetof(struct user, u_debugreg[reg]), value) < 0)
        error("setting x86 debug register");
}

static int open_counter(pid_t child)
{
    struct perf_event_attr attr = {
        .type = PERF_TYPE_HARDWARE, .size = sizeof(attr), .config = PERF_COUNT_HW_INSTRUCTIONS,
        .exclude_kernel = 1, .exclude_hv = 1, .pinned = 1,
        .read_format = PERF_FORMAT_TOTAL_TIME_ENABLED | PERF_FORMAT_TOTAL_TIME_RUNNING,
    };
    int fd = syscall(SYS_perf_event_open, &attr, child, -1, -1, 0);
    if (fd < 0)
        error("perf_event_open for child user-mode instructions");
    return fd;
}

static uint64_t snapshot(int fd)
{
    struct { uint64_t value, enabled, running; } counter;
    ssize_t n = read(fd, &counter, sizeof(counter));
    if (n < 0)
        error("reading instruction counter");
    if (n != sizeof(counter) || !counter.running || counter.running != counter.enabled) {
        fputs("instruction counter unavailable or multiplexed\n", stderr);
        exit(EXIT_FAILURE);
    }
    return counter.value;
}

static void resume(pid_t child, int signal)
{
    if (ptrace(PTRACE_CONT, child, 0, signal) < 0)
        error("resuming child");
}

static int wait_for_child(pid_t child)
{
    int status;
    while (waitpid(child, &status, 0) < 0)
        if (errno != EINTR)
            error("waiting for child");
    return status;
}

// The driver obtains link-time PCs from nm. Translate via the main program's
// program-header table address, which Linux supplies for ordinary and PIE ELFs.
static unsigned long load_bias(pid_t child)
{
    char path[64];
    snprintf(path, sizeof(path), "/proc/%ld/exe", (long)child);
    FILE *file = fopen(path, "rb");
    if (!file)
        error("opening child executable");
    Elf64_Ehdr eh;
    if (fread(&eh, sizeof(eh), 1, file) != 1 ||
        memcmp(eh.e_ident, ELFMAG, SELFMAG) || eh.e_ident[EI_CLASS] != ELFCLASS64 ||
        eh.e_machine != EM_X86_64 || eh.e_phentsize != sizeof(Elf64_Phdr)) {
        fputs("calibration needs an x86-64 ELF executable\n", stderr);
        exit(EXIT_FAILURE);
    }
    if (eh.e_type == ET_EXEC) {
        fclose(file);
        return 0;
    }
    if (eh.e_type != ET_DYN || fseeko(file, (off_t)eh.e_phoff, SEEK_SET))
        error("locating executable program headers");
    unsigned long linked = 0;
    for (unsigned i = 0; i < eh.e_phnum; ++i) {
        Elf64_Phdr ph;
        if (fread(&ph, sizeof(ph), 1, file) != 1)
            error("reading ELF program header");
        if (ph.p_type == PT_LOAD && ph.p_offset <= eh.e_phoff &&
            eh.e_phoff - ph.p_offset < ph.p_filesz)
            linked = ph.p_vaddr + (eh.e_phoff - ph.p_offset);
    }
    fclose(file);
    snprintf(path, sizeof(path), "/proc/%ld/auxv", (long)child);
    file = fopen(path, "rb");
    if (!file)
        error("opening child auxiliary vector");
    unsigned long loaded = 0;
    Elf64_auxv_t aux;
    while (fread(&aux, sizeof(aux), 1, file) == 1)
        if (aux.a_type == AT_PHDR)
            loaded = aux.a_un.a_val;
    fclose(file);
    if (!linked || !loaded || loaded < linked) {
        fputs("could not resolve executable load bias\n", stderr);
        exit(EXIT_FAILURE);
    }
    return loaded - linked;
}

static void run(const struct probe *probes, unsigned phases, char *const command[], uint64_t *deltas)
{
    unsigned phase = 0;
    const struct probe *probe = &probes[phase];
    pid_t child = fork();
    if (child < 0)
        error("fork");
    if (!child) {
        if (ptrace(PTRACE_TRACEME, 0, 0, 0) < 0)
            error("tracing own child");
        if (!command) {
            int cpu = sched_getcpu();
            if (cpu < 0 || cpu >= CPU_SETSIZE)
                error("finding self-test CPU");
            cpu_set_t mask;
            CPU_ZERO(&mask);
            CPU_SET(cpu, &mask);
            if (sched_setaffinity(0, sizeof(mask), &mask) < 0)
                error("pinning self-test to a permitted CPU");
            raise(SIGSTOP);
            counter_test();
            _exit(0);
        }
        int null = open("/dev/null", O_WRONLY);
        if (null < 0 || dup2(null, STDOUT_FILENO) < 0)
            error("redirecting child output");
        close(null);
        execvp(command[0], command);
        error("executing calibration benchmark");
    }
    int status = wait_for_child(child);
    if (!WIFSTOPPED(status)) {
        fputs("child exited before initial stop\n", stderr);
        exit(EXIT_FAILURE);
    }
    if (ptrace(PTRACE_SETOPTIONS, child, 0, PTRACE_O_EXITKILL) < 0)
        error("enabling child cleanup");
    int fd = open_counter(child);
    const unsigned long bias = command ? load_bias(child) : 0;
    bool armed = !probe->marker;
    debug_register(child, 0, probe->boundary + bias);
    debug_register(child, 1, probe->marker ? probe->marker + bias : 0);
    debug_register(child, 7, armed ? 1 : 4);
    resume(child, 0);

    unsigned visits = 0;
    uint64_t previous = 0;
    while (WIFSTOPPED(status = wait_for_child(child))) {
        int signal = WSTOPSIG(status);
        if (signal == SIGTRAP) {
            struct user_regs_struct regs;
            if (ptrace(PTRACE_GETREGS, child, 0, &regs) < 0)
                error("reading stopped instruction address");
            if (!armed && regs.rip == probe->marker + bias) {
                if (regs.rdi == probe->marker_arg) {
                    armed = true;
                    debug_register(child, 7, 1);
                }
                signal = 0;
            } else if (armed && regs.rip == probe->boundary + bias) {
                uint64_t now = snapshot(fd);
                if (visits)
                    deltas[(size_t)phase * probe->n + visits - 1] = now - previous;
                previous = now;
                if (++visits == probe->n + 1) {
                    if (++phase == phases)
                        break;
                    probe = &probes[phase];
                    visits = 0;
                    armed = false;
                    debug_register(child, 0, probe->boundary + bias);
                    debug_register(child, 1, probe->marker ? probe->marker + bias : 0);
                    debug_register(child, 7, 4);
                }
                signal = 0;
            }
            debug_register(child, 6, 0);
        }
        resume(child, signal);
    }

    close(fd);
    if (phase != phases) {
        fprintf(stderr, "child exited before all intervals (%u of %u)\n", visits ? visits - 1 : 0, probe->n);
        exit(EXIT_FAILURE);
    }
    // Finish the probe so checksum failures and setup errors reach the driver.
    debug_register(child, 7, 0);
    debug_register(child, 6, 0);
    resume(child, 0);
    while (WIFSTOPPED(status = wait_for_child(child)))
        resume(child, WSTOPSIG(status));
    if (!WIFEXITED(status) || WEXITSTATUS(status)) {
        fputs("calibration child did not finish successfully\n", stderr);
        exit(EXIT_FAILURE);
    }
}

static uint64_t calibrate(void)
{
    // The five-instruction loop also acts as an independent reference for the
    // breakpoint exception. Our AMD target retires one extra instruction.
    // Pin the self-test child, discard its first eight intervals and require
    // >= 90% agreement. Rare interrupted / restarted instructions can add a
    // count even with kernel counting disabled. Retry the entire reference
    // run on failure. Never infer an arbitrary bias from noisy measurements.
    enum { warm = 8, steady = 64, n = warm + steady };
    struct probe test = { .boundary = (unsigned long)counter_test_boundary, .n = n };
    for (int attempt = 0; attempt < 3; ++attempt) {
        uint64_t counts[n];
        unsigned candidates[2] = {0, 0};
        run(&test, 1, NULL, counts);
        for (size_t i = warm; i < n; ++i)
            if (counts[i] == 5 || counts[i] == 6)
                ++candidates[counts[i] - 5];
        for (unsigned overhead = 0; overhead < 2; ++overhead)
            if (10 * candidates[overhead] >= 9 * steady)
                return overhead;
    }
    fputs("five-instruction self-test could not establish a consistent stop overhead\n", stderr);
    exit(EXIT_FAILURE);
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--self-test")) {
        printf("%" PRIu64 "\n", calibrate());
        return EXIT_SUCCESS;
    }
    bool pair = argc > 1 && !strcmp(argv[1], "--pair");
    unsigned arg = pair ? 2u : 1u;
    if ((unsigned)argc < arg + 6 || strcmp(argv[arg + 4], "--")) {
        fputs("usage: trace boundary_pc marker_pc marker_arg intervals -- program [args...]\n"
              "       trace --pair writer_pc reader_pc marker_pc intervals -- program [args...]\n", stderr);
        return EXIT_FAILURE;
    }
    unsigned long n = number(argv[arg + 3]);
    if (!n || n >= UINT_MAX) {
        fputs("invalid interval count\n", stderr);
        return EXIT_FAILURE;
    }
    unsigned phases = pair ? 2u : 1u;
    struct probe p[2] = {
        {number(argv[arg]), number(argv[arg + (pair ? 2 : 1)]), pair ? 1 : number(argv[arg + 2]), (unsigned)n},
        {pair ? number(argv[arg + 1]) : 0, pair ? number(argv[arg + 2]) : 0, 3, (unsigned)n},
    };
    if (!p[0].boundary || (pair && (!p[1].boundary || !p[1].marker))) {
        fputs("nonzero boundary PC required\n", stderr);
        return EXIT_FAILURE;
    }
    uint64_t overhead = calibrate();
    uint64_t *counts = calloc((size_t)phases * n, sizeof(*counts));
    if (!counts)
        error("allocating results");
    run(p, phases, argv + arg + 5, counts);
    for (size_t i = 0; i < n; ++i) {
        if (counts[i] < overhead || (pair && counts[i + n] < overhead)) {
            fputs("counter delta below measured stop overhead\n", stderr);
            return EXIT_FAILURE;
        }
        printf("%zu,%" PRIu64, i, counts[i] - overhead);
        if (pair)
            printf(",%" PRIu64, counts[i + n] - overhead);
        putchar('\n');
    }
    free(counts);
    return EXIT_SUCCESS;
}
