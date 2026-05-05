# Optimization Antipatterns

Common ways optimizations fail, with examples from representative rendering optimization case studies.

## Antipattern 1: Overhead Dominates Savings

**Symptom:** "Optimized" version is slower than baseline.

**Cause:** The overhead of the optimization technique exceeds the performance gain.

### Example 1: SIMD for Small Workloads

**Attempt:** AVX2 SIMD for scanline rasterization

**Result:** 4.0x slower than scalar

**Why it failed:**
- Small workloads: 10-50 pixels per scanline
- SIMD setup overhead: Loading data into registers
- Masked stores: 10-15 cycles each for partial writes
- Memory overhead: 3 memory ops vs 2 for scalar

**Lesson:** SIMD requires large uniform workloads (64+ elements) to overcome setup overhead.

**Detection:** Profile shows setup/teardown taking more time than actual computation.

### Example 2: GPU for Small Computations

**Attempt:** GPU Hi-Z pyramid construction

**Result:** 1.36x slower at 1080p, 1.58x slower at 4K

**Why it failed:**
- PCIe upload: 3.17ms (more than entire CPU build time of 2.30ms)
- PCIe download: Additional overhead
- CPU baseline already fast: 2-10ms, cache-optimal

**Lesson:** GPU only helps if computation time >> transfer time (10x+ ratio).

**Detection:** Profiling shows transfer time exceeding computation time.

### Example 3: Multi-Pass GPU Pipeline

**Attempt:** Two-level hierarchical GPU binning (coarse -> CPU Hi-Z -> fine)

**Result:** 0.31-0.92x performance (9-69% slower)

**Why it failed:**
- GPU dispatch overhead: 2 dispatches (1-2ms each) vs 1 dispatch
- Memory bandwidth: 4 GPU transfers vs 2
- Hi-Z culling savings: 10-30% bins culled
- Overhead cost: 100% (constant)

**Lesson:** Algorithmic improvements can be overwhelmed by pipeline overhead.

**Detection:** Overhead is constant while savings are proportional (overhead wins at small scales).

## Antipattern 2: Wrong Bottleneck Identified

**Symptom:** Optimization has no measurable impact.

**Cause:** Optimized something that wasn't the bottleneck.

### Example: Optimizing Cold Path

**Scenario:** Optimized a function that showed up in profiling

**Result:** No measurable speedup

**Why it failed:**
- Function was called once during setup (cold path)
- Hot path was in a different function (called 1000x per frame)
- Profiler showed both, but time spent was 1% vs 90%

**Lesson:** Profile to find hot paths (>5% of time). Optimize hot paths only.

**Detection:** Profiler shows function taking <5% of total time.

### Example: Optimizing CPU When Memory-Bound

**Scenario:** Replaced division with multiplication

**Result:** No measurable speedup

**Why it failed:**
- Bottleneck was memory bandwidth (loading textures)
- CPU was idle waiting for memory
- Faster CPU operations didn't help when CPU was waiting

**Lesson:** Understand whether bottleneck is CPU, memory, cache, or GPU.

**Detection:** `perf stat` shows high cache miss rate (>20%) or memory stalls.

## Antipattern 3: Cache Pollution

**Symptom:** "Optimized" version is slower despite doing less work.

**Cause:** Changed memory access pattern thrashes cache.

### Example: Prefetching Too Much

**Scenario:** Added prefetching to speed up memory access

**Result:** Slower performance

**Why it failed:**
- Prefetched data evicted hot data from cache
- Prefetch overhead (cache line fills) exceeded benefit
- Cache thrashing: Constantly evicting and reloading

**Lesson:** Prefetching helps only when access pattern is predictable and data fits in cache.

**Detection:** `perf stat -e LLC-load-misses` shows increased L3 cache misses after optimization.

### Example: Structure-of-Arrays Backfire

**Scenario:** Converted AoS to SoA for better cache locality

**Result:** Slower performance

**Why it failed:**
- Access pattern was "process whole object" not "process one field"
- SoA split object across multiple cache lines
- AoS kept object in one cache line

