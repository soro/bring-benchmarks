#pragma once

#include <Disruptor/AlertException.h>
#include <Disruptor/BusySpinWaitStrategy.h>
#include <Disruptor/FatalExceptionHandler.h>
#include <Disruptor/RingBuffer.h>
#include <Disruptor/WorkProcessor.h>

#include <array>
#include <cstdint>
#include <memory>
#include <utility>
#include <vector>

// The native worker-pool topology with one barrier per processor, so each
// worker can halt at its own quota without alerting its peer.
template <class T, std::int32_t Capacity, class Sink> class DisruptorWorkerPool
{
    using Ring = Disruptor::RingBuffer<T>;
    using Processor = Disruptor::WorkProcessor<T>;

    struct alignas(64) Handler final : Disruptor::IWorkHandler<T>
    {
        Processor *processor = nullptr;
        Sink sink{};
        std::uint64_t remaining = 0;

#if __has_cpp_attribute(gnu::cold)
        [[gnu::cold]]
#endif
        [[noreturn]] static void finish_phase(Processor &processor)
        {
            // run() catches this alert and exits before reserving another ticket.
            processor.halt();
            throw Disruptor::AlertException{};
        }

        void onEvent(T &event) override
        {
            sink(event);
            if (--remaining == 0) [[unlikely]]
                finish_phase(*processor);
        }
    };

    struct Worker
    {
        std::shared_ptr<Handler> handler;
        std::shared_ptr<Processor> processor;
    };

    std::shared_ptr<Ring> ring_ = Ring::createMultiProducer([] { return T{}; }, Capacity, std::make_shared<Disruptor::BusySpinWaitStrategy>());
    std::array<Worker, 2> workers_;

  public:
    DisruptorWorkerPool()
    {
        auto work = std::make_shared<Disruptor::Sequence>();
        auto exceptions = std::make_shared<Disruptor::FatalExceptionHandler<T>>();
        std::vector<std::shared_ptr<Disruptor::ISequence>> gates{work};
        for (auto &w : workers_)
        {
            w.handler = std::make_shared<Handler>();
            w.processor = Processor::create(ring_, ring_->newBarrier(), w.handler, exceptions, work);
            w.handler->processor = w.processor.get();
            gates.push_back(w.processor->sequence());
        }
        ring_->addGatingSequences(gates);
    }

    bool write(unsigned, const T &value)
    {
        const auto ticket = ring_->next();
        (*ring_)[ticket] = value;
        ring_->publish(ticket);
        return true;
    }

    void consume_phase(unsigned id, std::uint64_t first, std::uint64_t count, Sink &sink)
    {
        if (count == 0)
            return;
        auto &w = workers_[id];
        w.handler->sink = std::move(sink);
        w.handler->remaining = count / workers_.size();
        w.processor->run();
        sink = std::move(w.handler->sink);

        // This worker owns no outstanding ticket. Its peer can drain the rest
        // of the phase while the shared work sequence gates unclaimed slots.
        w.processor->sequence()->setValue(static_cast<std::int64_t>(first + count - 1));
    }
};
