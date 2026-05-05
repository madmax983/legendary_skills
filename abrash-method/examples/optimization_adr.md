# ADR XXX: [Optimization Title]

**Template for documenting successful optimizations following the Abrash Method.**

## Status
Accepted

## Context

### Problem Statement
<!-- What was slow? How slow? What's the target? -->

Rendering function takes 45ms per frame (22 FPS). Target is 16.6ms per frame (60 FPS). Need 2.7x speedup.

### Impact
<!-- Why does this matter? User experience? Business requirement? -->

Poor frame rate impacts user experience. 60 FPS required for smooth gameplay.

## Baseline Measurements

### Performance Metrics
<!-- Exact timing from criterion benchmarks -->

```bash
$ cargo bench --bench my_bench --save-baseline before

function_name           time:   [45.012 ms 45.234 ms 45.456 ms]
```

**Baseline:** 45.2ms per operation

### Profiling Data
<!-- Flamegraph or perf data identifying hot paths -->

```bash
$ cargo flamegraph --bench my_bench -- --bench
```

**Hot paths identified:**
- `hot_function`: 65% of samples (29.4ms) <- Primary target
- `secondary_function`: 20% of samples (9.0ms) <- Secondary target
- `setup_function`: 10% of samples (4.5ms)
- `other`: 5% of samples (2.3ms)

### Hardware Analysis
<!-- perf stat or similar, understanding the bottleneck -->

```bash
$ perf stat -e cache-misses,LLC-load-misses,branches,branch-misses \
    ./target/release/my_binary

   246,913,578      cache-misses              #   20.00% of all cache refs
    12,345,678      LLC-load-misses           #    5.00% of all LL-cache loads
 1,234,567,890      branches
    12,345,678      branch-misses             #    1.00% of all branches
```

**Analysis:**
- Cache miss rate: 20% (high - indicates poor locality)
- L3 cache misses: 5% (memory-bound)
- Branch miss rate: 1% (good - not branch-bound)

**Conclusion:** Memory bandwidth is the bottleneck, not CPU computation.

### Test Environment
<!-- Hardware, compiler, test conditions -->

- **CPU:** Intel i7-9700K (3.6 GHz, 8 cores)
- **RAM:** 32GB DDR4-3200
- **Compiler:** rustc 1.75.0
- **Flags:** `--release` with `opt-level = 3`
- **Test workload:** 1000 items, random distribution
- **Runs:** 100 samples per benchmark

## Hypothesis

### Root Cause
<!-- What do you think is making it slow? -->

Memory access pattern is random (scattered reads/writes), causing high cache miss rate. Sequential processing with large working set exceeds L1/L2 cache.

### Proposed Solution
<!-- What optimization technique will you try? -->

Implement tiled processing with 32x32 tiles to improve cache locality:
- Tile size chosen to fit working set in L1 cache (8KB)
- Process tiles sequentially instead of entire dataset
- Bin data to tiles to only process relevant items

### Expected Improvement
<!-- How much faster do you expect it to be? Why? -->

**Target:** 2-3x speedup

**Reasoning:**
- Current: 20% cache miss rate, 100-300 cycles per miss
- Tiled: Expected 5-10% cache miss rate (50% reduction)
- Memory access time reduced by ~50%
- Overall speedup: 2-3x (optimistic estimate based on memory-bound profiling)

## Implementation

### Changes Made
<!-- What code did you change? -->

1. **Binning function** (`src/bin.rs:45-78`):
   ```rust
   fn bin_items(items: &[Item], tile_size: usize) -> Vec<Vec<Item>> {
       // Bin items to tiles based on spatial location
   }
   ```

2. **Tiled processing** (`src/process.rs:123-156`):
   ```rust
   fn process_tiled(items: &[Item], buffer: &mut [u32]) {
       let bins = bin_items(items, 32);
       for tile in bins {
           process_tile(&tile, buffer);  // 8KB working set
       }
   }
   ```

3. **Tests added** (`tests/tiled_tests.rs:1-45`):
   - Correctness: Tiled output matches baseline
   - Edge cases: Boundary tiles, empty tiles
   - Performance: Benchmark comparison

### Code Complexity
<!-- Lines of code added, complexity impact -->

- Lines added: 120 (binning: 40, tiling: 60, tests: 20)
- Complexity: Medium (added binning logic, tile iteration)
- Maintainability: Good (well-documented, tested)

## Results

### Performance Measurements
<!-- Exact timing after optimization -->

