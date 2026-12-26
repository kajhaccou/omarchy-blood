"""Measure only the original command when the comparison tools are unavailable."""
import json
import os
from pathlib import Path
import statistics
import subprocess
import time

env = dict(os.environ, LC_ALL="C", OMARCHY_SYSTEM_BIN_DIR="")
cmd = ["/usr/bin/omarchy", "commands", "--json"]
reference = Path("results/reference.json").read_bytes()
assert subprocess.check_output(cmd, env=env) == reference
times = []
for i in range(35):
    start = time.perf_counter_ns()
    subprocess.run(cmd, env=env, stdout=subprocess.DEVNULL, check=True)
    if i >= 5:
        times.append((time.perf_counter_ns() - start) / 1e6)
assert subprocess.check_output(cmd, env=env) == reference
result = dict(command=cmd, timer="Python perf_counter_ns", warmups=5, milliseconds=times,
              mean_ms=statistics.mean(times), sd_ms=statistics.stdev(times),
              median_ms=statistics.median(times), min_ms=min(times), max_ms=max(times))
print(json.dumps(result, indent=2))
