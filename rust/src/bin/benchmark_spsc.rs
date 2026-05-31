use std::hint::black_box;
use std::mem::MaybeUninit;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Barrier};
use std::thread;
use std::time::{Duration, Instant};

use bring::spsc_queue::SpscQueue;
use rtrb::RingBuffer;

const QUEUE_SIZE: usize = 16_384;
const READER_SEGMENTS: usize = 4;
const CHUNK_BATCH: usize = 64;
const DEFAULT_ITEMS: usize = 50_000_000;
const DEFAULT_REPETITIONS: usize = 5;
const WRITER_CORE: usize = 0;
const READER_CORE: usize = 2;

#[derive(Clone, Copy, Default)]
#[repr(C)]
struct TestData {
    sequence_number: u64,
    payload: [u64; 7],
}

impl TestData {
    #[inline(always)]
    fn new(sequence_number: u64) -> Self {
        Self {
            sequence_number,
            payload: [0; 7],
        }
    }
}

#[derive(Clone)]
struct Config {
    items: usize,
    repetitions: usize,
    validate: bool,
    benchmark: Option<String>,
}

struct RunResult {
    elapsed: Duration,
    reader_checksum: u64,
    writer_checksum: u64,
}

impl RunResult {
    fn ns_per_item(&self, items: usize) -> f64 {
        self.elapsed.as_nanos() as f64 / items as f64
    }

    fn million_items_per_second(&self, items: usize) -> f64 {
        items as f64 / self.elapsed.as_secs_f64() / 1_000_000.0
    }
}

fn main() {
    let config = parse_args();
    let benchmarks: [(&str, fn(usize, bool) -> RunResult); 5] = [
        ("bring_allocate_view", run_bring_allocate_view),
        ("bring_copy", run_bring_copy),
        ("rtrb_push_pop", run_rtrb_push_pop),
        ("rtrb_chunk_view", run_rtrb_chunk_view),
        ("rtrb_chunk_view_64", run_rtrb_chunk_view_64),
    ];

    println!(
        "items={} repetitions={} queue_size={} reader_segments={} validate={} benchmark={}",
        config.items,
        config.repetitions,
        QUEUE_SIZE,
        READER_SEGMENTS,
        config.validate,
        config.benchmark.as_deref().unwrap_or("all")
    );
    println!();
    println!(
        "{:<22} {:>4} {:>12} {:>12} {:>12} {:>18}",
        "benchmark", "run", "ms", "M items/s", "ns/item", "checksum"
    );

    for (name, run) in benchmarks {
        if config
            .benchmark
            .as_deref()
            .is_some_and(|selected| selected != name)
        {
            continue;
        }

        let mut best: Option<RunResult> = None;
        for rep in 0..config.repetitions {
            let result = run(config.items, config.validate);
            println!(
                "{:<22} {:>4} {:>12.3} {:>12.3} {:>12.3} {:>18}",
                name,
                rep + 1,
                result.elapsed.as_secs_f64() * 1_000.0,
                result.million_items_per_second(config.items),
                result.ns_per_item(config.items),
                result.reader_checksum,
            );

            if config.validate && result.reader_checksum != result.writer_checksum {
                panic!(
                    "{name} checksum mismatch: reader={} writer={}",
                    result.reader_checksum, result.writer_checksum
                );
            }

            if best
                .as_ref()
                .is_none_or(|current| result.elapsed < current.elapsed)
            {
                best = Some(result);
            }
        }

        let best = best.expect("at least one repetition");
        println!(
            "{:<22} {:>4} {:>12.3} {:>12.3} {:>12.3} {:>18}",
            format!("{name}_best"),
            "",
            best.elapsed.as_secs_f64() * 1_000.0,
            best.million_items_per_second(config.items),
            best.ns_per_item(config.items),
            best.reader_checksum,
        );
    }
}

