---
name: bentley-method
description: Use when estimating feasibility, doing back-of-envelope calculations, choosing algorithms or data structures, reasoning about loop invariants, or verifying program correctness.
---

# The Bentley Method: Problem-Solving Through Estimation and Algorithm Design

This skill implements Jon Bentley's engineering methodology from *Programming Pearls* (1986, 2nd ed. 2000), *More Programming Pearls* (1988), and *Writing Efficient Programs* (1982). Bentley's approach treats programming as a craft where the right problem definition, the right algorithm, and back-of-envelope estimation prevent more bugs and wasted effort than any amount of clever coding.

## Core Philosophy

> "The battle for a fast system can be won or lost in specifying the problem it is to solve."

Before writing a single line of code, ask: Am I solving the right problem? What are the actual constraints? What order of magnitude is the answer? Bentley's methodology is about *thinking before coding* - estimation before implementation, problem definition before algorithm design.

## The Bentley Problem-Solving Protocol

### Phase 1: Define the Right Problem

The first and most important step. Most performance problems and architectural mistakes trace back to solving the wrong problem.

1. **State the problem precisely** - what are the inputs, outputs, and constraints?
2. **Question every assumption** - "must it be sorted?" "are there duplicates?" "what's the actual range?"
3. **Identify the real constraints** - memory, time, input size, concurrency
4. **Look for hidden structure** - bounded ranges, sorted input, sparse data, uniqueness

> Column 1 of Programming Pearls: A programmer needed to sort a file of phone numbers. By asking "what are the actual constraints?" Bentley discovered the numbers were 7-digit integers with no duplicates - transforming a generic sort problem into a bit vector problem, reducing memory from megabytes to ~1.2MB and time from minutes to seconds.

**The Cracking the Oyster principle:** The right problem is usually simpler, smaller, and more constrained than what you first imagine.

### Phase 2: Estimate Before Building

Back-of-envelope calculations prevent building things that can't work and reveal when simple approaches suffice.

#### The Estimation Toolkit

| Rule of Thumb | Formula | Use Case |
|---------------|---------|----------|
| Pi seconds = nanocentury | 1 year ~ 3.15 x 10^7 seconds | Time scale conversions |
| Rule of 72 | Doubles in 72/rate years | Growth/doubling estimates |
| Powers of 2 | 2^10 ~ 10^3, 2^20 ~ 10^6, 2^30 ~ 10^9 | Memory and size estimation |
| Memory bandwidth | L1: 4 cycles, RAM: 100+ cycles | Data structure feasibility |
| Disk vs RAM | Disk ~100x slower than RAM | Storage tier decisions |

#### The Estimation Protocol

1. **Identify the key quantity** - what number determines feasibility?
2. **Express in powers of 10** - round aggressively to one significant digit
3. **Compute the estimate** - multiply the rough numbers
4. **Apply safety factors** - 2x for well-understood systems, 4x for novel ones
5. **Compare to constraints** - is the answer within the budget?

> "The purpose of computing is insight, not numbers." - Richard Hamming (quoted by Bentley)

See `references/estimation-toolkit.md` for the complete estimation methodology with worked examples.

### Phase 3: Choose the Right Algorithm

After defining the problem and estimating feasibility, select the algorithm.

#### The Algorithm Design Ladder

Bentley teaches a progression of techniques, each more powerful:

1. **Save state to avoid recomputation** - memoization, caching
2. **Preprocess into a better structure** - sort to enable binary search, build a hash table
3. **Divide and conquer** - split problem in half, solve recursively, combine
4. **Scanning** - single-pass algorithms that maintain a running answer
5. **Transform to a known problem** - reduce to sorting, graph search, or string matching
6. **Lower bound reasoning** - is this algorithm as fast as theoretically possible?

#### The Maximum Subarray Example

Bentley's signature demonstration (Column 8): finding the contiguous subarray with maximum sum.

| Algorithm | Approach | Time | Insight |
|-----------|----------|------|---------|
| Brute force | Try all pairs | O(n^3) | Obvious but slow |
| Cached sums | Prefix sums | O(n^2) | Save state |
| Divide & conquer | Split, recurse | O(n log n) | Divide and conquer |
| Kadane's | Single scan | O(n) | Scanning algorithm |

From O(n^3) to O(n) - a 1,000,000x speedup on an array of 1000 elements - by choosing the right algorithm, not by micro-optimizing the wrong one.

### Phase 4: Write It Correctly

> "It is far, far easier to make a correct program efficient than to make an efficient program correct."

Bentley's correctness methodology:

