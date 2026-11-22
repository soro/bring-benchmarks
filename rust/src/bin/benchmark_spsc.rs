//! Compare the same 64-byte SPSC workload through the two Bring publishers and rtrb.

use bring::queues::spsc::{BankedSpscQueue, TwoTierSpscQueue};
use rtrb::RingBuffer;
use std::hint::black_box;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Barrier, OnceLock};
use std::thread;
use std::time::{Duration, Instant};

const CAPACITY: usize = 16_384;
const SEGMENTS: usize = 4;
const BLOCK: usize = 4;
const CHUNK: usize = 64;

#[derive(Clone, Copy, PartialEq, Eq)]
#[repr(C)]
struct Item {
    sequence: u64,
    payload: [u64; 7],
}

impl Item {
    fn new(seq: usize) -> Self {
        let sequence = seq as u64;
        Self {
            sequence,
            payload: [sequence, 0, 0, 0, 0, 0, 0],
        }
    }
}

struct Config {
    items: usize,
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
                    "benchmark_spsc [--items N] [--repetitions N] [--consumer-work N] [--validate] [--benchmark NAME] [--writer-cpu N] [--reader-cpu N]"
                );
                println!("Available cases:");
                for case in cases() {
                    println!("  {}", case.name);
                }
                std::process::exit(0);
            }
            "--validate" => c.validate = true,
            "--benchmark" => c.filter = Some(args.next().ok_or("missing benchmark name")?),
            "--items" | "--repetitions" | "--consumer-work" | "--writer-cpu" | "--reader-cpu" => {
                let value = args
                    .next()
                    .ok_or_else(|| format!("missing value for {key}"))?
                    .parse::<usize>()
                    .map_err(|_| format!("invalid nonnegative integer for {key}"))?;
                match key.as_str() {
                    "--items" => c.items = value,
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
    if c.writer_cpu == c.reader_cpu {
        return Err("select distinct CPUs for the writer and reader".into());
    }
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
    fn read(&mut self, item: &Item, expected: usize, c: &Config) {
        if c.validate {
            self.corrupt |= *item != Item::new(expected);
        }
        let sum = item.sequence.wrapping_add(item.payload[0]);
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
}

struct ResultRow {
    elapsed: Duration,
    reads: Observations,
    written: u64,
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

// The worker threads report affinity errors before the shared start. Both workers
// leave the barrier even if pinning fails, so a rejected configuration cannot hang.
fn threaded(
    c: &Config,
    produce: impl FnOnce() -> u64 + Send,
    consume: impl FnOnce() -> Observations + Send,
) -> Result<ResultRow, String> {
    let ready = Barrier::new(3);
    let start = AtomicBool::new(false);
    let failure = OnceLock::new();
    let prepare = |cpu| {
        if let Err(error) = pin_thread(cpu) {
            let _ = failure.set(error);
        }
        ready.wait();
        while !start.load(Ordering::Acquire) {
            std::hint::spin_loop();
        }
        failure.get().is_none()
    };
    thread::scope(|scope| {
        let writer = scope.spawn(|| if prepare(c.writer_cpu) { produce() } else { 0 });
        let reader = scope.spawn(|| {
            if prepare(c.reader_cpu) {
                consume()
            } else {
                Observations::default()
            }
        });
        ready.wait();
        let now = Instant::now();
        start.store(true, Ordering::Release);
        let written = writer.join().expect("writer thread panicked");
        let reads = reader.join().expect("reader thread panicked");
        if let Some(err) = failure.get() {
            return Err(err.clone());
        }
        Ok(ResultRow {
            elapsed: now.elapsed(),
            reads,
            written,
        })
    })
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
    Err("threaded measurements with fixed affinity require Linux".into())
}

// Each queue supplies monomorphized operations. Selection of the publisher,
// copy/borrow API and threaded/same-thread mode happens before the timed loops.
fn stream(
    c: &Config,
    mode: Mode,
    mut push: impl FnMut(Item) -> bool + Send,
    mut read: impl FnMut(usize, &mut Observations) -> bool + Send,
) -> Result<ResultRow, String> {
    match mode {
        Mode::Threaded => threaded(
            c,
            move || {
                let mut sum = 0u64;
                for seq in 0..c.items {
                    let item = Item::new(seq);
                    while !push(item) {
                        std::hint::spin_loop();
                    }
                    sum = sum.wrapping_add(2u64.wrapping_mul(seq as u64));
                    black_box(item);
                }
                sum
            },
            move || {
                let mut reads = Observations::default();
                for seq in 0..c.items {
                    while !read(seq, &mut reads) {
                        std::hint::spin_loop();
                    }
                }
                reads
            },
        ),
        Mode::SameThread => {
            pin_thread(c.writer_cpu)?;
            let mut reads = Observations::default();
            let mut written = 0u64;
            let now = Instant::now();
            for seq in 0..c.items {
                let item = black_box(Item::new(seq));
                assert!(push(item), "single-record handoff found a full ring");
                assert!(read(seq, &mut reads), "published record missing");
                written = written.wrapping_add(2u64.wrapping_mul(seq as u64));
            }
            Ok(ResultRow {
                elapsed: now.elapsed(),
                reads,
                written,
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
        match $case.access {
            Access::Copy => stream($c, $case.mode, push, |seq, out| {
                reader
                    .try_pop()
                    .map(|item| {
                        out.read(&item, seq, $c);
                        black_box(item);
                    })
                    .is_some()
            }),
            Access::Borrow => stream($c, $case.mode, push, |seq, out| {
                reader
                    .try_consume(|item| {
                        out.read(item, seq, $c);
                        black_box(item);
                    })
                    .is_some()
            }),
            Access::Construct => stream(
                $c,
                $case.mode,
                |item| writer.try_push_with(|| item),
                |seq, out| {
                    reader
                        .try_consume(|item| {
                            out.read(item, seq, $c);
                            black_box(item);
                        })
                        .is_some()
                },
            ),
        }
    }};
}

fn run_rtrb(case: &Case, c: &Config) -> Result<ResultRow, String> {
    let (mut writer, mut reader) = RingBuffer::<Item>::new(CAPACITY);
    if case.chunk == CHUNK {
        return threaded(
            c,
            move || {
                let mut seq = 0;
                let mut checksum = 0u64;
                while seq < c.items {
                    let count = (c.items - seq).min(CHUNK);
                    let Ok(mut chunk) = writer.write_chunk_uninit(count) else {
                        std::hint::spin_loop();
                        continue;
                    };
                    let (a, b) = chunk.as_mut_slices();
                    for slot in a.iter_mut().chain(b) {
                        let item = Item::new(seq);
                        slot.write(item);
                        checksum = checksum.wrapping_add(2u64.wrapping_mul(seq as u64));
                        black_box(item);
                        seq += 1;
                    }
                    // SAFETY: initialized every slot of both slices of this chunk.
                    unsafe {
                        chunk.commit_all();
                    }
                }
                checksum
            },
            move || {
                let mut seq = 0;
                let mut out = Observations::default();
                while seq < c.items {
                    let count = (c.items - seq).min(CHUNK);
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

fn benchmark() -> Result<(), String> {
    let c = arguments()?;
    println!(
        "items={} repetitions={} capacity={} segments={} block={} consumer_work={} validate={} cpus={},{}",
        c.items,
        c.repetitions,
        CAPACITY,
        SEGMENTS,
        BLOCK,
        c.consumer_work,
        c.validate,
        c.writer_cpu,
        c.reader_cpu
    );
    println!("benchmark,run,elapsed_ns,million_items_per_second,ns_per_item,checksum");
    for case in cases()
        .into_iter()
        .filter(|case| c.filter.as_deref().is_none_or(|name| name == case.name))
    {
        for rep in 1..=c.repetitions {
            let row = match case.queue {
                Queue::Banked => {
                    run_bring!(BankedSpscQueue<Item,CAPACITY,SEGMENTS,BLOCK>, case, &c)
                }
                Queue::TwoTier => {
                    run_bring!(TwoTierSpscQueue<Item,CAPACITY,SEGMENTS,BLOCK>, case, &c)
                }
                Queue::Rtrb => run_rtrb(&case, &c),
            }?;
            if row.reads.corrupt || row.reads.checksum != row.written {
                return Err(format!("{} payload/order or checksum mismatch", case.name));
            }
            let elapsed = row.elapsed.as_secs_f64();
            println!(
                "{},{},{},{:.3},{:.3},{}",
                case.name,
                rep,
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
