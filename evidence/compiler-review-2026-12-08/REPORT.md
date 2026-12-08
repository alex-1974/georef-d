# Independent bounded production review

**Result: no actionable findings within the requested scope.**

- Checkout: `/home/alexander/Dokumente/ChatGPT/georef-controlled-compilers`
- Branch: `codex/controlled-compilers`
- Reviewed committed head: `d0fe422c2b6fa26f10aa59f4a5149606c18d36a8`
- Base: `e12aa193e9661ae95eb841708535d2b6a1cfb233`
- Reviewed production diff: `source/georef/core/geometry.d`, `source/georef/core/transform.d`, `source/georef/runtime/transform.d`. Read the changed contract fixtures for context; independently authored the consumer and expected values.

Read the supplied AGENTS policy (also verified in imagery-d/AGENTS.md), the relevant canonical `.workspace` policies, and repository README, release checklist and compiler adoption notes. There is no AGENTS.md in the reviewed checkout or its ancestor directories. Policy emphasis: floating `.init` is NaN, `out` resets to `.init`, guarded capability specialization, executable attribute/CTFE contracts, independent numerical evidence, exact-head qualification, and separation of tested compiler points from support promises. Policy hashes are retained in `policy-identity.json`.

## Affine composition zero initialization

No finding. Each output matrix entry now starts at mathematical zero before computing `second.matrix * first.matrix`; the existing offset computation correctly produces `second.matrix * first.offset + second.offset`. Every output cell is assigned before use.

The external consumer checked all matrix entries, offsets and expected forward coordinates for 64 deterministic, independently calculated 2D cases with float, double and real. Identity and zero-matrix cases also passed. A separate CTFE example checks `[[2,-1],[3,4]]`, `[5,-2]` followed by `[[0,2],[-1,3]]`, `[-7,6]`: expected composed matrix `[[6,8],[7,13]]`, offset `[-11,-5]`, and output `[-11,-16]` for input `[4,-3]`.

Both compilers reject the base CTFE matrix comparison because its result is NaN; base runtime composition also fails the independent matrix oracle.

## Dynamic inverse initialization

No finding. Zeroing the allocated inverse matrix before setting its diagonal constructs the identity correctly. Zeroing the resized inverse offset before accumulation correctly computes `-inverse.matrix * offset`. Metadata, pivoting, source buffers and failed-output behavior remained correct in the bounded checks.

The consumer compares all inverse matrix entries and offsets with independent Python Fraction references for 64 invertible 2D cases, then checks inverse evaluation against independently calculated coordinates. It also checks a fixed row-swap case: matrix `[0,2,4,6]`, offset `[3,-5]`, expected inverse `[-0.75,0.25,0.5,0]`, inverse offset `[3.5,-1.5]`. Checks include metadata preservation and numerical-buffer independence. Seven failure cases cover rank deficiency, all-zero matrix, bad matrix/offset shape, empty ID, zero dimension and negative cost; all return false and reset a previously populated output to `.init`. Wrong-space/dimension input returns the expected explicit error.

Maximum observed error across inverse coefficients, inverse offsets and inverse evaluations was **3.55271e-15**, measured as `abs(actual-expected)/max(1,abs(expected))` on all four accepted builds. The gate rejects NaN and errors above **1e-12**. This conservative small-input regression threshold allows elimination/cancellation variation across the two compilers; the approximately 281x observed margin is explicit and is not an accuracy guarantee for general matrices. Affine composition checks use exact equality.

Both base compiler runs fail the inverse coefficient oracle with NaN, rather than passing only by a shared forward/inverse round trip.

## Missing-marker traits

No finding. `static if` prevents the unguarded marker access from being instantiated when the metadata/marker probe fails. Positive and qualified vector/bounds types, opposite-kind types, ordinary coordinates, metadata-only/incomplete types, false markers, plain structs, int and void were checked. Missing-marker queries yield false on head and generate missing-member compiler errors on base.

## Pipeline inferred attributes

No finding. Removing unconditional `@nogc` permits concrete allocating and throwing transformations while retaining inferred attributes when their operations allow them. An affine pipeline compiles and runs inside an explicit `@safe pure nothrow @nogc` wrapper. An allocating pipeline compiles/runs in `@safe pure nothrow` code, and a throwing step propagates its exception. Negative compile probes reject allocating pipelines in `@nogc`, throwing pipelines in `nothrow`, disconnected spaces and wrong input coordinate types.

Both base compiler runs reject the legal allocating/throwing pipeline calls because of the unconditional `@nogc` annotation.

## Execution and reproducibility

| Compiler | Frontend/backend | Head debug | Head optimized, assertions enabled | Base sensitivity controls |
|---|---|---|---|---|
| DMD 2.111.0 | DMD 2.111.0 | PASS | PASS (`-O -inline`) | All five expected failures reproduced |
| LDC 1.43.0 | DMD 2.113.0 / LLVM 22.1.8 | PASS | PASS (`-O2`) | All five expected failures reproduced |

DMD 2.111.0 is the requested oldest controlled comparison point, not a newly inferred support floor. LDC 1.43.0 is the newest point in this checkout's controlled matrix; upstream release discovery was outside scope.

Sources were exported directly from the two Git objects into this temporary directory. The consumer imports only the public `georef` root; direct compiler invocations compile the exported modules and do not write to the checkout or invoke DUB. There are no package dependencies in dub.sdl. Reproduce with `python3 prepare.py` then `python3 run.py` from this directory; `python3 verify.py` validates the expected result pattern and checkout identity. Scripts, generated oracle fixtures, per-command logs/exit codes, source identity, compiler identity and hashes are retained here. Earlier harness-only scalar-cast/syntax corrections and a reporting-accumulator initialization correction are preserved under `harness-attempt-*`; acceptance uses only the top-level final logs/results.

## Limits and checkout preservation

This is a bounded regression review of the production corrections, not complete numerical/API qualification. Runtime numerical probes are 2D small finite inputs, not ill-conditioning/extreme magnitude/non-finite behavior, other dimensions, custom scalar types, or an audit of unchanged algorithms. No full matrix, repository-wide test rerun, benchmark, DUB integration/separately linked library, hosted CI, platform portability, documentation rendering/DDox, release or workflow audit was performed. No push, merge, release or source-checkout edit occurred.

The head and tracked working tree were rechecked after testing. Pre-existing untracked evidence directories remained unchanged in status; they were not used as independent acceptance evidence. See `verification.json` for the final identity checks.
