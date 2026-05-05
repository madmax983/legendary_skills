#!/usr/bin/env bash
# profile_rust.sh - Quick setup for Rust profiling following Abrash Method
# Usage: ./profile_rust.sh [bench|bin|test] [name]

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running on Linux (for perf support)
IS_LINUX=false
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    IS_LINUX=true
fi

# Function to print colored output
print_step() {
    echo -e "${GREEN}[STEP]${NC} $1"
}

print_info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check for required tools
check_dependencies() {
    print_step "Checking dependencies..."

    # Check for cargo
    if ! command -v cargo &> /dev/null; then
        print_error "cargo not found. Install Rust from https://rustup.rs"
        exit 1
    fi

    # Check for flamegraph
    if ! command -v flamegraph &> /dev/null; then
        print_info "flamegraph not found. Installing..."
        cargo install flamegraph
    fi

    # Check for criterion (in Cargo.toml)
    if ! grep -q "criterion" Cargo.toml 2>/dev/null; then
        print_info "criterion not found in Cargo.toml"
        print_info "Add to [dev-dependencies]:"
        echo "criterion = { version = \"0.5\", features = [\"html_reports\"] }"
    fi

    # Linux-specific: Check for perf
    if [[ "$IS_LINUX" == true ]]; then
        if ! command -v perf &> /dev/null; then
            print_error "perf not found. Install with: sudo apt install linux-tools-generic"
        fi

        # Check perf_event_paranoid
        if [[ $(cat /proc/sys/kernel/perf_event_paranoid 2>/dev/null || echo "1") -gt 0 ]]; then
            print_info "Relaxing perf_event_paranoid for profiling..."
            echo -1 | sudo tee /proc/sys/kernel/perf_event_paranoid > /dev/null
        fi
    fi

    print_step "Dependencies OK"
}

# Profile with flamegraph
profile_flamegraph() {
    local target_type=$1
    local target_name=$2

    print_step "Profiling with flamegraph..."

    case $target_type in
        bench)
            print_info "Profiling benchmark: $target_name"
            cargo flamegraph --bench "$target_name" -- --bench
            ;;
        bin)
            print_info "Profiling binary: $target_name"
            cargo flamegraph --bin "$target_name"
            ;;
        test)
            print_info "Profiling test: $target_name"
            cargo flamegraph --test "$target_name"
            ;;
        *)
            print_error "Unknown target type: $target_type"
            exit 1
            ;;
    esac

    if [[ -f "flamegraph.svg" ]]; then
        print_step "Flamegraph generated: flamegraph.svg"
        print_info "Open in browser to view profile"
    else
        print_error "Flamegraph generation failed"
        exit 1
    fi
}

# Profile with perf (Linux only)
profile_perf() {
    local target_type=$1
    local target_name=$2

    if [[ "$IS_LINUX" != true ]]; then
        print_info "perf profiling only available on Linux"
        print_info "Use Windows Performance Analyzer on Windows"
        return
    fi

    print_step "Profiling with perf..."

    # Build release binary
    cargo build --release

    # Determine binary path
    local binary_path
    case $target_type in
        bench)
            binary_path="./target/release/deps/${target_name}-"*
            ;;
        bin)
            binary_path="./target/release/$target_name"
            ;;
        *)
            print_error "perf profiling not supported for $target_type"
            return
            ;;
    esac

    # Record with call graph
    print_info "Recording with perf..."
    perf record --call-graph=dwarf "$binary_path"

    # Generate report
    print_step "Generating perf report..."
    perf report --stdio > perf-report.txt

    print_step "Perf profiling complete"
    print_info "View report: perf report (interactive)"
    print_info "Or read: perf-report.txt (text output)"
}

# Run hardware counter analysis
analyze_hardware() {
    if [[ "$IS_LINUX" != true ]]; then
        print_info "Hardware counter analysis only available on Linux"
        return
    fi

    print_step "Analyzing hardware counters..."

    # Build release binary
    cargo build --release

    local binary_path="./target/release/${2:-main}"

    print_info "Running perf stat..."
    perf stat -e cache-references,cache-misses,LLC-loads,LLC-load-misses,branches,branch-misses \
        "$binary_path" 2>&1 | tee perf-stat.txt

    print_step "Hardware analysis complete"
    print_info "Results saved to: perf-stat.txt"
}

