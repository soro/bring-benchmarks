//! Compare the same 64-byte SPSC workload through the two Bring publishers and rtrb.

use bring::queues::init::array_from_fn;
use bring::queues::spsc::{BankedSpscQueue, TwoTierSpscQueue};
use rtrb::RingBuffer;
use std::hint::black_box;
use std::ops::Range;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc;
use std::thread;
use std::time::{Duration, Instant};

const CAPACITY: usize = 16_384;
const SEGMENTS: usize = 4;
const BLOCK: usize = 4;
const CHUNK: usize = 64;

type Item = [u64; 8];

fn item_words(seq: usize) -> impl Fn(usize) -> u64 {
    move |index| if index < 2 { seq as u64 } else { 0 }
}

fn item(seq: usize) -> Item {
    std::array::from_fn(item_words(seq))
}

struct Config {
    items: usize,
    warmup: usize,
    seed: u64,
    repetitions: usize,
    consumer_work: usize,
    validate: bool,
    filter: Option<String>,
    writer_cpu: usize,
    reader_cpu: usize,
}

fn arguments() -> Result<Config, String> {
    let mut c = Config {
        items: 50_000_000,
        warmup: 65_536,
        seed: 20261008,
        repetitions: 5,
        consumer_work: 0,
        validate: false,
        filter: None,
        writer_cpu: 0,
        reader_cpu: 2,
    };
    let mut args = std::env::args().skip(1);
    while let Some(key) = args.next() {
        match key.as_str() {
            "--help" | "-h" => {
                println!(
                    "benchmark_spsc [--items N] [--warmup N] [--repetitions N] [--seed N] [--consumer-work N] [--validate] [--benchmark NAME] [--writer-cpu N] [--reader-cpu N]"
                );
                println!("Available cases:");
                for case in cases() {
                    println!("  {}", case.name);
                }
                std::process::exit(0);
            }
            "--validate" => c.validate = true,
            "--benchmark" => c.filter = Some(args.next().ok_or("missing benchmark name")?),
            "--seed" => {
                c.seed = args
                    .next()
                    .ok_or("missing seed")?
                    .parse()
                    .map_err(|_| "invalid seed")?;
            }
            "--items" | "--warmup" | "--repetitions" | "--consumer-work" | "--writer-cpu"
            | "--reader-cpu" => {
                let value = args
                    .next()
                    .ok_or_else(|| format!("missing value for {key}"))?
                    .parse::<usize>()
                    .map_err(|_| format!("invalid nonnegative integer for {key}"))?;
                match key.as_str() {
                    "--items" => c.items = value,
                    "--warmup" => c.warmup = value,
                    "--repetitions" => c.repetitions = value,
                    "--consumer-work" => c.consumer_work = value,
                    "--writer-cpu" => c.writer_cpu = value,
                    _ => c.reader_cpu = value,
                }
            }
            _ => return Err(format!("unknown argument {key}")),
        }
    }
    if c.items == 0 || c.repetitions == 0 {
        return Err("items and repetitions must be positive".into());
    }
    c.warmup
        .checked_add(c.items)
        .ok_or("warmup plus items exceeds usize")?;
    if let Some(name) = &c.filter
        && !cases().iter().any(|case| case.name == name)
    {
        return Err(format!(
            "unknown benchmark {name}; use --help to list the cases"
        ));
    }
    Ok(c)
}

#[derive(Default)]
struct Observations {
    checksum: u64,
    corrupt: bool,
}

impl Observations {
    #[inline]
    fn read(&mut self, value: &Item, expected: usize, c: &Config) {
        if c.validate {
            self.corrupt |= *value != item(expected);
        }
        let sum = value[0].wrapping_add(value[1]);
        self.checksum = self.checksum.wrapping_add(sum);
        if c.consumer_work > 0 {
            let mut state = sum;
            for _ in 0..c.consumer_work {
                state = state
                    .wrapping_mul(0x9E37_79B9_7F4A_7C15)
                    .rotate_left(17)
                    .wrapping_add(0xD1B5_4A32_D192_ED03);
            }
            black_box(state);
        }
    }