fn parse_args() -> Config {
    let mut config = Config {
        items: DEFAULT_ITEMS,
        repetitions: DEFAULT_REPETITIONS,
        validate: false,
        benchmark: None,
    };

    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--items" => {
                config.items = parse_positive_usize("--items", args.next());
            }
            "--repetitions" => {
                config.repetitions = parse_positive_usize("--repetitions", args.next());
            }
            "--validate" => {
                config.validate = true;
            }
            "--benchmark" => {
                config.benchmark = Some(args.next().unwrap_or_else(|| {
                    eprintln!("--benchmark requires a value");
                    print_help_and_exit();
                }));
            }
            "--help" | "-h" => {
                print_help_and_exit();
            }
            _ => {
                eprintln!("unknown argument: {arg}");
                print_help_and_exit();
            }
        }
    }

    config
}

fn parse_positive_usize(name: &str, value: Option<String>) -> usize {
    let value = value.unwrap_or_else(|| {
        eprintln!("{name} requires a value");
        print_help_and_exit();
    });

    let parsed = value.parse::<usize>().unwrap_or_else(|error| {
        eprintln!("invalid {name} value {value:?}: {error}");
        print_help_and_exit();
    });

    if parsed == 0 {
        eprintln!("{name} must be greater than zero");
        print_help_and_exit();
    }

    parsed
}

fn print_help_and_exit() -> ! {
    eprintln!(
        "usage: benchmark_spsc [--items N] [--repetitions N] [--validate] [--benchmark NAME]\n\
         defaults: --items {DEFAULT_ITEMS} --repetitions {DEFAULT_REPETITIONS}"
    );
    std::process::exit(2);
}

fn run_bring_allocate_view(items: usize, validate: bool) -> RunResult {
    let endpoints = SpscQueue::<TestData, QUEUE_SIZE, READER_SEGMENTS>::create_endpoints();
    let mut writer = endpoints.writer;
    let mut reader = endpoints.reader;

    let start = Arc::new(AtomicBool::new(false));
    let ready = Arc::new(Barrier::new(3));

    let writer_start = start.clone();
    let writer_ready = ready.clone();
    let writer_thread = thread::spawn(move || {
        pin_thread(WRITER_CORE);
        writer_ready.wait();
        wait_for_start(&writer_start);

        let mut checksum = 0_u64;
        for seq in 0..items {
            let value = TestData::new(seq as u64);
            loop {
                if let Some(slot) = writer.try_allocate() {
                    slot.write(value);
                    break;
                }
                benchmark_pause();
            }
            checksum = checksum.wrapping_add(value.sequence_number);
            black_box(&value);
        }
        checksum
    });

    let reader_start = start.clone();
    let reader_ready = ready.clone();
    let reader_thread = thread::spawn(move || {
        pin_thread(READER_CORE);
        reader_ready.wait();
        wait_for_start(&reader_start);

        let mut checksum = 0_u64;
        for expected in 0..items {
            let view = loop {
                if let Some(view) = reader.poll_view() {
                    break view;
                }
                benchmark_pause();
            };

            if validate && view.sequence_number != expected as u64 {
                panic!(
                    "bring_allocate_view sequence mismatch: got {}, expected {}",
                    view.sequence_number, expected
                );
            }

            checksum = checksum.wrapping_add(view.sequence_number);
            black_box(&*view);
        }
        checksum
    });

    ready.wait();
    let started = Instant::now();
    start.store(true, Ordering::Release);

    let writer_checksum = writer_thread.join().expect("bring writer thread panicked");
    let reader_checksum = reader_thread.join().expect("bring reader thread panicked");

    RunResult {
        elapsed: started.elapsed(),
        reader_checksum,
        writer_checksum,
    }
}

