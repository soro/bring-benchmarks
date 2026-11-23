#include "broadcast_benchmark.hpp"

#include <folly/ProducerConsumerQueue.h>
#if BRING_BENCHMARKS_HAS_BBQ
#include <bbq.h>
#endif

#include <cstddef>
#include <memory>

namespace
{
using broadcast_bench::Payload;
constexpr std::size_t capacity = 16384;

enum class FollyRead { copy, borrow };

template <FollyRead Mode> class FollyAdapter
{
    using Queue = folly::ProducerConsumerQueue<Payload>;
    Queue queue_{capacity};

    struct Reader
    {
        Queue &queue;
        template <typename Consume> bool try_consume(Consume &&consume)
        {
            if constexpr (Mode == FollyRead::borrow)
            {
                auto *value = queue.frontPtr();
                if (!value)
                    return false;
                consume(*value);
                queue.popFront();
            }
            else
            {
                Payload value;
                if (!queue.read(value))
                    return false;
                consume(value);
            }
            return true;
        }
    };

  public:
    static constexpr std::size_t ring_slots = capacity;

    explicit FollyAdapter(std::size_t) {}
    auto subscribe(std::size_t) { return Reader{queue_}; }
    bool try_write(const Payload &value) { return queue_.write(value); }
};

void BM_FollyProducerConsumerQueue_Spsc(benchmark::State &state)
{
    broadcast_bench::measure<FollyAdapter<FollyRead::copy>>(state, 1);
}

void BM_FollyProducerConsumerQueue_Spsc_FrontPtr(benchmark::State &state)
{
    broadcast_bench::measure<FollyAdapter<FollyRead::borrow>>(state, 1);
}

#if BRING_BENCHMARKS_HAS_BBQ
template <std::size_t BlockSize> class BbqAdapter
{
    using Queue = PEX::BBQ::SPSC::Queue<Payload, capacity, capacity / BlockSize>;
    // PEX embeds the entire ring in its queue object.
    std::unique_ptr<Queue> queue_ = std::make_unique<Queue>();

    struct Reader
    {
        Queue &queue;
        template <typename Consume> bool try_consume(Consume &&consume)
        {
            Payload value;
            if (!queue.dequeue(value))
                return false;
            consume(value);
            return true;
        }
    };

  public:
    static constexpr std::size_t ring_slots = capacity;

    explicit BbqAdapter(std::size_t) {}
    auto subscribe(std::size_t) { return Reader{*queue_}; }
    bool try_write(const Payload &value) { return queue_->enqueue(value); }
};

void BM_BBQ_Spsc(benchmark::State &state)
{
    broadcast_bench::measure<BbqAdapter<64>>(state, 1);
}

void BM_BBQ_Spsc_Block8(benchmark::State &state)
{
    broadcast_bench::measure<BbqAdapter<8>>(state, 1);
}
#endif
} // namespace

BENCHMARK(BM_FollyProducerConsumerQueue_Spsc)->UseManualTime();
BENCHMARK(BM_FollyProducerConsumerQueue_Spsc_FrontPtr)->UseManualTime();
#if BRING_BENCHMARKS_HAS_BBQ
BENCHMARK(BM_BBQ_Spsc)->UseManualTime();
BENCHMARK(BM_BBQ_Spsc_Block8)->UseManualTime();
#endif
BENCHMARK_MAIN();
