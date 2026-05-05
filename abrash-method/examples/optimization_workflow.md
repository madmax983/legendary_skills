# Complete Optimization Workflow Example

Worked example of applying the Abrash Method to optimize a rendering function.

## Context

**Problem:** Rendering 1000 triangles at 1920x1080 takes 45ms per frame (22 FPS). Target is 16.6ms per frame (60 FPS).

**Code:** Scanline rasterizer with depth buffering.

## Phase 1: Establish Baseline

### Step 1: Create Benchmark

```rust
// benches/rasterizer.rs
use criterion::{black_box, criterion_group, criterion_main, Criterion};

fn bench_render_frame(c: &mut Criterion) {
    let triangles = generate_test_scene(1000);  // 1000 triangles
    let mut framebuffer = vec![0u32; 1920 * 1080];
    let mut zbuffer = vec![f32::INFINITY; 1920 * 1080];

    c.bench_function("render_frame_1080p_1000tri", |b| {
        b.iter(|| {
            framebuffer.fill(0);
            zbuffer.fill(f32::INFINITY);
            render_frame(
                black_box(&triangles),
                black_box(&mut framebuffer),
                black_box(&mut zbuffer),
            );
        });
    });
}

criterion_group!(benches, bench_render_frame);
criterion_main!(benches);
```

### Step 2: Measure Baseline

```bash
$ cargo bench --bench rasterizer

render_frame_1080p_1000tri
                        time:   [44.823 ms 45.012 ms 45.234 ms]
```

**Baseline: 45.0ms per frame (22.2 FPS)**

### Step 3: Profile Hot Paths

```bash
$ cargo flamegraph --bench rasterizer -- --bench
```

**Flamegraph analysis:**
- `render_triangle`: 65% of samples (29.25ms) <- **HOT PATH**
- `zbuffer_test`: 20% of samples (9.0ms) <- **HOT PATH**
- `setup_buffers`: 10% of samples (4.5ms)
- `vertex_transform`: 5% of samples (2.25ms)

### Step 4: Document Baseline

Created `docs/adr/015-optimize-rendering-performance.md`:

```markdown
# ADR 015: Optimize Rendering Performance

## Status
In Progress

## Context
Rendering 1000 triangles at 1920x1080 takes 45ms (22 FPS).
Target is 16.6ms (60 FPS). Need 2.7x speedup.

## Baseline Measurements
- Total time: 45.0ms per frame
- Hot paths:
  - render_triangle: 29.25ms (65%)
  - zbuffer_test: 9.0ms (20%)
- Hardware: Intel i7-9700K, 32GB RAM
- Test scene: 1000 triangles, random distribution
```

## Phase 2: Understand the Problem

### Step 1: Analyze Profiling Data

**Observation:** `render_triangle` is the hot path (65% of time).

**Question:** Why is `render_triangle` slow?

### Step 2: Examine Hardware Constraints

```bash
$ cargo build --release
$ perf stat -e cache-references,cache-misses,LLC-load-misses \
    ./target/release/render_benchmark

 Performance counter stats:

   1,234,567,890      cache-references
     246,913,578      cache-misses              #   20.00% of all cache refs
      12,345,678      LLC-load-misses           #    5.00% of all LL-cache loads
```

**Analysis:**
- 20% cache miss rate: High (indicates poor locality)
- L3 cache misses: 5% (memory bound)
- Implication: Memory access pattern needs optimization

### Step 3: Inspect Code

```rust
fn render_triangle(tri: &Triangle, fb: &mut [u32], zb: &mut [f32]) {
    for y in tri.min_y..=tri.max_y {
        for x in tri.min_x..=tri.max_x {
            if point_in_triangle(x, y, tri) {
                let z = interpolate_z(x, y, tri);
                let idx = y * WIDTH + x;
                if z < zb[idx] {  // <- Random access to zbuffer
                    zb[idx] = z;
                    fb[idx] = tri.color;  // <- Random access to framebuffer
                }
            }
        }
    }
}
```

