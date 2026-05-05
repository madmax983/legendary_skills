# The Elements of Programming Style: Complete Rules

From *The Elements of Programming Style* by Brian W. Kernighan and P.J. Plauger (1974, 2nd ed. 1978). These 77 rules distill decades of programming wisdom into actionable guidance.

## Expression

1. Write clearly - don't be too clever.
2. Say what you mean, simply and directly.
3. Use library functions whenever feasible.
4. Avoid temporary variables.
5. Write clearly - don't sacrifice clarity for "efficiency."
6. Let the machine do the dirty work.
7. Replace repetitive expressions by calls to a common function.
8. Parenthesize to avoid ambiguity.
9. Choose variable names that won't be confused.
10. Avoid unnecessary branches.
11. If a logical expression is hard to understand, try transforming it.
12. Choose a data representation that makes the program simple.
13. Write first in easy-to-understand pseudo language; then translate into whatever language you have to use.
14. Modularize. Use subroutines.
15. Use the good features of a language; avoid the bad ones.
16. Don't use conditional branches as a substitute for a logical expression.
17. Use the "telephone test" for readability.

## Control Structure

18. Don't use goto statements. (Or the equivalent in your language.)
19. Don't patch bad code - rewrite it.
20. Write and test a big program in small pieces.
21. Use recursive procedures for recursively-defined data structures.
22. Test input for plausibility and validity.
23. Make sure input doesn't violate the limits of the program.
24. Terminate input by end-of-file marker, not by count.
25. Identify bad input; recover if possible.
26. Make input easy to prepare and output self-explanatory.
27. Use uniform input formats.
28. Make input easy to proofread.
29. Use self-identifying input. Allow defaults. Echo both on output.
30. Make sure all variables are initialized before use.
31. Don't stop at one bug.
32. Use debugging compilers.
33. Watch out for off-by-one errors.
34. Take care to branch the right way on equality.
35. Be careful when a loop exits to the same place from the middle and the bottom.
36. Make sure your code does "nothing" gracefully.
37. Test programs at their boundary values.
38. Check some answers by hand.
39. 10.0 times 0.1 is hardly ever 1.0.
40. Don't compare floating point numbers solely for equality.

## Program Structure

41. Make the coupling between modules visible.
42. Each module should do one thing well.
43. Make sure every module hides something.
44. Let the data structure the program.
45. Don't stop with your first draft.
46. Modularize - use subroutines.
47. Make the coupling between modules visible.
48. Each module should do one thing well.
49. Make sure every module hides something.

## Input and Output

50. Test input for validity and plausibility.
51. Make sure input cannot violate the limits of the program.
52. Terminate input by end-of-file or marker, not by count.
53. Identify bad input; recover if possible.
54. Treat end of file conditions in a uniform manner.
55. Make input easy to prepare and output self-explanatory.
56. Use uniform input formats.
57. Make input easy to proofread.
58. Use free-form input when possible.
59. Use self-identifying input. Allow defaults. Echo both on output.
60. Localize input and output in subroutines.

## Common Blunders

61. Make sure all variables are initialized before use.
62. Don't stop at one bug.
63. Use debugging compilers.
64. Initialize constants with DATA statements or INITIAL attributes; initialize variables with executable code.
65. Watch out for off-by-one errors.
66. Take care to branch the right way on equality.
67. Avoid multiple exits from loops.
68. Make sure your code "does nothing" gracefully.
69. Test programs at their boundary values.
70. Program defensively.
71. Check some answers by hand.
72. 10.0 times 0.1 is hardly ever 1.0.
73. Don't compare floating-point numbers solely for equality.

## Efficiency

74. Make it right before you make it faster.
75. Make it clear before you make it faster.
76. Don't sacrifice clarity for small gains in "efficiency."
77. Let your compiler do the simple optimizations.
78. Don't strain to re-use code; reorganize instead.
79. Make sure special cases are truly special.
80. Keep it simple to make it faster.
81. Don't diddle code to make it faster - find a better algorithm.
82. Instrument your programs. Measure before making "efficiency" changes.

## Documentation

83. Make sure comments and code agree.
84. Don't just echo the code with comments - make every comment count.
85. Don't comment bad code - rewrite it.
86. Use variable names that mean something.
87. Use statement labels that mean something.
88. Format a program to help the reader understand it.
89. Document your data layouts.
90. Don't over-comment.

## Application to Rust

Many of these rules map directly to Rust idioms:

| Rule | Rust Translation |
|------|-----------------|
| Use library functions (3) | Use `std` and crates from crates.io |
| Avoid temporary variables (4) | Use method chaining and iterators |
| Parenthesize for clarity (8) | Explicit precedence, even when unnecessary |
| Choose good names (9) | `snake_case`, descriptive at scope level |
| Modularize (14, 46) | Modules, crates, trait boundaries |
| Test at boundary values (37, 69) | `#[test]` with edge cases |
| Off-by-one errors (33, 65) | Use iterators (avoid manual indexing) |
| Don't compare floats for equality (40, 73) | `f32::EPSILON`, `approx` crate |
| Make it right first (74) | Get `cargo test` passing, then optimize |
| Instrument programs (82) | `criterion`, `flamegraph`, `perf` |
| Don't echo code in comments (84) | Rustdoc with examples, not line-by-line commentary |

## The Meta-Rule

The overarching principle behind all rules:

> "Clarity is the most important single attribute of a program."

Every rule serves this principle. When rules conflict, choose the option that produces clearer code.


