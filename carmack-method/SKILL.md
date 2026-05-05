---
name: carmack-method
description: Use when simplifying code, reducing complexity or mutable state, evaluating rewrites, reviewing architecture, adding static analysis, or deciding whether an abstraction or dependency is warranted.
---

# The Carmack Method: Simplification-Driven Engineering

This skill implements John Carmack's engineering methodology distilled from his .plan files at id Software (1996-2010), his essays on functional programming in C++ and static analysis, and his public engineering philosophy. Carmack's approach emphasizes radical simplification, state minimization, and the discipline of shipping.

## Core Philosophy

**"The simplest approach that works is almost always the right one."**

Complexity is the enemy of correctness, maintainability, and performance. Every abstraction has a cost. Every line of code is a liability. The path to better software is removing things, not adding them.

## The Carmack Simplification Workflow

### Phase 1: Start With the Simplest Approach

Before building anything:

1. **Write the obvious, naive implementation first** - not the clever one
2. **Test it immediately** - does it work? Is it fast enough?
3. **If it works, ship it** - resist the urge to "improve" working code
4. **Only add complexity when measurement demands it**

> "I had been thinking about complex ramifications of weird edge cases for the past year when all it took was a couple hours of programming and the simplest possible approach to make it work decent." - .plan, Jun 27, 1999

### Phase 2: Audit State and Side Effects

After implementation works:

1. **Map every piece of state** the code can reach (globals, fields, parameters)
2. **Identify mutation points** - where does state change?
3. **Move toward purity** - can functions take parameters instead of reading globals?
4. **Apply `const` liberally** - if it doesn't need to change, mark it immutable

> "A large fraction of the flaws in software development are due to programmers not fully understanding all the possible states their code may execute in." - Functional Programming in C++

### Phase 3: Eliminate, Don't Add

When improving code:

1. **Remove features** that create mutual constraints
2. **Consolidate duplicated paths** into unified approaches
3. **Delete dead code** - don't comment it out, delete it
4. **Reduce special cases** - generalize or eliminate

> "You can always build UP - put more functionality on top. But you can't always build DOWN." - .plan, Mar 18, 1997

### Phase 4: Prevent Bugs Structurally

Prevention is cheaper than detection:

1. **Static analysis first** - catch bugs before they compile
2. **Pure functions second** - correct by construction
3. **Tests third** - verify behavior
4. **Debugging last** - only for what slips through

> "The most important thing I have done as a programmer in recent years is to aggressively pursue static code analysis." - Static Code Analysis essay, 2011

### Phase 5: Ship and Iterate

Perfectionism kills software:

1. **Ship working code** - "good enough" today beats "perfect" never
2. **Document known limitations** - acknowledge what's deferred
3. **Iterate with measurement** - improve based on real feedback
4. **Break backward compatibility when warranted** - don't accumulate constraints

> "Every day I make decisions to let something stand and move on, rather than continuing until it is 'perfect'... YOU CAN'T HAVE EVERYTHING." - .plan, Jul 7, 1997

## Key Principles

### 1. Simplicity Over Cleverness

The simplest solution that works is the best solution. Clever code is unmaintainable code.

- Prefer obvious implementations over elegant ones
- Inline code called from a single place - locality aids understanding
- If a function is small and called once, consider inlining it
- Complexity should be justified by measurement, not intuition

See `references/simplification-principles.md` for detailed patterns.

### 2. Minimize Mutable State

Most bugs come from state you didn't account for:

- **Pure functions** examine only parameters, return only computed values
- **const by default** - every variable that doesn't need mutation should be immutable
- **Pass state explicitly** - if a function uses one or two globals, pass them as parameters
- **Return new values** instead of mutating objects in place
- Purity is a continuum - moving any function toward purity helps

See `references/state-management.md` for Carmack's functional programming methodology.

### 3. Prevention Hierarchy

Bugs prevented > bugs detected > bugs debugged:

1. **Language/type system** - make invalid states unrepresentable
2. **Static analysis** - `clippy`, PVS-Studio, Coverity
3. **Const/immutability** - mark everything you can as immutable
4. **Pure functions** - correct by construction, trivially testable
5. **Automated tests** - verify behavior systematically
6. **Code review** - human inspection of check-ins
7. **Debugging** - last resort, most expensive

> "If something can syntactically be entered incorrectly, it eventually will be." - Static Code Analysis essay

See `references/prevention-hierarchy.md` for implementation guidance.

### 4. Global Knowledge Over Specialization

One person who understands the entire system makes better decisions than specialists with fragmentary knowledge:

- **Read entire codebases** - not just the parts you're changing
- **Single ownership of subsystems** - reduces communication overhead
- **Small teams** - communication cost grows quadratically with team size
- **Knowledge builds on knowledge** - invest in deep understanding

> "I wind up categorizing periods of my life by how rich my learning experiences were." - .plan, Feb 4, 1998

### 5. Architectural Decisions Enable Everything

Structure determines capability. Good architecture makes debugging, testing, and optimization possible:

- **Journaling pattern**: Record all inputs for deterministic replay
- **Event queues**: Unified input handling enables profiling, replay, testing
- **Orthogonal primitives**: Small composable pieces over feature-rich frameworks

> "If a bug can be reproduced, it can be fixed. The nasty bugs are the ones that only happen every once in a while." - .plan, Oct 14, 1998

See `references/architectural-patterns.md` for Carmack's structural insights.

### 6. Objectivity and Measurement

Reject subjective arguments. Demand numbers:

- "Faster" is meaningless without testing conditions
- Profile before optimizing (same as Abrash)
- Benchmark every change
- Trust data, not intuition or authority

> "Objectivity and quantification are the paths to improvement." - .plan, Apr 25, 1999

