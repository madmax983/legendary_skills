# Modern Hardware Considerations

This document translates Abrash's hardware-focused methodology to 2025 CPU/GPU architectures.

## CPU Architecture (2025)

### Cache Hierarchy

**L1 Cache (32-64KB per core):**
- Access time: 4 cycles (~1ns)
- Split: 32KB instruction + 32KB data

- Line size: 64 bytes
- Implication: Hot data fitting in L1 is 10x faster than L2

**L2 Cache (256KB-1MB per core):**
- Access time: 12 cycles (~3ns)
- Unified instruction + data
- Line size: 64 bytes
- Implication: L2 miss costs 3x more than L2 hit

**L3 Cache (8-32MB shared):**
- Access time: 40 cycles (~10ns)
- Shared across all cores
- Line size: 64 bytes
- Implication: L3 miss costs 3x more than L3 hit

**Main Memory (8-64GB):**
- Access time: 100-300 cycles (~50-100ns)
- Bandwidth: 25-50 GB/s
- Implication: RAM access costs 25-75x more than L1 access

### Cache Line Effects

**64-byte cache line:**
- CPU fetches 64 bytes at a time
- Accessing one byte loads entire line
- False sharing: Two cores writing different addresses in same line

**Optimization implications:**
1. **Structure padding:** Align frequently-accessed data to 64-byte boundaries
2. **Array-of-structs vs struct-of-arrays:** Sequential access patterns matter
3. **False sharing:** Pad thread-local data to avoid cache line contention

### Example: Cache-Friendly Code

**Bad (cache-unfriendly):**
```rust
struct Triangle {
    vertices: [Vec3; 3],  // 36 bytes
    normal: Vec3,          // 12 bytes
    color: u32,            // 4 bytes
    texture_id: u32,       // 4 bytes
    // 56 bytes total - fits in one cache line
}

// But if we only need positions:
for triangle in triangles {
    process(triangle.vertices);  // Load 56 bytes, use 36
}
```

**Good (cache-friendly with SoA):**
```rust
struct TriangleMesh {
    positions: Vec<[Vec3; 3]>,  // 36 bytes per triangle
    normals: Vec<Vec3>,         // 12 bytes per triangle
    colors: Vec<u32>,           // 4 bytes per triangle
}

// Only load what we need:
for positions in &mesh.positions {
    process(positions);  // Load 36 bytes, use 36
}
```

**Measurement:** Profile with `perf stat -e cache-misses` to validate.

## Memory Bandwidth

### Bandwidth Bottleneck

Modern CPUs:
- Compute: 100+ GFLOPS (float operations per second)
- Memory: 25-50 GB/s bandwidth

**Implication:** Fetching data can cost more than computing on it.

**Example calculation:**
- Processing 1M triangles at 36 bytes each = 36MB
- At 30 GB/s bandwidth: 36MB / 30 GB/s = 1.2ms just to load
- If computation is <1.2ms, we're memory-bound

### Memory Access Patterns

**Sequential access (fast):**
```rust
for i in 0..array.len() {
    process(array[i]);  // Prefetcher loads next cache line
}
```
- CPU prefetcher predicts next access
- Overlaps memory fetch with computation
- Achieves near-peak bandwidth

**Random access (slow):**
```rust
for &index in indices {
    process(array[index]);  // Unpredictable, can't prefetch
}
```
- CPU can't predict next access
- Stalls on every cache miss
- Achieves 10-50x lower bandwidth

**Optimization:** Transform random access to sequential when possible.

### Example: Index Buffer Optimization

**Bad (random access):**
```rust
for &index in index_buffer {
    let vertex = vertices[index];  // Random access
    transform(vertex);
}
```

**Good (batch and sort):**
```rust
// Sort index buffer to improve locality
index_buffer.sort_by_key(|&i| i / 64);  // Group by cache line

for &index in index_buffer {
    let vertex = vertices[index];  // More sequential
    transform(vertex);
}
```