    fn check(&self, records: Range<usize>) -> Result<(), String> {
        // Each record contributes its sequence twice.
        let count = records.len() as u64;
        let expected = count.wrapping_mul(
            (records.start as u64)
                .wrapping_mul(2)
                .wrapping_add(count)
                .wrapping_sub(1),
        );
        if self.corrupt || self.checksum != expected {
            return Err(format!(
                "payload/order or checksum mismatch for records {records:?}"
            ));
        }
        Ok(())
    }
}

struct ResultRow {
    elapsed: Duration,
    reads: Observations,
}

#[derive(Clone, Copy)]
enum Mode {
    Threaded,
    SameThread,
}

#[derive(Clone, Copy)]
enum Access {
    Copy,
    Borrow,
    Construct,
}

#[derive(Clone, Copy)]
enum Queue {
    Banked,
    TwoTier,
    Rtrb,
}

struct Case {
    name: &'static str,
    queue: Queue,
    mode: Mode,
    access: Access,
    chunk: usize,
}

fn cases() -> Vec<Case> {
    use Access::{Borrow, Construct, Copy};
    use Mode::{SameThread, Threaded};
    use Queue::{Banked, Rtrb, TwoTier};
    [
        ("bring_banked_copy", Banked, Threaded, Copy, 1),
        ("bring_banked_write_view", Banked, Threaded, Borrow, 1),
        (
            "bring_banked_construct_view",
            Banked,
            Threaded,
            Construct,
            1,
        ),
        ("bring_two_tier_copy", TwoTier, Threaded, Copy, 1),
        ("bring_two_tier_write_view", TwoTier, Threaded, Borrow, 1),
        (
            "bring_two_tier_construct_view",
            TwoTier,
            Threaded,
            Construct,
            1,
        ),
        ("rtrb_push_pop", Rtrb, Threaded, Copy, 1),
        ("rtrb_chunk_view", Rtrb, Threaded, Borrow, 1),
        ("rtrb_chunk_view_64", Rtrb, Threaded, Borrow, CHUNK),
        ("bring_banked_logic_copy", Banked, SameThread, Copy, 1),
        (
            "bring_banked_logic_write_view",
            Banked,
            SameThread,
            Borrow,
            1,
        ),
        ("bring_two_tier_logic_copy", TwoTier, SameThread, Copy, 1),
        (
            "bring_two_tier_logic_write_view",
            TwoTier,
            SameThread,
            Borrow,
            1,
        ),
        ("rtrb_logic_push_pop", Rtrb, SameThread, Copy, 1),
        ("rtrb_logic_chunk_view", Rtrb, SameThread, Borrow, 1),
    ]
    .into_iter()
    .map(|(name, queue, mode, access, chunk)| Case {
        name,
        queue,
        mode,
        access,
        chunk,
    })
    .collect()
}

// The calling thread is the pinned writer. Keep both endpoints alive across
// the warmup and measured phases, including their cursor and allocation state.
fn threaded(
    c: &Config,
    mut produce: impl FnMut(Range<usize>),
    mut consume: impl FnMut(Range<usize>) -> Observations + Send,
) -> Result<ResultRow, String> {
    let (ready, status) = mpsc::channel();
    let start = AtomicBool::new(false);
    thread::scope(|scope| {
        let start_gate = &start;
        let reader = scope.spawn(move || {
            if let Err(error) = pin_thread(c.reader_cpu) {
                ready.send(Err(error)).unwrap();
                return None;
            }
            ready.send(Ok(())).unwrap();
            let warm = consume(0..c.warmup);
            ready.send(Ok(())).unwrap();
            while !start_gate.load(Ordering::Acquire) {
                std::hint::spin_loop();
            }
            let reads = consume(c.warmup..c.warmup + c.items);
            Some((Instant::now(), warm, reads))
        });
        status.recv().expect("reader exited during startup")?;
        produce(0..c.warmup);
        status.recv().expect("reader exited during warmup")?;
        let begin = Instant::now();
        start.store(true, Ordering::Release);
        produce(c.warmup..c.warmup + c.items);
        let writer_end = Instant::now();
        let (reader_end, warm, reads) = reader.join().expect("reader panicked").unwrap();
        warm.check(0..c.warmup)?;
        Ok(ResultRow {
            elapsed: writer_end.max(reader_end) - begin,
            reads,
        })
    })
}

