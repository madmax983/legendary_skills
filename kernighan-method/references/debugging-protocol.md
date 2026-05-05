# The Kernighan Debugging Protocol: Detailed Methodology

From *The Practice of Programming* (Kernighan & Pike, 1999), Chapter 5: Debugging. This protocol transforms debugging from guesswork into systematic investigation.

## The Core Insight

> "Debugging is twice as hard as writing the code in the first place. Therefore, if you write the code as cleverly as possible, you are, by definition, not smart enough to debug it."

This is not a joke. It is the most important insight in software engineering. It means:
- Write code below your maximum cleverness
- If you can't debug it, you wrote it too cleverly
- Clarity is a debugging prerequisite

## Phase 1: Reproduce

**Goal:** Make the bug happen on demand, every time.

### Reproduction Checklist

1. **Capture the exact failure**
   - What is the input?
   - What is the expected output?
   - What is the actual output?
   - What is the exact error message (copy it, don't paraphrase)?

2. **Minimize the reproduction**
   - Remove unrelated input data
   - Simplify the test case
   - Reduce to the smallest input that still fails

3. **Automate the reproduction**
   - Write a script or test that triggers the bug
   - One command, one button, one keystroke
   - The test should fail now and pass after the fix

4. **Handle intermittent bugs**
   - Increase the frequency: run in a loop, add stress
   - Log everything around the failure point
   - Look for race conditions, uninitialized memory, timing dependencies
   - If it happens 1 in 100 times, run it 1000 times

### Rust Reproduction Pattern

```rust
#[test]
fn reproduce_bug_123() {
    // Bug: function returns wrong result for empty input
    // Reported: user passed empty vec, got panic instead of empty result
    let input: Vec<i32> = vec![];
    let result = process_data(&input);  // Should not panic
    assert_eq!(result, vec![]);          // Expected: empty output
}
```

> "If you can't reproduce it, you can't fix it. Invest in reproduction first."

## Phase 2: Read

**Goal:** Understand the evidence before touching the code.

### The Reading Protocol

1. **Read the error message carefully**
   - Error messages are written by someone who knew what went wrong
   - Parse every word: file, line, variable, condition
   - "Index out of bounds: the len is 5 but the index is 5" tells you exactly what happened

2. **Examine the erroneous output**
   - What is wrong about it? Be specific
   - Is it slightly wrong (off-by-one) or completely wrong (wrong algorithm)?
   - Is it wrong for all inputs or just some?

3. **Reason backwards**
   - "What code could produce THIS specific wrong output?"
   - "If the output is 4 instead of 5, what subtracted 1?"
   - Work from the symptom to the cause

4. **Check the most recent change**
   - The bug is almost always in code you just changed
   - `git diff` is your first debugging tool
   - "What did I change since it last worked?"

### What to Read

| Source | What It Tells You |
|--------|------------------|
| Error message | The proximate cause |
| Stack trace | The execution path to failure |
| `git diff` | What changed recently |
| `git log` | When things changed |
| The failing test | The expected vs actual behavior |
| The function signature | The contract being violated |

## Phase 3: Divide and Conquer

**Goal:** Systematically halve the search space.

### Binary Search the Input

```
Input: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]  -> Bug
First half: [1, 2, 3, 4, 5]               -> No bug
Second half: [6, 7, 8, 9, 10]             -> Bug
[6, 7, 8]                                  -> No bug
[9, 10]                                    -> Bug
[9]                                         -> No bug
[10]                                        -> Bug!
```

The bug is triggered by the value 10, not by any combination. You found it in 5 steps instead of testing all 10 values.

### Binary Search the Code

```rust
fn complex_function(data: &[i32]) -> i32 {
    let step1 = transform(data);
    eprintln!("After step1: {:?}", step1);  // Checkpoint

    let step2 = filter(&step1);
    eprintln!("After step2: {:?}", step2);  // Checkpoint

    let step3 = aggregate(&step2);
    eprintln!("After step3: {:?}", step3);  // Checkpoint

    finalize(step3)
}
```

If `step2` output is correct but `step3` is wrong, the bug is in `aggregate()`. You narrowed it from 4 functions to 1.

### Binary Search the History

```bash
git bisect start
git bisect bad                  # Current commit is broken
git bisect good v1.0.0          # This version worked
# Git checks out middle commit
cargo test                       # Test it
git bisect good                  # or git bisect bad
# Repeat until git finds the exact commit
```

For N commits, `git bisect` finds the breaking change in log2(N) steps.

### Minimization Strategy

| What to Minimize | Method |
|-----------------|--------|
| Input data | Remove half, test, repeat |
| Code path | Comment out half, test, repeat |
| Dependencies | Remove one at a time |
| Configuration | Reset to defaults, add back one at a time |
| History | `git bisect` |

## Phase 4: Explain

**Goal:** Articulate the bug before fixing it.

### The Rubber Duck Method

Explain the code line by line to someone (or something) that can't respond:

1. "This function takes a slice of integers..."
2. "It iterates from 0 to length..." - Wait. To length, or to length minus one?
3. "It accesses element i..." - Is i ever equal to length?

The bug often reveals itself mid-explanation. The act of articulating forces precision.

### Hypothesis Testing

1. **State your hypothesis**: "I think the bug is caused by X"
2. **Make a prediction**: "If X is the cause, then Y should also be true"
3. **Test the prediction**: Add a print/assert that checks Y
4. **Evaluate**: Did the prediction hold?
   - Yes -> X is likely the cause, but verify with a fix
   - No -> Revise the hypothesis

### The Assumptions Audit

List every assumption the code makes, then verify each:

```
Assumption: input is sorted        -> Add: debug_assert!(input.windows(2).all(|w| w[0] <= w[1]));
Assumption: length > 0             -> Add: debug_assert!(!input.is_empty());
Assumption: values are positive    -> Add: debug_assert!(input.iter().all(|&x| x > 0));
Assumption: no duplicates          -> Add: assert_eq!(input.len(), input.iter().collect::<HashSet<_>>().len());
```

The violated assumption IS the bug.

## Phase 5: Fix

**Goal:** Fix the root cause, not the symptom.

### Root Cause vs Symptom

| Symptom Fix | Root Cause Fix |
|-------------|---------------|
| Add `if index < len` guard | Fix the loop bound calculation |
| Catch and ignore the exception | Prevent the invalid state |
| Add special case for empty input | Make the algorithm handle all sizes |
| Clamp the value to valid range | Fix the calculation that produces invalid values |

### Fix Verification

1. **The regression test passes** - the original bug is fixed
2. **All existing tests pass** - no regressions
3. **The same pattern elsewhere** - search for similar bugs

```bash
# After fixing an off-by-one in range(0, len):
# Search for the same pattern elsewhere
rg "0\.\..*\.len\(\)" src/
```

> "Don't stop at one bug. Similar bugs tend to come in clusters."

### The Fix Checklist

- [ ] Fix addresses root cause, not symptom
- [ ] Regression test added (fails without fix, passes with fix)
- [ ] All existing tests pass
- [ ] Searched for same bug pattern in related code
- [ ] Fix is minimal (no unrelated changes mixed in)

## Phase 6: Learn

**Goal:** Prevent this class of bug from recurring.

### Post-Bug Analysis

After every non-trivial bug, answer:

1. **How did this bug get introduced?**
   - Missing test? -> Add boundary tests
   - Unclear interface? -> Improve types/docs
   - Copy-paste error? -> Extract common function

2. **Could static analysis catch it?**
   - Clippy lint? -> Enable it
   - Type system? -> Use newtypes
   - Const correctness? -> Make more things immutable

3. **Could testing have caught it earlier?**
   - Missing boundary test? -> Add it
   - Missing integration test? -> Add it
   - Missing property test? -> Add it

4. **Is this a pattern?**
   - Off-by-one? -> Use iterators instead of manual indexing
   - Null/None handling? -> Use `Option` methods, not unwrap
   - Float comparison? -> Use epsilon-based comparison

### The Bug Journal

Maintain a brief log of significant bugs:

```markdown
## Bug: Off-by-one in tile binning (2024-02-10)
- **Symptom**: Last column of pixels not rendered
- **Root cause**: Loop used `<` instead of `<=` for tile boundary
- **Fix**: Changed `x < tile_end` to `x <= tile_end`
- **Prevention**: Added boundary test for last pixel in tile
- **Pattern**: Off-by-one at inclusive/exclusive boundaries
```

## Debugging Anti-Patterns

### Things That Waste Time

| Anti-Pattern | Why It Fails | Do This Instead |
|-------------|-------------|-----------------|
| Random code changes | No hypothesis, no learning | State hypothesis, test prediction |
| "It works now" (without understanding why) | The bug is still there | Explain the root cause |
| Blaming the compiler/OS/hardware | Almost never the actual cause | Assume your code is wrong |
| Adding defensive code everywhere | Hides bugs, adds complexity | Fix the source of bad data |
| Debugging by printf without a plan | Noise overwhelms signal | Strategic checkpoints at pipeline stages |
| Reverting to "known good" and rewriting | Loses the lesson | Find the specific change that broke it |

### Kernighan's Warning Signs

Stop and reconsider your approach if:
- You've been debugging for more than 30 minutes without new information
- You're making changes without understanding them
- You're adding complexity to fix a bug
- You can't explain the bug to someone in one sentence
- The fix is longer than the original code

> "The most effective debugging tool is still careful thought, coupled with judiciously placed print statements."