1. **State the loop invariant** - what is true before and after every iteration?
2. **Prove initialization** - the invariant holds before the loop starts
3. **Prove maintenance** - if true at iteration start, still true at iteration end
4. **Prove termination** - the loop terminates and the postcondition follows

This is not academic formalism - Bentley famously showed that only ~10% of professional programmers can write a correct binary search, even when given the algorithm description. The invariant approach makes correctness systematic.

Use this invariant pattern when correctness matters before performance tuning.

### Phase 5: Tune Only What Matters

From *Writing Efficient Programs*: a systematic catalog of optimization rules applied only after the right algorithm is chosen and verified.

**The hierarchy:**
1. **Problem definition** - are we solving the right problem? (10-1000x)
2. **Algorithm and data structure** - is this the right approach? (10-100x)
3. **System-level** - caching, I/O reduction, parallelism (2-10x)
4. **Code tuning** - micro-optimizations within the hot path (1.1-2x)

> "Most fast programs are simple. Therefore, keep code simple to make it faster."

Use code tuning only after problem definition, algorithm choice, and correctness are settled.

## Decision Frameworks

### "Is This Feasible?"

Before starting a project or feature, estimate:

```
1. How many items?                    -> N = ___
2. How big is each item?              -> S = ___ bytes
3. Total data size?                   -> N x S = ___
4. Does it fit in RAM?                -> Total vs available RAM
5. How many operations per item?      -> O = ___
6. Total operations?                  -> N x O = ___
7. Operations per second?             -> CPU clock / cycles per op
8. Total time?                        -> (N x O) / ops_per_sec
9. Is the time acceptable?            -> Total vs budget
```

### "Which Algorithm?"

1. What is the input size? (N < 100: brute force is fine)
2. What is the time budget? (real-time, interactive, batch?)
3. Is the data sorted/structured? (enables binary search, etc.)
4. Is there a known lower bound? (comparison sort: O(n log n))
5. Can preprocessing amortize cost? (build once, query many)

### "Which Data Structure?"

| Need | Structure | Access | Insert | Search | Memory |
|------|-----------|--------|--------|--------|--------|
| Ordered iteration | Sorted array | O(1) | O(n) | O(log n) | Compact |
| Fast lookup | HashMap | O(1) avg | O(1) avg | O(1) avg | Overhead |
| Range queries | BTreeMap | O(log n) | O(log n) | O(log n) | Moderate |
| Set membership | BitVec | O(1) | O(1) | O(1) | Very compact |
| Priority queue | BinaryHeap | O(1) top | O(log n) | O(n) | Compact |
| Unique items | HashSet | - | O(1) avg | O(1) avg | Overhead |

## Bumper-Sticker Computer Science

Bentley's condensed principles - short enough for a bumper sticker, deep enough for a career:

- **"When in doubt, use brute force."** - Simple solutions that work beat clever ones that don't
- **"The sooner you start to code, the longer the program will take."** - Think first
- **"If you can't write it down in English, you can't code it."** - Clarity precedes code
- **"Get your data structures correct first, and the rest of the program will write itself."**
- **"If you have too many special cases, you are doing it wrong."** - Find the general pattern
- **"Don't get suckered in by the comments - they can be terribly misleading. Debug only code."**
- **"In non-I/O-bound programs, less than four percent of a program generally accounts for more than half of its running time."**

## Integration with Abrash, Carmack, and Kernighan Methods

| Phase | Bentley | Kernighan | Carmack | Abrash |
|-------|---------|-----------|---------|--------|
| Problem definition | Define the RIGHT problem | --- | --- | --- |
| Feasibility | Back-of-envelope estimate | --- | --- | --- |
| Algorithm choice | Design ladder (brute->scan) | --- | Start with simplest | --- |
| Writing code | Loop invariants, correctness | Write clearly, test boundaries | Minimize state | --- |
| Debugging | --- | Reproduce -> Divide -> Explain | --- | --- |
| Code quality | --- | Clarity principles | Simplify, remove | --- |
| Performance | Optimization rules catalog | --- | --- | Measure first |
| Documentation | --- | --- | --- | ADR for findings |

**Combined workflow:**
1. **Define** (Bentley) - is this the right problem? Is it feasible?
2. **Design** (Bentley) - choose algorithm and data structure
3. **Write** (Kernighan) - clearly, with tests at boundaries
4. **Simplify** (Carmack) - remove unnecessary complexity
5. **Verify** (Bentley + Kernighan) - invariants + boundary tests
6. **Measure** (Abrash) - profile, then optimize the hot path
7. **Debug** (Kernighan) - reproduce, divide, explain, fix

## Additional Resources

### Reference Files

- **`references/estimation-toolkit.md`** - Complete estimation methodology with worked examples and conversion tables


