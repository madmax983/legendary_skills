# Simplification Principles

Patterns for reducing complexity, distilled from Carmack's .plan files and engineering philosophy.

## The Simplification Mindset

Carmack's .plan files from 1996-2010 reveal a consistent pattern: every technical decision is evaluated by asking "what can I remove?" before asking "what should I add?" This is not minimalism for its own sake - it's the empirical observation that simpler code has fewer bugs, runs faster, and is easier to change.

### The Cost of Complexity

Every piece of complexity has compounding costs:

1. **Cognitive load** - developers must understand it to modify adjacent code
2. **Interaction surface** - each feature constrains what other features can do
3. **Bug surface** - more code = more places for bugs to hide
4. **Testing burden** - combinatorial explosion of states to verify
5. **Performance tax** - indirection, allocation, cache pollution

> "You can always build UP - put more functionality on top of a dll, but you can't always build DOWN." - Carmack, .plan, Mar 18, 1997

### Simplification Is Not Laziness

Carmack consistently shipped the most technically advanced games of each era. Simplification isn't about doing less - it's about achieving more with less mechanism. The Quake engine was simpler than most contemporaries AND faster. These are not contradictions; they are causally related.

## Patterns for Simplification

### Pattern 1: The Naive Implementation First

**Principle:** Write the obvious, direct implementation. Test it. Only add complexity if measurement demands it.

**From Carmack's .plan (Jun 27, 1999):**
> "I had been thinking about complex ramifications of weird edge cases for the past year when all it took was a couple hours of programming and the simplest possible approach to make it work decent."

**How to apply:**

```rust
// BAD: Overthinking it from the start
fn process_items(items: &[Item]) -> Vec<Result> {
    let mut cache = LruCache::new(1024);
    let mut thread_pool = ThreadPool::new(num_cpus::get());
    let mut results = Vec::with_capacity(items.len());
    // ... 200 lines of "optimized" code ...
}

// GOOD: The simplest thing that works
fn process_items(items: &[Item]) -> Vec<Result> {
    items.iter().map(|item| process_one(item)).collect()
}
```

**Then measure.** Is it fast enough? If yes, you're done. If no, profile to find the actual bottleneck, then add complexity *only where needed*.

### Pattern 2: Consolidation Over Proliferation

**Principle:** When you find duplicated logic, consolidated into a single unified system.

**From Carmack's .plan (May 17, 1998):**
When confronting duplicated text input handling across console, chat, and menus in Quake: "A big mess." His solution was consolidating into a unified, generalized approach.

**From Carmack's .plan (May 14, 1996):**
"merged id1 and id1_ development hierarchies"

**How to apply:**

```rust
// BAD: Three similar-but-different input handlers
fn handle_console_input(key: Key) { /* ... */ }
fn handle_chat_input(key: Key) { /* ... */ }
fn handle_menu_input(key: Key) { /* ... */ }

// GOOD: One input handler with context
fn handle_input(key: Key, context: InputContext) {
    match context {
        InputContext::Console => { /* ... */ }
        InputContext::Chat => { /* ... */ }
        InputContext::Menu => { /* ... */ }
    }
}
```

### Pattern 3: Inline Single-Use Functions

**Principle:** If a function is called from exactly one place, consider inlining it. Locality aids understanding.

**From Carmack's email on inlined code (2007):**
> "If a function is only called from a single place, consider inlining it."

**Reasoning:**
- Function boundaries create artificial separation of related logic
- Developers skip over function calls during debugging
- Sequential operations should be visible in sequence

**How to apply:**

```rust
// QUESTIONABLE: Function called from one place
fn setup_renderer(config: &Config) -> Renderer {
    let device = create_device(config);  // called once
    let pipeline = create_pipeline(&device, config);  // called once
    Renderer { device, pipeline }
}

fn create_device(config: &Config) -> Device {
    // 10 lines of device creation
}

fn create_pipeline(device: &Device, config: &Config) -> Pipeline {
    // 15 lines of pipeline creation
}

// CONSIDER: Inlined for locality (if these aren't reused)
fn setup_renderer(config: &Config) -> Renderer {
    // Device creation (10 lines)
    let device = Device::new(/* ... */);

    // Pipeline creation (15 lines)
    let pipeline = Pipeline::new(&device, /* ... */);

    Renderer { device, pipeline }
}
```

**Exception:** Don't inline if the function is tested independently or reused elsewhere.

### Pattern 4: Eliminate Special Cases

**Principle:** Special cases multiply bugs. Generalize or eliminate them.

**From Carmack's .plan (May 6, 1996):**
"removed MOUSE1, MOUSE2, MOUSE3" in favor of unified K_ bindings. Fewer special cases = fewer bugs.

**How to apply:**

```rust
// BAD: Special cases for each input type
match input {
    Input::Mouse(button) => handle_mouse(button),
    Input::Keyboard(key) => handle_keyboard(key),
    Input::Gamepad(button) => handle_gamepad(button),
    Input::Touch(point) => handle_touch(point),
}

// GOOD: Unified action system
let action = input.to_action();  // All inputs map to actions
handle_action(action);
```

