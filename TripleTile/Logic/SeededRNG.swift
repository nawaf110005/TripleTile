import Foundation

/// xorshift64* — a tiny, deterministic PRNG. Same seed always produces the
/// same sequence, which lets the generator + solver reproduce any level
/// (drives both debugging and the future daily-challenge feature).
struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        // 0 is a fixed point for xorshift; substitute a magic constant.
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state ^= state &<< 13
        state ^= state &>> 7
        state ^= state &<< 17
        return state &* 0x2545F4914F6CDD1D
    }
}