**Lesson:** SoA helps when processing one field across many objects. AoS helps when processing whole objects.

**Detection:** Profiler shows more cache misses after SoA conversion.

## Antipattern 4: Premature Vectorization

**Symptom:** SIMD version is slower or barely faster.

**Cause:** SIMD applied to code that doesn't benefit from it.

### Example: Integer SIMD with Masked Stores

**Attempt:** Integer SIMD for Hi-Z pyramid reduction

**Result:** 6.6x slower than scalar

**Why it failed:**
- Masked stores: 10-15 cycles each (same cost for integer as float)
- Memory bandwidth bottleneck: 3 memory ops vs 2 for scalar
- Small workload: Pyramid levels shrink exponentially

**Lesson:** Masked stores are expensive for both float AND integer. SIMD needs unmasked writes.

**Detection:** Profile shows `vmaskmovps`/`vmaskmovdqu` instructions dominating time.

### When SIMD Actually Helps

**Good SIMD workloads:**
- Large uniform data (64+ elements)
- No branching/masking
- Aligned memory access
- Sequential access pattern

**Example:** Processing image pixels with unmasked writes
```rust
// Good: Large workload, no masking
for chunk in pixels.chunks_exact_mut(8) {
    // Process 8 pixels with AVX2, write all 8 (no masking)
}
```

## Antipattern 5: Ignoring Alignment

**Symptom:** SIMD is slower than expected.

**Cause:** Unaligned memory access penalties.

### Example: Unaligned SIMD Loads

**Scenario:** SIMD processing of unaligned data

**Result:** 2-3x slower than expected

**Why it failed:**
- Unaligned loads: 2-3x slower than aligned loads
- CPU splits unaligned load into two operations
- Extra cache line access

**Lesson:** Ensure data is aligned to SIMD boundary (16 bytes for SSE, 32 for AVX2, 64 for AVX-512).

**Detection:** Profile shows extra memory access instructions around SIMD operations.

### Fix: Ensure Alignment

```rust
// Use aligned allocation
#[repr(align(32))]
struct AlignedBuffer([f32; 1024]);

// Or use aligned_to with Vec
use aligned_to::Aligned;
let buffer: Aligned<32, Vec<f32>> = Aligned::new(vec![0.0; 1024]);
```

## Antipattern 6: Parallel Overhead

**Symptom:** Parallel version is barely faster or slower.

**Cause:** Thread spawn/synchronization overhead exceeds parallelization benefit.

### Example: Fine-Grained Parallelism

**Scenario:** Parallelized inner loop with Rayon

**Result:** 2x slower than sequential

**Why it failed:**
- Thread spawn overhead: 10-50micros per thread
- Work per thread: <1micros
- Overhead >> work

**Lesson:** Parallelize coarse-grained work (10ms+ per thread). Don't parallelize inner loops.

**Detection:** Profiler shows thread creation/join taking more time than actual work.

### Example: Lock Contention

**Scenario:** Parallel threads sharing a lock

**Result:** Slower than sequential due to lock contention

**Why it failed:**
- Threads spend most time waiting for lock
- Lock overhead: 100-1000ns per acquisition
- Contention: Threads serialize on lock (no parallelism)

**Lesson:** Minimize shared state. Use thread-local data when possible.

**Detection:** Profiler shows threads blocked on lock acquisition.

## Antipattern 7: Micr o-Optimizations in Cold Paths

**Symptom:** Lots of effort, no measurable impact.

**Cause:** Optimizing code that executes rarely.

### Example: Optimizing Setup Code

**Scenario:** Replaced allocation with object pool in initialization

**Result:** Saved 2ms in function called once per application lifetime

**Why it failed:**
- Function called once (cold path)
- Saved 2ms total, spent 4 hours optimizing
- ROI: 2ms saved vs 4 hours spent

**Lesson:** Optimize hot paths first. Ignore cold paths until hot paths are exhausted.

**Detection:** Profiler shows function taking <1% of total time.

