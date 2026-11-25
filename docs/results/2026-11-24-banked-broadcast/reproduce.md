# Reproducing the four-queue comparison

Use a fresh checkout of this benchmark checkpoint with the likewise/BBQ submodule initialized. Timing requires Linux userspace hardware-counter access. The archived Bring headers correspond to library commit `2cd2485`. The builder checks the original reader source, compiler inputs and comparator against the prior study’s manifest. [License terms for the archived Bring source](bring-source-licenses.txt)

Run from the root of the disposable checkout with fresh output directories. Extract the nine shared benchmark inputs first, including the reader workload, counter probe and earlier build manifest. They preserve the local versions used in the study. Do this for report-only reproduction as well. [Archived benchmark inputs](benchmark-inputs.tar.gz)

```sh
study=docs/results/2026-11-24-banked-broadcast
tool=tools/campaign/banked_broadcast
tar -xzf "$study/benchmark-inputs.tar.gz"
mkdir -p /tmp/banked-bring-sources
tar -xzf "$study/raw/bring-headers.tar.gz" -C /tmp/banked-bring-sources
python3 "$tool/build.py" --bring /tmp/banked-bring-sources --output /tmp/banked-broadcast-build
python3 "$tool/run.py" run --build /tmp/banked-broadcast-build --cpus 12,14 --output /tmp/banked-capture
python3 "$tool/run.py" archive /tmp/banked-capture /tmp/banked-study/raw
python3 "$tool/report.py" /tmp/banked-study
```

Choose two distinct physical cores on the same L3 when using another host. The published results use eight rounds, four queue orders per workload repeated in balance, and a minimum pause of 0.75 seconds between processes. Keep the sibling threads idle. The hardware-counter replay and uninstrumented throughput transfer use separate queue instances.

To regenerate just the tables and the figure from the published data, run `python3 tools/campaign/banked_broadcast/report.py docs/results/2026-11-24-banked-broadcast`. [Study protocol](protocol.md)
