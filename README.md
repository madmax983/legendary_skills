# Legendary Skills

Reusable engineering-method skills for Codex-style agents.

This repository packages four classic engineering disciplines as local skills:
performance measurement, algorithmic problem solving, simplification, and
systematic debugging. Each skill is meant to be loaded only when its trigger
matches the work at hand, then used as a focused operating procedure.

## Skills

| Skill | Use When | Core Bias |
|---|---|---|
| `abrash-method` | Optimizing code, profiling slow behavior, evaluating SIMD/GPU/parallel approaches, or documenting optimization findings | Measure first. Optimize only hot paths. Document wins and failures. |
| `bentley-method` | Estimating feasibility, choosing algorithms or data structures, reasoning about loop invariants, or verifying correctness | Define the right problem. Estimate before building. Pick the right algorithm. |
| `carmack-method` | Simplifying code, reducing state, evaluating rewrites, reviewing architecture, or deciding whether an abstraction is warranted | Prefer the simplest working design. Reduce mutable state. Remove before adding. |
| `kernighan-method` | Debugging failures, improving readability, writing tests, boundary testing, or explaining code | Reproduce first. Read before typing. Write code that is obvious to debug. |

## How They Fit Together

Use the methods as a sequence when the work is broad:

1. `bentley-method` - define the problem, estimate feasibility, choose the data structure or algorithm.
2. `kernighan-method` - write clear code, test boundaries, and debug with evidence.
3. `carmack-method` - remove accidental complexity and reduce state.
4. `abrash-method` - measure performance, optimize only the hot path, and document findings.

For narrow work, load only the skill that matches the current pressure. Using all
four at once is usually a sign the task needs a plan, not a bigger hammer.

## Repository Layout

Each skill follows the same shape:

```text
skill-name/
  SKILL.md              # Required entry point and trigger metadata
  references/           # Deeper material used only when needed
  examples/             # Worked examples and templates
  scripts/              # Optional helper scripts
```

Current inventory:

```text
abrash-method/
  SKILL.md
  examples/
  references/
  scripts/

bentley-method/
  SKILL.md
  references/

carmack-method/
  SKILL.md
  examples/
  references/

kernighan-method/
  SKILL.md
  examples/
  references/
```

## Installing

Copy or sync the desired skill directories into your Codex skills directory.
For example:

```powershell
Copy-Item -Recurse .\abrash-method "$env:USERPROFILE\.codex\skills\abrash-method"
Copy-Item -Recurse .\bentley-method "$env:USERPROFILE\.codex\skills\bentley-method"
Copy-Item -Recurse .\carmack-method "$env:USERPROFILE\.codex\skills\carmack-method"
Copy-Item -Recurse .\kernighan-method "$env:USERPROFILE\.codex\skills\kernighan-method"
```

If a destination already exists, review the diff first instead of blindly
overwriting it. Skill docs are executable process memory; stale copies become
quietly expensive.

## Maintenance Rules

Keep each skill focused and loadable:

- `SKILL.md` frontmatter uses only `name` and `description`.
- Descriptions start with `Use when...` and describe triggers, not the workflow.
- References in backticks, such as `references/example.md`, must point to files that exist.
- Keep personal project names, local paths, private notes, and work-specific context out of shared skills.
- Prefer ASCII punctuation so the docs render cleanly in terminals and shells.
- Add examples only when they teach a reusable pattern.
- Add scripts only when they save real repeated work.

## Verification

Run these checks before publishing or syncing changes:

```powershell
# Unsupported frontmatter or private/source references
rg -n "^version:|This skill should be used|Co-Authored-By|MEMORY\.md|your .*project|[A-Z]:\\Users\\[^\\]+" . --glob "!README.md"

# Non-ASCII characters in shareable docs/scripts
rg -nP "[^\x00-\x7F]" --glob "*.md" --glob "*.sh" .
```

Also scan any changed `SKILL.md` for references to missing files. A broken skill
link is a paper cut that future-you will discover at exactly the wrong hour.

## Design Intent

These skills are not biographies of famous engineers. They are practical,
agent-readable checklists distilled from durable engineering habits:

- Bentley prevents solving the wrong problem.
- Kernighan prevents guessing while debugging.
- Carmack prevents complexity from compounding.
- Abrash prevents performance work from becoming folklore.

The common thread is evidence before confidence.
