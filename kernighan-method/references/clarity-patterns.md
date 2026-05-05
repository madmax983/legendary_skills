# Code Clarity Patterns: Before and After

Patterns from *The Elements of Programming Style*, *The Practice of Programming*, and *Software Tools*. Each demonstrates Kernighan's principle: say what you mean, simply and directly.

## Pattern 1: Replace Clever with Clear

### Before: Clever Bit Manipulation

```rust
fn is_power_of_two(n: u32) -> bool {
    n != 0 && (n & (n - 1)) == 0
}
```

This is correct. It is also opaque to anyone who hasn't memorized the bit trick.

### After: Clear Intent

```rust
fn is_power_of_two(n: u32) -> bool {
    n.is_power_of_two()  // Use the standard library
}
```

Or, if implementing from scratch:

```rust
fn is_power_of_two(n: u32) -> bool {
    matches!(n.count_ones(), 1) // Exactly one bit set
}
```

> "Use library functions whenever feasible." - Rule 3

## Pattern 2: Eliminate Unnecessary Branches

### Before: Redundant Conditional

```rust
fn clamp(value: f32, min: f32, max: f32) -> f32 {
    if value < min {
        min
    } else if value > max {
        max
    } else {
        value
    }
}
```

### After: Standard Library

```rust
fn clamp(value: f32, min: f32, max: f32) -> f32 {
    value.clamp(min, max)
}
```

If the language provides it, use it. The standard library version handles edge cases (NaN) that the hand-written version does not.

## Pattern 3: Let Data Structure the Program

### Before: Weirdness in Code

```rust
fn month_name(month: u32) -> &'static str {
    if month == 1 { "January" }
    else if month == 2 { "February" }
    else if month == 3 { "March" }
    else if month == 4 { "April" }
    else if month == 5 { "May" }
    else if month == 6 { "June" }
    else if month == 7 { "July" }
    else if month == 8 { "August" }
    else if month == 9 { "September" }
    else if month == 10 { "October" }
    else if month == 11 { "November" }
    else if month == 12 { "December" }
    else { "Unknown" }
}
```

### After: Weirdness in Data

```rust
const MONTH_NAMES: [&str; 12] = [
    "January", "February", "March", "April",
    "May", "June", "July", "August",
    "September", "October", "November", "December",
];

fn month_name(month: u32) -> &'static str {
    MONTH_NAMES.get(month as usize - 1).unwrap_or(&"Unknown")
}
```

> "Get the weirdnesses into the data where you can manipulate them easily, and the regularity into the code because regular code is a lot easier to work with." - Software Tools

## Pattern 4: Replace Manual Indexing with Iterators

### Before: Index Gymnastics

```rust
fn find_max(data: &[f32]) -> Option<f32> {
    if data.is_empty() {
        return None;
    }
    let mut max = data[0];
    let mut i = 1;
    while i < data.len() {
        if data[i] > max {
            max = data[i];
        }
        i += 1;
    }
    Some(max)
}
```

### After: Iterator Expression

```rust
fn find_max(data: &[f32]) -> Option<f32> {
    data.iter()
        .copied()
        .reduce(f32::max)
}
```

The iterator version:
- Cannot have off-by-one errors (no manual indexing)
- Cannot have bounds violations (no index access)
- Handles empty input naturally (returns `None`)
- Reads as a single clear statement

> "Watch out for off-by-one errors." - Rule 33/65

## Pattern 5: Name Things at Their Scope Level

### Before: Names That Don't Match Scope

```rust
// Global function with a short name (too terse for wide scope)
fn proc(d: &[u8]) -> Vec<u8> { ... }

// Loop variable with a long name (too verbose for narrow scope)
for current_element_index in 0..data.len() {
    process(data[current_element_index]);
}
```

### After: Names Scaled to Scope

```rust
// Global function: descriptive name (wide scope needs information)
fn decompress_lz4(compressed: &[u8]) -> Vec<u8> { ... }

// Loop variable: short name (narrow scope is self-evident)
for i in 0..data.len() {
    process(data[i]);
}

// Or better: eliminate the index entirely
for item in &data {
    process(item);
}
```

> "The broader the scope of a variable, the more information should be conveyed by its name."

## Pattern 6: Replace Nested Conditionals with Early Returns

### Before: Arrow Code

```rust
fn process_request(req: &Request) -> Result<Response, Error> {
    if req.is_valid() {
        if let Some(user) = authenticate(req) {
            if user.has_permission("read") {
                let data = fetch_data(req.resource())?;
                if !data.is_empty() {
                    Ok(format_response(data))
                } else {
                    Err(Error::NotFound)
                }
            } else {
                Err(Error::Forbidden)
            }
        } else {
            Err(Error::Unauthorized)
        }
    } else {
        Err(Error::BadRequest)
    }
}
```

### After: Guard Clauses