**Problem identified:** Random memory access pattern (scattered triangles -> scattered writes).

### Step 4: Form Hypothesis

**Hypothesis:** Tiled rendering will improve cache locality by processing 32x32 tiles sequentially.

**Reasoning:**
- 32x32 tile = 1024 pixels = 4KB framebuffer + 4KB zbuffer = 8KB (fits in L1 cache)
- Sequential tile processing -> better cache utilization
- Bin triangles to tiles -> only process relevant triangles per tile

## Phase 3: Optimize the Hot Path

### Step 1: Implement Tiled Renderer

```rust
fn render_frame_tiled(triangles: &[Triangle], fb: &mut [u32], zb: &mut [f32]) {
    const TILE_SIZE: usize = 32;

    // Bin triangles to tiles
    let mut bins = bin_triangles(triangles, WIDTH, HEIGHT, TILE_SIZE);

    // Process each tile
    for tile_y in 0..(HEIGHT / TILE_SIZE) {
        for tile_x in 0..(WIDTH / TILE_SIZE) {
            let tile_idx = tile_y * (WIDTH / TILE_SIZE) + tile_x;
            let tile_tris = &bins[tile_idx];

            // Render only triangles in this tile
            for tri in tile_tris {
                render_triangle_in_tile(tri, fb, zb, tile_x, tile_y, TILE_SIZE);
            }
        }
    }
}
```

### Step 2: Measure After Change

```bash
$ cargo bench --bench rasterizer --save-baseline before
$ # Implement tiled rendering
$ cargo bench --bench rasterizer --baseline before

render_frame_1080p_1000tri
                        time:   [16.234 ms 16.412 ms 16.589 ms]
                        change: [-63.9% -63.5% -63.1%] (p = 0.00 < 0.05)
                        Performance has improved.
```

**Result: 16.4ms per frame (61.0 FPS) - 2.74x speedup!**

### Step 3: Verify Correctness

```bash
$ cargo test --release

test render_correctness ... ok
test depth_sorting ... ok
test clipping ... ok
```

**All tests pass** - optimization is correct.

### Step 4: Re-profile

```bash
$ cargo flamegraph --bench rasterizer -- --bench
```

**New flamegraph:**
- `render_triangle_in_tile`: 45% of samples (7.38ms) <- Still hot, but much faster
- `bin_triangles`: 30% of samples (4.92ms) <- New overhead (binning)
- `zbuffer_test`: 15% of samples (2.46ms) <- Improved (better locality)
- `setup_buffers`: 10% of samples (1.64ms)

### Step 5: Validate Hardware Improvement

```bash
$ perf stat -e cache-misses,LLC-load-misses \
    ./target/release/render_benchmark

 Performance counter stats:

     123,456,789      cache-misses              #   10.00% of all cache refs
       1,234,567      LLC-load-misses           #    1.00% of all LL-cache loads
```

**Analysis:**
- Cache miss rate: 10% (was 20%) - **50% reduction**
- L3 cache misses: 1% (was 5%) - **80% reduction**
- Conclusion: Tiled rendering improved cache locality as expected

## Phase 4: Validate and Document

### Step 1: Compare to Baseline

| Metric | Before | After | Change |
|--------|--------|-------|--------|
| Frame time | 45.0ms | 16.4ms | -63.6% (2.74x faster) |
| FPS | 22.2 | 61.0 | +174% |
| Cache misses | 20% | 10% | -50% |
| L3 misses | 5% | 1% | -80% |

**Result:** Exceeded target (16.6ms for 60 FPS). Optimization successful.

### Step 2: Update ADR

