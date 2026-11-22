#include "../comparisons/disruptor_worker_pool.hpp"

#include <algorithm>
#include <array>
#include <atomic>
#include <iostream>
#include <thread>
#include <vector>

namespace
{
struct Payload
{
    unsigned id;
    unsigned check;
};

struct Sink
{
    std::vector<Payload> received;
    std::atomic<unsigned> *fast_progress;
    unsigned quota;
    bool slow;

    void operator()(const Payload &event)
    {
        received.push_back(event);
        const auto handled = static_cast<unsigned>(received.size());
        if (slow)
        {
            // Keep this worker below a quarter of its quota until its peer
            // finishes. It must then consume more than a ring on its own.
            const auto needed = std::min(quota, 4 * handled);
            while (fast_progress->load() < needed)
                std::this_thread::yield();
        }
        else
            fast_progress->store(handled);
    }
};

using Pool = DisruptorWorkerPool<Payload, 32, Sink>;

bool check_phase(Pool &pool, unsigned first, unsigned count)
{
    const auto quota = count / 2;
    std::atomic<unsigned> fast_progress{0};
    std::array sinks{Sink{{}, &fast_progress, quota, false}, Sink{{}, &fast_progress, quota, true}};
    std::array<std::jthread, 4> threads;
    for (unsigned id = 0; id < 2; ++id)
    {
        threads[id] = std::jthread(
            [&, id]
            {
                const auto begin = first + id * quota;
                for (auto n = begin; n < begin + quota; ++n)
                    pool.write(id, {n, ~n});
            });
        threads[id + 2] = std::jthread([&, id] { pool.consume_phase(id, first, count, sinks[id]); });
    }
    for (auto &t : threads)
        t.join();

    std::vector<bool> seen(count);
    for (const auto &sink : sinks)
    {
        if (sink.received.size() != quota)
            return false;
        for (const auto &event : sink.received)
        {
            if (event.id < first || event.id >= first + count || event.check != ~event.id || seen[event.id - first])
                return false;
            seen[event.id - first] = true;
        }
    }
    return true;
}
} // namespace

int main()
{
    Pool pool;
    if (check_phase(pool, 0, 0) && check_phase(pool, 0, 256) && check_phase(pool, 256, 2048))
        return 0;
    std::cerr << "Disruptor lost a payload or delivered it to the wrong phase or multiple workers\n";
    return 1;
}
