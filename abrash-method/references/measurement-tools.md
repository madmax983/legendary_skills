# Rust Measurement Tools

Complete guide to profiling and benchmarking in Rust following Abrash's "measure everything" principle.

## Benchmarking with Criterion

Criterion is Rust's gold standard for statistical benchmarking.

### Setup

```toml
# Cargo.toml
[dev-dependencies]
criterion = { version = "0.5", features = ["html_reports"] }

[[bench]]
name = "my_benchmark"
harness = false
```

### Basic Benchmark

```rust
// benches/my_benchmark.rs
use criterion::{black_box, criterion_group, criterion_main, Criterion};

fn bench_hot_function(c: &mut Criterion) {
    c.bench_function("hot_function", |b| {
        b.iter(|| {
            hot_function(black_box(42))
        });
    });
}

criterion_group!(benches, bench_hot_function);
criterion_main!(benches);
```

**Key features:**
- `black_box()`: Prevents compiler from optimizing away code
- Statistical analysis: Mean, median, standard deviation
- Outlier detection: Identifies anomalous runs
- HTML reports: Visualize performance over time

### Running Benchmarks

```bash
# Run all benchmarks
cargo bench

# Run specific benchmark
cargo bench --bench my_benchmark

# Compare to baseline
cargo bench --save-baseline before
# ... make changes ...
cargo bench --baseline before
```

### Interpreting Results

```
hot_function            time:   [234.56 ns 235.12 ns 235.89 ns]
                        change: [-12.3% -11.8% -11.2%] (p = 0.00 < 0.05)
                        Performance has improved.
```

**Reading this:**
- Time: [lower bound, estimate, upper bound] (95% confidence)
- Change: Compared to previous run
- p-value: Statistical significance (p < 0.05 = significant)

## Profiling with Flamegraph

Flamegraph visualizes where time is spent in your program.

### Setup

```bash
cargo install flamegraph

# On Linux, may need:
echo -1 | sudo tee /proc/sys/kernel/perf_event_paranoid
```

### Generating Flamegraphs

```bash
# Profile a benchmark
cargo flamegraph --bench my_bench -- --bench

# Profile a binary
cargo flamegraph --bin my_binary

# Profile a test
cargo flamegraph --test my_test

# Output: flamegraph.svg
```

### Reading Flamegraphs

- **X-axis:** Proportion of samples (wider = more time)
- **Y-axis:** Call stack depth (deeper = more nested)
- **Color:** Random (for distinguishing adjacent functions)

**What to look for:**
- Wide plateaus: Hot functions (optimize these)
- Tall towers: Deep call stacks (potential inlining opportunities)
- Surprising functions: Unexpected overhead

## Profiling with perf

Linux's `perf` tool provides detailed hardware counters.

### Basic Profiling

```bash
# Build optimized binary
cargo build --release

# Profile with call graph
perf record --call-graph=dwarf ./target/release/my_binary

# View report
perf report

# Interactive TUI navigation
```

### Hardware Counters

```bash
# Profile cache misses
perf stat -e cache-references,cache-misses,LLC-loads,LLC-load-misses \
    ./target/release/my_binary

# Profile branch prediction
perf stat -e branches,branch-misses \
    ./target/release/my_binary

# Profile memory bandwidth
perf stat -e memory-load,memory-store \
    ./target/release/my_binary
```

### Interpreting perf stat

```
Performance counter stats for './my_binary':

    1,234,567      cache-references
      123,456      cache-misses              #   10.00% of all cache refs
    5,678,901      LLC-loads
      567,890      LLC-load-misses           #   10.00% of all LL-cache loads

       1.234567      seconds time elapsed
```

**Reading this:**
- 10% cache miss rate: Reasonable for complex workloads
- >20% cache miss rate: Memory access patterns need optimization
- LLC (Last Level Cache) misses: Expensive (100-300 cycles each)

## Windows Profiling

### Visual Studio Profiler

For Windows development:

1. Build with debug symbols:
   ```toml
   [profile.release]
   debug = true
   ```

2. Open binary in Visual Studio Performance Profiler
3. Run profiling session
4. Analyze hot paths, cache misses, function calls

### Windows Performance Analyzer (WPA)

For detailed Windows profiling:

```powershell
# Record trace
wpr -start CPU -start FileIO

# Run your binary
.\target\release\my_binary.exe

# Stop recording
wpr -stop mytrace.etl

# Analyze with Windows Performance Analyzer
wpa mytrace.etl
```

## Comparing Before/After

### Method 1: Criterion Baselines

```bash
# Establish baseline
git checkout main
cargo bench --save-baseline main

# Test optimization
git checkout feature-optimization
cargo bench --baseline main

# Criterion shows comparison automatically
```

### Method 2: Custom Comparison Script

Use `scripts/benchmark_comparison.sh` for automated comparison:

```bash
# Run comparison
./scripts/benchmark_comparison.sh main feature-optimization

# Output:
# Benchmark            Main         Feature      Change
# hot_function         235.12 ns    205.45 ns    -12.6% (faster)
# cold_function        1.23 micros      1.24 micros      +0.8% (slower)
```

## Memory Profiling

### Valgrind (Linux)

```bash
# Profile memory allocations
valgrind --tool=massif ./target/release/my_binary

# Visualize with massif-visualizer
massif-visualizer massif.out.12345
```

### Heaptrack (Linux)