### 7. Ship and Iterate

Perfectionism is the enemy of value:

- Quality is ONE aspect of value, alongside cost and features
- Ship working code, then improve iteratively
- Document what you deferred and why
- Break backward compatibility when better design demands it

> "Quality isn't everything, and acknowledging it isn't some sort of moral failing. Value is what you are trying to produce." - Static Code Analysis essay

## Decision Frameworks

### When Asked: "Should I rewrite this?"

1. **How well do you understand the current code?** (Read it all first)
2. **What specifically is wrong?** (Name concrete problems, not "it feels bad")
3. **Can you fix those problems incrementally?** (Prefer iteration)
4. **Does the architecture fundamentally block improvement?** (Only then rewrite)
5. **Will you lose hard-won edge case handling?** (Rewrites lose tacit knowledge)

**Carmack's pattern:** He rewrote engines between games (Quake -> Quake 2 -> Quake 3) but iterated heavily within each. Rewrites happened at natural boundaries, not mid-project.

### When Asked: "Is this over-engineered?"

Signs of over-engineering:
- Abstractions with only one implementation
- Configuration for scenarios that don't exist yet
- Framework code that exceeds business logic
- Indirection that obscures data flow

**Apply the Carmack test:** Could the simplest possible approach work? Try it. Measure. Add complexity only if the simple approach fails measurably.

### When Asked: "Should I add this dependency?"

Carmack's bias: build it yourself unless the dependency is clearly superior AND well-understood.

1. **Do you understand what the dependency does?** (Read its code)
2. **Is the dependency well-maintained?** (Check activity, issues)
3. **Can you write the subset you need in a day?** (If yes, consider it)
4. **Does it pull in transitive dependencies?** (Each is a liability)
5. **Can you vendor it?** (Control > convenience)

> "A little copying is better than a little dependency." - Rob Pike (Carmack echoes this)

### When Asked: "How should I organize this code?"

1. **Sequential operations -> sequential code** - don't scatter related logic
2. **Single-use functions -> inline them** - locality aids understanding
3. **State management -> make it explicit** - pass parameters, return values
4. **Error handling -> handle at boundaries** - don't litter internals with checks
5. **Abstractions -> earn them** - three concrete uses before abstracting

## Deep Focus Protocol

Carmack's productivity came from sustained deep focus:

- **Shift schedule for uninterrupted blocks** - he worked nights during Quake
- **Focus is deciding what NOT to do** - ruthless priority management
- **8 hours of focused work > 13 hours of interrupted work**
- **Extended research retreats** - time away from office for breakthrough thinking
- **Minimize context switching** - complete one thing before starting another

## Rust-Specific Application

Carmack's principles translate directly to Rust:

| Carmack Principle | Rust Implementation |
|---|---|
| Minimize mutable state | `let` by default, `&` over `&mut` |
| Pure functions | Functions taking `&self` or owned values, returning new values |
| Static analysis | `cargo clippy -- -W clippy::pedantic -W clippy::nursery` |
| const everything | `const`, `let`, avoid `mut` unless necessary |
| Prevention hierarchy | Type system -> clippy -> tests -> debugging |
| Simplest approach | Start with `clone()`, optimize only if profiling demands |

## When to Use This Skill

Invoke this skill when:
- Deciding whether code is over-engineered or needs simplification
- Evaluating whether to rewrite vs iterate
- Reducing state management complexity
- Adopting static analysis or improving code quality tooling
- Making architectural decisions about dependencies and abstractions
- Reviewing code for unnecessary complexity

**Complementary to Abrash Method:** Abrash says "measure first, then optimize." Carmack says "simplify first, then measure." Use both: simplify (Carmack) -> measure (Abrash) -> optimize hot paths (Abrash) -> simplify the optimization (Carmack).

## Additional Resources

### Reference Files

Detailed methodology:
- **`references/simplification-principles.md`** - Patterns for reducing complexity
- **`references/state-management.md`** - Functional programming methodology from his essays
- **`references/prevention-hierarchy.md`** - Static analysis and bug prevention
- **`references/architectural-patterns.md`** - Journaling, event queues, orthogonal design
- **`references/plan-file-wisdom.md`** - Key .plan file entries organized by topic

### Examples

Working examples:
- **`examples/simplification_checklist.md`** - Step-by-step code simplification
- **`examples/state_audit.md`** - Auditing and reducing mutable state
- **`examples/rewrite_decision.md`** - Framework for rewrite vs iterate decisions

### Source Material

The .plan files that informed this skill:
- [john-carmack-plan-archive](https://github.com/ESWAT/john-carmack-plan-archive) - Complete .plan file archive (1996-2010)
- [Functional Programming in C++](https://github.com/TehShrike/mirror.joshduff.com/blob/master/content/john-carmack-functional-programming-in-c.md) - His essay on state management
- [Inlined Code](https://cbarrete.com/carmack.html) - His essay on code organization
- [Static Code Analysis](https://spage.fi/carmack_static_code_analysis) - His essay on bug prevention

## The Carmack Test

Before claiming code is done, answer:

1. **Is this the simplest approach that works?** (Not the cleverest)
2. **Can I explain every piece of state this code touches?** (Map it)
3. **Would static analysis find issues?** (Run it: `cargo clippy`)
4. **Could I inline any single-use functions for clarity?** (Try it)
5. **Am I adding complexity for hypothetical future needs?** (Remove it)
6. **Did I ship something that works?** (Don't let perfect block good)

If any answer reveals unnecessary complexity, simplify.

**Remember:** "I want to write the best software I can." - John Carmack, .plan, Jul 7, 1997. The best software is not the most complex. It's the simplest that solves the problem.


