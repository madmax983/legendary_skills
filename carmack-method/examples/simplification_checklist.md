# Simplification Checklist

Step-by-step guide to simplifying existing code using the Carmack Method.

## Before Starting

- [ ] Read the entire module/file you're simplifying (Carmack reads whole codebases)
- [ ] Ensure test coverage exists (don't simplify untested code)
- [ ] Create a branch or checkpoint (simplification should be reversible)

## Phase 1: Audit State

- [ ] List every mutable variable in the hot path
- [ ] List every global/static state the code touches
- [ ] List every side effect (IO, mutation, logging)
- [ ] For each mutable variable: can it be immutable?
- [ ] For each global: can it be passed as a parameter?
- [ ] For each side effect: can it be pushed to the boundary?

## Phase 2: Identify Unnecessary Complexity

- [ ] Find traits/interfaces with only one implementation -> remove the trait
- [ ] Find functions called from exactly one place -> consider inlining
- [ ] Find configuration options always set to the same value -> hardcode
- [ ] Find commented-out code -> delete (git remembers)
- [ ] Find TODO/FIXME older than 6 months -> resolve or remove
- [ ] Find generic parameters that are always the same concrete type -> specialize

## Phase 3: Consolidate Duplicates

- [ ] Find similar-but-different functions -> unify with parameters
- [ ] Find repeated match/if-else chains -> extract common pattern
- [ ] Find duplicated error handling -> centralize
- [ ] Find copy-pasted code blocks -> extract IF used 3+ times

## Phase 4: Simplify Data Flow

- [ ] Trace data from input to output - can any transformations be eliminated?
- [ ] Find intermediate data structures that exist only for passing between functions -> inline
- [ ] Find Builder patterns used to construct simple objects -> use constructors
- [ ] Find chains of `.map().filter().map()` -> can the chain be shorter?

## Phase 5: Verify

- [ ] All tests still pass
- [ ] `cargo clippy -- -W clippy::pedantic` passes
- [ ] `cargo fmt` applied
- [ ] Code does the same thing, simpler
- [ ] No behavior changes (simplification != refactoring)

## Red Flags: When to Stop Simplifying

- Tests start failing -> you're changing behavior, not simplifying
- You're adding new abstractions to "simplify" -> that's complicating
- The simplified version is harder to understand -> revert
- You're optimizing performance -> use the Abrash Method instead


