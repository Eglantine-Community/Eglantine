# Predicting first-use graphics recipes at program registration

The strict rule found one qualifying slow compile in the whole-pipeline capture and none in the older GPL capture. An empty-oracle rule never offered a recipe. These results favor measuring registration lead and looking for earlier exact draw state before enabling speculative driver builds.

## Held-out evaluation

The sources were chronological snapshots. The pilot observations preceded the whole-pipeline trial. A separately captured, screenshot-verified GPL run on Mario Bros. Circuit also preceded the whole-pipeline trial. The cold-retry observations preceded the older pilot. All sources identify the same title and game build. The whole-pipeline and GPL host cache profiles differ. These captures do not establish cross-title or cross-game-build behavior.

The join checks disk record CRCs and reconstructs exact keys from shader hashes, canonical fixed state and Vulkan attachment formats. Course discovery raw states are canonicalized with the new vertex stage's attribute mask, which the runtime can derive from its native program bytes. The oracle comparison checks each query's stage, bank, offset, storage-image flag, type, format, and integer flag. The model ranks candidate recipes by training support and recency. It chooses once for each held-out vertex/fragment tuple, leaves all tuple's records out of training, and compares eligible guesses against the first logged demand key and saved oracle variants. First logged demand can follow a speculative build and holds no per-variant oracle, so a match against any saved variant is an upper bound. The fewer non-vertex/fragment combinations were excluded.

A shared exact stage is helpful for some combinations, but 113 of 252 new whole-pipeline tuples and 158 of 269 older-pilot tuples shared neither stage with the original seed. A paired family keyed on both exact 80-byte native program headers can make predictions when neither stage hash was seen. The header captures interface and execution flags. It does not identify the resources that will be bound to a draw.

| Training to test | New tuples | Paired-header top 1 guesses / exact matches | Top 2 guesses / exact matches | Slow demand keys | Top 1 guesses / exact slow matches | Top 2 guesses / exact slow matches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pilot to whole trial | 252 | 148 / 58 | 246 / 88 | 117 | 86 / 31 | 144 / 49 |
| Prior verified GPL course to whole trial | 134 | 92 / 38 | 167 / 58 | 84 | 63 / 22 | 115 / 37 |
| Cold retry to older GPL pilot | 269 | 117 / 53 | 206 / 69 | 19 | 2 / 0 | 4 / 0 |

Slow means at least 50 ms of logged compile time. With pilot training, the first paired-header guess had the exact attachment formats and canonical state in all 86 slow cases offered. Among those guesses, 22 lacked an observed handle-query identity and 31 inherited a different answer. Two other guesses supplied harmless extra entries alongside the full demanded oracle. Allowing unused oracle entries would raise slow matches from 31 to 33. State agreement alone would therefore substantially overstate coverage.

## Restricting driver work

The strict rule required exactly one canonical state, target set and complete oracle across at least two distinct training program tuples within the same paired-header family. For every substituted stage whose hash was new, the rule also required different donor hashes in that stage. A second policy accepted only candidates for which the unanimous oracle was empty. The empty-oracle policy abstained in all three comparisons.

| Training to test | Offers | Simulated query rejects | Potential driver builds | Exact matches | Definite false driver candidates | Exact slow matches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pilot to whole trial | 8 | 3 | 5 | 4 | 1 | 1 / 117 |
| Prior verified GPL course to whole trial | 1 | 1 | 0 | 0 | 0 | 0 / 84 |
| Cold retry to older GPL pilot | 2 | 1 | 1 | 1 | 0 | 0 / 19 |

Two of the four whole-trial matches had multiple recorded oracle variants for the same key. The definite false-candidate rate is at least 1 of 5 potential driver builds, and could be 3 of 5 if the actual first use chose the other oracle variants. The single slow match was unambiguous and represented 84.9 ms of 8,774.0 ms of summed slow build time in that cohort. The exact pilot hit took 2.0 ms. Missing-query rejection counts use the query requests recorded by the demanded translation. A real speculative translation can stop at a missing query or follow a different path if given different answers. No speculative translation or driver build was executed.

## Registration inputs and lead

ProgramSetShaders supplies owned control and program bytes for every stage in that call when guest memory is readable. The recorder otherwise retries publication at BindProgram. Registration can analyze stage interfaces and attribute reads, but it has no draw topology, fixed-function state, attachment formats, descriptor tables or uniform-buffer contents. The recorded draw tuple might also combine stages from more than one registration. The persisted logs contain aggregate counts of prepared stage analyses and first-use hits, without per-program registration timestamps or original grouping. Treat the evaluated tuples as available at registration only for an upper bound.

An experiment that explores this further needs timestamps for registration, a usable complete tuple, first native analysis, and first exact draw request. When a complete recipe becomes available, a frozen oracle must reject unanswered requests. Only a live match on the complete key and demanded query answers can use the result. Failed guesses should leave no demand failure record and should never become learned observations. Exact observed-recipe continuation and existing draw-bound lookahead already have an exact input path. This experiment does not justify adding a default registration-triggered Vulkan build.
