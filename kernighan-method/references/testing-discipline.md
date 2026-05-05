# Testing Discipline: Kernighan's Methodology

From *The Practice of Programming* and *The Elements of Programming Style*. Testing is not an afterthought - it is a design discipline.

## The Fundamental Principle

> "It is a fundamental principle of testing that you must know in advance the answer each test case is supposed to produce. If you don't, you are not testing; you are experimenting."

This distinction is critical:
- **Testing**: Known input, known expected output, compare
- **Experimenting**: Run it and see what happens

Experimenting has value during exploration. But it is not testing. Do not confuse the two.

## Boundary Testing

> "An effective way to test code is to exercise it at its natural boundaries."

### The Boundary Catalog

For every function, identify and test at these boundaries:

#### Numeric Boundaries

| Boundary | Test Values | What Breaks |
|----------|------------|-------------|
| Zero | `0`, `0.0` | Division, empty allocation, loop skip |
| One | `1`, `1.0` | Single iteration, trivial case |
| Negative | `-1`, `i32::MIN` | Sign errors, unsigned cast |
| Maximum | `i32::MAX`, `usize::MAX` | Overflow, allocation failure |
| Overflow | `i32::MAX + 1` | Wrapping, panic |
| Float edge | `f32::NAN`, `f32::INFINITY`, `-0.0` | Comparison, arithmetic |
| Off-by-one | `n-1`, `n`, `n+1` | Fence-post errors |

#### Collection Boundaries

| Boundary | Test Values | What Breaks |
|----------|------------|-------------|
| Empty | `[]`, `""`, `HashMap::new()` | Index, unwrap, iteration |
| Single element | `[x]`, `"a"` | Mid-point calculation, pairing |
| Two elements | `[x, y]` | Swap, comparison |
| Many identical | `[x, x, x, x]` | Deduplication, uniqueness |
| Maximum size | Largest expected input | Memory, performance |
| Pre-sorted | `[1, 2, 3, 4, 5]` | Sort optimization assumptions |
| Reverse-sorted | `[5, 4, 3, 2, 1]` | Worst case for some sorts |
| All same | `[3, 3, 3, 3]` | Partition, pivot selection |

#### String Boundaries

| Boundary | Test Values | What Breaks |
|----------|------------|-------------|
| Empty | `""` | Length check, indexing |
| Single char | `"a"` | Substring operations |
| Whitespace only | `"   "` | Trim, parse |
| Unicode | `"cafe\u{0301}"` (vs `"caf\u{00e9}"`) | String equality, length |
| Very long | 10,000+ chars | Buffer size, performance |
| Special chars | `"\0"`, `"\n"`, `"\\"` | Parsing, escaping |

### Boundary Test Pattern in Rust

```rust
#[cfg(test)]
mod tests {
    use super::*;

    // Test the function at every natural boundary

    #[test]
    fn empty_input() {
        assert_eq!(process(&[]), vec![]);
    }

    #[test]
    fn single_element() {
        assert_eq!(process(&[42]), vec![42]);
    }

    #[test]
    fn two_elements() {
        assert_eq!(process(&[3, 1]), vec![1, 3]);
    }

    #[test]
    fn already_sorted() {
        let input = vec![1, 2, 3, 4, 5];
        assert_eq!(process(&input), input);
    }

    #[test]
    fn reverse_sorted() {
        assert_eq!(process(&[5, 4, 3, 2, 1]), vec![1, 2, 3, 4, 5]);
    }

    #[test]
    fn all_identical() {
        assert_eq!(process(&[7, 7, 7]), vec![7, 7, 7]);
    }

    #[test]
    fn negative_values() {
        assert_eq!(process(&[-3, -1, -2]), vec![-3, -2, -1]);
    }

    #[test]
    fn max_values() {
        assert_eq!(process(&[i32::MAX, i32::MIN]), vec![i32::MIN, i32::MAX]);
    }
}
```

## Test As You Write

> "Write and test a big program in small pieces."

### The Incremental Testing Protocol

1. **Write the function signature and return type**
2. **Write the boundary tests BEFORE the implementation**
3. **Implement the simplest case (empty input)**
4. **Run tests - verify the empty case passes**
5. **Implement the general case**
6. **Run tests - verify all cases pass**
7. **Add edge cases discovered during implementation**

This is not TDD ideology - it is Kernighan's practical observation that testing after writing produces worse tests because you unconsciously avoid the cases your code doesn't handle.

### Test Scaffolds

Temporary programs that exercise code in isolation:

```rust
// Scaffold: verify triangle rasterization produces correct pixels
fn main() {
    let mut fb = vec![0u32; 100 * 100];
    let tri = Triangle::new(
        Vertex::new(50.0, 10.0, 0.5),
        Vertex::new(10.0, 90.0, 0.5),
        Vertex::new(90.0, 90.0, 0.5),
    );
    rasterize_triangle(&tri, &mut fb, 100, 100);

    // Count filled pixels - should be approximately area of triangle
    let filled = fb.iter().filter(|&&p| p != 0).count();
    let expected_area = 3200; // ~half of 80x80 bounding box
    assert!(
        (filled as i32 - expected_area).unsigned_abs() < 100,
        "Expected ~{expected_area} filled pixels, got {filled}"
    );
}
```

