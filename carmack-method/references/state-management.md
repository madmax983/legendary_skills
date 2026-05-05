# State Management: Carmack's Functional Programming Methodology

From Carmack's essays on functional programming in C++ (2012) and inlined code (2007, updated 2014).

## The Central Insight

> "A large fraction of the flaws in software development are due to programmers not fully understanding all the possible states their code may execute in. In a sense, the fewer possible states there are, the more likely the programmer will correctly consider all of them."

This is Carmack's fundamental diagnosis of why software has bugs: **unmanaged state**. Not algorithmic errors, not logic mistakes - but state that the programmer didn't fully account for.

## What Is a Pure Function?

> "A pure function only looks at the parameters passed in to it, and all it does is return one or more computed values based on the parameters. It has no logical side effects."

**A pure function does NOT:**
- Read or write global state
- Maintain internal mutable state
- Perform IO operations
- Modify its input parameters

**Benefits of pure functions:**
- **Thread safety**: Pure functions with value parameters are completely thread-safe
- **Testability**: Referential transparency - same inputs always produce same outputs
- **Transplantability**: Can be moved to new environments without hidden dependencies
- **Understandability**: All inputs and outputs are visible in the signature

## Purity Is a Continuum

Carmack does not demand absolute purity. He advocates moving along a continuum:

```
Spaghetti State -> Mostly Mutable -> Mostly Pure -> Pure
     <- -  Bugs increase - - - - - - - - - - - -  Bugs decrease  - ->
```

> "The shift from 'spaghetti-state' to 'mostly-pure' yields greater benefits than minor tweaks to already-pure code."

**Practical implication:** Don't refactor everything to pure functions at once. Move the most bug-prone code toward purity first.

## Practical Techniques

### Technique 1: Pass State Explicitly

> "If a function only references a piece or two of global state, it is probably wise to consider passing it in as a variable."

```rust
// BEFORE: Hidden dependency on global state
static mut SCREEN_WIDTH: u32 = 1920;

fn calculate_position(x: f32) -> f32 {
    unsafe { x / SCREEN_WIDTH as f32 }  // Hidden state dependency
}

// AFTER: Explicit parameter
fn calculate_position(x: f32, screen_width: u32) -> f32 {
    x / screen_width as f32  // All state visible in signature
}
```

### Technique 2: Return New Values Instead of Mutating

> "Utility objects should return new copies of objects instead of self-mutating."

```rust
// BEFORE: Self-mutating (hides state change)
impl Vec3 {
    fn normalize(&mut self) {
        let len = self.length();
        self.x /= len;
        self.y /= len;
        self.z /= len;
    }
}

// AFTER: Returns new value (pure, explicit)
impl Vec3 {
    fn normalized(&self) -> Vec3 {
        let len = self.length();
        Vec3 {
            x: self.x / len,
            y: self.y / len,
            z: self.z / len,
        }
    }
}
```

**Carmack's observation from id Software:** idVec3 had only `void Normalize()`, missing the `idVec3 Normalized() const` alternative. He identified this as a lost opportunity.

### Technique 3: const Everything

> "Apply `const` to practically every non-iterator variable."

In Rust, this translates naturally:

```rust
// Rust's `let` is immutable by default - Carmack's dream language feature
let width = 1920;          // Immutable (default in Rust)
let mut counter = 0;       // Explicitly mutable (requires justification)

// Function parameters: prefer & over &mut
fn process(data: &[u8]) -> Vec<u8> {     // Borrows immutably
    // ...
}

fn process_mut(data: &mut [u8]) {         // Only when mutation is necessary
    // ...
}
```

### Technique 4: Track External State Reachability

> "Track every bit of external state functions can reach."

For each function, audit:
- What globals does it read?
- What globals does it write?
- What parameters does it mutate?
- What IO does it perform?
- What other stateful functions does it call?

