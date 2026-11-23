#include "../comparisons/broadcast_adapters.hpp"
#include "../comparisons/broadcast_calibration.hpp"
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

TEST_F(BroadcastHarness, MinimalReaderTouchesOnlyTheSequenceAndFullValidationChecksAllWords)
{
    config.reader_work = ReaderWork::sequence;
    if (runtime_reader_padding::supported)
        config.padding = {1u, 19u};
    for (const auto &reader : fake<false>(Fault::corrupt_payload).readers)
        EXPECT_EQ(reader.checksum, expected_reader_sum(ReaderWork::sequence, config.messages));
    EXPECT_THROW(fake<true>(Fault::corrupt_payload), std::runtime_error);
    config.timeout = std::chrono::milliseconds(20);
    EXPECT_THROW(fake<false>(Fault::drop_tail), std::runtime_error);
}

TEST(BroadcastHarnessConfig, EvenASingleRetryInvalidatesAnInstructionWindow)
{
    std::atomic<bool> cancelled{false};
    RetryWatchdog watchdog(cancelled, Clock::now() + std::chrono::seconds(1));
    EXPECT_FALSE(watchdog.retried());
    watchdog.failed();
    EXPECT_TRUE(watchdog.retried());
}

TEST(BroadcastHarnessConfig, CalibrationMeasuresFiveCompleteLapsInBoundedBursts)
{
    static_assert(calibration_window_laps >= 5);
    for (const std::size_t slots : {16384u, 32768u})
    {
        std::vector<std::vector<std::size_t>> schedules;
        for (const auto burst_limit : verification_burst_limits)
        {
            std::size_t published = 0;
            bool crossed_segment = false;
            bool crossed_wrap = false;
            std::vector<std::size_t> ends;
            for_calibration_bursts(slots, calibration_window_laps, burst_limit, [&](std::size_t count) {
                EXPECT_GT(count, 0u);
                EXPECT_LE(count, std::min(slots / 4, burst_limit));
                const auto last = published + count - 1;
                crossed_segment |= published % slots < slots / 2 && last % slots >= slots / 2;
                crossed_wrap |= published / slots != last / slots;
                published += count;
                ends.push_back(published);
            });
            EXPECT_EQ(published, slots * calibration_window_laps);
            EXPECT_TRUE(crossed_segment);
            EXPECT_TRUE(crossed_wrap);
            EXPECT_EQ(std::find(schedules.begin(), schedules.end(), ends), schedules.end());
            schedules.push_back(std::move(ends));
        }
    }
}

TEST(BroadcastHarnessConfig, WriterPlusOneUsesTheMeasuredReaderPath)
{
    EXPECT_FALSE(select_padding(0, -3).has_value());
    EXPECT_EQ(select_padding(4, 0), ReaderPadding{0});
    EXPECT_EQ(select_padding(12, 8), ReaderPadding{8});
    EXPECT_THROW(select_padding(-1, -5), std::runtime_error);
    EXPECT_THROW(select_padding(1986, 1982), std::runtime_error);
}

TEST_F(BroadcastHarness, InvalidPaddingFailsBeforeStarting)
{
    config.padding = {5u};
    EXPECT_THROW(fake(), std::invalid_argument);
    config.padding = {std::nullopt, runtime_reader_padding::max_nops + 1};
    EXPECT_THROW(fake(), std::invalid_argument);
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
