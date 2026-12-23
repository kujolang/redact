# Changelog

All notable Redact changes are documented here. Product versions and schema
versions are independent contracts.

## [1.2.0] - 2026-12-22

Redact now requires Kujo 1.11.0. The CLI, policy, audit and verifier schema majors remain unchanged.

- Read each pack member from one bounded snapshot and bind interrupted receipts to the original output root.
- Restrict audit and pack directory permissions before writing files.
- Keep operator role labels out of durable audit events and separate staged output from audit history.
- Reuse parsed Markdown anchors during link checks.

Redact is a local review aid. Human review and domain-specific approval remain necessary before sensitive use.

## [1.1.0] - 2026-09-23

- Require the signed Kujo 1.5.0 release runtime across the version gate,
  Kennel minimum, source-archive smoke test, CI, Workcell proof, and current
  user documentation.
- Reject quoted policy safety booleans and unquoted YAML mappings in term lists;
  preserve literal quoted colon terms.
- Correct regex detection source spans when an earlier embedded occurrence is
  not a match, and protect active policy files from sanitize output writes.
- Preserve uppercase `.MD`/`.TXT` extensions in default sanitized filenames
  so the result can be verified as a supported document.
- Apply the Unicode dictionary work budget across every configured category,
  not only the first nonempty one; test accepted scalar offsets and lowercase
  expansion at document boundaries.
- Avoid quadratic whole-input copies for frequent ASCII dictionary terms;
  add synthetic Unicode/repetition/aggregate-pack measurements on the hosted
  install-smoke matrix while preserving output hashes.
- Record pack publication intent before atomic publish and provide read-only
  audit reconciliation for interruptions without touching published members.
- Use bounded no-follow input reads and Kujo 1.4's constant-time byte length;
  accelerate ASCII dictionary matching without changing Unicode behavior and
  reject excessive configured-term / Unicode-candidate work.
- Tighten ambiguous policy scalars and add malformed/Unicode parser matrices;
  document structured-input compatibility design without enabling new types.
- Stage packs privately and publish complete output with Kujo 1.4's atomic
  no-replace directory operation; keep final output paths in successful audits.
- Require the released Kujo 1.4.0 runtime across the version gate, Kennel
  minimum, CI, Workcell proof, and user documentation; adopt its formatter.
- Validate supported pack members before output creation, reject empty packs,
  and test invalid-member handling without partial output.
- Validate derived audit paths and literal POSIX filenames, reject special
  output files, and enforce UTF-8 output bounds before replacement allocation.
- Preserve stable ordering with merge sorting, exact detection membership, and
  native literal search/replacement; add synthetic hardening regressions and a
  reproducible end-to-end benchmark.
- Reject malformed policy names and missing dictionary-category colons, and
  fail runtime version mismatches before running the verification workload.

- Fixed ten validated CLI, policy parsing, overlap transformation, content-hash,
  and money-bucketing defects; added regression coverage for each failure class.

## [1.0.0] - 2026-08-08

- Declared the stable local `.txt`/`.md`, `redact-policy/v1`, deterministic
  detector, configured dictionary, transformation, verifier, audit, pack, CLI,
  JSON, exit-code, and offline/no-AI scope.
- Rejected `-` stdin explicitly because released Kujo 1.0.0 lacks a safe
  bounded multiline stdin primitive with distinguishable EOF/read failures.
- Added strict policy failures, input/output limits, path and symlink checks,
  overwrite prevention, deterministic pack ordering, and safe audit snapshots.
- Added canonical MIT licensing, Kennel metadata, examples, adversarial tests,
  domain-signoff evidence, release mechanics, real CI, and release gates.
- Retained the explicit limitation that Redact is a review aid, not complete
  PII detection, a privacy guarantee, compliance software, or domain approval.

## [0.1.0] - 2026-07-28

- Introduced the local deterministic technical-preview pipeline and initial
  scan, sanitize, verify, pack, policy, audit, and fixture behavior.

[Unreleased]: https://github.com/kujolang/redact/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/kujolang/redact/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/kujolang/redact/compare/v0.1.0...v1.0.0
[0.1.0]: https://github.com/kujolang/redact/releases/tag/v0.1.0
