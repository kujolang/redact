# Redact hardening

The baseline was public main `8bb7a0c251a82044320b42654e22a5371b76a9f6`. The checksum-verified Kujo 1.5.0 release and the pinned Kennel and ShipCheck sources passed `scripts/verify-all.sh`. ShipCheck returned 0 with 16 of 16 checks and no warnings. All corpus measurements and regressions used synthetic text and policies.

| Area | Change verified |
| --- | --- |
| Audit privacy | New run and pack directories verify mode 0700 on POSIX before any evidence is written. Windows inherits the selected parent's ACL. Audit directory creation publishes atomically without replacing an existing run. Unreviewed output cannot overlap the active audit runs directory. |
| Policy-controlled values | Transformation events keep generated replacements. Operator-supplied role labels are represented by `[POLICY_ROLE]` in durable audit events. Sanitized documents retain the requested role labels. Audit logs still carry paths, hashes and other sensitive metadata. |
| Pack boundaries | Discovery uses bounded sorted pages and captures each eligible member once. The stored in-memory bytes determine both the aggregate size decision and the processed input. Per-document and pack limits still apply. Output is published only after all members finish. |
| Recovery | Publication receipts retain the requested output path and the resolved absolute path. New receipts reconcile across working directories, and the bounded reader checks file identity before accepting a digest. Reconciliation remains read-only. Older relative receipts use the original caller directory. |
| Normal output | Standalone sanitize writes beneath the checked parent. Unsupported input extensions stop before content is opened. No YAML dialect, detector, provider, version, or schema major changed. |

On macOS x64 with Kujo 1.5.0, three runs comparing the baseline with the audit batching and pack capture changes through `b35006d` produced the same output hashes. Sanitizing 1,000 synthetic emails moved from 5.57 s to 4.69 s median, with peak child RSS from 44.4 MB to 45.3 MB. The 32-file pack moved from 9.79 s to 10.09 s, with peak child RSS from 21.3 MB to 24.2 MB. The pack retains bounded in-memory snapshots to keep its preflight and processing on the same bytes.

Verification covers the deterministic suites, CLI and schema checks, the published examples, the paged pack, permission and collision fixtures, cross-directory reconciliation, and the pinned release-readiness tools. Human domain privacy approval and live-domain testing remain separate from this technical verification.