**Measurement:** Profile with `perf stat -e LLC-load-misses` to validate.

## SIMD Constraints

### AVX2 (256-bit SIMD)

**Capabilities:**
- 8x f32 or 4x f64 per operation
- 16x i16 or 32x i8 per operation
- Requires aligned loads (32-byte boundary) for best performance

**Hidden costs:**
1. **Masked stores:** 10-15 cycles each (avoid if possible)
2. **Unaligned loads:** 2-3x slower than aligned
3. **Cross-lane operations:** 3-5 cycles (avoid shuffles)
4. **Setup overhead:** Loading data into SIMD registers

**When SIMD helps:**
- Large workloads (64+ elements)
- Uniform operations (no branching)
- Aligned memory access
- Minimal masking/shuffling

**When SIMD fails:**
- Small workloads (<64 elements): setup overhead dominates
- Scattered memory access: can't load efficiently
- Heavy branching: masks kill performance
- Partial writes: masked stores are expensive

### Example: SIMD Overhead

**Attempt:** SIMD scanline rasterization

**Result:** 4.0x slower than scalar

**Why it failed:**
1. Small workloads: 10-50 pixels per scanline (setup overhead)
2. Masked stores: Only writing visible pixels (10-15 cycles each)
3. Memory bandwidth: 3 memory ops (read, blend, write) vs 2 for scalar

**Lesson:** SIMD requires large uniform workloads to overcome overhead.

### AVX-512 (512-bit SIMD)

**Additional constraints:**
- Frequency throttling: CPU reduces clock speed when using AVX-512
- Can actually be slower than AVX2 due to frequency reduction
- Only beneficial for sustained SIMD workloads

**Implication:** Measure carefully; AVX-512 isn't always faster than AVX2.

## GPU Architecture

### PCIe Transfer Overhead

**PCIe 3.0 x16:**
- Bandwidth: ~12 GB/s upload, ~10 GB/s download
- Latency: ~1-2ms per transfer

**PCIe 4.0 x16:**
- Bandwidth: ~24 GB/s upload, ~20 GB/s download
- Latency: ~1-2ms per transfer

**Implication:** Transferring data to/from GPU has fixed cost.

### Example: GPU Hi-Z Pyramid

**Attempt:** Build Hi-Z pyramid on GPU

**Result:** 1.36x slower at 1080p, 1.58x slower at 4K

**Why it failed:**
1. Upload overhead: 3.17ms to upload zbuffer (more than CPU build time)
2. Download overhead: Additional time to download pyramid
3. PCIe bandwidth: 8.3MB upload + 11MB download
4. CPU baseline: Already fast (2-10ms, cache-optimal)

**Lesson:** GPU only helps if computation time >> transfer time.

### When GPU Helps

**Good GPU use cases:**
- Data already on GPU (no transfer cost)
- Large parallel workloads (1000+ independent operations)
- Computation time >> transfer time (10x+ ratio)

**Example:** Rendering (good for GPU)
- Triangles uploaded once per frame
- Many pixels computed per triangle
- Result displayed directly (no download)

**Bad GPU use cases:**
- Small workloads (transfer overhead dominates)
- Frequent CPU-GPU synchronization
- Need results on CPU immediately

### GPU Compute Pipeline Overhead

**DirectX 12 / Vulkan:**
- Dispatch overhead: 0.5-1ms per compute shader launch
- Synchronization: 0.5-1ms per CPU-GPU fence

**Implication:** Multiple small dispatches are expensive.

### Example: Two-Level GPU Binning

**Attempt:** Coarse binning -> CPU Hi-Z culling -> fine binning

**Result:** 0.31-0.92x performance (9-69% slower)

**Why it failed:**
1. GPU pipeline overhead: 2 dispatches (1-2ms) vs 1 dispatch
2. Memory bandwidth: 4 GPU transfers vs 2
3. Hi-Z culling savings: 10-30% bins culled
4. Overhead cost: 100% (constant)

