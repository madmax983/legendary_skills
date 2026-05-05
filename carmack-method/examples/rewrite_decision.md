# Rewrite vs Iterate Decision Framework

Based on Carmack's approach: he rewrote between games, iterated within them.

## The Decision Matrix

### Question 1: What's Specifically Wrong?

**If you can't name concrete problems, don't rewrite.**

- "It feels messy" -> Iterate (clean up incrementally)
- "The architecture prevents feature X" -> Consider rewrite
- "Performance is 10x too slow" -> Profile first (Abrash Method), then decide
- "Nobody understands it" -> Document first, then decide

### Question 2: Can You Fix It Incrementally?

**Try iteration first. It's lower risk.**

- Replace one module at a time
- Add adapters between old and new code
- Strangle the old code gradually

**Rewrite only when:** Incremental changes would take longer than rewriting AND you can't ship incremental improvements along the way.

### Question 3: Are You at a Natural Boundary?

**Good times to rewrite:**
- Between major versions
- After shipping a release (knowledge is fresh)
- When starting a new project that builds on old code

**Bad times to rewrite:**
- Mid-feature development
- Under deadline pressure
- When the old code is "annoying but working"

### Question 4: What Tacit Knowledge Will You Lose?

**Every rewrite loses edge case handling that was earned through bugs.**

Before rewriting:
1. Read the ENTIRE codebase being replaced
2. List every edge case, workaround, and special case
3. Write tests that capture these behaviors
4. Only then start the rewrite

Carmack's pattern: "We basically just ported the QC code to regular C for Q2 (it shows in the code)." He acknowledged the cost of not redesigning for the target's strengths.

### Question 5: Will You Carry Forward Lessons or Code?

**Carmack's pattern across engine generations:**

| What to carry forward | What to leave behind |
|---|---|
| Lessons learned | Specific implementations |
| Architectural patterns that worked | Accumulated compatibility shims |
| Test cases and edge cases | Dead code and unused features |
| Performance insights | Old optimization hacks |

## Decision Template

```markdown
## Rewrite Decision: [Module Name]

### Concrete Problems
1. [Specific problem with evidence]
2. [Specific problem with evidence]

### Can We Fix Incrementally?
- [ ] Tried approach A: [result]
- [ ] Tried approach B: [result]
- [ ] Incremental fixes estimated at: [time]
- [ ] Rewrite estimated at: [time]

### Natural Boundary?
- [ ] Between releases: [yes/no]
- [ ] Under deadline: [yes/no]
- [ ] Old code shipping and working: [yes/no]

### Tacit Knowledge Inventory
- [ ] Read entire module being replaced
- [ ] Listed N edge cases
- [ ] Written N tests capturing edge case behavior
- [ ] Documented N workarounds and their reasons

### Decision: [Rewrite / Iterate / Defer]

### Rationale
[Why this decision, with evidence]
```

## Carmack's Rule of Thumb

> Rewrite at generation boundaries. Iterate within generations.

If you're starting a fundamentally new thing: fresh start with accumulated wisdom.
If you're improving an existing thing: iterate, measure, ship.