# Run benchmarks with criterion
run_benchmarks() {
    local target_name=${1:-}

    print_step "Running benchmarks with criterion..."

    if [[ -n "$target_name" ]]; then
        cargo bench --bench "$target_name"
    else
        cargo bench
    fi

    print_step "Benchmarks complete"
    print_info "View results: target/criterion/*/report/index.html"
}

# Create baseline for comparison
create_baseline() {
    local baseline_name=${1:-baseline}

    print_step "Creating benchmark baseline: $baseline_name"

    cargo bench -- --save-baseline "$baseline_name"

    print_step "Baseline created: $baseline_name"
    print_info "After making changes, compare with:"
    echo "  cargo bench -- --baseline $baseline_name"
}

# Main menu
show_menu() {
    echo ""
    echo "Rust Profiling Tool (Abrash Method)"
    echo "===================================="
    echo "1) Flamegraph profile (interactive visualization)"
    echo "2) perf profile (Linux only, detailed analysis)"
    echo "3) Hardware counters (Linux only, cache/branch analysis)"
    echo "4) Run benchmarks (criterion statistical analysis)"
    echo "5) Create baseline (for before/after comparison)"
    echo "6) Full profile (flamegraph + perf + hardware)"
    echo "q) Quit"
    echo ""
}

# Full profile (all methods)
full_profile() {
    local target_type=$1
    local target_name=$2

    print_step "Running full profiling suite..."

    # 1. Flamegraph
    profile_flamegraph "$target_type" "$target_name"

    # 2. perf (Linux only)
    if [[ "$IS_LINUX" == true ]]; then
        profile_perf "$target_type" "$target_name"
        analyze_hardware "$target_type" "$target_name"
    fi

    # 3. Benchmarks
    if [[ "$target_type" == "bench" ]]; then
        run_benchmarks "$target_name"
    fi

    print_step "Full profiling complete"
    print_info "Results:"
    echo "  - flamegraph.svg (visual profile)"
    if [[ "$IS_LINUX" == true ]]; then
        echo "  - perf-report.txt (detailed profile)"
        echo "  - perf-stat.txt (hardware counters)"
    fi
    if [[ "$target_type" == "bench" ]]; then
        echo "  - target/criterion/*/report/index.html (benchmarks)"
    fi
}

# Interactive mode
interactive_mode() {
    check_dependencies

    while true; do
        show_menu
        read -p "Select option: " choice

        case $choice in
            1)
                read -p "Target type (bench/bin/test): " target_type
                read -p "Target name: " target_name
                profile_flamegraph "$target_type" "$target_name"
                ;;
            2)
                read -p "Target type (bench/bin): " target_type
                read -p "Target name: " target_name
                profile_perf "$target_type" "$target_name"
                ;;
            3)
                read -p "Binary name: " binary_name
                analyze_hardware "bin" "$binary_name"
                ;;
            4)
                read -p "Benchmark name (or Enter for all): " bench_name
                run_benchmarks "$bench_name"
                ;;
            5)
                read -p "Baseline name (default: baseline): " baseline_name
                create_baseline "${baseline_name:-baseline}"
                ;;
            6)
                read -p "Target type (bench/bin): " target_type
                read -p "Target name: " target_name
                full_profile "$target_type" "$target_name"
                ;;
            q|Q)
                print_info "Exiting"
                exit 0
                ;;
            *)
                print_error "Invalid option"
                ;;
        esac

        echo ""
        read -p "Press Enter to continue..."
    done
}

# Main entry point
main() {
    if [[ $# -eq 0 ]]; then
        # No arguments - interactive mode
        interactive_mode
    else
        # Command-line mode
        check_dependencies

        local command=$1
        shift

        case $command in
            flamegraph)
                profile_flamegraph "$@"
                ;;
            perf)
                profile_perf "$@"
                ;;
            hardware)
                analyze_hardware "$@"
                ;;
            bench)
                run_benchmarks "$@"
                ;;
            baseline)
                create_baseline "$@"
                ;;
            full)
                full_profile "$@"
                ;;
            *)
                print_error "Unknown command: $command"
                echo "Usage: $0 [command] [args]"
                echo "Commands: flamegraph, perf, hardware, bench, baseline, full"
                echo "Or run without arguments for interactive mode"
                exit 1
                ;;
        esac
    fi
}

main "$@"
