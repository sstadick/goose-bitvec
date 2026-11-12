import std;
import os;
import bitvec from "..";

fn main() {
    let argv = args();
    let stride, ok = parse_int(argv[2]); assert(ok && stride > 0);
    let n: i64 = 1000000; let rounds: i64 = 2000;
    let bits = bitvec::BitVec { .. }; bits.reset(n);
    for i in n / stride { bits.set(i * stride); }
    var total: i64 = 0;
    for repeat in rounds {
        // Change a bit each iteration so the compiler cannot hoist the scan.
        bits.set(n - 1, repeat % 2 == 0);
        if argv[1] == "sparse" { bits.ones() { i => total += i; }; }
        else { for i in n { if bits.test(i) { total += i; } } }
    }
    print(total);
}