fn run_bring_copy(items: usize, validate: bool) -> RunResult {
    let endpoints = SpscQueue::<TestData, QUEUE_SIZE, READER_SEGMENTS>::create_endpoints();
    let mut writer = endpoints.writer;
    let mut reader = endpoints.reader;

    let start = Arc::new(AtomicBool::new(false));
    let ready = Arc::new(Barrier::new(3));

    let writer_start = start.clone();
    let writer_ready = ready.clone();
    let writer_thread = thread::spawn(move || {
        pin_thread(WRITER_CORE);
        writer_ready.wait();
        wait_for_start(&writer_start);

        let mut checksum = 0_u64;
        for seq in 0..items {
            let value = TestData::new(seq as u64);
            while !writer.try_write(value) {
                benchmark_pause();
            }
            checksum = checksum.wrapping_add(value.sequence_number);
            black_box(value);
        }
        checksum
    });

    let reader_start = start.clone();
    let reader_ready = ready.clone();
    let reader_thread = thread::spawn(move || {
        pin_thread(READER_CORE);
        reader_ready.wait();
        wait_for_start(&reader_start);

        let mut checksum = 0_u64;
        for expected in 0..items {
            let value = loop {
                if let Some(value) = reader.poll() {
                    break value;
                }
                benchmark_pause();
            };

            if validate && value.sequence_number != expected as u64 {
                panic!(
                    "bring_copy sequence mismatch: got {}, expected {}",
                    value.sequence_number, expected
                );
            }

            checksum = checksum.wrapping_add(value.sequence_number);
            black_box(value);
        }
        checksum
    });

    ready.wait();
    let started = Instant::now();
    start.store(true, Ordering::Release);

    let writer_checksum = writer_thread
        .join()
        .expect("bring copy writer thread panicked");
    let reader_checksum = reader_thread
        .join()
        .expect("bring copy reader thread panicked");

    RunResult {
        elapsed: started.elapsed(),
        reader_checksum,
        writer_checksum,
    }
}

fn run_rtrb_push_pop(items: usize, validate: bool) -> RunResult {
    let (mut producer, mut consumer) = RingBuffer::<TestData>::new(QUEUE_SIZE);

    let start = Arc::new(AtomicBool::new(false));
    let ready = Arc::new(Barrier::new(3));

    let writer_start = start.clone();
    let writer_ready = ready.clone();
    let writer_thread = thread::spawn(move || {
        pin_thread(WRITER_CORE);
        writer_ready.wait();
        wait_for_start(&writer_start);

        let mut checksum = 0_u64;
        for seq in 0..items {
            let value = TestData::new(seq as u64);
            while producer.push(value).is_err() {
                benchmark_pause();
            }
            checksum = checksum.wrapping_add(value.sequence_number);
            black_box(value);
        }
        checksum
    });

    let reader_start = start.clone();
    let reader_ready = ready.clone();
    let reader_thread = thread::spawn(move || {
        pin_thread(READER_CORE);
        reader_ready.wait();
        wait_for_start(&reader_start);

        let mut checksum = 0_u64;
        for expected in 0..items {
            let value = loop {
                if let Ok(value) = consumer.pop() {
                    break value;
                }
                benchmark_pause();
            };

            if validate && value.sequence_number != expected as u64 {
                panic!(
                    "rtrb_push_pop sequence mismatch: got {}, expected {}",
                    value.sequence_number, expected
                );
            }

            checksum = checksum.wrapping_add(value.sequence_number);
            black_box(value);
        }
        checksum
    });

    ready.wait();
    let started = Instant::now();
    start.store(true, Ordering::Release);

    let writer_checksum = writer_thread.join().expect("rtrb writer thread panicked");
    let reader_checksum = reader_thread.join().expect("rtrb reader thread panicked");

    RunResult {
        elapsed: started.elapsed(),
        reader_checksum,
        writer_checksum,
    }
}