#[cfg(target_os = "linux")]
fn check_allowed_cpus(cpus: impl Iterator<Item = usize>) -> Result<(), String> {
    // SAFETY: sched_getaffinity writes the current thread's mask into a cpu_set_t.
    let allowed = unsafe {
        let mut set: libc::cpu_set_t = std::mem::zeroed();
        if libc::sched_getaffinity(0, std::mem::size_of_val(&set), &mut set) != 0 {
            return Err(format!(
                "reading CPU affinity: {}",
                std::io::Error::last_os_error()
            ));
        }
        set
    };
    for cpu in cpus {
        // SAFETY: short-circuit the mask lookup if the index exceeds cpu_set_t.
        if cpu >= libc::CPU_SETSIZE as usize || !unsafe { libc::CPU_ISSET(cpu, &allowed) } {
            return Err(format!(
                "CPU {cpu} is outside the process's initial affinity mask"
            ));
        }
    }
    Ok(())
}

#[cfg(target_os = "linux")]
fn pin_thread(cpu: usize) -> Result<(), String> {
    if cpu >= libc::CPU_SETSIZE as usize {
        return Err(format!("CPU {cpu} exceeds cpu_set_t"));
    }
    // SAFETY: the CPU index fits the initialized set and this call targets the current thread.
    let result = unsafe {
        let mut cpus: libc::cpu_set_t = std::mem::zeroed();
        libc::CPU_SET(cpu, &mut cpus);
        libc::pthread_setaffinity_np(libc::pthread_self(), std::mem::size_of_val(&cpus), &cpus)
    };
    if result != 0 {
        return Err(format!(
            "pinning CPU {cpu}: {}",
            std::io::Error::from_raw_os_error(result)
        ));
    }
    Ok(())
}

#[cfg(not(target_os = "linux"))]
fn pin_thread(_cpu: usize) -> Result<(), String> {
    Err("measurements with fixed affinity require Linux".into())
}

// Each queue supplies monomorphized operations. Selection of the publisher,
// copy/borrow API and threaded/same-thread mode happens before the timed loops.
fn stream<P: Copy>(
    c: &Config,
    mode: Mode,
    prepare: impl Fn(usize) -> P,
    mut push: impl FnMut(P) -> bool,
    mut read: impl FnMut(usize, &mut Observations) -> bool + Send,
) -> Result<ResultRow, String> {
    match mode {
        Mode::Threaded => threaded(
            c,
            |records| {
                for seq in records {
                    let input = prepare(seq);
                    while !push(input) {
                        std::hint::spin_loop();
                    }
                }
            },
            |records| {
                let mut reads = Observations::default();
                for seq in records {
                    while !read(seq, &mut reads) {
                        std::hint::spin_loop();
                    }
                }
                reads
            },
        ),
        Mode::SameThread => {
            let mut transfer = |records: Range<usize>| {
                let mut reads = Observations::default();
                for seq in records {
                    assert!(
                        push(black_box(prepare(seq))),
                        "single-record handoff found a full ring"
                    );
                    assert!(read(seq, &mut reads), "published record missing");
                }
                reads
            };
            transfer(0..c.warmup).check(0..c.warmup)?;
            let begin = Instant::now();
            let reads = transfer(c.warmup..c.warmup + c.items);
            Ok(ResultRow {
                elapsed: begin.elapsed(),
                reads,
            })
        }
    }
}

