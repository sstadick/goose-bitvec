// CPU-local packed bits. Bit i is the low-to-high bit i % 64 of word i / 64.
namespace bitvec;
import std;

// Owning bit vector with zero tail padding. Treat fields as read-only; use the
// methods to preserve invariants. Mutations are not atomic. Indices and ranges
// must be in bounds; assertions check these preconditions in checked builds.
//
// ```goose
// let bits = bitvec::BitVec { .. };
// bits.reset(65); bits.set(64);
// assert(bits.len == 65 && bits.test(64) && !bits.test(63));
// ```
root struct BitVec { words: u64[>..] = [], len: i64 = 0 }

inline fn low_mask(n: i64) -> u64 { if n == 64 { ~0 as u64 } else { (1 as u64 << n) - 1 } }

// Set the logical length and clear every bit, reusing allocated capacity.
// Length must be nonnegative. reset(0) empties the vector.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.reset(129); bits.set(100);
// bits.reset(129); assert(bits.count_ones() == 0 && bits.len == 129);
// ```
fn reset(bits: BitVec&, length: i64) {
    assert(length >= 0); bits.words.clear();
    bits.words.resize(length / 64 + (if length % 64 != 0 { 1 } else { 0 }), 0);
    bits.len = length;
}

// Resize, preserving retained bits and filling newly exposed bits with value.
// Shrinking clears discarded tail bits so later growth cannot resurrect them.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.resize(70, true);
// bits.resize(63); bits.resize(70);
// assert(bits.count_ones() == 63 && !bits.test(64));
// ```
fn resize(bits: BitVec&, length: i64, value: bool = false) {
    assert(length >= 0); let old = bits.len;
    bits.words.resize(length / 64 + (if length % 64 != 0 { 1 } else { 0 }), 0);
    bits.len = length;
    if length > old && value { bits.set_range(old, length); }
    if length % 64 != 0 { bits.words[bits.words.len - 1] &= low_mask(length % 64); }
}

// Read a bit at 0 <= index < len.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.reset(3); bits.set(1);
// assert(!bits.test(0) && bits.test(1) && !bits.test(2));
// ```
inline fn test(bits: const BitVec&, index: i64) -> bool {
    assert(index >= 0 && index < bits.len);
    bits.words[index / 64] & (1 as u64 << (index % 64)) != 0
}

// Set or clear one bit. Returns its previous value, not whether it changed.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.reset(1);
// assert(!bits.set(0)); assert(bits.set(0, false)); assert(!bits.test(0));
// ```
inline fn set(bits: BitVec&, index: i64, value: bool = true) -> bool {
    assert(index >= 0 && index < bits.len);
    let mask = 1 as u64 << (index % 64); let word = index / 64;
    let old = bits.words[word] & mask != 0;
    if value { bits.words[word] |= mask; } else { bits.words[word] &= ~mask; }
    old
}

// Fill [begin, end) with value, using whole words between masked endpoints.
// Requires 0 <= begin <= end <= len. Empty ranges do nothing.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.reset(130);
// bits.set_range(63, 129); bits.set_range(64, 128, false);
// assert(bits.count_ones() == 2 && bits.test(63) && bits.test(128));
// ```
fn set_range(bits: BitVec&, begin: i64, end: i64, value: bool = true) {
    assert(begin >= 0 && begin <= end && end <= bits.len);
    if begin == end { return; }
    let first = begin / 64; let last = (end - 1) / 64;
    let left = ~low_mask(begin % 64); let right = low_mask((end - 1) % 64 + 1);
    if first == last {
        let mask = left & right;
        if value { bits.words[first] |= mask; } else { bits.words[first] &= ~mask; }
    } else {
        if value { bits.words[first] |= left; bits.words[last] |= right; }
        else { bits.words[first] &= ~left; bits.words[last] &= ~right; }
        for i in first + 1..last { bits.words[i] = if value { ~0 as u64 } else { 0 }; }
    }
}

// Whether [begin, end) contains a set bit. Empty ranges return false.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.reset(128); bits.set(64);
// assert(!bits.any_set(0, 64) && bits.any_set(64, 65) && !bits.any_set(128, 128));
// ```
fn any_set(bits: const BitVec&, begin: i64, end: i64) -> bool {
    assert(begin >= 0 && begin <= end && end <= bits.len);
    if begin == end { return false; }
    for i in begin / 64..(end - 1) / 64 + 1 {
        let lo = max(0, begin - i * 64); let hi = min(64, end - i * 64);
        if bits.words[i] & (low_mask(hi) & ~low_mask(lo)) != 0 { return true; }
    }
    false
}

// Count set bits in the logical vector. Uses the compiler's word popcount.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.resize(65, true);
// assert(bits.count_ones() == 65);
// ```
fn count_ones(bits: const BitVec&) -> i64 {
    var count: i64 = 0;
    for word in bits.words { count += popcount(word); }
    count
}

// Visit set-bit indices in ascending order. Skips zero words and uses trailing
// zero counts within nonzero words. Do not mutate bits during the callback.
//
// ```goose
// let bits = bitvec::BitVec { .. }; bits.reset(130);
// bits.set(129); bits.set(2); var indices: i64[>..] = [];
// bits.ones() { i => indices.push(i); };
// assert(indices.len == 2 && indices[0] == 2 && indices[1] == 129);
// ```
fn ones<F: fn(i64)>(bits: const BitVec&) {
    for word, i in bits.words {
        var remaining = word;
        while remaining != 0 { F(i * 64 + ctz(remaining)); remaining &= remaining - 1; }
    }
}