fn run_rtrb_chunk_view(items: usize, validate: bool) -> RunResult {
    let (mut producer, mut consumer) = RingBuffer::<TestData>::new(QUEUE_SIZE);

    let start = Arc::new(AtomicBool::new(false));
    let ready = Arc::new(Barrier::new(3));

    let writer_start = start.clone();
    let writer_ready = ready.clone();
    let writer_thread = thread::spawn(move || {
        pin_thread(WRITER_CORE);
        writer_ready.wait();
        wait_for_start(&writer_start);

        let mut checksum = 0_u64;
        for seq in 0..items {
            let value = TestData::new(seq as u64);
            loop {
                match producer.write_chunk_uninit(1) {
                    Ok(mut chunk) => {
                        let (first, second) = chunk.as_mut_slices();
                        first_available_uninit(first, second).write(value);
                        // SAFETY: exactly one requested slot was initialized.
                        unsafe { chunk.commit_all() };
                        break;
                    }
                    Err(_) => benchmark_pause(),
                }
            }
            checksum = checksum.wrapping_add(value.sequence_number);
            black_box(&value);
        }
        checksum
    });

    let reader_start = start.clone();
    let reader_ready = ready.clone();
    let reader_thread = thread::spawn(move || {
        pin_thread(READER_CORE);
        reader_ready.wait();
        wait_for_start(&reader_start);

        let mut checksum = 0_u64;
        for expected in 0..items {
            loop {
                match consumer.read_chunk(1) {
                    Ok(chunk) => {
                        let (first, second) = chunk.as_slices();
                        let value = first_available(first, second);

                        if validate && value.sequence_number != expected as u64 {
                            panic!(
                                "rtrb_chunk_view sequence mismatch: got {}, expected {}",
                                value.sequence_number, expected
                            );
                        }

                        checksum = checksum.wrapping_add(value.sequence_number);
                        black_box(value);
                        chunk.commit_all();
                        break;
                    }
                    Err(_) => benchmark_pause(),
                }
            }
        }
        checksum
    });

    ready.wait();
    let started = Instant::now();
    start.store(true, Ordering::Release);

    let writer_checksum = writer_thread
        .join()
        .expect("rtrb chunk writer thread panicked");
    let reader_checksum = reader_thread
        .join()
        .expect("rtrb chunk reader thread panicked");

    RunResult {
        elapsed: started.elapsed(),
        reader_checksum,
        writer_checksum,
    }
}