### Pattern 5: Runtime Configuration Over Compile-Time Options

**Principle:** Use runtime flags (cvars, config) instead of #ifdefs and feature flags where possible.

**From Carmack's architecture:** He consistently preferred cvars (console variables) over compile-time conditionals. Runtime configuration is testable, deployable, and debuggable.

**How to apply in Rust:**

```rust
// FRAGILE: Feature flag explosion
#[cfg(feature = "fast-rendering")]
fn render() { /* fast path */ }

#[cfg(not(feature = "fast-rendering"))]
fn render() { /* slow path */ }

// BETTER: Runtime configuration (when both paths must be maintained)
fn render(config: &RenderConfig) {
    if config.use_fast_path {
        render_fast(/* ... */);
    } else {
        render_standard(/* ... */);
    }
}
```

**Exception:** Feature flags are appropriate for platform-specific code or optional heavy dependencies.

### Pattern 6: Delete Dead Code

**Principle:** Don't comment out code. Delete it. Version control remembers.

**From Carmack's .plan files:** He aggressively removed unused features ("removed all use of ai_dead in progs"). He didn't accumulate commented-out alternatives.

**How to apply:**

```rust
// BAD: Commented-out code cluttering the codebase
fn process(data: &[u8]) -> Result<Output> {
    // // Old approach using manual parsing
    // let parsed = manual_parse(data)?;
    // let validated = validate_manual(parsed)?;

    // New approach
    let parsed = auto_parse(data)?;
    Ok(parsed.into())
}

// GOOD: Just the current code
fn process(data: &[u8]) -> Result<Output> {
    let parsed = auto_parse(data)?;
    Ok(parsed.into())
}
```

### Pattern 7: Prefer Composition Over Configuration

**Principle:** Small, composable primitives beat configurable frameworks.

**From Carmack's .plan (Mar 26, 1998):**
> "I am much more willing to spend my time on an elegant extension that has multiple uses, rather than adding API bulk for specific features."

**How to apply:**

```rust
// OVER-CONFIGURED: Feature-rich but rigid
struct Renderer {
    enable_shadows: bool,
    shadow_quality: ShadowQuality,
    enable_reflections: bool,
    reflection_resolution: u32,
    enable_bloom: bool,
    bloom_threshold: f32,
    // ... 20 more boolean flags ...
}

// COMPOSABLE: Small pieces that combine
struct RenderPipeline {
    passes: Vec<Box<dyn RenderPass>>,
}

// Each pass is simple, independent, composable
impl RenderPipeline {
    fn add_pass(&mut self, pass: impl RenderPass + 'static) {
        self.passes.push(Box::new(pass));
    }
}
```

## The Simplification Audit

When reviewing code for simplification opportunities:

### Step 1: Count Abstractions

For each file, count:
- Number of traits/interfaces
- Number of generic parameters
- Number of configuration options
- Number of indirection layers (calls that call calls that call...)

**If abstractions exceed concrete implementations, simplify.**

### Step 2: Trace Data Flow

Follow data from input to output:
- How many transformations does it undergo?
- How many struct fields does it touch?
- How many function boundaries does it cross?

**If data flow is obscured by indirection, inline or restructure.**

### Step 3: Check for One-Implementation Abstractions

Find traits/interfaces with exactly one implementation:
- Is the abstraction earning its keep?
- Will there realistically be a second implementation?
- Could the concrete type be used directly?

**If the abstraction is speculative, remove it.**

### Step 4: Look for Feature Flags Nobody Uses

Find configuration options, feature flags, and parameters that are always the same value:
- Remove them
- Hardcode the value
- Delete the dead code paths

### Step 5: Measure After Simplification

**Always verify:** Does the simplified code still pass tests? Is it still fast enough?

Simplification should not break functionality. If tests fail, the simplification was wrong - revert and try a different approach.

## When Simplification Is Wrong

Carmack wasn't dogmatic. Sometimes complexity is necessary:

1. **Performance-critical hot paths** - when measurement proves simple code is too slow
2. **Genuine polymorphism** - when you truly have multiple implementations
3. **Safety boundaries** - error handling at system interfaces
4. **Platform abstraction** - when code genuinely runs on multiple platforms

**The test:** If you can name a concrete, present-tense reason for the complexity, keep it. If the reason is "we might need it someday," remove it.

## Summary: The Carmack Simplification Rules

1. **Start simple.** Write the obvious implementation first.
2. **Measure before complicating.** Only add complexity when measurement demands it.
3. **Remove before adding.** When improving, try deletion first.
4. **Consolidate duplicates.** One system is better than three similar systems.
5. **Inline single-use code.** Locality aids understanding.
6. **Delete dead code.** Version control remembers.
7. **Earn abstractions.** Three concrete uses before generalizing.
8. **Compose, don't configure.** Small primitives over feature-rich frameworks.
9. **Ship working code.** Perfect is the enemy of shipped.
10. **Iterate from simplicity.** Each generation carries lessons forward.

> "I want to write the best software I can." The best software is not the most complex. It's the simplest that fully solves the problem. - Carmack, .plan, Jul 7, 1997


