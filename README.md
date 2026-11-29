# goose-bitvec

Packed, CPU-local bit vectors in Goose. Storage is contiguous `u64` words,
LSB-first within each word, with zero padding past the logical length. No native
adapter or runtime package dependency is required.

**[Usage guide](https://sstadick.github.io/gooseverse/goose-bitvec/) · [API reference](https://sstadick.github.io/gooseverse/goose-bitvec/api/)**

```goose
import std;
import bitvec from "github.com/sstadick/goose-bitvec@main";

fn main() {
    let bits = bitvec::BitVec { .. };
    bits.reset(130);
    bits.set_range(63, 129);
    assert(bits.count_ones() == 66 && !bits.test(129));
    assert(bits.any_set(64, 128));
}
```

[API and executable examples](API.md). `reset` reuses capacity, `resize`
preserves retained bits, ranges are half-open, and `ones` visits set bits in
ascending order without testing every bit. `set` returns the previous bit.
Mutations are not atomic; keep each vector owned by one worker. Fields are
read-only to callers. Bounds are preconditions checked by debug assertions.

The storage model was informed by ExtraMojo's BitVec at
[`2c7531d`](https://github.com/ExtraMojo/ExtraMojo/blob/2c7531d494b8bf529f890d9d83dcbcb15cf8d631/extramojo/collections/bitvec.mojo).
This is an independent implementation with range operations and sparse set-bit
iteration, not a port of its resizing or unequal-length set algebra. It keeps
tail padding zero after every resize. No performance comparison with Mojo is
claimed; see [benchmarks](bench/README.md) for measured comparisons.

Requires Goose; tested with compiler `1838de45b8823cac6c3e02a431f0134012212d39`.
A `checkfree` caller checks the code it executes, including unannotated callees
and callbacks. Tests cover `count_ones` and `ones` from such a caller, and verify
that an unproven callback access is rejected. This is not a blanket check-free
guarantee for every operation; bounds preconditions and debug assertions remain.
Tests additionally need Python 3 and Clang. With goose-doc checked out next door:

```sh
python3 tests/run.py
scripts/docs.sh --check
scripts/doctest.sh
```

MIT licensed. Release tags are immutable; applications should pin a release.