## Antipattern 8: Assuming Compiler Incompetence

**Symptom:** Manual optimization is no faster than compiler.

**Cause:** Compiler already did the optimization.

### Example: Manual Loop Unrolling

**Scenario:** Manually unrolled loop for speed

**Result:** Same speed as original loop

**Why it failed:**
- Compiler already auto-unrolled loop
- Manual unrolling just made code harder to read
- No performance benefit

**Lesson:** Trust the compiler for basic optimizations (inlining, unrolling, CSE). Profile before hand-optimizing.

**Detection:** Inspect assembly (`cargo asm`) to see what compiler generated.

### When to Help the Compiler

**Compiler needs help with:**
- Cross-function optimizations (inline hints)
- Aliasing (unsafe non-aliasing pointers)
- Branch prediction (likely/unlikely hints)
- SIMD (explicit intrinsics)

**Compiler handles well:**
- Loop unrolling
- Common subexpression elimination
- Dead code elimination
- Register allocation

## Antipattern 9: Optimizing Without Tests

**Symptom:** "Optimized" code produces wrong results.

**Cause:** Optimization introduced bugs.

### Example: Unsafe Optimization

**Scenario:** Used unsafe code to eliminate bounds checks

**Result:** Faster but wrong results (buffer overrun)

**Why it failed:**
- Removed bounds check without verifying safety
- Buffer overrun caused silent corruption
- Tests didn't catch edge case

**Lesson:** Comprehensive tests before optimizing. Tests must pass after optimization.

**Detection:** Tests fail or produce different results after optimization.

### TDD for Optimization

1. Write tests first (including edge cases)
2. Ensure tests pass with baseline
3. Optimize
4. Verify tests still pass with same results
5. If tests fail: revert immediately

## Antipattern 10: Not Documenting Failures

**Symptom:** Same failed optimization attempted multiple times.

**Cause:** Didn't document why optimization failed.

### Example: Repeating SIMD Attempts

**Scenario:** Tried SIMD three times over six months

**Result:** Failed all three times for same reason (masked store overhead)

**Why it repeated:**
- Didn't document first failure
- Forgot why it failed
- Repeated same mistake

**Lesson:** Document failures in ADRs. Future you (or teammates) won't repeat mistakes.

**Detection:** Version control shows multiple attempts at same optimization.

### What to Document in Failures

1. **Baseline measurements:** What was original performance?
2. **Hypothesis:** What did you think would help?
3. **Technique attempted:** What optimization did you try?
4. **Result:** How much slower was it?
5. **Root cause:** Why did it fail?
6. **Takeaway:** What class of approaches does this rule out?

See `examples/failed_optimization_adr.md` for template.

## Summary: Optimization Failure Modes

| Antipattern | Symptom | Detection |
|-------------|---------|-----------|
| Overhead dominates | Slower after optimization | Profile shows overhead > savings |
| Wrong bottleneck | No measurable change | Function <5% of total time |
| Cache pollution | Slower despite less work | Increased cache misses |
| Premature vectorization | SIMD not faster | Masked stores, small workload |
| Ignoring alignment | SIMD slower than expected | Unaligned load instructions |
| Parallel overhead | Parallel not faster | Thread spawn time > work time |
| Micro-optimizing cold paths | No measurable change | Function <1% of total time |
| Compiler already did it | No measurable change | Assembly shows optimization already done |
| No tests | Wrong results | Tests fail after optimization |
| Not documenting failures | Repeat same mistakes | Version control shows repeated attempts |

## The Abrash Antidote

**How to avoid these antipatterns:**

1. **Measure baseline first** - Know current performance
2. **Profile to find hot paths** - Optimize what matters
3. **Understand hardware constraints** - Know why it's slow
4. **One change at a time** - Isolate cause and effect
5. **Measure after change** - Validate improvement
6. **Verify correctness** - Tests must pass
7. **Document results** - Success and failure
8. **Know when to stop** - Good enough is good enough

**Remember:** "Assume nothing. Profile everything. Document learnings." - The Abrash Method

