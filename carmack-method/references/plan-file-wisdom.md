# .plan File Wisdom: Key Entries Organized by Topic

Selected entries from John Carmack's .plan files (1996-2010), organized by engineering principle. Source: [john-carmack-plan-archive](https://github.com/ESWAT/john-carmack-plan-archive).

## On Simplicity

**Jun 27, 1999:**
> "I had been thinking about complex ramifications of weird edge cases for the past year when all it took was a couple hours of programming and the simplest possible approach to make it work decent."

**Lesson:** Stop overthinking. Write the simple version. Test it. You'll be surprised how often it's good enough.

**Mar 26, 1998:**
> "I am much more willing to spend my time on an elegant extension that has multiple uses, rather than adding API bulk for specific features."

**Lesson:** Favor composable primitives over feature-rich APIs.

## On Code Quality

**Jul 7, 1997:**
> "I want to write the best software I can."

> "Every day I make decisions to let something stand and move on, rather than continuing until it is 'perfect'... YOU CAN'T HAVE EVERYTHING."

**Lesson:** Aspire to the best, accept the real. Ship working code, iterate.

**Apr 24, 1996:**
> "allways test demos and savegames after a net change!"

**Lesson:** Know your regression vectors. Test them religiously.

## On Measurement and Objectivity

**Apr 25, 1999:**
> "Objectivity and quantification are the paths to improvement."

> "Faster, when qualified with testing conditions, is objective."

**Lesson:** Reject subjective arguments about code quality. Demand numbers.

**Jan 10, 1999:**
> "I wish Apple would stop quoting Bytemarks. I need to actually look at the contents of that benchmark."

**Lesson:** Don't trust benchmarks you haven't understood. Examine the methodology.

## On Team Size and Knowledge

**Jul 7, 1997 and Aug 25, 1997:**
Carmack maintained "global scope of knowledge" across the entire codebase. He argued that problem-splitting, communication overhead, and entropy mean teams have diminishing returns.

**Lesson:** One person with full context beats multiple specialists with fragmentary knowledge. Communication cost is O(n^2).

## On Technology Decisions

**Mar 18, 1997:**
> "Win32 rules the world."

Despite preferring NeXTSTEP personally, Carmack developed on Windows NT because it reached more users. He didn't let ideology override pragmatism.

**Lesson:** Choose technology based on results, not feelings.

**Nov 3, 1998:**
When choosing interpreted ANSI C over binary DLLs for Quake 3 mods, Carmack chose security and portability over performance because "the benefits of a standard language outweigh the benefits."

**Lesson:** Performance isn't the only consideration. Security, portability, and maintainability matter too.

## On Breaking Backward Compatibility

**Mar 18, 1997:**
> "You can allways build UP - put more functionality on top of a dll, but you can't allways build DOWN."

**Jun 8, 1998:**
He abandoned the Quake 2 networking model entirely for Quake 3 because "the networking architecture for Quake 2 was just not the right thing," despite its success.

**Lesson:** Don't accumulate constraints. Break compatibility when better design demands it - but do it deliberately, at natural boundaries.

## On Architecture Enabling Debugging

**Oct 14, 1998:**
Recording all inputs (time, keystrokes, network packets) transforms a real-time application into a batch process, enabling:
- Transient flaw reproduction
- Accurate profiling without instrumentation overhead
- Deterministic replay for conditional breakpoints

> "If a bug can be reproduced, it can be fixed. The nasty bugs are the ones that only happen every once in a while."

**Lesson:** Architectural decisions enable or disable entire classes of debugging capabilities. The journaling pattern made an entire class of bugs fixable.

## On Debugging Methodology

**Aug 16, 1999:**
When tracking a non-deterministic crash in compiled VM code:
> "What I wound up eventually doing was to make gigantic log files of all system call interactions and compare the compiled code against identical runs with the interpreter."

**Lesson:** Systematic comparison beats random guessing. Create controlled experiments to isolate bugs.

