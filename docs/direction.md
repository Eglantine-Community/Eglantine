<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Direction

## Index

* [The goal](#the-goal)
* [Contextual semantic optimisations](#contextual-semantic-optimisations)
* [Principles](#principles)
* [Accuracy: hle, mle and lle](#accuracy-hle-mle-and-lle)
* [Costs paid at build time](#costs-paid-at-build-time)
* [Searches that resume](#searches-that-resume)
* [For contributors](#for-contributors)

Where xspe is going, as the maintainer set it out. [why.md](why.md) says
what xspe gives today and [design.md](design.md) the decisions it is built
on; this page says what the work is for. Each section marks what is in the
tree and what is direction: an item marked direction is not done.

## The goal

One unified, universal recompiler. Every guest/host pair is filled
automatically from the descriptions: any ISA as a guest on any ISA as a
host (an A64 guest on an x86-64 host as well as the PowerPC on x86-64),
any GPU command set on any GPU host. No pair has a recompiler of its own.

In the tree: the descriptions, the generic matcher and search
([isel.md](isel.md), [meta.md](meta.md)), and the pairs that
[rec.md](rec.md) lists. Direction: every pair, with no hand-written pair
code.

## Contextual semantic optimisations

This is the solver's strategy. The solver is given two things about each
object (a buffer, a register, a guest region, a host call):

* its **context**: what it is used for (who writes it, who reads it, how
  often, from which memory);
* its **semantics**: what that use means (the bytes a consumer must see,
  the order it must see them in, what may be skipped).

From these, the solver derives its strategies. A strategy is derived once,
in the shared core, and every backend gets it: the backends of today and
the many more to come.

The buffer plan (`src/core/bufplan.lisp`) is one small example in the
tree. A backend declares its memories, its rates and its buffers' facts;
the solver chooses for each flow a strategy (`:elide`, `:alias`, `:import`,
`:write-in-place`, `:shadow`, `:defer`, `:convert`, `:target`) and the
backend keeps only the branch the plan chose. No backend writes a zero-copy
path by hand.

## Principles

* **Fold the hand-written parts into the solver.** The hand-written pair
  recompilers and the manual tilers and lifters of `src/isel/` become the
  generalised solver's work, one at a time, each step proved to give the
  same result (`docs/todo/isel.md`, "Recompiler strategies").
* **The core stays general.** The core names no vendor and no GPU family.
  A vendor's quirks are a backend's weights and facts: numbers, not code
  paths. An example: the native screen format is preferred (UBWC on
  Adreno) because the backend prices it lower, not because a branch names
  Adreno.
* **Glue waste is the solver's to remove.** Copies, conversions and moves
  between two parts are removed by the generic solver, never by a hack for
  one target.
* **The build never looks at a game** ([meta.md](meta.md), "A general
  recompiler"). Rules come from the descriptions alone.

## Accuracy: hle, mle and lle

Accuracy is a choice of the build: `hle`, `mle` or `lle` (`XSPE_MODE`;
[design.md](design.md), "HLE, MLE and LLE", gives what each one is for).
In the tree: the three modes, as build switches. Direction: the same
choice shown to the average user in a friendly form (a plain choice in
the kit builder, `tools/gui`) that maps to the mode and its relaxations
([relaxations.md](relaxations.md)).

## Costs paid at build time

Each cost that can move to build time moves there: the search, the proofs,
the tables, the cost models and the facts of the building system
([meta.md](meta.md), "Build time pays, run time does not"). The run time
only matches what the build proved. This is in the tree for the pairs that
[rec.md](rec.md) lists, and it is the rule for every new strategy.

## Searches that resume

Direction. As the solver takes on more, ctil's solve times grow from
minutes to hours, and for heavy systems perhaps days. A search therefore
must be restartable: a user runs it at an effort they choose, keeps the
result, and later resumes it to find more gains (each one smaller than the
last). The rule cache ([meta.md](meta.md), "Rule cache"), keyed by the
inputs of a rule set, is the start of this; a search that resumes from
its own state at a higher effort is not done.

ctil's own speed still matters: ctil builds the final executable for a
pair such as (PPU + SPU) -> (x86-64 + i915), and each hour it saves is an
hour of search a user gets back.

## For contributors

* Do not write a path for one backend, one pair or one vendor. Write the
  context and the semantics, and let the solver choose.
* A vendor's quirk is a fact or a weight of its backend.
* A hand-written tiler, lifter or emitter that a pull request touches is a
  candidate to fold into the solver; say so in the pull request.
* Mark what is direction as direction in a document; do not describe it
  as done.
