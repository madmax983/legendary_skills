---
name: abrash-method
description: Use when optimizing code, profiling slow behavior, investigating performance bottlenecks, evaluating SIMD/GPU/parallel approaches, or documenting optimization findings and ADRs.
---

# The Abrash Method: Performance Optimization

This skill implements Michael Abrash's performance optimization methodology, distilled from his Graphics Programming Black Book and Zen of Assembly Language. Abrash's approach emphasizes measurement over intuition, hardware understanding over abstractions, and rigorous documentation of learnings.

## Core Philosophy

**"Assume nothing. Profile everything. Document learnings."**

Optimization is empirical science, not guesswork. Every assumption must be tested. Every technique must be measured. Every result must be documented.

## The Abrash Optimization Workflow

### Phase 1: Establish Baseline

Before any optimization work:

1. **Create a representative benchmark** - Use real-world workloads, not synthetic tests
2. **Measure current performance** - Record exact timing with proper tools
3. **Profile to find hot paths** - Identify where time is actually spent, not where you think it is
4. **Document baseline** - Create ADR with measurements, test setup, and profiling data

**Critical:** Never optimize without a baseline. "This feels slow" is not a baseline.

### Phase 2: Understand the Problem

Before writing any code:

1. **Study the profiling data** - What's actually slow? Is it CPU, memory, cache, GPU?
2. **Understand hardware constraints** - Cache sizes, memory bandwidth, SIMD limitations
3. **Research existing solutions** - Has this problem been solved? What did they learn?
4. **Form hypotheses** - What specific changes might help? Why?

**Critical:** If you don't understand why something is slow, optimization is random guessing.

### Phase 3: Optimize the Hot Path

Focus optimization effort where it matters:

1. **Target only hot paths** - 80/20 rule: optimize the 20% that takes 80% of time
2. **One change at a time** - Never pile up multiple optimizations before measuring
3. **Measure after each change** - Did it help? By how much? Why?
4. **Verify correctness** - Tests must still pass (prefer test coverage before optimizing)

**Critical:** Optimizing cold paths wastes time. Measure to find the real hot paths.

### Phase 4: Validate and Document

After each optimization attempt:

1. **Benchmark the change** - Compare to baseline with statistical rigor
2. **Analyze the results**:
   - If **faster**: Document speedup, commit, update ADR
   - If **slower**: Revert immediately, document why it failed
   - If **same**: Revert, document dead end
3. **Update documentation** - Add findings to project's optimization history

**Critical:** Failed optimizations are valuable knowledge. Document them to prevent repeating mistakes.

### Phase 5: Know When to Stop

Optimization has diminishing returns:

1. **Check ROI** - Is further optimization worth the effort?
2. **Evaluate trade-offs** - Complexity, maintainability, portability
3. **Accept good enough** - 2x speedup is great. Don't chase another 5% for a week.

**Critical:** Premature optimization wastes time. So does over-optimization of "good enough" code.

## Key Principles

### 1. Measure First, Never Guess

**The fundamental law:** Intuition about performance is almost always wrong.

- Profile before optimizing to find real bottlenecks
- Benchmark after optimizing to validate improvements
- Use proper statistical methods (multiple runs, outlier handling)

See `references/measurement-tools.md` for Rust profiling setup.

### 2. Understand Hardware Constraints

Modern performance is about hardware reality:

- **Cache:** L1 (32KB), L2 (256KB), L3 (8-32MB) - access times differ by 10-100x
- **Memory bandwidth:** Often the limiting factor (not CPU speed)
- **SIMD:** Requires large uniform workloads (64+ elements), masked stores are expensive
- **GPU:** PCIe transfer overhead can exceed computation time

See `references/hardware-considerations.md` for modern CPU/GPU architecture details.

### 3. Optimize Hot Paths Only

**Amdahl's Law:** If 90% of time is in one function, optimizing other code barely matters.

- Profile to identify hot paths (functions taking >5% of total time)
- Optimize hot paths first, ignore everything else
- Re-profile after changes (hot paths can shift)

### 4. One Change at a Time

**Scientific method:** Isolate variables to understand causation.

- Make one optimization attempt
- Measure immediately
- Commit if faster, revert if slower
- Never combine multiple techniques before measuring

### 5. Document Learnings Rigorously

**Institutional knowledge:** Your findings help future you and your team.

- Create ADRs for significant optimization decisions
- Include: baseline data, hypothesis, attempt, result, analysis
- Document failures (dead ends prevent wasted effort)
- See `references/abrash-principles.md` for the "measure and document" culture

See `examples/optimization_adr.md` for ADR template.

### 6. Verify Correctness First

**Never trade correctness for speed:**

- Comprehensive tests before optimizing (TDD is ideal)
- Tests must pass after every optimization
- Prefer test coverage >85% before touching hot paths

### 7. Understand When Optimizations Fail