Test scaffolds are disposable. Write them, learn from them, promote the insights to real tests.

## Self-Checking Code

> "Write self-checking code. Leave checks in code for future use."

### Debug Assertions

Assertions that verify invariants during development but compile away in release:

```rust
fn binary_search(data: &[i32], target: i32) -> Option<usize> {
    // Precondition: data must be sorted
    debug_assert!(
        data.windows(2).all(|w| w[0] <= w[1]),
        "binary_search requires sorted input, got: {:?}",
        &data[..data.len().min(10)]
    );

    let mut lo = 0;
    let mut hi = data.len();

    while lo < hi {
        let mid = lo + (hi - lo) / 2;

        // Loop invariant: target is in data[lo..hi] if it exists
        debug_assert!(lo <= mid && mid < hi);

        match data[mid].cmp(&target) {
            Ordering::Less => lo = mid + 1,
            Ordering::Greater => hi = mid,
            Ordering::Equal => return Some(mid),
        }
    }

    // Postcondition: if returning None, target is truly not in data
    debug_assert!(
        !data.contains(&target),
        "binary_search returned None but target {target} exists in data"
    );

    None
}
```

### Where to Assert

| Location | What to Assert |
|----------|---------------|
| Function entry | Preconditions (input validity) |
| Loop body | Loop invariants |
| Function exit | Postconditions (output validity) |
| State transitions | Old state -> new state is valid |
| After unsafe blocks | Memory safety assumptions |

### Assertions vs Error Handling

| Use Assertions For | Use Error Handling For |
|--------------------|-----------------------|
| Programmer errors | User errors |
| Internal invariants | External input |
| "This should never happen" | "This might happen" |
| `debug_assert!` | `Result<T, E>` |
| Things within your control | Things outside your control |

## Stress Testing

> Run programs with random inputs at high volume to find edge cases.

### Random Input Generation

```rust
use rand::Rng;

#[test]
fn stress_test_sort() {
    let mut rng = rand::thread_rng();

    for _ in 0..10_000 {
        let len = rng.gen_range(0..100);
        let input: Vec<i32> = (0..len)
            .map(|_| rng.gen_range(i32::MIN..=i32::MAX))
            .collect();

        let mut result = input.clone();
        my_sort(&mut result);

        // Verify postconditions
        assert_eq!(result.len(), input.len(), "Length changed");
        assert!(
            result.windows(2).all(|w| w[0] <= w[1]),
            "Not sorted: input={input:?}"
        );
    }
}
```

### Property-Based Testing

Use `proptest` for systematic property verification:

```rust
use proptest::prelude::*;

proptest! {
    #[test]
    fn sort_preserves_length(ref v in prop::collection::vec(any::<i32>(), 0..100)) {
        let mut sorted = v.clone();
        my_sort(&mut sorted);
        prop_assert_eq!(sorted.len(), v.len());
    }

    #[test]
    fn sort_is_idempotent(ref v in prop::collection::vec(any::<i32>(), 0..100)) {
        let mut sorted1 = v.clone();
        my_sort(&mut sorted1);
        let mut sorted2 = sorted1.clone();
        my_sort(&mut sorted2);
        prop_assert_eq!(sorted1, sorted2);
    }
}
```

## Test Organization

### One Thing Per Test

Each test function should verify one behavior:

```rust
// BAD: Tests multiple things
#[test]
fn test_stack() {
    let mut s = Stack::new();
    assert!(s.is_empty());
    s.push(1);
    assert!(!s.is_empty());
    assert_eq!(s.pop(), Some(1));
    assert!(s.is_empty());
}

// GOOD: One behavior per test
#[test]
fn new_stack_is_empty() {
    assert!(Stack::<i32>::new().is_empty());
}

#[test]
fn push_makes_non_empty() {
    let mut s = Stack::new();
    s.push(1);
    assert!(!s.is_empty());
}

#[test]
fn pop_returns_last_pushed() {
    let mut s = Stack::new();
    s.push(1);
    assert_eq!(s.pop(), Some(1));
}

#[test]
fn pop_from_empty_returns_none() {
    assert_eq!(Stack::<i32>::new().pop(), None);
}
```

### Test Naming Convention

Name tests by what they verify, not what they do:

```rust
// BAD: Describes the action
#[test]
fn test_push_and_pop() { ... }

// GOOD: Describes the expected behavior
#[test]
fn pop_returns_elements_in_lifo_order() { ... }

#[test]
fn push_to_full_stack_returns_error() { ... }
```

## Automation

> "Automate everything: tests should run with one command."

### Rust Test Automation

```bash
# Run all tests
cargo test

# Run with output visible
cargo test -- --nocapture

# Run specific test
cargo test test_name

# Run tests matching pattern
cargo test boundary

# Run ignored (slow) tests
cargo test -- --ignored
```

### Continuous Testing

```bash
# Watch mode (cargo-watch)
cargo watch -x test

# Run on every save
cargo watch -x 'test -- --nocapture'
```

The goal: tests run automatically, constantly, without human intervention. If running tests requires remembering a command or navigating a GUI, the friction will cause them to be skipped.


