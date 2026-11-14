import std;
import bitvec from "..";

// Neither library method is annotated: checkfree judges the code it calls,
// including the sparse-enumeration callback and std's popcount/ctz helpers.
checkfree fn summarize(bits: const bitvec::BitVec&) -> i64 {
    var total = bits.count_ones();
    bits.ones() { i => total += i; };
    total
}

fn main() {
    let bits = bitvec::BitVec { .. };
    assert(summarize(bits) == 0);
    for length in [1, 63, 64, 65, 127, 128, 129, 4097] {
        bits.reset(length);
        assert(summarize(bits) == 0);
        bits.set(length - 1);
        assert(summarize(bits) == length);
        bits.set_range(0, length);
        assert(summarize(bits) == length * (length + 1) / 2);
        let retained = length / 2;
        bits.resize(retained);
        bits.resize(length);
        assert(summarize(bits) == retained * (retained + 1) / 2);
    }
    print("PASS: checkfree count and sparse enumeration callers");
}
