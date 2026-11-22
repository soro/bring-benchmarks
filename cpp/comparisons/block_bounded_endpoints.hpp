#pragma once

#include <queue/bbq.h>

#include <cstddef>

// RETRY_NEW applies backpressure. DROP_OLD cannot satisfy the benchmark's lossless contract.
template <typename T> struct BlockBoundedEndpoints
{
    using Queue = queues::BlockBoundedQueue<T, queues::QueueMode::RETRY_NEW>;

    struct Writer
    {
        Queue &queue;
        bool try_write(const T &value) noexcept { return queue.enqueue(value) == queues::OpStatus::OK; }
    };
    struct Reader
    {
        Queue &queue;
        template <typename F> bool try_consume(F &&inspect) noexcept
        {
            const auto [value, status] = queue.dequeue();
            if (status != queues::OpStatus::OK)
                return false;
            inspect(*value);
            return true;
        }
    };

    Queue queue;
    Writer writer{queue};
    Reader reader{queue};

    BlockBoundedEndpoints(std::size_t capacity, std::size_t block) : queue(capacity / block, block) {}
    BlockBoundedEndpoints(const BlockBoundedEndpoints &) = delete;
    BlockBoundedEndpoints &operator=(const BlockBoundedEndpoints &) = delete;
};
