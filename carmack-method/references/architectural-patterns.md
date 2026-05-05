# Architectural Patterns from Carmack

Structural decisions from the .plan files that enabled entire classes of capability.

## The Journaling Pattern

**Origin:** .plan, Oct 14, 1998 - Carmack's most significant architectural insight for quality.

> "If a bug can be reproduced, it can be fixed. The nasty bugs are the ones that only happen every once in a while."

### The Insight

By recording ALL inputs to a system (time, keystrokes, network packets, random seeds), a real-time application becomes a deterministic batch process. This single architectural decision enables:

1. **Deterministic reproduction** - any bug can be replayed exactly
2. **Accurate profiling** - no instrumentation overhead distorting results
3. **Automated testing** - replay saved journals and verify output
4. **Time-travel debugging** - step backward through execution

### Implementation Pattern

```rust
/// All external inputs recorded as events
#[derive(Debug, Clone, Serialize, Deserialize)]
enum Event {
    Tick { timestamp_ns: u64 },
    KeyPress { key: Key, timestamp_ns: u64 },
    KeyRelease { key: Key, timestamp_ns: u64 },
    MouseMove { x: i32, y: i32, timestamp_ns: u64 },
    NetworkPacket { data: Vec<u8>, timestamp_ns: u64 },
}

/// Journal records all events for replay
struct Journal {
    events: Vec<Event>,
}

impl Journal {
    fn record(&mut self, event: Event) {
        self.events.push(event);
    }

    fn save(&self, path: &Path) -> Result<()> {
        let data = bincode::serialize(&self.events)?;
        std::fs::write(path, data)?;
        Ok(())
    }

    fn load(path: &Path) -> Result<Self> {
        let data = std::fs::read(path)?;
        let events = bincode::deserialize(&data)?;
        Ok(Journal { events })
    }
}

/// Application processes events identically whether live or replayed
fn process_event(state: &mut AppState, event: &Event) {
    match event {
        Event::Tick { .. } => state.update(),
        Event::KeyPress { key, .. } => state.handle_key(*key),
        // ... all inputs handled uniformly
    }
}
```

### Key Design Requirement

**No source of non-determinism can bypass the journal:**
- Time must come from events, not system clock
- Random numbers must use seeded RNG (seed recorded in journal)
- Network input must be recorded and replayed
- File reads must be recorded or guaranteed stable

### Meta-Insight

> This represents a meta-insight: architectural decisions enable or disable entire classes of debugging capabilities.

The journaling pattern didn't just fix one bug - it made an entire class of bugs (non-reproducible transient flaws) fixable.

## The Event Queue Pattern

**Origin:** .plan, Oct 14, 1998 - Evolved from scattered input handling to unified event queue.

### The Problem