```markdown
# ADR 015: Optimize Rendering Performance

## Status
Accepted

## Decision
Implement tiled rendering with 32x32 tiles to improve cache locality.

## Rationale
Profiling showed render_triangle was hot path (65% of time).
Hardware counters showed high cache miss rate (20%).
Random memory access pattern was the bottleneck.

## Implementation
- Bin triangles to 32x32 tiles (1080x1920 -> 34x60 tiles)
- Process tiles sequentially (L1 cache-friendly)
- 8KB working set per tile (fits in L1 cache)

## Results
- Frame time: 45.0ms -> 16.4ms (2.74x speedup)
- Cache miss rate: 20% -> 10% (50% reduction)
- L3 cache misses: 5% -> 1% (80% reduction)
- FPS: 22.2 -> 61.0 (exceeds 60 FPS target)

## Consequences
- Binning overhead: 4.92ms (30% of new frame time)
- Memory overhead: ~100KB for bins (negligible)
- Complexity: Increased (binning + tiling logic)

## Alternatives Considered
- SIMD: Rejected (scanlines too small, overhead dominates)
- GPU: Rejected (PCIe transfer overhead)
- Parallel: Future work (after tiling establishes baseline)
```

### Step 3: Commit Changes

```bash
$ git add .
$ git commit -m "Optimize tiled rendering"
```

## Phase 5: Know When to Stop

### Evaluate Next Steps

**Current state:**
- Target achieved: 61.0 FPS (target was 60 FPS)
- Hot path identified: `bin_triangles` (30% of time)

**Options:**
1. **Stop here:** 61 FPS exceeds target
2. **Optimize binning:** Could save ~5ms, get to 11ms frame time (90 FPS)
3. **Add parallelization:** Could get another 3-4x on 4-core CPU

### Decision: Stop for Now

**Rationale:**
- Target achieved (60 FPS)
- Complexity increased (tiling added 100 lines)
- Further optimization has diminishing returns:
  - Optimizing binning: +30% gain, +1 day effort
  - Adding parallel: +300% gain, +2 days effort, +complexity

**Next optimization trigger:**
- If target increases to 120 FPS (VR requirement)
- If scene complexity increases (10,000+ triangles)

### Document Decision

Added to ADR:

```markdown
## Future Work
- Parallel tile rendering: Could provide 3-4x additional speedup
- GPU binning: Could eliminate 4.92ms binning overhead
- Hi-Z occlusion culling: Could reduce overdraw in complex scenes

These optimizations are NOT pursued now because:
- Current performance (61 FPS) exceeds target (60 FPS)
- Complexity trade-off not justified for current requirements
- Will revisit if requirements change (VR, larger scenes)
```

## Lessons Learned

### What Worked

1. **Measured first:** Profiling identified real bottleneck (not guessed)
2. **Understood hardware:** Cache analysis revealed memory-bound problem
3. **One change at a time:** Tiling only, measured, then stopped
4. **Documented thoroughly:** ADR captures decision, data, and rationale

### What Could Improve

1. **Test coverage:** Should add tests BEFORE optimizing (had to add after)
2. **Baseline earlier:** Spent time setting up benchmark (should be automatic)

### Abrash Principles Validated

- [ok] **Assume nothing:** Profiling surprised us (thought zbuffer was bottleneck)
- [ok] **Profile everything:** Flamegraph + perf stat guided optimization
- [ok] **Understand hardware:** Cache analysis explained why tiling helped
- [ok] **Measure changes:** Criterion validated 2.74x speedup
- [ok] **Document learnings:** ADR captures entire process for future reference
- [ok] **Know when to stop:** 61 FPS > 60 FPS target, stopped despite more potential

## Summary

**Problem:** 45ms frame time (22 FPS)
**Solution:** Tiled rendering (32x32 tiles)
**Result:** 16.4ms frame time (61 FPS) - 2.74x speedup
**Time:** 1 day (8 hours: 2 profiling, 4 implementation, 2 testing/docs)
**ROI:** 28.6ms saved per frame x 60 FPS = 1.7 seconds saved per second of runtime

**The Abrash Method worked:** Measure first, optimize hot path, validate with data, document for future.

