#!/usr/bin/env bash
# create_optimization_adr.sh - Generate ADR template for optimization documentation
# Usage: ./create_optimization_adr.sh [success|failure] [title]

set -euo pipefail

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Determine ADR directory
ADR_DIR="${ADR_DIR:-docs/adr}"

# Find next ADR number
find_next_adr_number() {
    if [[ ! -d "$ADR_DIR" ]]; then
        echo "1"
        return
    fi

    local max_num=0
    for file in "$ADR_DIR"/???-*.md; do
        if [[ -f "$file" ]]; then
            local num=$(basename "$file" | cut -d'-' -f1 | sed 's/^0*//')
            if [[ "$num" -gt "$max_num" ]]; then
                max_num="$num"
            fi
        fi
    done

    echo $((max_num + 1))
}

# Format ADR number with leading zeros
format_adr_number() {
    printf "%03d" "$1"
}

# Get current date
get_date() {
    date +%Y-%m-%d
}

# Create success ADR
create_success_adr() {
    local title="$1"
    local adr_num=$(find_next_adr_number)
    local adr_num_formatted=$(format_adr_number "$adr_num")
    local slug=$(echo "$title" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')
    local filename="$ADR_DIR/$adr_num_formatted-$slug.md"
    local date=$(get_date)

    mkdir -p "$ADR_DIR"

    cat > "$filename" << 'EOF'
# ADR ${ADR_NUM}: ${TITLE}

## Status
Accepted

## Context

### Problem Statement
<!-- What was slow? How slow? What's the target? -->

Function X takes 45ms. Target is 16.6ms (60 FPS). Need 2.7x speedup.

### Impact
<!-- Why does this matter? User experience? Business requirement? -->

Poor performance impacts user experience. 60 FPS required for smooth interaction.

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

### Hardware Analysis
<!-- perf stat or similar -->

```bash
$ perf stat -e cache-misses,LLC-load-misses \
    ./target/release/my_binary

   246,913,578      cache-misses              #   20.00% of all cache refs
```

**Analysis:** High cache miss rate indicates poor memory locality.

### Test Environment

- **CPU:** [Your CPU model]
- **RAM:** [RAM configuration]
- **Compiler:** rustc [version]
- **Test workload:** [Describe test case]

## Hypothesis

### Root Cause

[What's making it slow?]

### Proposed Solution

[What optimization technique will you try?]

### Expected Improvement

**Target:** 2-3x speedup

**Reasoning:** [Why do you expect this improvement?]

## Implementation

### Changes Made

[What code did you change?]

### Code Complexity

- Lines added: [X]
- Complexity: [Low/Medium/High]

## Results

### Performance Measurements

```bash
$ cargo bench --bench my_bench --baseline before

function_name           time:   [16.234 ms 16.412 ms 16.589 ms]
                        change: [-63.9% -63.5% -63.1%] (p = 0.00 < 0.05)
                        Performance has improved.
```

**Result:** 16.4ms per operation (2.76x speedup)

### Verification

```bash
$ cargo test --release
# All tests pass
```

### Hardware Validation

```bash
$ perf stat -e cache-misses,LLC-load-misses \
    ./target/release/my_binary

   123,456,789      cache-misses              #   10.00% of all cache refs (-50%)
```

### Comparison Table

| Metric | Before | After | Change |
|--------|--------|-------|--------|
| Time per operation | 45.2ms | 16.4ms | -63.7% (2.76x faster) |
| Cache miss rate | 20% | 10% | -50% |

## Decision

**Accepted:** Implement [optimization technique]

### Rationale

- Exceeds target (16.4ms < 16.6ms)
- Validated hypothesis
- Trade-off acceptable

### Consequences

**Positive:**
- 2.76x performance improvement
- Improved cache efficiency

**Negative:**
- Increased code complexity

## Alternatives Considered

### Alternative 1: [Technique]
**Reason not chosen:** [Why?]

## Future Work

[Potential next optimizations, and when to pursue them]

## Lessons Learned

### What Worked
1. Profiling identified real bottleneck
2. Hardware counters validated hypothesis
3. One change at a time

### Abrash Principles Applied
- [ok] Measured baseline before optimizing
- [ok] Profiled to identify hot path
- [ok] Understood hardware constraints
- [ok] Validated with statistical benchmarks
- [ok] Verified correctness with tests
- [ok] Documented entire process

## References

- Profiling flamegraph: `docs/profiling/before-optimization.svg`
- Benchmark results: `target/criterion/function_name/`

---

**Date:** ${DATE}
**Author:** [Your Name]
**Reviewers:** [Reviewer Names]
EOF

    # Replace template variables
    sed -i "s/\${ADR_NUM}/$adr_num_formatted/g" "$filename"
    sed -i "s/\${TITLE}/$title/g" "$filename"
    sed -i "s/\${DATE}/$date/g" "$filename"

    echo -e "${GREEN}[SUCCESS]${NC} Created ADR: $filename"
    echo -e "${YELLOW}[INFO]${NC} Edit this file to document your optimization"
}

# Create failure ADR
create_failure_adr() {
    local title="$1"
    local adr_num=$(find_next_adr_number)
    local adr_num_formatted=$(format_adr_number "$adr_num")
    local slug=$(echo "$title" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')
    local filename="$ADR_DIR/$adr_num_formatted-$slug.md"
    local date=$(get_date)

    mkdir -p "$ADR_DIR"

    cat > "$filename" << 'EOF'
# ADR ${ADR_NUM}: ${TITLE}

**Status:** Rejected (Document failures to prevent repeating mistakes)

## Context

### Problem Statement

[What were you trying to optimize?]

### Target

Target: [X]x speedup

Rationale: [Why did you think this would work?]

## Baseline Measurements

### Performance Metrics

```bash
$ cargo bench --bench my_bench --save-baseline before

function_name           time:   [XX.XXX ms XX.XXX ms XX.XXX ms]
```

**Baseline:** XX.Xms

### Profiling Data

[Flamegraph or perf data]

### Test Environment

- **CPU:** [Your CPU]
- **GPU:** [Your GPU, if relevant]
- **Test:** [Test description]

## Hypothesis

### Root Cause

[Why did you think this was slow?]

### Proposed Solution

[What optimization did you try?]

### Expected Improvement

**Expected:** [X]x speedup

**Reasoning:** [Why did you expect this?]

## Implementation

### Changes Made

[What code did you write?]

**Complexity:** +XXX LOC

## Results

### Performance Measurements

```bash
$ cargo bench --bench my_bench --baseline before

function_name           time:   [XX.XXX ms XX.XXX ms XX.XXX ms]
                        change: [+XX.X% +XX.X% +XX.X%] (p = 0.00 < 0.05)
                        Performance has regressed.
```

**Result:** XX.Xms (X.XXx SLOWER than baseline)

### Breakdown Analysis

```
Step 1:  XXms
Step 2:  XXms
Total:   XXms

Baseline: XXms
```

**Root cause:** [What made it slower?]

## Why It Failed

### Root Cause Analysis

**Hypothesis was wrong:** [What was the actual bottleneck?]

**Overhead not accounted for:** [What overhead did you miss?]

### Threshold Analysis

**Break-even point:** [When would this have been faster?]

**Reality:** [Why didn't we hit break-even?]

## Measurements Comparison

| Metric | Baseline | Attempt | Change |
|--------|----------|---------|--------|
| Total time | XXms | XXms | +XX% (SLOWER) |
| Overhead | 0ms | XXms | +infinity (bottleneck) |
| Code complexity | Low | High | +XXX LOC |

## Decision

**Rejected:** Do not use [technique] for [this workload]

### Rationale

- X.XXx slower than baseline
- Overhead exceeds savings
- Adds complexity with no benefit

### Root Lesson

**"[Key insight]"**

[When this technique works]

[Why it didn't work here]

## Alternatives Considered

### Alternative 1: [Technique]
**Analysis:** [Why didn't you try this?]

## What We Learned

### Class of Approaches Ruled Out

[What class of optimizations does this rule out?]

### Future Guidance

**Before trying [technique] again:**
1. [Check X]
2. [Estimate Y]
3. [If Z, then don't bother]

**This applies to:** [List of similar situations]

### Documented to Prevent Repetition

**Future engineer:** If you're considering [technique] for [problem], read this ADR first.

**Summary:** Tried [technique], failed due to [reason]. [Alternative] is faster. Don't repeat.

## Validation of Abrash Principles

### What Worked
- [ok] Measured baseline
- [ok] Measured attempt
- [ok] Documented failure

### What Could Improve
- [warning] Should have [estimated/profiled/checked] BEFORE implementing

### Abrash Quote Applied

> "Assume nothing. Profile everything."

We [assumed/guessed/predicted]. Should have measured first.

## Consequences

### Code Preserved

**Decision:** [Keep as reference / Delete entirely]

**Location:** [If kept, where?]

**Reason:** [Why preserve or delete?]

### Updated Roadmap

**Original:** [technique] (priority: high, expected: Xx speedup)

**Updated:** [technique] (priority: cancelled, measured: Xx regression)

## References

- Benchmark results: `target/criterion/function_name/`
- Profiling: `docs/profiling/failed-attempt.txt`

---

**Date:** ${DATE}
**Author:** [Your Name]
**Status:** Rejected (documented failure)

**Key Takeaway:** "[One sentence summary of what you learned]"
EOF

    # Replace template variables
    sed -i "s/\${ADR_NUM}/$adr_num_formatted/g" "$filename"
    sed -i "s/\${TITLE}/$title/g" "$filename"
    sed -i "s/\${DATE}/$date/g" "$filename"

    echo -e "${GREEN}[SUCCESS]${NC} Created failure ADR: $filename"
    echo -e "${YELLOW}[INFO]${NC} Edit this file to document what you learned"
    echo -e "${YELLOW}[INFO]${NC} Failure documentation prevents repeating mistakes!"
}

# Main entry point
main() {
    if [[ $# -lt 2 ]]; then
        echo "Usage: $0 [success|failure] [title]"
        echo ""
        echo "Examples:"
        echo "  $0 success \"Tiled Rendering Optimization\""
        echo "  $0 failure \"GPU Hi-Z Pyramid Attempt\""
        echo ""
        echo "Environment variables:"
        echo "  ADR_DIR - Directory for ADRs (default: docs/adr)"
        exit 1
    fi

    local type=$1
    shift
    local title="$*"

    case $type in
        success|accepted)
            create_success_adr "$title"
            ;;
        failure|rejected|failed)
            create_failure_adr "$title"
            ;;
        *)
            echo "Error: Type must be 'success' or 'failure'"
            exit 1
            ;;
    esac
}

main "$@"