Scattered input handling (keyboard here, mouse there, network somewhere else) creates:
- Duplicated logic
- Ordering bugs (which input processed first?)
- Untestable code (can't simulate inputs)
- Unpredictable behavior

### The Solution

Unified event queue where ALL inputs become events processed in order:

```rust
struct EventQueue {
    events: VecDeque<Event>,
}

impl EventQueue {
    /// Single point of entry for ALL external inputs
    fn push(&mut self, event: Event) {
        self.events.push_back(event);
    }

    /// Single point of processing for ALL events
    fn process_all(&mut self, state: &mut AppState) {
        while let Some(event) = self.events.pop_front() {
            process_event(state, &event);
        }
    }
}
```

### Capabilities Enabled

1. **Journaling** - record the queue, replay it later
2. **Profiling** - measure processing time per event type
3. **Testing** - inject synthetic events, verify behavior
4. **Networking** - serialize events for multiplayer
5. **Replay** - save and replay game sessions

### Architectural Lesson

**One unified input path is better than many specialized paths.** This mirrors the consolidation principle: fewer code paths = fewer bugs = more capabilities.

## Orthogonal Primitives Over Feature-Rich Frameworks

**Origin:** .plan, Mar 26, 1998

> "I am much more willing to spend my time on an elegant extension that has multiple uses, rather than adding API bulk for specific features."

### The Principle

Build small, independent, composable pieces. Each primitive should:
- Do one thing well
- Compose with other primitives
- Have no hidden dependencies on other primitives

### Example: Render Pipeline

```rust
// FEATURE-RICH (Carmack would reject)
struct Renderer {
    enable_shadows: bool,
    shadow_quality: ShadowQuality,
    enable_reflections: bool,
    reflection_probe_count: u32,
    enable_bloom: bool,
    bloom_threshold: f32,
    enable_ssao: bool,
    ssao_radius: f32,
    // ... grows indefinitely
}

// ORTHOGONAL PRIMITIVES (Carmack's approach)
trait RenderPass {
    fn execute(&self, input: &FrameData) -> FrameData;
}

struct ShadowPass { quality: ShadowQuality }
struct BloomPass { threshold: f32 }
struct SsaoPass { radius: f32 }

// Compose passes into pipeline
let pipeline = vec![
    Box::new(ShadowPass { quality: ShadowQuality::High }),
    Box::new(BloomPass { threshold: 0.8 }),
    // Add/remove passes without modifying Renderer
];
```

### Why Orthogonal Design Wins

- **No feature interaction bugs** - primitives don't know about each other
- **Easy to add** - new pass doesn't change existing passes
- **Easy to remove** - delete the pass, nothing else changes
- **Easy to test** - test each pass independently
- **Easy to configure** - compose different combinations at runtime

## Breaking Backward Compatibility

**Origin:** .plan, Mar 18, 1997 and throughout

### The Principle

> "You can always build UP - put more functionality on top. But you can't always build DOWN."

Backward compatibility accumulates constraints. Each constraint limits future design options. Eventually, the accumulated constraints prevent good architecture.

### When to Break Compatibility

1. **New generation** - between Quake 1 and Quake 2, Carmack rewrote the BSP format, network protocol, and mod system
2. **Fundamental limitation** - when the old design prevents the features users actually need
3. **Clean boundary** - at version boundaries, not mid-release

### When to Preserve Compatibility

1. **Within a release cycle** - users depend on stability
2. **When the cost exceeds the benefit** - breaking changes have real costs
3. **When you can build UP** - add new capability without removing old

### Rust Application

```rust
// DON'T: Accumulate backward compatibility shims
pub fn process_v1(data: &[u8]) -> Result<Output> { /* old format */ }
pub fn process_v2(data: &[u8]) -> Result<Output> { /* new format */ }
pub fn process(data: &[u8]) -> Result<Output> {
    // Try v2, fall back to v1
    process_v2(data).or_else(|_| process_v1(data))
}

// DO: At version boundary, clean break
pub fn process(data: &[u8]) -> Result<Output> {
    // V2 only. Migration tool handles conversion.
    process_v2(data)
}
```

## Single Ownership of Subsystems

**Origin:** .plan, Jul 7, 1997 and Aug 25, 1997

### The Principle

One person with global scope of knowledge makes better decisions than multiple specialists with fragmented understanding.

> Carmack maintained "global scope of knowledge" across the entire id Software codebase - rendering, networking, tools, gameplay.

### Why This Works

- **No communication overhead** - the person understands all interactions
- **No interface negotiation** - subsystem boundaries are internal, flexible
- **Faster iteration** - no waiting for another team to make changes
- **Better architecture** - one mind holds the whole picture

### Practical Application

For solo developers or small teams:
- **Read the entire codebase** before making architectural decisions
- **Own subsystems completely** - don't split ownership of tightly-coupled code
- **Reduce team size** - communication cost grows O(n^2) with team size
- **Minimize handoffs** - each handoff loses context

## The "No Sacred Cows" Principle

**Origin:** Throughout .plan files, most evident in engine rewrites

### The Principle

No code, no architecture, no decision is permanently protected from re-evaluation. If measurement or experience shows a better approach, rewrite.

**But:** Rewrite at natural boundaries (between projects), not mid-project. Within a project, iterate.

### Carmack's Pattern

| Transition | What Changed | What Remained |
|---|---|---|
| Wolf3D -> Doom | Rendering engine (raycasting -> BSP) | Game loop structure |
| Doom -> Quake | Everything (2D -> 3D) | Development methodology |
| Quake -> Q2 | Network protocol, mod system, BSP format | Core renderer structure |
| Q2 -> Q3 | Rendering (software -> hardware), VM system | Networking concepts |

**Pattern:** Carry forward LESSONS, not CODE. Each generation started fresh with accumulated knowledge.

### Application

When evaluating whether to keep or rewrite:
1. What lessons did the current code teach? (Carry these forward)
2. What constraints does the current code impose? (These justify rewriting)
3. What edge cases does the current code handle? (Don't lose these)
4. Is this a natural boundary? (Between releases/projects = good time to rewrite)

## Summary: Carmack's Architectural Principles

1. **Journaling** - Record all inputs for deterministic replay
2. **Event queues** - Unified input processing enables many capabilities
3. **Orthogonal primitives** - Small composable pieces over feature-rich frameworks
4. **Break compatibility deliberately** - at natural boundaries, not accumulating constraints
5. **Single ownership** - one person with full context beats fragmented specialists
6. **No sacred cows** - carry forward lessons, not code

Each of these principles shares a common thread: **structural decisions that compound benefits across multiple concerns.** Good architecture doesn't just solve today's problem - it enables solving tomorrow's problems more easily.



