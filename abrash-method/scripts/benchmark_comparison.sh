#!/usr/bin/env bash
# benchmark_comparison.sh - Compare benchmark results before/after optimization
# Usage: ./benchmark_comparison.sh [baseline_name] [current_name]

set -euo pipefail

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Criterion results directory
CRITERION_DIR="target/criterion"

# Check if criterion directory exists
check_criterion() {
    if [[ ! -d "$CRITERION_DIR" ]]; then
        echo -e "${RED}[ERROR]${NC} Criterion directory not found: $CRITERION_DIR"
        echo "Have you run benchmarks? Try: cargo bench"
        exit 1
    fi
}

# Parse criterion results
parse_criterion_results() {
    local bench_name=$1
    local bench_dir="$CRITERION_DIR/$bench_name"

    if [[ ! -d "$bench_dir" ]]; then
        echo -e "${RED}[ERROR]${NC} Benchmark not found: $bench_name"
        return 1
    fi

    # Find latest estimates.json
    local estimates="$bench_dir/base/estimates.json"
    if [[ ! -f "$estimates" ]]; then
        # Try new benchmark
        estimates="$bench_dir/new/estimates.json"
    fi

    if [[ ! -f "$estimates" ]]; then
        echo -e "${YELLOW}[WARN]${NC} No estimates found for: $bench_name"
        return 1
    fi

    # Extract mean estimate (in nanoseconds)
    local mean=$(grep -o '"mean":{"point_estimate":[0-9.]*' "$estimates" | head -1 | cut -d':' -f3)

    # Convert to human-readable format
    format_time "$mean"
}

# Format nanoseconds to human-readable
format_time() {
    local ns=$1

    if (( $(echo "$ns < 1000" | bc -l) )); then
        printf "%.2f ns" "$ns"
    elif (( $(echo "$ns < 1000000" | bc -l) )); then
        local us=$(echo "$ns / 1000" | bc -l)
        printf "%.2f micros" "$us"
    elif (( $(echo "$ns < 1000000000" | bc -l) )); then
        local ms=$(echo "$ns / 1000000" | bc -l)
        printf "%.2f ms" "$ms"
    else
        local s=$(echo "$ns / 1000000000" | bc -l)
        printf "%.2f s" "$s"
    fi
}

# Calculate percentage change
calc_change() {
    local before=$1
    local after=$2

    local change=$(echo "scale=2; (($after - $before) / $before) * 100" | bc -l)
    echo "$change"
}

# Format change with color
format_change() {
    local change=$1

    if (( $(echo "$change < -5" | bc -l) )); then
        # Significant improvement (>5% faster)
        echo -e "${GREEN}${change}% (faster)${NC}"
    elif (( $(echo "$change < 5" | bc -l) && $(echo "$change > -5" | bc -l) )); then
        # Negligible change (<5%)
        echo -e "${YELLOW}${change}% (same)${NC}"
    else
        # Regression (>5% slower)
        echo -e "${RED}+${change}% (slower)${NC}"
    fi
}

