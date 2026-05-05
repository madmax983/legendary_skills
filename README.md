# Legendary Skills

Everyone has an "act like a senior engineer" prompt in their config. It's
fine, but it's vague: senior at what, senior how, optimizing for what?

These skills go narrower. Instead of one generic seniority prompt, you load
the specific engineer whose working habits match the task: Abrash when you're
optimizing, Bentley when you're picking an algorithm, Carmack when you're
cutting complexity, Kernighan when you're debugging. Four engineers with
distinctive, well-documented methods, packaged as agent-loadable skills you
can summon by task.

Each skill is a focused checklist distilled from how its namesake actually
worked, written for agents to follow.

## The Lineup

| Skill | Inspired By | Use When | Core Bias |
|---|---|---|---|
| `abrash-method` | Michael Abrash | Optimizing code, profiling, evaluating SIMD/GPU/parallel approaches, documenting optimization findings | Measure first. Optimize only the hot path. Document what was true. |
| `bentley-method` | Jon Bentley | Estimating feasibility, choosing algorithms or data structures, reasoning about invariants, verifying correctness | Define the real problem. Estimate before building. Pick the right structure. |
| `carmack-method` | John Carmack | Simplifying code, reducing state, evaluating rewrites, deciding whether an abstraction is warranted | Simplest working design. Less state. Remove before you add. |
| `kernighan-method` | Brian Kernighan | Debugging, improving readability, writing tests, boundary testing, explaining code | Reproduce first. Read before typing. Write code that is obvious to debug. |

## What Each One Catches

Every method targets a specific failure mode:

- **Abrash** - unmeasured performance assumptions becoming load-bearing.
- **Bentley** - effort spent solving the wrong problem.
- **Carmack** - accidental complexity compounding over time.
- **Kernighan** - debugging by guesswork instead of evidence.

## How They Fit Together

For broad work, run them in order:

1. **Bentley** - define the problem, estimate, pick the data structure.
2. **Kernighan** - write it clearly, test the boundaries, debug with evidence.
3. **Carmack** - remove accidental complexity.
4. **Abrash** - measure, optimize the hot path, document the result.

## Repository Layout

Each skill follows the same shape:

```text
skill-name/
  SKILL.md              # Required entry point and trigger metadata
  references/           # Deeper material, loaded only when needed
  examples/             # Worked examples and templates
  scripts/              # Optional helper scripts
```

Current inventory:

```text
abrash-method/    SKILL.md  examples/  references/  scripts/
bentley-method/   SKILL.md  references/
carmack-method/   SKILL.md  examples/  references/
kernighan-method/ SKILL.md  examples/  references/
```

## Design Intent

- Bentley: don't solve the wrong problem.
- Kernighan: don't guess while debugging.
- Carmack: don't let complexity compound.
- Abrash: don't optimize without measurement.

The shared rule: evidence before confidence.
