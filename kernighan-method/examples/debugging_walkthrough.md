# Debugging Walkthrough: Off-by-One in Tile Rendering

A step-by-step application of the Kernighan Debugging Protocol to a representative rendering bug.

## The Bug Report

"The rightmost column of pixels is missing when rendering triangles with the tile renderer, but the scanline renderer draws them correctly."

## Step 1: Reproduce

### Minimal reproduction:

```rust
#[test]
fn reproduce_missing_right_column() {
    let width = 64;  // Exactly 2 tiles of 32 pixels
    let height = 64;
    let mut fb_scanline = vec![0u32; width * height];
    let mut fb_tiled = vec![0u32; width * height];

    // Triangle that spans the full width
    let tri = Triangle::new(
        Vertex::new(32.0, 0.0, 0.5),   // Top center
        Vertex::new(0.0, 63.0, 0.5),   // Bottom left
        Vertex::new(63.0, 63.0, 0.5),  // Bottom right
    );

    scanline_render(&tri, &mut fb_scanline, width, height);
    tiled_render(&tri, &mut fb_tiled, width, height);

    // This assertion FAILS - the tiled renderer misses pixels
    assert_eq!(fb_scanline, fb_tiled);
}
```

**Result:** Test fails. The reproduction is automated and deterministic. One command: `cargo test reproduce_missing_right_column`.

## Step 2: Read

### Examine the evidence:

Compare the two framebuffers pixel by pixel:

```rust
for y in 0..height {
    for x in 0..width {
        let idx = y * width + x;
        if fb_scanline[idx] != fb_tiled[idx] {
            eprintln!("Mismatch at ({x}, {y}): scanline={:#X}, tiled={:#X}",
                fb_scanline[idx], fb_tiled[idx]);
        }
    }
}
```

**Output:**
```
Mismatch at (63, 32): scanline=0xFF0000, tiled=0x000000
Mismatch at (63, 33): scanline=0xFF0000, tiled=0x000000
... (all mismatches are at x=63)
```

**Observation:** All missing pixels are at `x = 63` - the last column. The tiled renderer draws `x = 0..62` but skips `x = 63`.

### Reason backwards:

"What would cause x=63 to be skipped?" The tile boundary is at x=32 and x=64. Pixel 63 is in the second tile (x=32..63). If the tile loop uses `x < tile_end` instead of `x <= tile_end`, it would skip the last pixel.

## Step 3: Divide and Conquer

### Hypothesis: The tile loop bound is exclusive when it should be inclusive.

Search for the tile rendering loop:

```rust
// In tile_renderer.rs
for x in tile_x_start..tile_x_end {  // <-- FOUND IT
    // render pixel at (x, y)
}
```

`tile_x_end` for the second tile is `64`, so `tile_x_start..tile_x_end` gives `32..64`, which includes `63`. That's correct...

Wait. Let's check how `tile_x_end` is calculated:

```rust
let tile_x_end = ((tile_col + 1) * TILE_SIZE).min(width);
```

For `tile_col = 1`, `TILE_SIZE = 32`, `width = 64`: `tile_x_end = 64.min(64) = 64`. That's correct too.

Let's check the scanline range *within* the tile:

```rust
let scan_x_start = scanline.x_start.max(tile_x_start);
let scan_x_end = scanline.x_end.min(tile_x_end);  // <-- HERE

for x in scan_x_start..scan_x_end {
```

`scanline.x_end` is `63` (the last filled pixel). `tile_x_end` is `64`. So `scan_x_end = 63.min(64) = 63`. The range becomes `scan_x_start..63`, which does NOT include pixel 63.

**But the scanline renderer uses:**

```rust
for x in scanline.x_start..=scanline.x_end {  // INCLUSIVE
```

The scanline renderer uses `..=` (inclusive range). The tile renderer uses `..` (exclusive range) but with the same end value. Off by one.

## Step 4: Explain

**The bug in one sentence:** The tile renderer uses an exclusive range (`..`) with `scanline.x_end`, but `x_end` represents the last filled pixel (inclusive), so the final pixel is always skipped.

**The root cause:** Mixed conventions. `scanline.x_end` means "the last pixel to fill" (inclusive), but the tile renderer treats it as "one past the last pixel" (exclusive).

**The violated assumption:** The tile renderer assumed `x_end` was exclusive because `tile_x_end` is exclusive. But `scanline.x_end` follows a different convention.

## Step 5: Fix

### Root cause fix (not symptom):

```rust
// BEFORE (buggy):
for x in scan_x_start..scan_x_end {

// AFTER (fixed):
for x in scan_x_start..=scan_x_end {
```

Or alternatively, make the convention consistent:

```rust
// Make scan_x_end exclusive to match tile_x_end convention:
let scan_x_end = (scanline.x_end + 1).min(tile_x_end);

for x in scan_x_start..scan_x_end {
```

### Verification:

```bash
cargo test reproduce_missing_right_column  # Now passes
cargo test                                  # All 58 tests pass
```

### Search for same bug elsewhere:

```bash
rg "scanline\.x_end" src/
# Check every usage - are they all consistent?
```

## Step 6: Learn

### Post-bug analysis:

1. **How was it introduced?** The tile renderer was written separately from the scanline renderer, and the range convention wasn't documented.

2. **Prevention:** Add a comment to the `Scanline` struct documenting the convention:
   ```rust
   struct Scanline {
       /// First pixel to fill (inclusive)
       x_start: i32,
       /// Last pixel to fill (inclusive)
       x_end: i32,
   }
   ```

3. **Structural prevention:** Consider using a `Range<i32>` (which is always exclusive) to make the convention unambiguous at the type level.

4. **Testing gap:** The original tile renderer tests used triangles that didn't touch tile boundaries. Added boundary-specific tests.

### Pattern recognized:

**Inclusive/exclusive boundary mismatch** - one of Kernighan's classic off-by-one categories. When two pieces of code use the same value with different inclusive/exclusive conventions, the boundary pixel is either skipped or drawn twice.

### Regression test added:

```rust
#[test]
fn tile_boundary_pixels_are_rendered() {
    // Triangle touching exact tile boundary at x=31, x=32
    // Verifies no pixels are skipped at tile edges
}
```

## Time Investment

| Phase | Time | Value |
|-------|------|-------|
| Reproduce | 5 min | High - automated reproduction for regression |
| Read | 3 min | High - identified the pattern (all x=63) |
| Divide | 10 min | High - found the exact line |
| Explain | 2 min | High - one-sentence explanation |
| Fix | 2 min | The fix itself was trivial |
| Learn | 5 min | High - prevents future boundary bugs |
| **Total** | **27 min** | Systematic approach found the root cause |

The temptation was to "just try `..=`" after seeing the pattern in step 2. But understanding *why* (mixed conventions) led to documenting the Scanline struct and searching for the same bug elsewhere - which is where the real value lies.

> "Most bugs are simple and can be found with simple techniques." - Kernighan


