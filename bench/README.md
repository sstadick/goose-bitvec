# Enumeration benchmark

Run `python3 bench/run.py`. It builds both paths from the same Goose source with
Clang `-O3 -march=native`, alternates their order, discards a warmup, and reports
three whole-process samples. Every run must match an independently calculated
sum of indices. One million bits are visited 2,000 times, changing the last bit
each iteration to prevent hoisting. Initialization and process startup are timed.

Linux x86-64, Clang 18.1.3, Goose `74c641c5`, November 12, 2026:

| Set-bit spacing | Word/ctz enumeration | Test every bit | Ratio (scan/enumeration) |
| --- | ---: | ---: | ---: |
| Every bit | 1.386 s | 0.341 s | 0.25× |
| Every 64th bit | 0.0261 s | 0.340 s | 13.0× |
| Every 4096th bit | 0.0155 s | 0.341 s | 22.0× |

Sparse enumeration helps sparse masks, but **loses on dense masks**. Consumers
should not assume it beats a linear scan for dense events. This microbenchmark
does not measure BAM parsing, difference counters, range updates, or Mojo's
BitVec, and is not an application speedup claim. Raw samples: [results.json](results.json).
