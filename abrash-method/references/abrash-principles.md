# Abrash's Core Principles

This document distills the core methodology from Michael Abrash's Graphics Programming Black Book and Zen of Assembly Language.

## The Measure-First Culture

From the Black Book's introduction:

> "Assume nothing. I cannot emphasize this strongly enough. Assumptions about performance are frequently wrong. Measure the performance of your code and let the profiler guide you."

### Why Intuition Fails

**Human intuition about performance is systematically wrong because:**

1. **Complexity hides costs:** Modern CPUs have out-of-order execution, branch prediction, cache hierarchies
2. **Abstraction obscures reality:** High-level code doesn't map 1:1 to assembly
3. **Compilers are clever:** Optimizers can make "slow" code fast and vice versa
4. **Hardware changes:** What was fast on Pentium is slow on modern CPUs

### The Zen Timer Principle

From Zen of Assembly Language:

> "The Zen timer is the fundamental tool. It reveals the truth about performance. Without measurement, optimization is superstition."

The Zen timer was Abrash's microsecond-precision timing tool. Modern equivalent: criterion benchmarks with statistical analysis.

**Key insight:** Never trust timing that isn't reproducible and statistically validated.

## The Cycle-Counting Mindset

From Zen of Assembly Language's core philosophy:

### Think in Cycles, Not Lines

Bad optimization thinking: "This is 5 lines, that is 10 lines, so this is faster."

Good optimization thinking: "This is 20 cycles with 3 cache misses, that is 15 cycles with aligned access, so that is faster."

**Modern translation:**
- Count cache misses, not instructions
- Count memory bandwidth, not FLOPs
- Count actual wall-clock time, not algorithmic complexity

### The Cost of Abstraction

From Zen of Assembly Language:

> "Every abstraction has a cost. The question is whether the benefit exceeds the cost."

Examples:
- Function calls: 5-10 cycles (inlining eliminates cost)
- Virtual dispatch: 10-20 cycles (devirtualization eliminates cost)
- Bounds checking: 3-5 cycles per access (can batch eliminate)
- Allocation: 10-100+ cycles (can pool or stack-allocate)

**Key insight:** Profile to discover where abstraction costs dominate.

## The Graphics Black Book Methodology

From the chapter "The Game of Optimization":

### Rule 1: Profile First

**Before writing any optimization code:**

1. Establish a representative test case
2. Profile the unoptimized code
3. Identify the functions taking >5% of total time
4. Focus exclusively on those functions

**Abrash's own example:** In Quake's renderer, 90% of time was in span rasterization. Optimizing anything else was pointless.

### Rule 2: Understand the Bottleneck

**Before choosing an optimization strategy:**

1. Determine if bottleneck is CPU, memory, cache, or GPU
2. Understand hardware constraints (bandwidth, latency, throughput)
3. Research how others solved similar problems
4. Form specific hypotheses about what will help

**Abrash's own example:** Quake's span rasterizer was memory-bandwidth bound. Adding more computation (texture filtering) actually made it *faster* by reducing cache misses.

### Rule 3: Measure Every Change

**After every optimization attempt:**

1. Benchmark with statistical rigor (multiple runs, outlier handling)
2. Compare to baseline
3. If faster: commit and update documentation
4. If slower: revert immediately
5. If same: revert (complexity without benefit)

**Abrash's own example:** In Quake, he tried 5 different approaches to span rasterization. Only 2 were faster. He documented all 5 attempts.

### Rule 4: Know When to Stop

From "The Zen of Optimization":

> "Optimization is a process of diminishing returns. The first 2x speedup takes a day. The next 10% takes a week. Know when to stop."

**Stopping criteria:**
- Performance is "good enough" for user experience
- Further optimization requires unacceptable complexity
- Time spent optimizing exceeds time saved by users
- You're in the realm of micro-optimization (<5% gains)

**Abrash's own example:** After Quake's renderer hit 30fps, he stopped optimizing the renderer and optimized AI instead (better user impact).

