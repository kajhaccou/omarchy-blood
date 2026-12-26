"""Report amortized milliseconds per Tab for the five-call batches."""
import json
from pathlib import Path
import statistics
import sys

rows = json.loads(Path(sys.argv[1]).read_text())["results"]
assert len(rows) in (6, 9)
width = len(rows) // 3
for index, case in enumerate(("root", "snapshot", "models")):
    averages = []
    for row in rows[index*width:(index+1)*width]:
        samples = row["measurements"]
        assert len(samples) == 30 and all(s["exit_code"] == 0 for s in samples)
        times = [s["time_wall_clock"]["value"] * 1000 / 5 for s in samples]
        averages.append(statistics.mean(times))
        print(case, f"{averages[-1]:.3f} ms, SD {statistics.stdev(times):.3f} ms")
    a, b = averages[0], averages[-1]
    print(f"{a/b:.2f}x, {a-b:.2f} ms saved")