```rust
fn process_request(req: &Request) -> Result<Response, Error> {
    if !req.is_valid() {
        return Err(Error::BadRequest);
    }

    let user = authenticate(req).ok_or(Error::Unauthorized)?;

    if !user.has_permission("read") {
        return Err(Error::Forbidden);
    }

    let data = fetch_data(req.resource())?;

    if data.is_empty() {
        return Err(Error::NotFound);
    }

    Ok(format_response(data))
}
```

Each guard clause eliminates one level of nesting. The happy path reads straight down.

## Pattern 7: Don't Repeat Yourself (But Don't Abstract Too Early)

### Before: Copy-Paste with Variations

```rust
fn render_red_triangle(fb: &mut [u32], v0: Vertex, v1: Vertex, v2: Vertex) {
    let sorted = sort_vertices_by_y(v0, v1, v2);
    let edges = compute_edges(&sorted);
    for scanline in edges {
        for x in scanline.x_start..=scanline.x_end {
            fb[scanline.y * WIDTH + x] = 0xFF0000;
        }
    }
}

fn render_blue_triangle(fb: &mut [u32], v0: Vertex, v1: Vertex, v2: Vertex) {
    let sorted = sort_vertices_by_y(v0, v1, v2);
    let edges = compute_edges(&sorted);
    for scanline in edges {
        for x in scanline.x_start..=scanline.x_end {
            fb[scanline.y * WIDTH + x] = 0x0000FF;
        }
    }
}
```

### After: Parameterize the Difference

```rust
fn render_triangle(fb: &mut [u32], v0: Vertex, v1: Vertex, v2: Vertex, color: u32) {
    let sorted = sort_vertices_by_y(v0, v1, v2);
    let edges = compute_edges(&sorted);
    for scanline in edges {
        for x in scanline.x_start..=scanline.x_end {
            fb[scanline.y * WIDTH + x] = color;
        }
    }
}
```

> "Replace repetitive expressions by calls to a common function." - Rule 7

But note: three similar lines of code is better than a premature abstraction. Extract when the pattern appears 3+ times, not before.

## Pattern 8: Make Comments Count

### Before: Echo Comments

```rust
// Increment i by 1
i += 1;

// Check if x is greater than max
if x > max {
    // Set max to x
    max = x;
}

// Return the result
return result;
```

### After: Comments That Add Value

```rust
// Skip the header row (first line is column names, not data)
i += 1;

// Track the highest water mark for overflow detection
if x > max {
    max = x;
}

// Sorted in descending order per API contract
return result;
```

> "Don't just echo the code with comments - make every comment count." - Rule 84

Comments should explain **why**, not **what**. The code already says what. If the code doesn't clearly say what, rewrite the code.

## Pattern 9: Choose the Right Data Structure

### Before: Wrong Structure Forces Complex Code

```rust
// Finding if a user exists: O(n) search
fn has_user(users: &[User], name: &str) -> bool {
    for user in users {
        if user.name == name {
            return true;
        }
    }
    false
}
```

### After: Right Structure Makes Code Trivial

```rust
// Finding if a user exists: O(1) lookup
fn has_user(users: &HashSet<String>, name: &str) -> bool {
    users.contains(name)
}
```

> "Choose a data representation that makes the program simple." - Rule 12

The best optimization is often not a faster algorithm on the wrong data structure, but the right data structure with the obvious algorithm.

## Pattern 10: Make Invalid States Unrepresentable

### Before: Validity By Convention

```rust
struct Connection {
    host: String,
    port: u16,
    is_connected: bool,
    socket: Option<TcpStream>,  // Must be Some when is_connected is true
}
```

### After: Validity By Construction

```rust
enum Connection {
    Disconnected { host: String, port: u16 },
    Connected { host: String, port: u16, socket: TcpStream },
}
```

The enum makes it impossible to have a "connected" state without a socket. No runtime checks needed. No bugs possible from forgetting to check `is_connected`.

## The Telephone Test

> "Use the 'telephone test' for readability."

Read your code aloud. If the listener can't follow it, it is not clear enough.

**Fails the telephone test:**
```rust
let r = d.iter().fold(0, |a, &x| a + if x > t { 1 } else { 0 });
```

**Passes the telephone test:**
```rust
let count_above_threshold = data.iter().filter(|&&x| x > threshold).count();
```

"Count the items in data that are above the threshold." - Anyone can follow this.

## The Simplicity Hierarchy

When making code clearer, try these in order:

1. **Delete unnecessary code** - the clearest code is code that doesn't exist
2. **Use the standard library** - someone already wrote and tested it
3. **Rename for clarity** - names carry meaning without runtime cost
4. **Restructure for linearity** - top-to-bottom flow, guard clauses
5. **Extract a function** - named operations are self-documenting
6. **Add a comment** - last resort, only when why is not obvious from code


