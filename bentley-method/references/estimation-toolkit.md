# The Estimation Toolkit: Back-of-Envelope Calculations

From *Programming Pearls*, Column 7: "The Back of the Envelope" and Column 23: "The Envelope Is Back."

## Why Estimate?

> "The battle for a fast system can be won or lost in specifying the problem it is to solve."

Back-of-envelope calculations answer critical questions *before* writing code:
- Will this fit in memory?
- Will this finish in time?
- Do we need a database or will a flat file work?
- Is the optimization worth pursuing?

A 30-second estimate can save weeks of wasted implementation.

## Fundamental Conversion Constants

### Time

| Unit | Value | Useful Form |
|------|-------|-------------|
| 1 nanosecond | 10^-9 seconds | L1 cache access |
| 1 microsecond | 10^-6 seconds | Hash table lookup |
| 1 millisecond | 10^-3 seconds | SSD random read |
| Pi seconds | ~1 nanocentury | Year ~ pi x 10^7 seconds |
| 1 minute | 60 seconds | ~6 x 10^1 |
| 1 hour | 3,600 seconds | ~3.6 x 10^3 |
| 1 day | 86,400 seconds | ~10^5 |
| 1 year | ~3.15 x 10^7 seconds | ~pi x 10^7 |

**Duff's Rule:** Pi seconds is approximately a nanocentury (within 0.4%). This means:
- 10^7 seconds ~ 4 months
- 10^8 seconds ~ 3 years
- 10^9 seconds ~ 30 years

### Memory (Powers of 2 ~ Powers of 10)

| Power of 2 | Approximate | Name |
|------------|-------------|------|
| 2^10 = 1,024 | ~10^3 | 1 KB |
| 2^20 = 1,048,576 | ~10^6 | 1 MB |
| 2^30 = 1,073,741,824 | ~10^9 | 1 GB |
| 2^40 | ~10^12 | 1 TB |
| 2^32 = 4,294,967,296 | ~4 x 10^9 | 32-bit address space |
| 2^64 | ~1.8 x 10^19 | 64-bit address space |

### Growth (Rule of 72)

An investment (or data) growing at rate r% doubles in approximately 72/r periods.

| Growth Rate | Doubling Time |
|-------------|---------------|
| 1% per year | 72 years |
| 6% per year | 12 years |
| 10% per year | 7.2 years |
| 72% per year | 1 year |
| 100% (2x) per year | 0.72 years |

For data growth: if your dataset grows 10% per month, it doubles every 7 months. In 2 years, it's 10x larger.

### CPU Performance

| Operation | Approximate Cost | Notes |
|-----------|-----------------|-------|
| L1 cache hit | 1-4 ns | ~1 cycle |
| L2 cache hit | 5-10 ns | ~3-5 cycles |
| L3 cache hit | 15-30 ns | ~10-20 cycles |
| RAM access | 50-100 ns | ~100 cycles |
| Branch mispredict | 15-20 ns | Pipeline flush |
| Integer add | ~0.3 ns | Pipelined |
| Float multiply | ~1 ns | FPU |
| Division | ~5 ns | Slow! |
| System call | ~1 micros | Kernel transition |
| SSD random read | ~100 micros | 4KB page |
| HDD random read | ~10 ms | Seek time |
| Network roundtrip (LAN) | ~0.5 ms | Same datacenter |
| Network roundtrip (WAN) | ~50-150 ms | Cross-continent |

### Throughput

| Resource | Throughput | Notes |
|----------|-----------|-------|
| CPU (simple ops) | 10^9 ops/sec | Single core, modern |
| Memory bandwidth | 10-50 GB/s | DDR4/DDR5 |
| SSD sequential read | 500 MB-7 GB/s | SATA vs NVMe |
| HDD sequential read | ~100 MB/s | Spinning disk |
| Gigabit Ethernet | ~100 MB/s | Practical |
| PCIe 4.0 x16 | ~25 GB/s | GPU data transfer |

## The Estimation Process

### Step 1: Identify the Key Quantity

What number determines success or failure? Examples:
- "How much memory does the index need?" -> number of entries x bytes per entry
- "How long does the batch job take?" -> number of records x time per record
- "Can we do this in real-time?" -> operations per frame x time per operation

### Step 2: Express in Powers of 10

Round aggressively. The goal is order of magnitude, not precision:
- 734,891 users -> ~10^6 users
- 48 bytes per record -> ~50 bytes -> ~10^1.7 -> just use 50
- 3,276 requests/second -> ~3 x 10^3

### Step 3: Compute

Multiply the rounded numbers. The errors in rounding tend to cancel:

```
Memory needed = 10^6 users x 50 bytes = 5 x 10^7 bytes = 50 MB
```

### Step 4: Apply Safety Factors

