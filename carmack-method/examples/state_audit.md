# State Audit Example

Auditing and reducing mutable state in a rendering module, following Carmack's methodology.

## Before: High State Surface

```rust
struct Renderer {
    // Mutable state: 8 fields
    framebuffer: Vec<u32>,           // Written every frame
    zbuffer: Vec<f32>,               // Written every frame
    camera: Camera,                   // Modified by input
    triangles: Vec<Triangle>,         // Modified by scene loading
    lights: Vec<Light>,               // Modified by scene loading
    frame_count: u64,                 // Incremented every frame
    last_frame_time: Duration,        // Updated every frame
    stats: RenderStats,               // Updated every frame
}

impl Renderer {
    fn render_frame(&mut self) {
        // Reads: camera, triangles, lights
        // Writes: framebuffer, zbuffer, frame_count, last_frame_time, stats
        // Side effects: None
        //
        // STATE SURFACE: 8 mutable fields accessible
        // BUG RISK: High (any method could mutate any field)

        self.framebuffer.fill(0);
        self.zbuffer.fill(f32::INFINITY);

        for tri in &self.triangles {
            self.render_triangle(tri);  // Can access ALL of self
        }

        self.frame_count += 1;
        self.last_frame_time = /* ... */;
        self.stats.triangles_rendered = self.triangles.len();
    }

    fn render_triangle(&mut self, tri: &Triangle) {
        // Has access to ALL 8 fields via &mut self
        // But only needs: camera, lights, framebuffer, zbuffer
        // This is Carmack's "not understanding all possible states"
    }
}
```

**State audit result:**
- `render_triangle` can access 8 mutable fields
- Only needs 4 (camera, lights, framebuffer, zbuffer)
- 4 unnecessary state dependencies = 4 potential sources of bugs

## After: Reduced State Surface

```rust
struct Renderer {
    framebuffer: Vec<u32>,
    zbuffer: Vec<f32>,
}

struct Scene {
    triangles: Vec<Triangle>,
    lights: Vec<Light>,
}

struct FrameStats {
    frame_count: u64,
    frame_time: Duration,
    triangles_rendered: usize,
}

impl Renderer {
    /// Render a frame. Takes scene and camera by reference (read-only).
    /// Returns stats (new value, not mutation).
    fn render_frame(
        &mut self,          // Only framebuffer + zbuffer are mutable
        scene: &Scene,      // Read-only: triangles and lights
        camera: &Camera,    // Read-only: camera position
    ) -> FrameStats {
        self.framebuffer.fill(0);
        self.zbuffer.fill(f32::INFINITY);

        for tri in &scene.triangles {
            // render_triangle can only access what it's given
            render_triangle(
                tri,
                camera,
                &scene.lights,
                &mut self.framebuffer,
                &mut self.zbuffer,
            );
        }

        // Return stats as new value (pure output)
        FrameStats {
            frame_count: 0,  // Caller tracks this
            frame_time: Duration::ZERO,  // Caller measures this
            triangles_rendered: scene.triangles.len(),
        }
    }
}

/// Pure-ish function: only writes to framebuffer and zbuffer
fn render_triangle(
    tri: &Triangle,
    camera: &Camera,
    lights: &[Light],
    framebuffer: &mut [u32],
    zbuffer: &mut [f32],
) {
    // STATE SURFACE: 2 mutable parameters (framebuffer, zbuffer)
    // + 3 read-only parameters (tri, camera, lights)
    //
    // Cannot accidentally modify: frame_count, stats, triangles, etc.
    // BUG RISK: Much lower (limited state access)
}
```

**State audit result after simplification:**
- `render_triangle` can access 2 mutable parameters (was 8)
- All inputs are explicit in the function signature
- Stats are returned as a value, not mutated in place
- Scene data is read-only (cannot be accidentally modified during rendering)

## Reduction Summary

| Metric | Before | After | Improvement |
|--------|--------|-------|-------------|
| Mutable fields accessible to `render_triangle` | 8 | 2 | 75% reduction |
| Hidden state dependencies | 4 | 0 | 100% elimination |
| State mutation points | 6 | 2 | 67% reduction |
| Testability | Hard (need full Renderer) | Easy (pass parameters) | Dramatically improved |

## Key Principle Applied

> "If a function only references a piece or two of global state, it is probably wise to consider passing it in as a variable." - Carmack

By making `render_triangle` a free function with explicit parameters instead of a method on `Renderer`, we made its state dependencies visible and minimized its mutation surface.


