"""Verify the masks reported by the probe under a restricted Linux CPU set."""

import os
import subprocess
import sys


def run(*options, error=None):
    result = subprocess.run(
        [sys.argv[1], "--items", "1024", *map(str, options)],
        capture_output=True, text=True, timeout=5,
    )
    if error is not None:
        assert result.returncode != 0 and error in result.stderr, result
        return
    result.check_returncode()
    fields = dict(token.split("=", 1) for token in result.stdout.split())
    assert fields["valid"] == "1" and fields["items"] == "1024", fields
    return fields["affinity"], fields["writer_mask"], fields["reader_mask"]


def main():
    cpus = sorted(os.sched_getaffinity(0))[:2]
    os.sched_setaffinity(0, cpus)
    inherited = ",".join(map(str, cpus))
    first = str(cpus[0])
    assert run("--threaded") == ("inherited", inherited, inherited)
    assert run("--writer-cpu", first) == ("explicit", first, first)
    for option in ("--writer-cpu", "--reader-cpu"):
        run("--threaded", option, first, error="requires both")
    run("--threaded", "--writer-cpu", first, "--reader-cpu", first, error="distinct")

    outside = cpus[-1] + 1
    run("--threaded", "--writer-cpu", first, "--reader-cpu", outside, error="reader affinity")
    run("--threaded", "--writer-cpu", outside, "--reader-cpu", first, error="writer affinity")
    if len(cpus) == 2:
        second = str(cpus[1])
        assert run("--threaded", "--writer-cpu", first, "--reader-cpu", second) == (
            "explicit", first, second,
        )


if __name__ == "__main__":
    main()