fn run_rtrb_chunk_view_64(items: usize, validate: bool) -> RunResult {
    let (mut producer, mut consumer) = RingBuffer::<TestData>::new(QUEUE_SIZE);

    let start = Arc::new(AtomicBool::new(false));
    let ready = Arc::new(Barrier::new(3));

    let writer_start = start.clone();
    let writer_ready = ready.clone();
    let writer_thread = thread::spawn(move || {
        pin_thread(WRITER_CORE);
        writer_ready.wait();
        wait_for_start(&writer_start);

        let mut checksum = 0_u64;
        let mut seq = 0_usize;
        while seq < items {
            let n = (items - seq).min(CHUNK_BATCH);
            loop {
                match producer.write_chunk_uninit(n) {
                    Ok(mut chunk) => {
                        let (first, second) = chunk.as_mut_slices();
                        for slot in first {
                            let value = TestData::new(seq as u64);
                            slot.write(value);
                            checksum = checksum.wrapping_add(value.sequence_number);
                            black_box(&value);
                            seq += 1;
                        }
                        for slot in second {
                            let value = TestData::new(seq as u64);
                            slot.write(value);
                            checksum = checksum.wrapping_add(value.sequence_number);
                            black_box(&value);
                            seq += 1;
                        }
                        // SAFETY: all requested chunk slots were initialized.
                        unsafe { chunk.commit_all() };
                        break;
                    }
                    Err(_) => benchmark_pause(),
                }
            }
        }
        checksum
    });

    let reader_start = start.clone();
    let reader_ready = ready.clone();
    let reader_thread = thread::spawn(move || {
        pin_thread(READER_CORE);
        reader_ready.wait();
        wait_for_start(&reader_start);

        let mut checksum = 0_u64;
        let mut expected = 0_usize;
        while expected < items {
            let n = (items - expected).min(CHUNK_BATCH);
            loop {
                match consumer.read_chunk(n) {
                    Ok(chunk) => {
                        {
                            let (first, second) = chunk.as_slices();
                            for value in first {
                                if validate && value.sequence_number != expected as u64 {
                                    panic!(
                                        "rtrb_chunk_view_64 sequence mismatch: got {}, expected {}",
                                        value.sequence_number, expected
                                    );
                                }

                                checksum = checksum.wrapping_add(value.sequence_number);
                                black_box(value);
                                expected += 1;
                            }
                            for value in second {
                                if validate && value.sequence_number != expected as u64 {
                                    panic!(
                                        "rtrb_chunk_view_64 sequence mismatch: got {}, expected {}",
                                        value.sequence_number, expected
                                    );
                                }

                                checksum = checksum.wrapping_add(value.sequence_number);
                                black_box(value);
                                expected += 1;
                            }
                        }
                        chunk.commit_all();
                        break;
                    }
                    Err(_) => benchmark_pause(),
                }
            }
        }
        checksum
    });

    ready.wait();
    let started = Instant::now();
    start.store(true, Ordering::Release);

    let writer_checksum = writer_thread
        .join()
        .expect("rtrb chunk 64 writer thread panicked");
    let reader_checksum = reader_thread
        .join()
        .expect("rtrb chunk 64 reader thread panicked");

    RunResult {
        elapsed: started.elapsed(),
        reader_checksum,
        writer_checksum,
    }
}

fn first_available_uninit<'a>(
    first: &'a mut [MaybeUninit<TestData>],
    second: &'a mut [MaybeUninit<TestData>],
) -> &'a mut MaybeUninit<TestData> {
    first.first_mut().unwrap_or_else(|| {
        second
            .first_mut()
            .expect("single-slot chunk must contain one slot")
    })
}

fn first_available<'a>(first: &'a [TestData], second: &'a [TestData]) -> &'a TestData {
    first.first().unwrap_or_else(|| {
        second
            .first()
            .expect("single-slot chunk must contain one slot")
    })
}

#[inline(always)]
fn wait_for_start(start: &AtomicBool) {
    while !start.load(Ordering::Acquire) {
        benchmark_pause();
    }
}

#[inline(always)]
fn benchmark_pause() {
    // No `nomem` option: the asm acts as a compiler memory clobber, matching
    // the C++ benchmark pause loops.
    #[cfg(any(target_arch = "x86", target_arch = "x86_64"))]
    unsafe {
        core::arch::asm!("pause", options(nostack, preserves_flags));
    }

    #[cfg(any(target_arch = "arm", target_arch = "aarch64"))]
    unsafe {
        core::arch::asm!("yield", options(nostack, preserves_flags));
    }

    #[cfg(not(any(
        target_arch = "x86",
        target_arch = "x86_64",
        target_arch = "arm",
        target_arch = "aarch64"
    )))]
    std::sync::atomic::compiler_fence(Ordering::SeqCst);
}

#[cfg(target_os = "linux")]
fn pin_thread(core_id: usize) {
    unsafe {
        let mut cpuset: libc::cpu_set_t = std::mem::zeroed();
        libc::CPU_ZERO(&mut cpuset);
        libc::CPU_SET(core_id, &mut cpuset);
        let result = libc::pthread_setaffinity_np(
            libc::pthread_self(),
            std::mem::size_of::<libc::cpu_set_t>(),
            &cpuset,
        );
        if result != 0 {
            eprintln!("failed to pin thread to core {core_id}: errno {result}");
        }
    }
}

#[cfg(not(target_os = "linux"))]
fn pin_thread(core_id: usize) {
    let _ = core_id;
}
