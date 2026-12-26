import json
from pathlib import Path
from statistics import mean, stdev
import sys

for case in json.loads(Path(sys.argv[1]).read_text()):
    assert len(case["milliseconds"]) == 30
    print(case["queries"])
    stats = []
    for column in zip(*case["milliseconds"]):
        times = [ms / case["calls"] for ms in column]
        stats.append(mean(times))
        print(f"{mean(times):.4f} ms, SD {stdev(times):.4f} ms")
    print(f"{stats[0]/stats[1]:.2f}x")