// Named queue aliases hide their internal publication types. Let the compiler
// infer the endpoint types while exercising the same client for both policies.
macro_rules! run_bring {
    ($queue:ty, $case:expr, $c:expr) => {{
        let (mut writer, mut reader) = <$queue>::create();
        let push = |item| writer.try_push(item).is_ok();
        let consume = |seq, out: &mut Observations| {
            reader
                .try_consume(|item| {
                    out.read(item, seq, $c);
                    black_box(item);
                })
                .is_some()
        };
        match $case.access {
            Access::Copy => stream($c, $case.mode, item, push, |seq, out| {
                reader
                    .try_pop()
                    .map(|item| {
                        out.read(&item, seq, $c);
                        black_box(item);
                    })
                    .is_some()
            }),
            Access::Borrow => stream($c, $case.mode, item, push, consume),
            Access::Construct => stream(
                $c,
                $case.mode,
                |seq| seq,
                |seq| writer.try_emplace(array_from_fn(item_words(seq))),
                consume,
            ),
        }
    }};
}

fn run_rtrb(case: &Case, c: &Config) -> Result<ResultRow, String> {
    let (mut writer, mut reader) = RingBuffer::<Item>::new(CAPACITY);
    if case.chunk == CHUNK {
        return threaded(
            c,
            move |records| {
                let mut seq = records.start;
                while seq < records.end {
                    let count = (records.end - seq).min(CHUNK);
                    let Ok(mut chunk) = writer.write_chunk_uninit(count) else {
                        std::hint::spin_loop();
                        continue;
                    };
                    let (a, b) = chunk.as_mut_slices();
                    for slot in a.iter_mut().chain(b) {
                        slot.write(item(seq));
                        seq += 1;
                    }
                    // SAFETY: initialized every slot of both slices of this chunk.
                    unsafe {
                        chunk.commit_all();
                    }
                }
            },
            move |records| {
                let mut seq = records.start;
                let mut out = Observations::default();
                while seq < records.end {
                    let count = (records.end - seq).min(CHUNK);
                    let Ok(chunk) = reader.read_chunk(count) else {
                        std::hint::spin_loop();
                        continue;
                    };
                    let (a, b) = chunk.as_slices();
                    for item in a.iter().chain(b) {
                        out.read(item, seq, c);
                        black_box(item);
                        seq += 1;
                    }
                    chunk.commit_all();
                }
                out
            },
        );
    }
    match case.access {
        Access::Copy => stream(
            c,
            case.mode,
            item,
            |item| writer.push(item).is_ok(),
            |seq, out| {
                reader
                    .pop()
                    .map(|item| {
                        out.read(&item, seq, c);
                        black_box(item);
                    })
                    .is_ok()
            },
        ),
        _ => stream(
            c,
            case.mode,
            item,
            |item| {
                let Ok(mut chunk) = writer.write_chunk_uninit(1) else {
                    return false;
                };
                let (a, b) = chunk.as_mut_slices();
                a.first_mut().or_else(|| b.first_mut()).unwrap().write(item);
                // SAFETY: exactly one slot was requested and initialized.
                unsafe {
                    chunk.commit_all();
                }
                true
            },
            |seq, out| {
                let Ok(chunk) = reader.read_chunk(1) else {
                    return false;
                };
                let (a, b) = chunk.as_slices();
                let item = a.first().or_else(|| b.first()).unwrap();
                out.read(item, seq, c);
                black_box(item);
                chunk.commit_all();
                true
            },
        ),
    }
}

// Fisher-Yates with a reproducible SplitMix64 stream. Each round visits
// every selected case exactly once, including filtered one-case runs.
fn shuffle(cases: &mut [Case], state: &mut u64) {
    for i in (1..cases.len()).rev() {
        *state = state.wrapping_add(0x9e37_79b9_7f4a_7c15);
        let mut z = *state;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
        z ^= z >> 31;
        cases.swap(i, (z % (i + 1) as u64) as usize);
    }
}