```bash
# Install
sudo apt install heaptrack

# Profile
heaptrack ./target/release/my_binary

# Analyze
heaptrack_gui heaptrack.my_binary.12345.gz
```

### dhat (Rust-specific)

```rust
// Add to Cargo.toml
[dependencies]
dhat = "0.3"

// Instrument code
#[global_allocator]
static ALLOC: dhat::Alloc = dhat::Alloc;

fn main() {
    let _profiler = dhat::Profiler::new_heap();
    // ... your code ...
}

// Run and view dhat-heap.json in viewer
```

## Micro-Benchmarking Best Practices

### Black Box Inputs

```rust
// Bad: Compiler might optimize away
b.iter(|| hot_function(42));

// Good: black_box prevents constant folding
b.iter(|| hot_function(black_box(42)));
```

### Amortize Setup Cost

```rust
// Bad: Setup happens every iteration
b.iter(|| {
    let data = vec![0; 1000];  // Allocation every iteration!
    process(data)
});

// Good: Setup outside iteration
let data = vec![0; 1000];
b.iter(|| process(black_box(&data)));
```

### Prevent Dead Code Elimination

```rust
// Bad: Compiler might eliminate call
b.iter(|| {
    hot_function(42);
});

// Good: Return value prevents elimination
b.iter(|| {
    black_box(hot_function(42))
});
```

### Sufficient Sample Size

```rust
// For fast operations, batch multiple calls
c.bench_function("very_fast", |b| {
    b.iter(|| {
        for _ in 0..100 {  // Batch 100 calls
            black_box(very_fast_function());
        }
    });
});
```

## Statistical Rigor

### Sample Size

Criterion automatically determines sample size for statistical significance:
- Fast operations (<1micros): 100+ samples
- Slow operations (>1ms): 10+ samples

### Outlier Handling

Criterion detects and reports outliers:
```
Benchmarking hot_function: Warming up for 3.0000 s
Benchmarking hot_function: Collecting 100 samples in estimated 5.0 s
Found 5 outliers among 100 samples (5%)
  3 (3%) high mild
  2 (2%) high severe
```

**Action:** If >10% outliers, investigate system noise (background processes, thermal throttling).

### Confidence Intervals

All Criterion results include 95% confidence intervals:
```
time:   [234.56 ns 235.12 ns 235.89 ns]
```

**Interpretation:**
- 95% confident true mean is between 234.56ns and 235.89ns
- Narrower interval = more consistent performance

### Statistical Significance

Criterion reports p-values for changes:
```
change: [-12.3% -11.8% -11.2%] (p = 0.00 < 0.05)
Performance has improved.
```

**Interpretation:**
- p < 0.05: Change is statistically significant (not noise)
- p >= 0.05: Change might be noise, need more samples

## Profiling Workflow

### Step 1: Establish Baseline

```bash
# Benchmark current performance
cargo bench --save-baseline before

# Profile to find hot paths
cargo flamegraph --bench my_bench -- --bench

# Examine flamegraph.svg: which functions are wide?
```

### Step 2: Form Hypothesis

Example flamegraph findings:
- `render_triangle` is 60% of samples -> optimize this function
- `cache_lookup` is 20% of samples -> optimize cache access pattern
- `setup_buffers` is 2% of samples -> ignore (not worth optimizing)

### Step 3: Measure Hardware Effects

```bash
# Check cache behavior
perf stat -e cache-misses,LLC-load-misses \
    ./target/release/my_binary

# Check branch prediction
perf stat -e branches,branch-misses \
    ./target/release/my_binary
```

### Step 4: Optimize and Re-measure

```bash
# After making changes
cargo bench --baseline before

# Re-profile
cargo flamegraph --bench my_bench -- --bench

# Compare: did hot path shrink?
```

### Step 5: Document Results

Create ADR with:
- Baseline measurements (before)
- Profiling data (flamegraph, perf stat)
- Hypothesis about bottleneck
- Optimization applied
- New measurements (after)
- Analysis (why it worked/failed)

See `examples/optimization_adr.md` for template.

## Common Pitfalls

### Debug vs Release Builds

**Never profile debug builds:**
```bash
# Bad: Measures unoptimized code
cargo build
perf record ./target/debug/my_binary

# Good: Measures optimized code
cargo build --release
perf record ./target/release/my_binary
```

### System Noise

**Minimize background processes during profiling:**
- Close browsers, IDEs, etc.
- Disable CPU frequency scaling:
  ```bash
  echo performance | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor
  ```
- Run multiple samples (Criterion does this automatically)

### Thermal Throttling

**Long benchmarks may trigger thermal throttling:**
- Monitor CPU temperature
- Let CPU cool between runs
- Use shorter benchmark iterations if thermal throttling is suspected

### Small Sample Sizes

**Ensure sufficient samples for statistical significance:**
- Criterion automatically handles this
- Manual profiling: run 10+ times, check variance

## Integration with Abrash Method

The Abrash Method requires measurement at every step:

1. **Baseline:** Use `cargo bench --save-baseline`
2. **Profile:** Use `cargo flamegraph` to find hot paths
3. **Hypothesis:** Use `perf stat` to understand hardware constraints
4. **Optimize:** Make ONE change
5. **Re-measure:** Use `cargo bench --baseline` to validate
6. **Document:** Use `scripts/create_optimization_adr.sh`

**Remember:** "The best optimizer is between your ears, but it's completely ineffective without a profiler." - Michael Abrash

