import std;
import bitvec from "..";

// Deliberately no relationship between the vector's set bits and values.len.
// A callback written outside checkfree code must still be checked when run
// inside a checkfree caller, through the unannotated library method.
fn gather(bits: const bitvec::BitVec&, values: const i64[:]) -> i64 {
    var total = 0;
    bits.ones() { i => total += values[i]; };
    total
}

checkfree fn checked_gather(bits: const bitvec::BitVec&, values: const i64[:]) -> i64 {
    gather(bits, values)
}

fn main() {
    let bits = bitvec::BitVec { .. };
    bits.resize(65, true);
    print(checked_gather(bits, [7]));
}
