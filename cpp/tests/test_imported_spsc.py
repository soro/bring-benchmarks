"""Exercise delivery, round accounting, and rejected placement for the optional adapters."""

import argparse
import json
import math
import os
import subprocess


MESSAGES = 2 * 16384 + 3  # Two physical wraps and a partial final block.


def run(binary, cpus):
    env = {key: value for key, value in os.environ.items() if not key.startswith("BRING_BENCH_")}
    env.update(BRING_BENCH_CPUS=cpus, BRING_BENCH_MESSAGES=str(MESSAGES))
    output = subprocess.check_output(
        [binary, "--benchmark_format=json", "--benchmark_min_time=1x"],
        env=env, text=True, timeout=10,
    )
    # Google Benchmark can exit successfully on SkipWithError. Inspect every row.
    return json.loads(output)["benchmarks"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary")
    parser.add_argument("--bbq", action="store_true")
    args = parser.parse_args()
    cpus = sorted(os.sched_getaffinity(0))
    if len(cpus) < 2:
        return 77

    placement = f"{cpus[0]},{cpus[1]}"
    valid = run(args.binary, placement)
    expected = {"BM_FollyProducerConsumerQueue_Spsc", "BM_FollyProducerConsumerQueue_Spsc_FrontPtr"}
    if args.bbq:
        expected.update({"BM_BBQ_Spsc", "BM_BBQ_Spsc_Block8"})
    assert {row["name"].split("/")[0] for row in valid} == expected
    for row in valid:
        assert not row.get("error_occurred"), row
        assert row["iterations"] == 1 and row["ReadPerWrite"] == 1, row
        assert f"cpus={placement}" in row["label"], row
        seconds = row["real_time"] * {"ns": 1e-9, "us": 1e-6, "ms": 1e-3, "s": 1}[row["time_unit"]]
        assert math.isclose(seconds * row["items_per_second"], MESSAGES), row
        assert math.isclose(seconds * row["deliveries/s"], MESSAGES), row
        assert math.isclose(seconds * row["bytes_per_second"], MESSAGES * 64), row

    invalid = run(args.binary, str(cpus[0]))
    assert len(invalid) == len(valid)
    assert all(row.get("error_occurred") and "CPU" in row["error_message"] for row in invalid), invalid
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
