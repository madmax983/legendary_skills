# ADR XXX: [Failed Optimization Title]

**Template for documenting failed optimizations following the Abrash Method.**

**Status:** Rejected (Document failures to prevent repeating mistakes)

## Context

### Problem Statement
<!-- What were you trying to optimize? -->

Hi-Z pyramid construction takes 2.30ms at 1080p. GPU compute shader might accelerate this via parallel reduction.

### Target
<!-- What speedup were you hoping for? -->

Target: <0.5ms (4-5x speedup)

Rationale: GPU has 1000+ cores, pyramid reduction is embarrassingly parallel.

## Baseline Measurements

### Performance Metrics
```bash
$ cargo bench --bench hiz_pyramid --save-baseline before

hiz_pyramid_1080p      time:   [2.284 ms 2.301 ms 2.318 ms]
```

**Baseline:** 2.30ms (CPU scalar)

### Profiling Data
```bash
$ cargo flamegraph --bench hiz_pyramid -- --bench
```

**Hot path:** `build_pyramid_level` (95% of time) - 2x2 min-reduction

### Test Environment
- **CPU:** Intel i7-9700K
- **GPU:** NVIDIA RTX 3070
- **Test:** 1920x1080 zbuffer -> 11-level pyramid

## Hypothesis

### Root Cause
<!-- Why do you think this is slow? -->

CPU scalar code processes one 2x2 reduction at a time. GPU could process thousands in parallel.

### Proposed Solution
<!-- What optimization did you try? -->

Implement GPU compute shader for pyramid building:
1. Upload zbuffer to GPU
2. Dispatch compute shader for each level (parallel 2x2 reductions)
3. Download pyramid back to CPU

### Expected Improvement
<!-- How much faster did you expect? -->

**Expected:** 0.15ms (15x speedup)

**Reasoning:**
- GPU has 1000+ cores vs 8 CPU cores
- Parallel reduction should be orders of magnitude faster
- Compute shader overhead minimal (<0.1ms)

## Implementation

### Changes Made
```rust
// GPU pyramid builder
fn build_pyramid_gpu(zbuffer: &[f32], width: usize, height: usize) -> Pyramid {
    // 1. Upload zbuffer to GPU (PCIe transfer)
    let gpu_zbuffer = upload_to_gpu(zbuffer);

    // 2. Build pyramid levels on GPU
    let mut pyramid = Vec::new();
    let mut current = gpu_zbuffer;
    while width > 1 || height > 1 {
        current = dispatch_pyramid_shader(current, width, height);
        pyramid.push(current);
        width /= 2;
        height /= 2;
    }

    // 3. Download pyramid from GPU (PCIe transfer)
    download_pyramid(pyramid)
}
```

**Complexity:** +450 LOC (GPU setup, shaders, transfers)

## Results

### Performance Measurements
```bash
$ cargo bench --bench hiz_pyramid --baseline before

hiz_pyramid_1080p_gpu   time:   [3.128 ms 3.145 ms 3.162 ms]
                        change: [+35.2% +36.7% +38.1%] (p = 0.00 < 0.05)
                        Performance has regressed.
```

**Result:** 3.13ms (1.36x SLOWER than CPU)

### Breakdown Analysis
```rust
// Detailed timing of GPU approach:
Upload to GPU:     3.17ms  (zbuffer transfer over PCIe)
Compute shaders:   0.08ms  (actual GPU work - very fast!)
Download pyramid:  0.12ms  (pyramid transfer over PCIe)
Total GPU:         3.37ms

CPU baseline:      2.30ms  (all processing on CPU, no transfers)
```

**Root cause:** PCIe transfer overhead dominates.

### Hardware Validation
```bash
$ perf stat -e memory-load,memory-store ./target/release/gpu_version

Upload bandwidth:   2.67 GB/s (8.3MB / 3.17ms)
Download bandwidth: 91 MB/s   (11MB / 0.12ms)
PCIe theoretical:   16 GB/s   (PCIe 3.0 x16)
```

**Analysis:**
- Upload alone (3.17ms) > entire CPU build (2.30ms)
- GPU compute is fast (0.08ms), but transfers dominate
- Achieved only 17% of PCIe bandwidth (likely driver/OS overhead)

## Why It Failed

### Root Cause Analysis

**Hypothesis was wrong:** Assumed compute was bottleneck. Actually, CPU was already fast (2.30ms for cache-optimal code).

**Overhead not accounted for:**
1. **PCIe upload:** 3.17ms (more than entire CPU build!)
2. **PCIe download:** 0.12ms (small but non-zero)
3. **GPU dispatch:** 0.05ms per level x 11 levels = 0.55ms
4. **CPU already fast:** 2.30ms for cache-optimal sequential code

**Transfer time >> compute time:** GPU only helps when computation >> transfer.

### Threshold Analysis

**Break-even point:** GPU only faster if CPU time > 4ms

**Reality:**
- 1080p: CPU 2.30ms < GPU 3.13ms (GPU slower)
- 4K: CPU 9.68ms > GPU 15.28ms (GPU still slower!)