fn benchmark() -> Result<(), String> {
    let c = arguments()?;
    println!(
        "items={} warmup={} repetitions={} seed={} capacity={} segments={} block={} consumer_work={} validate={} cpus={},{}",
        c.items,
        c.warmup,
        c.repetitions,
        c.seed,
        CAPACITY,
        SEGMENTS,
        BLOCK,
        c.consumer_work,
        c.validate,
        c.writer_cpu,
        c.reader_cpu
    );
    println!(
        "benchmark,run,round_position,elapsed_ns,million_items_per_second,ns_per_item,checksum"
    );
    let mut cases = cases();
    cases.retain(|case| c.filter.as_deref().is_none_or(|name| name == case.name));
    let threaded = cases.iter().any(|case| matches!(case.mode, Mode::Threaded));
    if threaded && c.writer_cpu == c.reader_cpu {
        return Err("select distinct CPUs for the writer and reader".into());
    }
    #[cfg(target_os = "linux")]
    check_allowed_cpus(std::iter::once(c.writer_cpu).chain(threaded.then_some(c.reader_cpu)))?;
    pin_thread(c.writer_cpu)?;
    let mut state = c.seed;
    for rep in 1..=c.repetitions {
        shuffle(&mut cases, &mut state);
        for (index, case) in cases.iter().enumerate() {
            let row = match case.queue {
                Queue::Banked => {
                    run_bring!(BankedSpscQueue<Item,CAPACITY,SEGMENTS,BLOCK>, case, &c)
                }
                Queue::TwoTier => {
                    run_bring!(TwoTierSpscQueue<Item,CAPACITY,SEGMENTS,BLOCK>, case, &c)
                }
                Queue::Rtrb => run_rtrb(case, &c),
            }
            .map_err(|error| format!("{}: {error}", case.name))?;
            row.reads
                .check(c.warmup..c.warmup + c.items)
                .map_err(|error| format!("{}: {error}", case.name))?;
            let elapsed = row.elapsed.as_secs_f64();
            println!(
                "{},{},{},{},{:.3},{:.3},{}",
                case.name,
                rep,
                index + 1,
                row.elapsed.as_nanos(),
                c.items as f64 / elapsed / 1e6,
                elapsed * 1e9 / c.items as f64,
                row.reads.checksum
            );
        }
    }
    Ok(())
}

fn main() {
    if let Err(error) = benchmark() {
        eprintln!("{error}");
        std::process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn slot_construction_only_writes_admitted_records() {
        macro_rules! check {
            ($queue:ty) => {{
                let (mut writer, mut reader) = <$queue>::create();
                let mut words_written = 0;
                for seq in 0..=2 {
                    let words = item_words(seq);
                    let placed = writer.try_emplace(array_from_fn(|index| {
                        words_written += 1;
                        words(index)
                    }));
                    assert_eq!(placed, seq < 2);
                }
                assert_eq!(words_written, 16);
                assert_eq!(reader.try_pop(), Some(item(0)));
                assert_eq!(reader.try_pop(), Some(item(1)));
                assert_eq!(reader.try_pop(), None);
            }};
        }
        check!(BankedSpscQueue<Item, 2>);
        check!(TwoTierSpscQueue<Item, 2>);
    }

    #[test]
    fn each_round_is_a_reproducible_permutation() {
        fn rounds(mut state: u64) -> Vec<Vec<&'static str>> {
            let mut selected = cases();
            (0..3)
                .map(|_| {
                    shuffle(&mut selected, &mut state);
                    selected.iter().map(|case| case.name).collect()
                })
                .collect()
        }
        let order = rounds(123);
        assert_eq!(order, rounds(123));
        assert_ne!(order, rounds(124));
        assert_ne!(order[0], order[1]);
        let mut names: Vec<_> = cases().iter().map(|case| case.name).collect();
        names.sort_unstable();
        for mut round in order {
            round.sort_unstable();
            assert_eq!(round, names);
        }
    }
}
