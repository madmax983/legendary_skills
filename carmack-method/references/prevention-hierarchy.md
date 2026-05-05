# Prevention Hierarchy: Static Analysis and Bug Prevention

From Carmack's essay on static code analysis (2011) and his .plan files on code quality.

## The Fundamental Principle

> "The most important thing I have done as a programmer in recent years is to aggressively pursue static code analysis."

Carmack argues that the VALUE of static analysis goes beyond the bugs it catches. The greater value is the **mindset shift** it creates about software reliability and code quality.

> "It is impossible to do a true control test in software development, but I feel the success that we have had with code analysis has been clear enough that I will say plainly it is irresponsible to not use it."

## The Prevention Hierarchy

Bugs prevented are cheaper than bugs detected. Bugs detected are cheaper than bugs debugged. Bugs debugged are cheaper than bugs shipped.

### Level 1: Type System (Compile-Time Prevention)

**Cost to fix:** Near zero (compiler tells you immediately)

Make invalid states unrepresentable through the type system:

```rust
// BAD: Many invalid states possible
struct Connection {
    state: String,      // Could be anything
    socket: Option<TcpStream>,  // Could be None when state is "connected"
    error: Option<String>,      // Could be set when state is "ok"
}

// GOOD: Invalid states are unrepresentable
enum Connection {
    Disconnected,
    Connecting { address: SocketAddr },
    Connected { socket: TcpStream },
    Error { reason: String },
}
```

**In Rust, the type system prevents:**
- Null pointer dereferences (no null, use `Option`)
- Use-after-free (ownership system)
- Data races (borrow checker + `Send`/`Sync`)
- Buffer overflows (bounds checking by default)

### Level 2: Static Analysis (Pre-Runtime Prevention)

**Cost to fix:** Very low (tool identifies issue, developer fixes before running)

> "If something can syntactically be entered incorrectly, it eventually will be."

**Rust tooling:**

```bash
# Clippy with aggressive lints (Carmack would approve)
cargo clippy -- \
    -W clippy::pedantic \
    -W clippy::nursery \
    -W clippy::unwrap_used \
    -W clippy::expect_used \
    -W clippy::panic \
    -W clippy::indexing_slicing

# Even stricter: deny warnings in CI
cargo clippy -- -D warnings -W clippy::pedantic
```

**Key clippy lints Carmack would enable:**
- `clippy::unwrap_used` - Forces explicit error handling
- `clippy::expect_used` - Same, even with messages
- `clippy::indexing_slicing` - Prevents panic on out-of-bounds
- `clippy::cast_possible_truncation` - Catches silent data loss
- `clippy::float_cmp` - Catches floating-point comparison bugs
- `clippy::needless_pass_by_value` - Reduces unnecessary copying

**Integration:**
- Run clippy on every save (IDE integration)
- Run clippy in CI pipeline (pre-merge gate)
- Treat clippy warnings as errors in CI

### Level 3: Const/Immutability (State Prevention)

**Cost to fix:** Low (restructure to use immutable bindings)

Immutability prevents an entire class of state management bugs:

```rust
// Mark everything const/immutable that doesn't need to change
let width = config.screen_width;           // Immutable
let height = config.screen_height;         // Immutable
let aspect = width as f32 / height as f32; // Immutable, derived

// Only mut where necessary
let mut framebuffer = vec![0u32; width * height];
```

**Rust advantage:** `let` is immutable by default. `mut` is opt-in. This is exactly what Carmack advocated for C++ with `const`.

### Level 4: Pure Functions (Structural Prevention)

**Cost to fix:** Medium (restructure functions)

Pure functions cannot have certain classes of bugs:
- No race conditions (no shared state)
- No state corruption (no mutation)
- No hidden dependencies (all inputs explicit)
- Trivially testable (same inputs -> same outputs)

```rust
// Pure function: all inputs visible, all outputs returned
fn interpolate_color(c1: Color, c2: Color, t: f32) -> Color {
    Color {
        r: c1.r + (c2.r - c1.r) * t,
        g: c1.g + (c2.g - c1.g) * t,
        b: c1.b + (c2.b - c1.b) * t,
    }
}

// Test is trivial because function is pure
#[test]
fn test_interpolate_midpoint() {
    let white = Color { r: 1.0, g: 1.0, b: 1.0 };
    let black = Color { r: 0.0, g: 0.0, b: 0.0 };
    let mid = interpolate_color(white, black, 0.5);
    assert!((mid.r - 0.5).abs() < f32::EPSILON);
}
```

### Level 5: Automated Tests (Runtime Prevention)

