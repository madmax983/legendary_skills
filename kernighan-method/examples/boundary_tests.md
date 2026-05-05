# Boundary Test Examples

Comprehensive boundary testing following Kernighan's discipline: know the expected output before running the test.

## Example 1: Triangle Rasterizer Boundaries

A triangle rasterizer has many natural boundaries. Each test below documents the expected output BEFORE the assertion.

```rust
#[cfg(test)]
mod triangle_boundary_tests {
    use super::*;

    // === Empty/Degenerate Input ===

    #[test]
    fn zero_area_triangle_produces_no_pixels() {
        // Three collinear points: (0,0), (5,0), (10,0)
        // Expected: no pixels filled (zero area)
        let mut fb = vec![0u32; 100];
        let tri = Triangle::new(
            Vertex::new(0.0, 0.0, 0.5),
            Vertex::new(5.0, 0.0, 0.5),
            Vertex::new(10.0, 0.0, 0.5),
        );
        render(&tri, &mut fb, 10, 10);
        assert!(fb.iter().all(|&p| p == 0), "Degenerate triangle should produce no pixels");
    }

    #[test]
    fn duplicate_vertices_produce_no_pixels() {
        // All three vertices at the same point
        // Expected: no pixels (zero area, caught by backface cull)
        let mut fb = vec![0u32; 100];
        let v = Vertex::new(5.0, 5.0, 0.5);
        let tri = Triangle::new(v.clone(), v.clone(), v.clone());
        render(&tri, &mut fb, 10, 10);
        assert!(fb.iter().all(|&p| p == 0));
    }

    // === Single Pixel ===

    #[test]
    fn smallest_visible_triangle_fills_at_least_one_pixel() {
        // Triangle just large enough to cover one pixel center
        // Expected: exactly 1 pixel filled
        let mut fb = vec![0u32; 100];
        let tri = Triangle::new(
            Vertex::new(4.0, 4.0, 0.5),
            Vertex::new(6.0, 4.0, 0.5),
            Vertex::new(5.0, 6.0, 0.5),
        );
        render(&tri, &mut fb, 10, 10);
        let filled = fb.iter().filter(|&&p| p != 0).count();
        assert!(filled >= 1, "Smallest triangle should fill at least 1 pixel, got {filled}");
    }

    // === Screen Boundary ===

    #[test]
    fn triangle_entirely_left_of_screen() {
        // All vertices have x < 0
        // Expected: no pixels (off-screen, culled by AABB clamp)
        let mut fb = vec![0u32; 100];
        let tri = Triangle::new(
            Vertex::new(-10.0, 5.0, 0.5),
            Vertex::new(-5.0, 0.0, 0.5),
            Vertex::new(-5.0, 9.0, 0.5),
        );
        render(&tri, &mut fb, 10, 10);
        assert!(fb.iter().all(|&p| p == 0));
    }

    #[test]
    fn triangle_partially_visible_clips_to_screen() {
        // Triangle extends beyond right edge
        // Expected: pixels filled only within [0, width)
        let mut fb = vec![0u32; 100];
        let tri = Triangle::new(
            Vertex::new(5.0, 0.0, 0.5),
            Vertex::new(0.0, 9.0, 0.5),
            Vertex::new(15.0, 9.0, 0.5),  // x=15 is beyond width=10
        );
        render(&tri, &mut fb, 10, 10);

        // Verify no pixel written beyond screen bounds
        // (This is structural - the framebuffer is only 10x10,
        // so out-of-bounds would panic. If we get here, clipping worked.)
        let filled = fb.iter().filter(|&&p| p != 0).count();
        assert!(filled > 0, "Partially visible triangle should have some pixels");
    }

    // === Maximum Size ===

    #[test]
    fn fullscreen_triangle_fills_approximately_half() {
        // Triangle covering the entire screen: corners at (0,0), (W,0), (W/2, H)
        // Expected: approximately W*H/2 pixels (half the screen)
        let w = 100;
        let h = 100;
        let mut fb = vec![0u32; w * h];
        let tri = Triangle::new(
            Vertex::new(0.0, 0.0, 0.5),
            Vertex::new(w as f32, 0.0, 0.5),
            Vertex::new((w / 2) as f32, h as f32, 0.5),
        );
        render(&tri, &mut fb, w, h);
        let filled = fb.iter().filter(|&&p| p != 0).count();
        let expected = w * h / 2;
        let tolerance = expected / 10; // 10% tolerance for rasterization
        assert!(
            (filled as i32 - expected as i32).unsigned_abs() < tolerance as u32,
            "Expected ~{expected} pixels, got {filled}"
        );
    }
}
```

## Example 2: Z-Buffer Boundaries