**Conclusion:** PCIe bandwidth bottleneck prevents GPU from being competitive for this workload.

## Measurements Comparison

| Metric | CPU Baseline | GPU Attempt | Change |
|--------|--------------|-------------|--------|
| Total time | 2.30ms | 3.13ms | +36% (SLOWER) |
| Compute time | 2.30ms | 0.08ms | -96% (irrelevant) |
| Transfer time | 0ms | 3.29ms | +infinity (bottleneck) |
| Memory usage | 11MB | 19.3MB | +75% |
| Code complexity | Low | High | +450 LOC |

## Decision

**Rejected:** Do not use GPU for Hi-Z pyramid construction.

### Rationale
- GPU is 1.36x slower than CPU (36% performance regression)
- PCIe transfer overhead (3.29ms) exceeds CPU computation (2.30ms)
- CPU baseline is already fast (cache-optimal sequential code)
- GPU adds complexity (+450 LOC) with no benefit

### Root Lesson

**"Don't assume GPU is faster"**

GPU only helps when:
1. Data already on GPU (no transfer cost), OR
2. Computation time >> transfer time (10x+ ratio)

For Hi-Z pyramid:
- Data not on GPU (CPU zbuffer)
- Transfer cost (3.29ms) > computation savings (2.22ms)
- Net result: Slower

## Alternatives Considered

### Alternative 1: Keep data on GPU
**Analysis:** Zbuffer is on CPU (rasterizer output). Keeping on GPU requires GPU rasterizer (separate project).

**Decision:** Out of scope for this optimization.

### Alternative 2: SIMD (AVX2)
**Analysis:** Tried separately. Also failed (4.0x slower due to masked store overhead).

**See:** ADR-XXX (SIMD Hi-Z Pyramid Attempt)

### Alternative 3: Parallel CPU (Rayon)
**Analysis:** Could work (4-8 cores). But 2.30ms is already fast enough for current needs.

**Decision:** Not worth complexity for current requirements.

## What We Learned

### Class of Approaches Ruled Out

**GPU acceleration for small CPU-bound tasks:**
- If CPU time < 5ms, GPU transfer overhead dominates
- If data must transfer CPU->GPU->CPU, GPU rarely wins
- GPU best for: rendering (data stays on GPU), large workloads (transfer cost amortized)

### Future Guidance

**Before trying GPU optimization:**
1. Measure CPU baseline
2. Estimate transfer cost: `(upload_MB + download_MB) / PCIe_bandwidth`
3. If transfer cost > CPU time, GPU will be slower
4. Only prototype GPU if computation >> transfer (10x+ ratio)

**This applies to:**
- Small image processing (<10ms CPU time)
- Data structure operations (trees, graphs)
- Any CPU->GPU->CPU roundtrip

### Documented to Prevent Repetition

**Future engineer:** If you're considering GPU for Hi-Z pyramid, read this ADR first.

**Summary:** Tried GPU, failed due to PCIe overhead. CPU is faster. Don't repeat.

## Validation of Abrash Principles

### What Worked
- [ok] Measured baseline (knew CPU was 2.30ms)
- [ok] Measured GPU attempt (proved it was slower)
- [ok] Profiled breakdown (identified PCIe as culprit)
- [ok] Documented failure (prevents future waste)

### What Could Improve
- [warning] Should have estimated transfer cost BEFORE implementing
- [warning] Roadmap predicted 10-15x speedup, actual was 0.74x (wrong by 20x!)
- [warning] "Don't guess - measure" applies to proposals too

### Abrash Quote Applied

> "The best optimizer is between your ears, but it's completely ineffective without a profiler."

We profiled AFTER implementation. Should have estimated BEFORE.

**Better approach:** Back-of-envelope calculation would have shown transfer cost > CPU time.

## Consequences

### Code Preserved
<!-- Keep failed optimization code or delete it? -->

**Decision:** Keep code as reference implementation, but disable by default.

**Location:** `src/gpu/hiz_pyramid.rs` (gated behind `#[cfg(feature = "gpu-hiz")]`)

**Reason:** Demonstrates correct GPU implementation (tests pass, output identical). Useful for learning, but never enable in production.

### Updated Roadmap

**Original roadmap:** GPU Hi-Z pyramid (priority: high, expected: 10-15x speedup)

**Updated roadmap:** GPU Hi-Z pyramid (priority: cancelled, measured: 0.74x regression)

**Lesson:** Roadmap predictions != reality. Measure to validate.

## References

- Benchmark results: `target/criterion/hiz_pyramid/`
- GPU profiling: `docs/profiling/gpu-hiz-breakdown.txt`
- Related ADRs:
  - ADR-XXX: SIMD Hi-Z Pyramid (also failed)
  - ADR-XXX: CPU Hi-Z Pyramid (current best)

---

**Date:** 2026-02-10
**Author:** [Your Name]
**Reviewers:** [Reviewer Names]
**Status:** Rejected (documented failure)

**Key Takeaway:** "PCIe bandwidth bottleneck prevents GPU from being competitive for small CPU-bound tasks. Measure transfer cost before implementing."