**Cost to fix:** Medium (write test, fix code)

Tests verify behavior that the type system and static analysis can't catch:

```rust
#[test]
fn test_triangle_rasterization_correctness() {
    let triangle = Triangle::new(/* ... */);
    let mut framebuffer = vec![0u32; 100 * 100];
    rasterize(&triangle, &mut framebuffer);

    // Verify specific pixels are filled
    assert_ne!(framebuffer[50 * 100 + 50], 0);
}
```

**Carmack's testing philosophy:**
- Tests prevent regressions (from his .plan: "always test demos and savegames after a net change!")
- Integration tests catch what unit tests miss
- Deterministic replay (journaling) is the ultimate test

### Level 6: Code Review (Human Prevention)

**Cost to fix:** Medium-high (requires another person's time)

Carmack practiced daily code review:
- Examined all check-ins each day
- Used reviews as educational opportunities
- Focused on design issues, not style

**What to look for in review (Carmack's priorities):**
1. **Unnecessary state** - Can this be made more pure?
2. **Unnecessary complexity** - Is there a simpler approach?
3. **Missing error handling** - What happens when this fails?
4. **Hidden dependencies** - What state does this rely on implicitly?

### Level 7: Debugging (Last Resort)

**Cost to fix:** Very high (reproduce, isolate, fix, verify)

Debugging should be the LAST tool, not the first:
- If you're debugging frequently, your prevention layers are failing
- Each debugging session should improve prevention (add test, add lint, add type constraint)

## Adopting Static Analysis

### Step 1: Start with Default Lints

```bash
# Start here - catches obvious issues
cargo clippy
```

### Step 2: Add Pedantic Lints

```bash
# More comprehensive analysis
cargo clippy -- -W clippy::pedantic
```

### Step 3: Add Nursery Lints

```bash
# Experimental but valuable checks
cargo clippy -- -W clippy::pedantic -W clippy::nursery
```

### Step 4: Deny in CI

```toml
# Cargo.toml or clippy.toml
[lints.clippy]
pedantic = "warn"
nursery = "warn"
unwrap_used = "deny"
expect_used = "warn"
```

### Step 5: Address Warnings Incrementally

> "Static code analysis benefits compound over time." - Carmack

Don't fix everything at once. Fix warnings as you touch files. Add new lints gradually.

## The Carmack Code Review Checklist

When reviewing code (yours or others'):

1. **State audit:** What mutable state does this code touch? Can any be eliminated?
2. **Purity check:** Could any functions be made pure? Would it reduce bugs?
3. **Simplicity check:** Is this the simplest approach? (See simplification-principles.md)
4. **Error handling:** What happens on failure? Is it explicit or silent?
5. **Static analysis:** Does clippy flag anything? Why or why not?
6. **Test coverage:** Are the tricky parts tested? Could tests be simpler with purer code?

## Carmack's Quality Formula

> "Quality isn't everything, and acknowledging it isn't some sort of moral failing. Value is what you are trying to produce, and quality is only one aspect of it, intermixed with cost, features, and other factors."

**Value = f(Quality, Features, Cost, Time)**

The prevention hierarchy optimizes this formula by:
- Reducing quality cost (bugs found earlier are cheaper)
- Preserving features (fewer bugs = less time fixing = more time building)
- Reducing total cost (prevention < detection < debugging < shipping bugs)

## Integration with Abrash Method

The Carmack Prevention Hierarchy and Abrash Method complement:

| Phase | Carmack | Abrash |
|-------|---------|--------|
| Before coding | Type system design, state minimization | - |
| During coding | Pure functions, const, static analysis | - |
| After coding | Code review, tests | Benchmark, profile |
| Optimization | Simplify first | Measure first |
| Documentation | Review findings | ADR with measurements |

**Combined workflow:**
1. Design types to prevent invalid states (Carmack)
2. Write pure functions where possible (Carmack)
3. Run static analysis (Carmack)
4. Write tests (shared)
5. Measure performance (Abrash)
6. Optimize measured hot paths (Abrash)
7. Simplify the optimized code (Carmack)

## Summary

Carmack's prevention hierarchy in three sentences:

1. **Make bugs impossible** through types, immutability, and purity.
2. **Make bugs visible** through static analysis and code review.
3. **Make bugs reproducible** through tests and deterministic replay.

> "The most important thing I have done as a programmer in recent years is to aggressively pursue static code analysis." This is not because static analysis is magic. It's because it shifts the mindset from "find and fix bugs" to "prevent bugs from existing." - Carmack, 2011


