#!/bin/sh
# Reproduce the primary, pitch and prefaulted idle matrices on the recorded CPU placements.
set -eu
if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <CMake build directory> <output directory>" >&2
  exit 2
fi
target_dir=$(cd "$1/cpp/benchmarks" && pwd)
report_dir=$(cd "$(dirname "$0")" && pwd)
repo_dir=$(cd "$report_dir/../../../.." && pwd)
bench="$target_dir/spmc_byte_experiments"
runner="$repo_dir/cpp/benchmarks/run_spmc_byte_comparison.py"
calibrate="$repo_dir/cpp/benchmarks/calibrate_spmc_byte_padding.py"
mkdir -p "$2"
cd "$2"

python3 "$calibrate" --binary "$bench" --cpus 12,14 --output primary-calibration.json \
  --policies record sealed folded inline adapt128 tango --traces small alias mixed
primary() {
  python3 "$runner" --binary "$bench" --calibration primary-calibration.json \
    --policies record sealed folded inline adapt128 tango --traces small alias mixed \
    --readers 1 2 4 --rounds 6 --cpus "$1" --seed "$2" --output "$3"
}
primary 2,4,6,8,10 20261121 primary-a.jsonl
primary 0,10,12,14,2 20261122 primary-b.jsonl

taskset -c 4,6 python3 "$calibrate" --binary "$bench" --cpus 4,6 --output final-supplement.json \
  --policies record folded adapt128 --probe-start 8192 --probe-windows 9 \
  --traces pitch-64 pitch-256 pitch-508 pitch-516 pitch-1024 pitch-2048 \
           pitch-4096 pitch-8128 pitch-8191 pitch-8192 pitch-8193 size-burst
sweep() {
  cpus=$1 items=$2 warm=$3 out=$4
  shift 4
  python3 "$runner" --binary "$bench" --calibration final-supplement.json \
    --policies record folded adapt128 --readers 4 --rounds 6 --cpus "$cpus" \
    --large-items "$items" --warmup "$warm" --validation-items "$((warm+3))" \
    --traces "$@" --output "$out"
}
sweep 2,4,6,8,10  4194304 131072 short-a.jsonl pitch-64 pitch-256 pitch-508 pitch-516 size-burst
sweep 2,4,6,8,10  1048576  65536 medium-a.jsonl pitch-1024 pitch-2048 pitch-4096
sweep 2,4,6,8,10   524288  32768 large-a.jsonl pitch-8128 pitch-8191 pitch-8192 pitch-8193
sweep 0,10,12,14,2 524288  32768 large-b.jsonl pitch-8128 pitch-8191 pitch-8192 pitch-8193
sweep 0,10,12,14,2 4194304 131072 burst-b.jsonl size-burst

python3 "$report_dir/run-final-idle.py" \
  --binary "$target_dir/spmc_byte_final_latency" --output final-idle.jsonl
