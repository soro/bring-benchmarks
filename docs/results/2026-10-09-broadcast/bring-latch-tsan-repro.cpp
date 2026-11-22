#include <cassert>
#include <chrono>
#include <latch>
#include <thread>
int main() {
    for (int iteration = 0; iteration < 1000; ++iteration) {
        int published = 0, observed = 0;
        std::latch ready(1), start(1);
        std::jthread reader([&] {
            ready.count_down();
            start.wait();
#ifdef RECHECK_LATCH
            assert(start.try_wait());
#endif
            observed = published;
        });
        ready.wait();
        published = 42;
        start.count_down();
        reader.join();
        assert(observed == 42);
    }
}