Common reasons optimizations backfire:

- **Overhead dominates:** Setup cost exceeds savings (small workloads, small data)
- **Hardware constraints:** Memory bandwidth bottleneck, masked store penalties
- **Cache pollution:** "Optimized" code thrashes cache
- **Wrong assumption:** Optimized the wrong thing (didn't profile first)

See `references/optimization-antipatterns.md` for detailed failure modes.

## Technology-Specific Guidance

### When Asked: "Should I use SIMD?"

SIMD (AVX2/AVX-512) requires:
- Large uniform workloads (64+ elements per operation)
- Aligned memory access patterns
- Minimal branching/masking (masked stores are 10-15 cycles each)

**Decision tree:**
1. Measure baseline first
2. Check workload size: <64 elements? SIMD likely slower
3. Check access pattern: random/scattered? SIMD likely slower
4. Prototype SIMD version, measure
5. If <1.5x speedup, SIMD probably not worth complexity

See `references/hardware-considerations.md` for SIMD constraints and failure modes.

### When Asked: "Should I use GPU?"

GPU acceleration requires:
- Large parallel workloads (1000+ independent operations)
- Data already on GPU (or transfer cost is negligible)
- Computation time >> transfer time

**Decision tree:**
1. Measure CPU baseline first
2. Estimate PCIe transfer cost: `(upload_MB + download_MB) / bandwidth`
3. If transfer cost > CPU computation time, GPU is slower
4. Prototype GPU version, measure end-to-end (including transfers)
5. If <2x speedup, GPU overhead likely dominates

See `references/hardware-considerations.md` for GPU transfer costs and failure modes.

### When Asked: "Should I parallelize?"

Parallel execution (Rayon, threads) requires:
- Large independent workloads
- Minimal synchronization
- Work per thread >> thread spawn overhead

**Decision tree:**
1. Measure single-threaded baseline
2. Check for data dependencies: can work be split?
3. Prototype with Rayon parallel iterators
4. Measure scaling: 4 cores should give ~3-3.5x speedup
5. If scaling is poor (<2x on 4 cores), overhead dominates

See `references/hardware-considerations.md` for parallelism and hardware constraints.

## Rust-Specific Tooling

### Profiling

```bash
# Use scripts/profile_rust.sh for quick setup
cargo install flamegraph
cargo flamegraph --bench my_bench

# Or use perf directly
cargo build --release
perf record --call-graph=dwarf ./target/release/my_binary
perf report
```

### Benchmarking

```bash
# Criterion for statistical benchmarks
cargo bench --bench my_bench

# Compare before/after with scripts/benchmark_comparison.sh
```

### Testing Performance Regressions

```rust
// Prefer criterion with statistical validation
use criterion::{criterion_group, criterion_main, Criterion};

fn bench_hot_path(c: &mut Criterion) {
    c.bench_function("hot_path", |b| b.iter(|| {
        hot_path_function()
    }));
}
```

See `references/measurement-tools.md` for complete setup.

## When to Use This Skill

Invoke this skill when:
- Investigating why code is slow
- Deciding between optimization strategies (SIMD vs GPU vs parallel)
- Documenting optimization attempts in ADRs
- Validating optimization results
- Teaching the measure-first methodology to others

**Do not use this skill for:**
- Premature optimization of code that works fine
- Guessing at optimizations without profiling first
- Micro-optimizations that aren't in hot paths

## Additional Resources

### Reference Files

Detailed technical content:
- **`references/abrash-principles.md`** - Core methodology from both books
- **`references/hardware-considerations.md`** - Modern CPU/GPU architecture
- **`references/measurement-tools.md`** - Rust profiling and benchmarking guide
- **`references/optimization-antipatterns.md`** - Common failure modes

### Examples

Working examples:
- **`examples/optimization_workflow.md`** - Step-by-step worked optimization
- **`examples/optimization_adr.md`** - ADR template with measurements
- **`examples/failed_optimization_adr.md`** - Documenting failed attempts

### Scripts

Utility scripts:
- **`scripts/profile_rust.sh`** - Quick profiling setup
- **`scripts/create_optimization_adr.sh`** - Generate ADR template
- **`scripts/benchmark_comparison.sh`** - Compare before/after benchmarks

## Implementation Checklist

When optimizing with the Abrash Method:

- [ ] Create representative benchmark
- [ ] Measure baseline performance
- [ ] Profile to identify hot paths
- [ ] Document baseline in ADR
- [ ] Form hypothesis about bottleneck
- [ ] Understand hardware constraints
- [ ] Make ONE optimization change
- [ ] Measure impact immediately
- [ ] Verify tests still pass
- [ ] Document result (success or failure)
- [ ] Decide: continue optimizing or stop?

**Remember:** Abrash's greatest lesson is not which optimizations to use, but *how* to approach optimization systematically. Measure, understand, document, repeat.