## Documentation as Institutional Memory

From Graphics Black Book's preface:

> "I write down everything I learn. Not for you (though that's nice), but for me. Future me will forget what current me learned."

### What to Document

**Successful optimizations:**
- Baseline measurements
- Hypothesis about bottleneck
- Optimization technique applied
- Measured improvement
- Why it worked (hardware/algorithmic insight)

**Failed optimizations:**
- Baseline measurements
- Hypothesis about bottleneck
- Optimization technique attempted
- Measured result (slower, same, or insufficient gain)
- Why it failed (hardware constraint, overhead, wrong assumption)

**Environmental context:**
- CPU/GPU model
- Memory configuration
- Compiler version and flags
- Test workload characteristics

### Why Document Failures

From Graphics Black Book:

> "Failure teaches more than success. Success says 'this worked.' Failure says 'this entire class of approaches is wrong.'"

**Examples from rendering optimization notes:**
- SIMD failed due to masked store overhead (class of approach is wrong)
- GPU Hi-Z failed due to PCIe bandwidth (class of approach is wrong)
- Two-level binning failed due to dispatch overhead (class of approach is wrong)

**Value:** These documented failures prevent future wasted effort.

## Modern Hardware Realities

Abrash wrote for 486 and Pentium. Modern CPUs require updated mental models:

### Cache Hierarchy is King

**2025 CPU hierarchy:**
- L1: 32-64KB, 4 cycles
- L2: 256KB-1MB, 12 cycles
- L3: 8-32MB, 40 cycles
- RAM: GB, 100-300 cycles

**Key insight:** Cache miss costs 25-75x more than cache hit. Optimize for cache first, compute second.

### Memory Bandwidth Bottlenecks

**Modern bottleneck:** Not CPU speed, but memory bandwidth.

- CPU: 100+ GFLOPS
- Memory: 25-50 GB/s
- Implication: Fetching data costs more than computing on it

**Key insight:** Reduce memory traffic before reducing computation.

### SIMD Isn't Free

Abrash wrote about MMX and SSE. Modern AVX2/AVX-512 has hidden costs:

- Masked stores: 10-15 cycles each
- Unaligned loads: 2-3x slower
- Cross-lane shuffles: 3-5 cycles
- Frequency throttling: AVX-512 can *reduce* CPU frequency

**Key insight:** SIMD requires large uniform workloads to overcome overhead.

### GPU Isn't Magic

Modern GPUs have PCIe transfer overhead:

- PCIe 3.0: ~10 GB/s
- PCIe 4.0: ~20 GB/s
- Implication: Transferring 1GB takes 50-100ms

**Key insight:** GPU only helps if computation time >> transfer time.

## The Abrash Test

Before claiming an optimization works, answer these questions:

1. **Did you measure baseline?** (exact timing, not "it felt slow")
2. **Did you profile?** (know the hot path, not guess)
3. **Did you measure improvement?** (exact timing, not "it feels faster")
4. **Did tests still pass?** (verified correctness)
5. **Did you document the result?** (for future reference)

If any answer is "no," the optimization isn't complete.

## Quotes to Remember

From Graphics Black Book:

> "The best optimizer is between your ears, but it's completely ineffective without a profiler."

From Zen of Assembly Language:

> "Optimization is empirical science. Measure everything. Assume nothing. Document findings."

From Quake development:

> "We didn't make Quake fast by writing clever code. We made it fast by measuring what was slow, fixing that, and measuring again."

## Applying to Rust

Abrash's principles translate directly to Rust:

1. **Measure first:** `cargo bench` with criterion
2. **Profile:** `cargo flamegraph` or `perf`
3. **Understand hardware:** Same CPU/GPU constraints apply
4. **One change at a time:** Git commits as checkpoints
5. **Document:** ADRs in `docs/adr/`
6. **Know when to stop:** "Good enough" beats "perfect"

The methodology is timeless. The hardware details change. The measurement culture remains.

