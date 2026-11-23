#include "../comparisons/broadcast_adapters.hpp"
#include "bring/queues/spmc/spmc_broadcast_queue.hpp"

#include <gtest/gtest.h>

namespace
{
using namespace broadcast_bench;

enum class Fault
{
    none,
    corrupt_payload,
    reorder,
    drop_tail,
    writer_exception,
    reader_exception,
    registration_exception
};

// A finite append-only broadcast log isolates the runner from queue algorithms.
class FakeQueue
{
    std::vector<Payload> values_;
    std::atomic<std::size_t> published_{0};
    Fault fault_;
    struct Reader
    {
        FakeQueue &queue;
        std::size_t next = 0;
        template <typename Consume> bool try_consume(Consume &&consume)
        {
            if (queue.fault_ == Fault::reader_exception && next == 8)
                throw std::runtime_error("injected reader failure");
            if (queue.fault_ == Fault::drop_tail && next + 1 == queue.values_.size())
                return false;
            const auto index = queue.fault_ == Fault::reorder ? next ^ 1 : next;
            if (index >= queue.published_.load(std::memory_order_acquire))
                return false;
            consume(queue.values_[index]);
            ++next;
            return true;
        }
    };

  public:
    FakeQueue(std::size_t messages, Fault fault) : values_(messages), fault_(fault) {}
    auto subscribe(std::size_t id)
    {
        if (fault_ == Fault::registration_exception && id == 1)
            throw std::runtime_error("injected registration failure");
        return Reader{*this};
    }
    bool try_write(const Payload &value)
    {
        const auto next = published_.load(std::memory_order_relaxed);
        if (fault_ == Fault::writer_exception && next == 8)
            throw std::runtime_error("injected writer failure");
        values_[next] = value;
        if (fault_ == Fault::corrupt_payload && next == 8)
            ++values_[next].payload[6];
        published_.store(next + 1, std::memory_order_release);
        return true;
    }
};

class BroadcastHarness : public testing::Test
{
  protected:
    Config config{512, {}, std::chrono::milliseconds(2000)};
    void SetUp() override
    {
#if defined(__linux__)
        cpu_set_t allowed;
        ASSERT_EQ(pthread_getaffinity_np(pthread_self(), sizeof(allowed), &allowed), 0);
        for (int cpu = 0; cpu < CPU_SETSIZE && config.cpus.size() < 3; ++cpu)
            if (CPU_ISSET(cpu, &allowed))
                config.cpus.push_back(cpu);
#endif
        if (config.cpus.size() < 3)
            GTEST_SKIP() << "requires three allowed logical CPUs";
    }
    template <bool Validate = true> Sample fake(Fault fault = Fault::none)
    {
        return run<Validate>([&](std::size_t) { return FakeQueue(config.messages, fault); }, config);
    }
};

TEST(BroadcastHarnessConfig, CpuListRejectsAmbiguousPlacement)
{
    EXPECT_EQ(parse_cpus("0,2,14"), (std::vector<int>{0, 2, 14}));
    for (const auto text : {"", "0,", "0,,2", "-1", "0,0", "0, 2", "x", "999999999999"})
        EXPECT_THROW(parse_cpus(text), std::invalid_argument) << text;
}

TEST_F(BroadcastHarness, EveryReaderDrainsAndConsumesEveryWord)
{
    for (const bool validate_all : {false, true})
    {
        const auto sample = validate_all ? fake<true>() : fake<false>();
        EXPECT_EQ(sample.written, config.messages);
        ASSERT_EQ(sample.readers.size(), 2);
        for (const auto &reader : sample.readers)
        {
            EXPECT_EQ(reader.count, config.messages);
            EXPECT_EQ(reader.checksum, expected_checksum(config.messages));
            EXPECT_TRUE(reader.valid);
            EXPECT_NE(reader.finished, Clock::time_point{});
        }
        EXPECT_GT(sample.seconds, 0);
    }
}

TEST_F(BroadcastHarness, ChecksumDetectsCorruptionOutsideSequenceWord)
{
    EXPECT_THROW(fake<false>(Fault::corrupt_payload), std::runtime_error);
    EXPECT_THROW(fake<true>(Fault::corrupt_payload), std::runtime_error);
}

TEST_F(BroadcastHarness, FullValidationDetectsChecksumPreservingReordering)
{
    EXPECT_NO_THROW(fake<false>(Fault::reorder));
    EXPECT_THROW(fake<true>(Fault::reorder), std::runtime_error);
}

TEST_F(BroadcastHarness, MissingFinalMessageFailsInsteadOfSilentlyStopping)
{
    config.timeout = std::chrono::milliseconds(20);
    EXPECT_THROW(fake(Fault::drop_tail), std::runtime_error);
}

TEST_F(BroadcastHarness, EndpointFailuresCancelAndJoinOtherThreads)
{
    EXPECT_THROW(fake(Fault::writer_exception), std::runtime_error);
    EXPECT_THROW(fake(Fault::reader_exception), std::runtime_error);
    EXPECT_THROW(fake(Fault::registration_exception), std::runtime_error);
}

TEST_F(BroadcastHarness, WriterOnlyCountsSuccessfulPublications)
{
    config.cpus.resize(1);
    const auto sample = fake();
    EXPECT_EQ(sample.written, config.messages);
    EXPECT_TRUE(sample.readers.empty());
}

TEST_F(BroadcastHarness, RestoresAffinityOnSuccessAndFailure)
{
#if defined(__linux__)
    cpu_set_t before, after;
    ASSERT_EQ(pthread_getaffinity_np(pthread_self(), sizeof(before), &before), 0);
    EXPECT_NO_THROW(fake());
    ASSERT_EQ(pthread_getaffinity_np(pthread_self(), sizeof(after), &after), 0);
    EXPECT_TRUE(CPU_EQUAL(&before, &after));
    EXPECT_THROW(fake(Fault::reader_exception), std::runtime_error);
    ASSERT_EQ(pthread_getaffinity_np(pthread_self(), sizeof(after), &after), 0);
    EXPECT_TRUE(CPU_EQUAL(&before, &after));
#endif
}

TEST_F(BroadcastHarness, InvalidConfigurationFailsBeforeStarting)
{
    config.cpus[1] = config.cpus[0];
    EXPECT_THROW(fake(), std::invalid_argument);
    config.cpus.clear();
    EXPECT_THROW(fake(), std::invalid_argument);
    config.messages = 0;
    EXPECT_THROW(fake(), std::invalid_argument);
}

TEST_F(BroadcastHarness, ActualSpmcWrapsWithTwoSegmentsAndDrainsPartialSegment)
{
    config.messages = 1027;
    using Queue = bring::SpmcBroadcastQueue<Payload, 64, bring::QueueOptions{.reclamation_segments = 2, .publication_block = 8}>;
    const auto sample = run<true>([](std::size_t readers) { return SpmcAdapter<Queue>(readers); }, config);
    EXPECT_EQ(sample.written, config.messages);
    for (const auto &reader : sample.readers)
        EXPECT_EQ(reader.count, config.messages);
}
} // namespace