# Compare two baselines
compare_baselines() {
    local baseline=$1
    local current=$2

    echo ""
    echo "Benchmark Comparison: $baseline vs $current"
    echo "=========================================="
    echo ""

    # Find all benchmarks
    local benchmarks=()
    for bench_dir in "$CRITERION_DIR"/*; do
        if [[ -d "$bench_dir" && -f "$bench_dir/base/estimates.json" ]]; then
            benchmarks+=($(basename "$bench_dir"))
        fi
    done

    if [[ ${#benchmarks[@]} -eq 0 ]]; then
        echo -e "${YELLOW}[WARN]${NC} No benchmarks found"
        return
    fi

    # Table header
    printf "%-40s %-15s %-15s %-20s\n" "Benchmark" "Before" "After" "Change"
    printf "%-40s %-15s %-15s %-20s\n" "---------" "------" "-----" "------"

    # Compare each benchmark
    for bench in "${benchmarks[@]}"; do
        # Get baseline results
        local baseline_file="$CRITERION_DIR/$bench/$baseline/estimates.json"
        local current_file="$CRITERION_DIR/$bench/$current/estimates.json"

        if [[ ! -f "$baseline_file" ]]; then
            baseline_file="$CRITERION_DIR/$bench/base/estimates.json"
        fi

        if [[ ! -f "$current_file" ]]; then
            current_file="$CRITERION_DIR/$bench/new/estimates.json"
        fi

        if [[ ! -f "$baseline_file" || ! -f "$current_file" ]]; then
            printf "%-40s %-15s %-15s %-20s\n" "$bench" "N/A" "N/A" "N/A"
            continue
        fi

        # Extract mean times
        local before=$(grep -o '"mean":{"point_estimate":[0-9.]*' "$baseline_file" | head -1 | cut -d':' -f3)
        local after=$(grep -o '"mean":{"point_estimate":[0-9.]*' "$current_file" | head -1 | cut -d':' -f3)

        # Format times
        local before_fmt=$(format_time "$before")
        local after_fmt=$(format_time "$after")

        # Calculate change
        local change=$(calc_change "$before" "$after")
        local change_fmt=$(format_change "$change")

        # Print row
        printf "%-40s %-15s %-15s %-20s\n" "$bench" "$before_fmt" "$after_fmt" "$change_fmt"
    done

    echo ""
}

# Compare with automatic baseline detection
compare_auto() {
    check_criterion

    # Find all baselines
    local baselines=()
    for bench_dir in "$CRITERION_DIR"/*; do
        if [[ -d "$bench_dir" ]]; then
            for baseline_dir in "$bench_dir"/*; do
                if [[ -d "$baseline_dir" && -f "$baseline_dir/estimates.json" ]]; then
                    local baseline_name=$(basename "$baseline_dir")
                    if [[ ! " ${baselines[@]} " =~ " ${baseline_name} " ]]; then
                        baselines+=("$baseline_name")
                    fi
                fi
            done
        fi
    done

    if [[ ${#baselines[@]} -lt 2 ]]; then
        echo -e "${YELLOW}[WARN]${NC} Need at least 2 baselines to compare"
        echo "Create a baseline with: cargo bench -- --save-baseline before"
        echo "Then run optimized version: cargo bench"
        return
    fi

    # Default: compare most recent two baselines
    local baseline="base"
    local current="new"

    # If specific baselines exist, use them
    if [[ " ${baselines[@]} " =~ " before " ]]; then
        baseline="before"
    fi

    compare_baselines "$baseline" "$current"
}

# Show summary statistics
show_summary() {
    local baseline=$1
    local current=$2

    echo ""
    echo "Summary Statistics"
    echo "=================="
    echo ""

    local total_before=0
    local total_after=0
    local count=0

    # Calculate totals
    for bench_dir in "$CRITERION_DIR"/*; do
        if [[ ! -d "$bench_dir" ]]; then
            continue
        fi

        local baseline_file="$bench_dir/$baseline/estimates.json"
        local current_file="$bench_dir/$current/estimates.json"

        if [[ ! -f "$baseline_file" ]]; then
            baseline_file="$bench_dir/base/estimates.json"
        fi

        if [[ ! -f "$current_file" ]]; then
            current_file="$bench_dir/new/estimates.json"
        fi

        if [[ ! -f "$baseline_file" || ! -f "$current_file" ]]; then
            continue
        fi

        local before=$(grep -o '"mean":{"point_estimate":[0-9.]*' "$baseline_file" | head -1 | cut -d':' -f3)
        local after=$(grep -o '"mean":{"point_estimate":[0-9.]*' "$current_file" | head -1 | cut -d':' -f3)

        total_before=$(echo "$total_before + $before" | bc -l)
        total_after=$(echo "$total_after + $after" | bc -l)
        ((count++)) || true
    done

    if [[ $count -eq 0 ]]; then
        echo "No benchmarks to summarize"
        return
    fi

    # Calculate average improvement
    local avg_change=$(calc_change "$total_before" "$total_after")

    echo "Total benchmarks: $count"
    echo "Total time before: $(format_time "$total_before")"
    echo "Total time after: $(format_time "$total_after")"
    echo "Average change: $(format_change "$avg_change")"
    echo ""
}

# Main entry point
main() {
    if [[ $# -eq 0 ]]; then
        # Auto mode
        compare_auto
    elif [[ $# -eq 2 ]]; then
        # Specific baselines
        check_criterion
        compare_baselines "$1" "$2"
        show_summary "$1" "$2"
    else
        echo "Usage: $0 [baseline_name] [current_name]"
        echo ""
        echo "Examples:"
        echo "  $0                    # Auto-detect baselines"
        echo "  $0 before after       # Compare specific baselines"
        echo ""
        echo "Workflow:"
        echo "  1. cargo bench -- --save-baseline before"
        echo "  2. # Make optimization changes"
        echo "  3. cargo bench -- --save-baseline after"
        echo "  4. $0 before after"
        exit 1
    fi
}

main "$@"