```rust
// STATE AUDIT EXAMPLE:
//
// fn render_frame(&mut self) {
//   Reads: self.triangles, self.camera, self.config
//   Writes: self.framebuffer, self.zbuffer, self.stats
//   IO: None
//   Calls: self.clear_buffers() [writes framebuffer, zbuffer]
//          self.draw_triangles() [reads triangles, writes framebuffer]
//          self.present() [IO: writes to display]
// }
//
// TOTAL STATE SURFACE: 6 fields + 1 IO operation
// SIMPLIFICATION: Could render_frame take &Camera, &[Triangle]
//                 and return FrameResult instead?
```

### Technique 5: Design for Purity from the Start

> "Design from the beginning with pure computation principles."

When writing new code, start with pure functions and add state only when necessary:

```rust
// START: Pure computation
fn compute_lighting(
    position: Vec3,
    normal: Vec3,
    light: &Light,
    material: &Material,
) -> Color {
    // Pure: only reads parameters, returns a value
    let light_dir = (light.position - position).normalized();
    let diffuse = normal.dot(light_dir).max(0.0);
    material.base_color * diffuse * light.intensity
}

// Only add state at the boundaries
fn render_scene(scene: &Scene) -> Framebuffer {
    let mut fb = Framebuffer::new(scene.width, scene.height);

    for triangle in &scene.triangles {
        for pixel in rasterize(triangle) {
            // Pure computation in the inner loop
            let color = compute_lighting(
                pixel.position,
                pixel.normal,
                &scene.light,
                &pixel.material,
            );
            fb.set(pixel.x, pixel.y, color);  // Mutation at boundary only
        }
    }

    fb  // Return owned value
}
```

## The State Management Hierarchy

From most to least bug-prone:

| Level | State Management | Bug Risk | Example |
|-------|-----------------|----------|---------|
| 1 | Global mutable state | Very High | `static mut COUNTER: u32` |
| 2 | Shared mutable references | High | `&mut shared_data` across threads |
| 3 | Object self-mutation | Medium | `self.field = new_value` |
| 4 | Local mutation | Low | `let mut x = 0; x += 1;` |
| 5 | Parameter passing | Very Low | `fn process(data: &Data) -> Result` |
| 6 | Pure functions | Minimal | `fn add(a: i32, b: i32) -> i32` |

**Goal:** Move code DOWN this hierarchy wherever practical.

## Performance Considerations

Carmack acknowledged the performance trade-off:

> "In almost all cases, directly mutating blocks of memory is the speed-of-light optimal case, and avoiding this is spending some performance."

**However:**

> "Parallel programming inherently requires similar copying and combining, reducing the penalty differential."

**Practical guidance:**
1. Write pure functions first
2. Profile to find hot paths
3. Add mutation ONLY in measured hot paths
4. Keep mutation local (don't let it leak into architecture)

In Rust specifically:
- `clone()` is fine outside hot paths - the compiler often optimizes it away
- Interior mutability (`RefCell`, `Cell`) keeps mutation contained
- `&mut` references are Rust's controlled mutation - use them, but minimize scope

## Rust's Advantage

Rust's ownership system enforces many of Carmack's recommendations at compile time:

| Carmack's Advice | Rust Enforces It |
|---|---|
| "const everything" | `let` is immutable by default |
| "Track mutable state" | Borrow checker tracks `&mut` |
| "No hidden mutation" | No global mutable state without `unsafe` |
| "Thread-safe pure functions" | `Send`/`Sync` traits |
| "Return new values" | Ownership makes this natural |

Carmack wrote these recommendations for C/C++ developers fighting against their language. Rust developers get many of them for free from the type system.

## Summary

Carmack's state management methodology in four rules:

1. **Understand all state your code can reach** - audit it explicitly
2. **Minimize mutable state** - immutable by default, mutable by exception
3. **Push toward purity** - pure functions have fewer bugs by construction
4. **Accept the continuum** - any movement toward purity helps, perfection not required

> "The real enemy is unexpected dependency and mutation of state, which functional programming solves more directly and completely." - Carmack, 2014 update to his inlined code email