**Lesson:** Algorithmic improvements can be overwhelmed by GPU pipeline overhead.

## Parallel Execution

### Multi-Core Constraints

**Modern CPUs:** 4-16 cores (consumer), 32-128 cores (server)

**Thread overhead:**
- Spawn: 10-50micros per thread
- Synchronization: 100-1000ns per lock acquisition
- Cache coherency: Shared data slower than thread-local

**When parallelization helps:**
- Large independent workloads
- Minimal synchronization
- Work per thread >> spawn overhead (10ms+ per thread)

**When parallelization fails:**
- Small workloads (spawn overhead dominates)
- Frequent synchronization (lock contention)
- False sharing (cache line contention)

### Example: Rayon Parallel Iteration

**Good parallel workload:**
```rust
// Large independent workload
tiles.par_iter_mut().for_each(|tile| {
    render_tile(tile);  // 1-10ms per tile, no shared state
});
```
- 3-4x speedup on 4 cores
- 7-8x speedup on 8 cores

**Bad parallel workload:**
```rust
// Small workload with synchronization
pixels.par_iter_mut().for_each(|pixel| {
    let color = lookup_shared_cache(pixel);  // Lock on every pixel
    *pixel = color;
});
```
- Slower than sequential due to lock contention

## Memory Allocation

### Allocation Costs

**Heap allocation:**
- Small allocation: 10-20 cycles
- Large allocation: 100-1000+ cycles (depends on allocator)
- Deallocation: 10-20 cycles

**Stack allocation:**
- Nearly free (bump pointer)
- Limited by stack size (~1MB)

**Optimization:** Pool or reuse allocations in hot paths.

### Example: Allocation Avoidance

**Bad (allocates every frame):**
```rust
fn render_frame(&self) {
    let mut buffer = vec![0u32; width * height];  // Allocates
    render_to(&mut buffer);
}
```

**Good (reuse allocation):**
```rust
struct Renderer {
    buffer: Vec<u32>,  // Allocated once
}

fn render_frame(&mut self) {
    self.buffer.clear();  // No allocation
    render_to(&mut self.buffer);
}
```

## Hardware-Specific Optimization Rules

### Rule 1: Optimize for Cache First

- Fit hot data in L1 (32KB) if possible
- Minimize cache line splits
- Use sequential access patterns

**Measurement:** `perf stat -e cache-references,cache-misses`

### Rule 2: Minimize Memory Bandwidth

- Read less data (SoA vs AoS)
- Write less data (avoid redundant stores)
- Compress data if compute is cheaper than bandwidth

**Measurement:** `perf stat -e memory-read,memory-write`

### Rule 3: SIMD for Large Uniform Work Only

- Need 64+ elements per SIMD operation
- Need uniform operations (no branching)
- Need aligned memory access

**Measurement:** Compare scalar vs SIMD with criterion benchmarks

### Rule 4: GPU for Massively Parallel Work Only

- Need 1000+ independent operations
- Need computation time >> transfer time (10x+ ratio)
- Prefer keeping data on GPU

**Measurement:** Profile end-to-end including transfers

### Rule 5: Parallelize Large Independent Work

- Need 10ms+ work per thread
- Need minimal synchronization
- Need thread-local data

**Measurement:** Profile with Rayon, check scaling (4 cores -> 3-3.5x speedup)

## Summary: Hardware Hierarchy

**Fastest to Slowest:**
1. L1 cache: 4 cycles (~1ns)
2. L2 cache: 12 cycles (~3ns)
3. L3 cache: 40 cycles (~10ns)
4. Main memory: 100-300 cycles (~50-100ns)
5. PCIe transfer: 1-2ms (1,000,000x slower than L1)

**Implication:** Optimize for cache locality above all else. Memory access patterns matter more than algorithm complexity in modern systems.

**Abrash's lesson:** Understand the hardware. Your intuition is wrong. Measure everything.