```bash
$ cargo bench --bench my_bench --baseline before

function_name           time:   [16.234 ms 16.412 ms 16.589 ms]
                        change: [-63.9% -63.5% -63.1%] (p = 0.00 < 0.05)
                        Performance has improved.
```

**Result:** 16.4ms per operation (2.76x speedup)

### Verification
<!-- Did tests still pass? Correctness validated? -->

```bash
$ cargo test --release

test correctness_tiled_vs_baseline ... ok
test edge_case_boundary_tiles ... ok
test edge_case_empty_tiles ... ok
test performance_regression ... ok
```

**All tests pass.** Tiled output is pixel-identical to baseline.

### Hardware Validation
<!-- perf stat after optimization -->

```bash
$ perf stat -e cache-misses,LLC-load-misses \
    ./target/release/my_binary

   123,456,789      cache-misses              #   10.00% of all cache refs  (-50%)
     1,234,567      LLC-load-misses           #    1.00% of all LL-cache loads (-80%)
```

**Validation:**
- Cache miss rate: 10% (was 20%) - **50% reduction** [ok]
- L3 cache misses: 1% (was 5%) - **80% reduction** [ok]
- Matches hypothesis (improved cache locality)

### Comparison Table

| Metric | Before | After | Change |
|--------|--------|-------|--------|
| Time per operation | 45.2ms | 16.4ms | -63.7% (2.76x faster) |
| Cache miss rate | 20% | 10% | -50% |
| L3 miss rate | 5% | 1% | -80% |
| Memory usage | 2MB | 2.1MB | +5% (bins) |
| Code complexity | Low | Medium | +120 LOC |

## Decision

**Accepted:** Implement tiled processing for this workload.

### Rationale
- Exceeds target: 16.4ms < 16.6ms (goal achieved)
- Validated hypothesis: Cache improvement matches prediction
- Trade-off acceptable: Modest complexity increase for 2.76x speedup
- Correctness maintained: All tests pass, output identical

### Consequences

**Positive:**
- 2.76x performance improvement (exceeds 2.7x target)
- Improved cache efficiency (50% fewer misses)
- Sets foundation for further optimizations (parallel tiling)

**Negative:**
- Increased code complexity (+120 LOC)
- Binning overhead: 4.92ms (30% of new frame time)
- Memory overhead: +100KB for bins (negligible)

**Neutral:**
- Requires maintaining binning logic
- Tiling approach less intuitive than sequential

## Alternatives Considered

### Alternative 1: SIMD (AVX2)
**Reason not chosen:** Profiling showed memory-bound, not CPU-bound. SIMD would not help.

### Alternative 2: GPU Acceleration
**Reason not chosen:** PCIe transfer overhead (estimated 3ms) exceeds optimization gain.

### Alternative 3: Parallel Processing
**Reason not chosen:** Deferred to future work. Tiling establishes better baseline for parallelization.

## Future Work

### Potential Next Optimizations
1. **Parallel tile processing:** Rayon parallel iteration over tiles (estimated 3-4x additional speedup)
2. **SIMD within tiles:** After tiling establishes cache locality, SIMD might help
3. **GPU binning:** Offload binning to GPU (estimated 5ms savings)

### Stopping Criteria
These optimizations will only be pursued if:
- Requirements change (target increases to 120 FPS for VR)
- Scene complexity increases (10,000+ items)
- Current performance becomes insufficient

**Current decision: Stop optimization here.** 61 FPS exceeds 60 FPS target.

## Lessons Learned

### What Worked
1. Profiling identified real bottleneck (memory, not CPU)
2. Hardware counters validated hypothesis (cache improvement)
3. One change at a time (tiling only, measured immediately)
4. Statistical validation (criterion with 100 samples)

### What Could Improve
1. Should have written tests BEFORE optimizing (wrote after)
2. Benchmark infrastructure should be automatic (spent time setting up)

### Abrash Principles Applied
- [ok] Measured baseline before optimizing
- [ok] Profiled to identify hot path
- [ok] Understood hardware constraints (cache analysis)
- [ok] Made one change at a time
- [ok] Validated with statistical benchmarks
- [ok] Verified correctness with tests
- [ok] Documented entire process

## References

- Profiling flamegraph: `docs/profiling/before-optimization.svg`
- Benchmark results: `target/criterion/function_name/`
- Related ADRs: ADR-014 (Tile size selection)

---

**Date:** 2026-02-10
**Author:** [Your Name]
**Reviewers:** [Reviewer Names]