**Apr 24, 1996:**
> "identified the hang is in the sound mixing loop never exiting"

**Lesson:** Patient, logical decomposition. Name the specific function. Don't guess.

## On Performance

**Sep 10, 1998:**
When profiling SMP OpenGL:
> "I was appalled: it was taking 12 msec to fill the queue, and 17 msec to read it out."

**Lesson:** Measurement reveals surprises. Don't assume communication is free.

**Jun 8, 1998:**
> "When you miss by a tiny little bit, the drop from 60 to 30 fps is extremely noticeable."

**Lesson:** Performance targets should be robust, not fragile. Aim for margins, not thresholds.

**May 22, 1999:**
> "A multi-threaded program will always have somewhat lower throughput when running on a single CPU than a single threaded program."

**Lesson:** Threading has overhead. Don't add it because it's fashionable. Add it when measurement shows it helps.

## On Learning

**Feb 4, 1998:**
> "I wind up categorizing periods of my life by how rich my learning experiences were."

> "Knowledge builds on knowledge."

**Lesson:** Learning compounds. Invest in understanding. The most productive periods are the ones with deepest learning.

**Jan 11, 1998:**
Extended research retreats without office distractions enabled breakthrough thinking. He framed this not as vacation but as necessary cognitive work.

**Lesson:** Deep thinking requires uninterrupted time. Protect it.

## On Handling Complexity

**May 17, 1998:**
When confronting duplicated text input handling across console, chat, and menus: "A big mess." His solution was consolidating into a unified, generalized approach.

**Lesson:** Duplicated paths are worse than duplicated code. Consolidate.

**Feb 22, 1998:**
> "We basically just ported the QC code to regular C for Q2 (it shows in the code)."

**Lesson:** Porting code between paradigms without redesigning for the new paradigm creates technical debt. Acknowledge it.

## On Shipping

**Throughout 1996-1997:**
Repeated entries show: "RELEASE QTEST1", "RELEASE v1.01", "RELEASE v1.06". Each is a discrete, version-controlled event.

**Lesson:** Shipping is a decision, not an accident. Mark it. Own it.

**1997:**
> "Other things have risen to the top of the priority queue."

Carmack repeatedly noted incomplete features, explicitly documenting deferred work (spectator modes, client-side demo recording, multi-processor support).

**Lesson:** Acknowledge what you're NOT doing. Explicit deferral is better than silent neglect.

## On Ego and Community

**Aug 25, 1997:**
Carmack apologized for competitive posturing in .plan files, recognizing that inflammatory commentary creates destructive tribal loyalty rather than advancing the craft.

**Lesson:** Separate personal achievement from denigrating others' work. The craft matters more than the craftsman.

## On Software Engineering Philosophy

**2000 .plan:**
> "So much of development is about willingly trading theoretical efficiency for quicker, more robust development. We don't code overlays in assembly language any more."

**Lesson:** The state of the art moves. Practices that were essential become obsolete. Adapt.

**2000 .plan (quoting Jim Blinn):**
> "Making sure you have made an even number of sign errors."

**Lesson:** Sometimes empirical tinkering works better than formal correctness. Both have their place.

## Synthesis: The Carmack Engineering Character

Reading 14 years of .plan files reveals a consistent character:

1. **Outcome-obsessed but not reckless** - celebrates wins, openly documents failures
2. **Empirical, not ideological** - measures everything, trusts data over authority
3. **Intellectually humble** - revises positions when evidence demands it
4. **Relentlessly iterative** - 5-10 fixes per day, stacked systematically
5. **Transparent about trade-offs** - acknowledges what's deferred, what's imperfect
6. **Learning-oriented** - categorizes life by richness of learning
7. **Simplification-driven** - removes before adding, consolidates before proliferating

The .plan files are not just an engineering record. They're a demonstration that the best engineering is characterized by discipline, humility, and relentless improvement - not cleverness.



