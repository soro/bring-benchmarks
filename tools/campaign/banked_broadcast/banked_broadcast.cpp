// build.py extracts the original useful-reader workloads and BBQ adapter.
#include "useful_reader_workloads.inc"
#include "bring/banked_coarse_spmc_broadcast_queue.hpp"
#include "bring/banked_spmc_broadcast_queue.hpp"

namespace useful_reader
{
constexpr bring::SpmcPublicationBanks banks{.bank_width = 16, .bank_count = 8};
using BankedCoarse = SpmcAdapter<bring::BankedCoarseSpmcBroadcastQueue<Payload, capacity, geometry, banks>>;
using BankedPairs = SpmcAdapter<bring::BankedSpmcBroadcastQueue<Payload, capacity, geometry, banks>>;
} // namespace useful_reader

int main(int argc, char **argv)
{
    using namespace useful_reader;
    try
    {
        if (argc != 7)
            throw std::invalid_argument("usage: banked_broadcast QUEUE WORK DOSE MESSAGES WRITER_CPU READER_CPU");
        const std::string_view queue = argv[1], work = argv[2];
        const auto dose = number<unsigned>(argv[3]);
        Config config;
        config.messages = number<std::uint64_t>(argv[4]);
        if (!config.messages || config.messages > 1'000'000'000)
            throw std::invalid_argument("messages must be 1..1000000000");
        config.cpus = parse_cpus(std::string(argv[5]) + ',' + argv[6]);
        config.reader_work = work == "minimal" ? ReaderWork::sequence : ReaderWork::checksum;

        if (queue == "bring-spmc-4") measure<Bring>(queue, work, dose, config);
        else if (queue == "bring-banked-coarse") measure<BankedCoarse>(queue, work, dose, config);
        else if (queue == "bring-banked-pairs") measure<BankedPairs>(queue, work, dose, config);
        else if (queue == "pex-bbq-64") measure<Bbq>(queue, work, dose, config);
        else throw std::invalid_argument("unknown queue");
    }
    catch (const std::exception &error)
    {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
