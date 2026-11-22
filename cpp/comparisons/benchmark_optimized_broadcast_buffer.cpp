#include "bring/buffers/spmc/legacy/optimized_broadcast_buffer.hpp"
#include "broadcast_benchmark.hpp"

#include <cstring>
#include <memory>

// This historical byte ring has record headers/padding as well as payloads;
// its byte capacity is not equivalent to a 16K fixed-entry ring.
using Buffer = BroadcastRingBuffer<16384 * 128, 4>;
class BufferAdapter
{
    std::unique_ptr<Buffer> buffer_ = std::make_unique<Buffer>();
    struct Reader
    {
        Buffer::Subscriber subscriber;
        template <typename Consume> bool try_consume(Consume &&consume)
        {
            if (const auto bytes = subscriber.poll())
            {
                if (bytes->size() != sizeof(broadcast_bench::Payload))
                    throw std::runtime_error("byte buffer returned an invalid payload size");
                broadcast_bench::Payload value;
                std::memcpy(&value, bytes->data(), sizeof(value));
                consume(value);
                return true;
            }
            return false;
        }
    };

  public:
    explicit BufferAdapter(std::size_t) {}
    auto subscribe(std::size_t)
    {
        return Reader{buffer_->subscribe()};
    }
    bool try_write(const broadcast_bench::Payload &value)
    {
        if (auto guard = buffer_->allocate(sizeof(value)))
        {
            std::memcpy(guard->data(), &value, sizeof(value));
            return true;
        }
        return false;
    }
};

static void BM_OptimizedBuffer_WriteOnly(benchmark::State &state)
{
    broadcast_bench::measure<BufferAdapter>(state, 0);
}
static void BM_OptimizedBuffer_MultiReader(benchmark::State &state)
{
    broadcast_bench::measure<BufferAdapter>(state, state.range(0));
}
BENCHMARK(BM_OptimizedBuffer_WriteOnly)->UseManualTime();
BENCHMARK(BM_OptimizedBuffer_MultiReader)->Apply(broadcast_bench::reader_arguments);
BENCHMARK_MAIN();
