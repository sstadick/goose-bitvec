"""Compare sparse enumeration with testing every packed bit; identical sums required."""
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import tempfile
import time

root = Path(__file__).resolve().parents[1]
report = {"platform": platform.platform(), "flags": "clang -O3 -march=native", "results": []}
with tempfile.TemporaryDirectory() as tmp:
    source, binary = Path(tmp) / "bench.c", Path(tmp) / "bench"
    subprocess.run([os.environ.get("GOOSE", "goose"), "--standalone", "-O2", "-o", str(source), "bench/main.goose"], cwd=root, check=True)
    subprocess.run(["clang", "-O3", "-march=native", str(source), "-lm", "-pthread", "-ldl", "-o", str(binary)], check=True)
    for stride in (1, 64, 4096):
        samples = {"sparse": [], "scan": []}
        count = 1000000 // stride
        expected = 2000 * stride * count * (count - 1) // 2
        expected += (-1000 if stride == 1 else 1000) * 999999
        for repeat in range(4):
            for mode in samples if repeat % 2 == 0 else reversed(samples):
                start = time.perf_counter()
                result = subprocess.check_output([str(binary), mode, str(stride)], text=True)
                elapsed = time.perf_counter() - start
                assert int(result.strip()) == expected, (stride, mode, result, expected)
                if repeat: samples[mode].append(elapsed)
        report["results"].append({"stride": stride, "samples_seconds": samples,
                                  "median_seconds": {k: statistics.median(v) for k, v in samples.items()}})
print(json.dumps(report, indent=2))