| Confidence Level | Safety Factor |
|-----------------|---------------|
| Well-understood, measured before | 2x |
| Estimated from similar system | 3x |
| First-time, novel system | 4-10x |

```
Memory budget = 50 MB x 2 = 100 MB (well-understood)
Memory budget = 50 MB x 4 = 200 MB (novel system)
```

### Step 5: Compare to Budget

Is the estimate within the budget?
- Way under budget -> simple approach is fine, don't optimize
- Near budget -> it'll work but plan for growth
- Over budget -> need a different approach

## Worked Examples

### Example 1: Can We Store All User Sessions in RAM?

**Question:** A web app has 10 million daily active users. Can we keep all active sessions in RAM?

```
Users:          10^7
Session size:   ~1 KB (user ID, preferences, auth token, timestamps)
Total:          10^7 x 10^3 = 10^10 bytes = 10 GB

Typical server RAM: 64-256 GB
Verdict: YES, easily fits. No need for Redis, in-process HashMap suffices.
Safety factor 2x: 20 GB - still fine.
```

### Example 2: Will the Batch Job Finish Overnight?

**Question:** Process 50 million records, each requiring a database lookup and computation.

```
Records:        5 x 10^7
DB lookup:      ~1 ms each (indexed query)
Computation:    ~0.1 ms each
Total per record: ~1.1 ms ~ 10^-3 seconds

Total time:     5 x 10^7 x 10^-3 = 5 x 10^4 seconds
               = 50,000 seconds ~ 14 hours

Overnight = ~8 hours
Verdict: NO, won't finish. Need to batch DB queries or parallelize.

With 4 parallel workers: 14/4 ~ 3.5 hours -> fits overnight.
With batch queries (100 per query): lookup drops to 0.01ms -> 0.11ms per record
  -> 5 x 10^7 x 1.1 x 10^-4 = 5,500 seconds ~ 1.5 hours -> fits easily.
```

### Example 3: Framebuffer Memory for a Renderer

**Question:** How much memory does a 4K framebuffer with z-buffer need?

```
Resolution:     3840 x 2160 = ~8.3 x 10^6 pixels
Color buffer:   4 bytes/pixel (RGBA u32)   = 8.3 x 10^6 x 4 = 33.2 MB
Z-buffer:       4 bytes/pixel (f32)        = 8.3 x 10^6 x 4 = 33.2 MB
Total:          ~66.4 MB

L3 cache:       ~8-32 MB (typical desktop)
Verdict: Does NOT fit in cache. This is why tiled rendering matters  - 
         32x32 tiles = 8 KB working set = fits in L1 cache.
```

### Example 4: Is Linear Search Acceptable?

**Question:** Search a list of N items on every frame at 60 FPS.

```
Frame budget:   16.7 ms (1/60 second)
Linear search:  N comparisons x ~1 ns per comparison

N = 100:      100 ns          -> 0.0006% of frame -> fine
N = 10,000:   10 micros           -> 0.06% of frame   -> fine
N = 1,000,000: 1 ms           -> 6% of frame      -> marginal
N = 100,000,000: 100 ms       -> 600% of frame     -> impossible

Verdict: Linear search is fine up to ~100K items per frame.
         Beyond that, need O(log n) or O(1) structure.
```

## Common Estimation Mistakes

### Mistake 1: Confusing Latency and Throughput

100 requests at 10ms each:
- **Sequential:** 100 x 10ms = 1 second
- **Parallel (10 workers):** 10 x 10ms = 100ms

Always specify: sequential or parallel?

### Mistake 2: Forgetting Overhead

"Each record is 100 bytes" -> but with HashMap overhead, alignment, allocator metadata:
- Actual per-entry cost: 100 bytes data + 40-80 bytes overhead = 150-180 bytes
- For 10M records: 100 MB estimated -> 150-180 MB actual

Use 1.5-2x multiplier for data structure overhead.

### Mistake 3: Assuming Linear Scaling

"Adding a second server doubles throughput" -> rarely true.
- Network overhead, synchronization, Amdahl's law
- Typical: 1.7x throughput from 2 servers, not 2x

### Mistake 4: Ignoring the Constant Factor

O(n log n) vs O(n): for n = 1000, log n = 10. A 10x difference.
But if the O(n) algorithm has a constant factor of 100 (complex per-element work),
the O(n log n) algorithm with constant factor 1 is still 10x faster.

Big-O is for scaling behavior. Measure the constants.

## Quick Reference Card

```
Seconds in a year:     ~3 x 10^7 (pi x 10^7)
Bytes in a GB:         ~10^9
Operations per second: ~10^9 (single core)
Doubling time:         72 / growth_percent
Memory overhead:       1.5-2x raw data size
Safety factor:         2-4x the estimate
```

> "A back-of-the-envelope calculation isn't meant to be exact. It's meant to be useful."


