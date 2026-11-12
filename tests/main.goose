import std;
import bitvec from "..";

fn verify(bits: const bitvec::BitVec&, expected: const bool[:]) {
    assert(bits.len == expected.len); var count = 0; var sum = 0;
    for value, i in expected { assert(bits.test(i) == value); if value { count += 1; sum += i; } }
    assert(bits.count_ones() == count);
    var actual = 0; var previous: i64 = -1; var visited = 0;
    bits.ones() { i => assert(i > previous && expected[i]); actual += i; previous = i; visited += 1; };
    assert(actual == sum && visited == count);
}

fn main() {
    let bits = bitvec::BitVec { .. }; var expected: bool[>..] = [];
    var state: u64 = 7654321;
    for length in [0, 1, 63, 64, 65, 127, 128, 129, 500, 600, 4097] {
        bits.reset(length); expected.clear(); expected.resize(length, false);
        for step in 500 {
            state = state * 6364136223846793005 + 1442695040888963407;
            let a = ((state >> 32) % (length + 1) as u64) as i64;
            state = state * 6364136223846793005 + 1442695040888963407;
            let b = ((state >> 32) % (length + 1) as u64) as i64;
            let begin = min(a, b); let end = max(a, b); let value = step % 3 != 0;
            var any = false; for i in begin..end { any = any || expected[i]; }
            assert(bits.any_set(begin, end) == any);
            bits.set_range(begin, end, value);
            for i in begin..end { expected[i] = value; }
            if length > 0 {
                let i = a % length; assert(bits.set(i, !expected[i]) == expected[i]); expected[i] = !expected[i];
            }
            verify(bits, expected);
        }
        bits.resize(length + 67, true); expected.resize(length + 67, true); verify(bits, expected);
        bits.resize(length / 2); expected.resize(length / 2); verify(bits, expected);
        bits.resize(length + 3); expected.resize(length + 3, false); verify(bits, expected);
    }
    bits.reset(500); bits.set_range(0, 500); bits.resize(600); assert(bits.test(499) && !bits.test(500));
    bits.reset(65); bits.set_range(0, 64); assert(!bits.any_set(64, 65));
    print("PASS: bitvec boundary, randomized range, resize, count and iteration checks");
}
