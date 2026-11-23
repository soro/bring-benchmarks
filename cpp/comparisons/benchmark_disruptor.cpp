#include "broadcast_benchmark.hpp"
#include "disruptor4cpp/disruptor4cpp.h"

#include <memory>

// No blocking wait strategy is entered: readers poll the published cursor.
struct PollWaitStrategy
{
    void signal_all_when_blocking() noexcept {}
};
using Buffer = disruptor4cpp::ring_buffer<broadcast_bench::Payload, 16384, PollWaitStrategy, disruptor4cpp::producer_type::single>;

class DisruptorAdapter
{
    std::unique_ptr<Buffer> buffer_ = std::make_unique<Buffer>();
    std::vector<std::unique_ptr<disruptor4cpp::sequence>> positions_;
    struct Reader
    {
        Buffer &buffer;
        disruptor4cpp::sequence &position;
        std::int64_t next = 0;
        std::int64_t available = -1;

        template <typename Consume> bool try_consume(Consume &&consume)
        {
            if (next > available)
            {
                available = buffer.get_cursor();
                if (next > available)
                    return false;
            }
            consume(buffer[next]);
            // Preserve the original comparison's cached-availability batching:
            // publish the reader position after consuming the acquired range.
            if (next == available)
                position.set(next);
            ++next;
            return true;
        }
    };

  public:
    static constexpr std::size_t ring_slots = Buffer::BUFFER_SIZE;

    explicit DisruptorAdapter(std::size_t readers)
    {
        std::vector<disruptor4cpp::sequence *> gates;
        for (std::size_t i = 0; i < readers; ++i)
        {
            positions_.push_back(std::make_unique<disruptor4cpp::sequence>());
            gates.push_back(positions_.back().get());
        }
        buffer_->add_gating_sequences(gates);
    }
    auto subscribe(std::size_t id)
    {
        return Reader{*buffer_, *positions_.at(id)};
    }
    bool try_write(const broadcast_bench::Payload &value)
    {
        // next() otherwise contains an internal yielding wait. With one writer
        // and a fixed set of monotonically advancing gates, this successful
        // check remains valid through next(). No exception on the full path.
        if (!buffer_->has_available_capacity(1))
            return false;
        const auto sequence = buffer_->next();
        (*buffer_)[sequence] = value;
        buffer_->publish(sequence);
        return true;
    }
};

static void BM_Disruptor_WriteOnly(benchmark::State &state)
{
    broadcast_bench::measure<DisruptorAdapter>(state, 0);
}
static void BM_Disruptor_MultiReader(benchmark::State &state)
{
    broadcast_bench::measure<DisruptorAdapter>(state, state.range(0));
}
BENCHMARK(BM_Disruptor_WriteOnly)->UseManualTime();
BENCHMARK(BM_Disruptor_MultiReader)->Arg(1)->Arg(2)->Arg(4)->Arg(7)->Arg(8)->ArgName("readers")->UseManualTime();
BENCHMARK_MAIN();