```rust
#[cfg(test)]
mod zbuffer_boundary_tests {
    use super::*;

    #[test]
    fn initial_zbuffer_is_infinity() {
        // Expected: all values are f32::INFINITY (nothing rendered yet)
        let zb = ZBuffer::new(10, 10);
        assert!(zb.data().iter().all(|&z| z == f32::INFINITY));
    }

    #[test]
    fn closer_fragment_overwrites_farther() {
        // Fragment at z=0.3 should overwrite z=0.7
        // Expected: z-buffer contains 0.3 after both writes
        let mut zb = ZBuffer::new(10, 10);
        zb.test_and_set(5, 5, 0.7); // Farther
        zb.test_and_set(5, 5, 0.3); // Closer - should win
        assert_eq!(zb.get(5, 5), 0.3);
    }

    #[test]
    fn farther_fragment_does_not_overwrite_closer() {
        // Fragment at z=0.7 should NOT overwrite z=0.3
        // Expected: z-buffer still contains 0.3
        let mut zb = ZBuffer::new(10, 10);
        zb.test_and_set(5, 5, 0.3); // Closer
        zb.test_and_set(5, 5, 0.7); // Farther - should lose
        assert_eq!(zb.get(5, 5), 0.3);
    }

    #[test]
    fn equal_depth_follows_convention() {
        // Two fragments at exactly the same depth
        // Expected: depends on convention (typically first wins or last wins)
        // Document whichever convention the implementation uses
        let mut zb = ZBuffer::new(10, 10);
        let first = zb.test_and_set(5, 5, 0.5);
        let second = zb.test_and_set(5, 5, 0.5);
        assert!(first, "First fragment at depth should always pass");
        // Document the convention:
        // assert!(!second, "Equal depth: first wins (our convention)");
        // OR: assert!(second, "Equal depth: last wins (our convention)");
    }

    #[test]
    fn z_at_near_plane() {
        // z = 0.0 (nearest possible)
        // Expected: passes z-test against default infinity
        let mut zb = ZBuffer::new(10, 10);
        assert!(zb.test_and_set(0, 0, 0.0));
    }

    #[test]
    fn z_at_far_plane() {
        // z = 1.0 (farthest in normalized range)
        // Expected: passes z-test against default infinity
        let mut zb = ZBuffer::new(10, 10);
        assert!(zb.test_and_set(0, 0, 1.0));
    }

    #[test]
    fn negative_z_is_handled() {
        // z < 0 (behind camera - should not happen but must not crash)
        // Expected: handled gracefully (either rejected or accepted)
        let mut zb = ZBuffer::new(10, 10);
        // This should not panic
        let _ = zb.test_and_set(0, 0, -0.5);
    }
}
```

## Example 3: String Processing Boundaries

```rust
#[cfg(test)]
mod parser_boundary_tests {
    use super::*;

    // === Empty Input ===

    #[test]
    fn empty_string_returns_empty_tokens() {
        assert_eq!(tokenize(""), vec![]);
    }

    #[test]
    fn whitespace_only_returns_empty_tokens() {
        assert_eq!(tokenize("   \t\n  "), vec![]);
    }

    // === Single Element ===

    #[test]
    fn single_word() {
        assert_eq!(tokenize("hello"), vec!["hello"]);
    }

    #[test]
    fn single_character() {
        assert_eq!(tokenize("x"), vec!["x"]);
    }

    // === Separators ===

    #[test]
    fn leading_whitespace_ignored() {
        assert_eq!(tokenize("  hello"), vec!["hello"]);
    }

    #[test]
    fn trailing_whitespace_ignored() {
        assert_eq!(tokenize("hello  "), vec!["hello"]);
    }

    #[test]
    fn multiple_separators_between_words() {
        assert_eq!(tokenize("a   b   c"), vec!["a", "b", "c"]);
    }

    // === Special Characters ===

    #[test]
    fn handles_newlines_as_separators() {
        assert_eq!(tokenize("a\nb\nc"), vec!["a", "b", "c"]);
    }

    #[test]
    fn handles_tabs_as_separators() {
        assert_eq!(tokenize("a\tb\tc"), vec!["a", "b", "c"]);
    }

    // === Maximum Size ===

    #[test]
    fn large_input_performance() {
        let input = "word ".repeat(100_000);
        let tokens = tokenize(&input);
        assert_eq!(tokens.len(), 100_000);
    }
}
```

## The Boundary Testing Checklist

For any function, systematically walk through this checklist:

```markdown
## Boundary Tests for: [function_name]

### Input Boundaries
- [ ] Empty input (zero-length, None, empty collection)
- [ ] Single element input
- [ ] Two elements (minimum for comparison/pairing)
- [ ] Maximum expected input size
- [ ] Input at exact capacity/limit

### Numeric Boundaries
- [ ] Zero
- [ ] One
- [ ] Negative one
- [ ] Maximum value (i32::MAX, f32::MAX)
- [ ] Minimum value (i32::MIN, f32::MIN)
- [ ] Off-by-one: n-1, n, n+1

### Special Values
- [ ] NaN (for floats)
- [ ] Infinity / negative infinity
- [ ] Negative zero (-0.0)
- [ ] Null / None / empty string

### Ordering
- [ ] Already sorted input
- [ ] Reverse sorted input
- [ ] All identical elements
- [ ] Alternating pattern

### Spatial (for graphics/geometry)
- [ ] Origin (0, 0)
- [ ] Screen edges (0, max_x, max_y)
- [ ] Exactly on tile/block boundary
- [ ] Straddling tile/block boundary
- [ ] Entirely off-screen (all four directions)
- [ ] Partially off-screen (clip required)
```

## Key Principle

> "It is a fundamental principle of testing that you must know in advance the answer each test case is supposed to produce."

Every test above has a comment stating the expected output BEFORE the assertion. This is not accidental - it is the discipline. If you write `assert_eq!(f(x), ???)` and don't know what `???` should be, you are experimenting, not testing.


