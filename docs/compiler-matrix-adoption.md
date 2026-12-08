# Controlled compiler matrix adoption

This bounded rollout implements the repository portion of workspace imagery-d
issue #16. The newly executed contracts exposed source/fixture defects, recorded below.
The bounded corrections preserve the intended public semantics and add no trust boundary. Repository scope and release requirements remain those in the README
and release checklist.

## Policy and recipes

The controlled Linux x86-64 comparison selects exactly DMD 2.111.0, 2.112.1,
2.113.0 and LDC 1.41.0, 1.42.0, 1.43.0 with DUB 1.40.0. DMD 2.112.0 remains
an optional diagnostic point, outside this six-version recipe.
The selected fast baseline pair is DMD 2.111.0 / LDC 1.41.0. Neither repository
previously published a minimum compiler/frontend floor; these tested points do
not create or raise one. Broader comparison results are diagnostics, not a
support promise. No compiler workaround or safety/test suppression is added.

Run all six with the versioned wrappers under `~/.local/bin`:

```sh
DUB=dub-dlang-baseline python3 tools/test-compiler-matrix.py
```

Run one exact compiler (CI passes setup-dlang's actual `$DC`, never `ldc`):

```sh
DUB=dub-dlang-baseline python3 tools/test-compiler-matrix.py \
  --compiler "$HOME/.local/bin/ldc-1.41.0" --expected ldc-1.41.0 \
  --output evidence/compiler-matrix/single
```

The runner verifies executable version and DUB 1.40.0 before running checks.
It refuses nonempty DFLAGS / DUB_BUILD_TYPE overrides. Use a fresh output
directory for every run: existing evidence is never overwritten. Every stage
runs independently after toolchain validation, including after a test failure;
the process returns nonzero if any stage fails. No global DUB add-local or local
sibling dependency checkout is required.

`unit-default` uses normal `dub test --force --verbose` discovery, without a
configuration override or a debug/release build override. The current root
packages contain no unittest blocks; a successful generated runner is therefore
only a discovery/build smoke check, not substantive unit coverage. The separate
contract/consumer stages exercise the existing checks. `release` builds the
library with DUB's standard release recipe; it does not claim unit execution.
Verbose logs preserve the actual compiler flags, including default safety and
bounds settings.

Georef additionally runs the existing `tests` executable (including its
compile-time negative assertions), and `tests/consumer` with debug assertions
enabled. Full comparison entries also run all three existing examples and the
existing release benchmark harness. The benchmark is a release-build smoke check;
this rollout makes no performance comparison or qualification claim. `--fast`
omits examples and benchmarks.

This checkout starts at main e12aa193e9661ae95eb841708535d2b6a1cfb233 before a remote develop branch existed. The new develop integration branch
starts at that unchanged revision. Default branch, protections, main, tags and
releases remain unchanged.


## CI tiers and evidence

`compilers.yml` keeps the fast pair on develop pushes and PRs to develop.
The six-version controlled comparison runs weekly, on manual dispatch and on
PRs while establishing the compiler baseline. Matrix entries do not cancel siblings;
failed diagnostics remain failures, with no continue-on-error masking. Workflows
have read-only repository permissions and upload logs even when tests fail.
Schedules only execute once the workflow is on the remote default branch.

`portability.yml` is a separate manual Windows/macOS check using the compiler's
bundled DUB (`any`), with the actual version recorded (TC-0013). It is not part
of the Linux controlled comparison. These portability jobs have not been run
locally or on GitHub in this rollout. Existing documentation/publication workflows
are unchanged; no DDox is run by these checks.

Each compiler directory retains command/exit logs, full compiler version output
(frontend / LLVM backend for LDC), DUB version, DUB description and resolution
errors, exact source commit, working-tree status, SHA-256 source/dependency file
manifests, tool executable hashes and final build-product hashes in result.json.
Resolved dependency versions and paths are recorded separately from compile
failures. Source hashes cover code, recipes, examples, benchmarks and workflows;
log/evidence files are excluded to avoid self-referential identity. A green YAML
parse or workflow definition is not execution evidence. Local observations and
remote/platform gaps are recorded below.

## Local observations

All six exact compiler versions passed the final local recipe (48 substantive stage outcomes, plus toolchain identity and dependency resolution). Final receipts are in `evidence/compiler-matrix/2026-12-08-qualified/`. Earlier failed attempts are historical diagnostics, not acceptance receipts. Hosted checks on the committed head remain to be evaluated.

Executing the existing contracts exposed invalid compile-time fixtures, eager missing-marker lookup, NaN-initialized affine accumulators and runtime inverse buffers, and an unconditional pipeline @nogc promise that rejected ordinary callbacks. The fixtures now express their intended type/CTFE contracts; arithmetic buffers start at zero and the pipeline infers attributes from concrete steps. Independent shear/inverse expected values and an affine @nogc canary exercise the corrections.


Independent bounded review of production head d0fe422c2b6fa26f10aa59f4a5149606c18d36a8 found no actionable issue in the four corrected areas. Separate Fraction-based 2D expected values, trait and attribute probes pass on floor DMD/latest LDC in debug and checked optimization; base sensitivity controls reproduce the defects. The original report, sources and command receipts are retained in evidence/compiler-review-2026-12-08/; scope excludes general matrix conditioning, portability and release approval.
