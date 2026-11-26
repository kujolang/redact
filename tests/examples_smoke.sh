#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KUJO_BIN="${KUJO_BIN:-kujo}"
TEST_TMP="$(mktemp -d /tmp/redact-examples.XXXXXX)"

cleanup() {
  case "$TEST_TMP" in
    /tmp/redact-examples.*) rm -rf -- "$TEST_TMP" ;;
  esac
}
trap cleanup EXIT

cd "$ROOT"

"$KUJO_BIN" run redact.kujo scan examples/synthetic-note.md --policy examples/policy.yaml --audit-dir "$TEST_TMP/scan-audit" > "$TEST_TMP/scan.json"
jq -e '.command == "scan" and .detections >= 10 and .categories.emails >= 1 and .categories.payment_details == 1' "$TEST_TMP/scan.json" >/dev/null

"$KUJO_BIN" run redact.kujo sanitize examples/synthetic-note.md --policy examples/policy.yaml --out "$TEST_TMP/synthetic-note.redacted.md" --audit-dir "$TEST_TMP/sanitize-audit" > "$TEST_TMP/sanitize.json"
jq -e '.command == "sanitize" and .risk_score == "low"' "$TEST_TMP/sanitize.json" >/dev/null
grep -Fq '[RESEARCH_LEAD]' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq '[COMPANY_A]' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq '[CUSTOMER_A]' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq '[PRODUCT_A]' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq '[MID_FIVE_FIGURE_AMOUNT]' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq 'upcoming internal milestone' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq 'sensitive internal strategy' "$TEST_TMP/synthetic-note.redacted.md"
grep -Fq '4111 1111 1111 1112' "$TEST_TMP/synthetic-note.redacted.md"

"$KUJO_BIN" run redact.kujo verify "$TEST_TMP/synthetic-note.redacted.md" --policy examples/policy.yaml --audit-dir "$TEST_TMP/verify-audit" > "$TEST_TMP/verify.json"
jq -e '.risk_score == "low"' "$TEST_TMP/verify.json" >/dev/null

"$KUJO_BIN" run redact.kujo sanitize examples/transformations.txt --policy examples/policy.yaml --out "$TEST_TMP/transformations.redacted.txt" --audit-dir "$TEST_TMP/transform-audit" >/dev/null
grep -Fq '[RESEARCH_LEAD]' "$TEST_TMP/transformations.redacted.txt"
grep -Fq '[EMAIL_1]' "$TEST_TMP/transformations.redacted.txt"
grep -Fq '[MID_FIVE_FIGURE_AMOUNT]' "$TEST_TMP/transformations.redacted.txt"

"$KUJO_BIN" run redact.kujo pack examples/pack --policy examples/policy.yaml --out "$TEST_TMP/pack-a" --audit-dir "$TEST_TMP/pack-audit-a" > "$TEST_TMP/pack-a.json"
"$KUJO_BIN" run redact.kujo pack examples/pack --policy examples/policy.yaml --out "$TEST_TMP/pack-b" --audit-dir "$TEST_TMP/pack-audit-b" > "$TEST_TMP/pack-b.json"
jq -e '.command == "pack" and .processed == 2 and .failed == 0 and .auditComplete == true and .auditFailed == 0' "$TEST_TMP/pack-a.json" >/dev/null
diff -ru "$TEST_TMP/pack-a" "$TEST_TMP/pack-b"
test -z "$(find "$TEST_TMP" -maxdepth 1 -name '.redact-pack-*' -print)"
if grep -R -Fq '.redact-pack-' "$TEST_TMP/pack-audit-a"; then
  echo 'successful pack audit retained a staging path' >&2
  exit 1
fi
jq -e --arg prefix "$TEST_TMP/pack-a/" '.output_path | startswith($prefix)' \
  "$TEST_TMP/pack-audit-a/runs/$(ls "$TEST_TMP/pack-audit-a/runs" | head -1)/output-manifest.json" >/dev/null
python3 scripts/reconcile-pack-audits.py --audit-dir "$TEST_TMP/pack-audit-a" | \
  jq -e '.counts.complete == 2 and .counts.recoverable_published == 0 and .counts.needs_review == 0' >/dev/null
first_run="$(find "$TEST_TMP/pack-audit-a/runs" -mindepth 1 -maxdepth 1 -type d | sort | head -1)"
first_output="$(jq -r .output_path "$first_run/pack-publication.json")"
cp "$first_output" "$TEST_TMP/published-member-copy"
mv "$first_run/output-manifest.json" "$TEST_TMP/interrupted-output-manifest.json"
python3 scripts/reconcile-pack-audits.py --audit-dir "$TEST_TMP/pack-audit-a" | \
  jq -e '.counts.complete == 1 and .counts.recoverable_published == 1 and .counts.needs_review == 0' >/dev/null
cmp "$first_output" "$TEST_TMP/published-member-copy"
mv "$TEST_TMP/interrupted-output-manifest.json" "$first_run/output-manifest.json"
cp "$first_output" "$TEST_TMP/original-pack-member"
cp fixtures/sample.md "$first_output"
if python3 scripts/reconcile-pack-audits.py --audit-dir "$TEST_TMP/pack-audit-a" > "$TEST_TMP/reconcile-mismatch.json"; then
  echo 'changed published member unexpectedly reconciled' >&2
  exit 1
fi
jq -e '.counts.needs_review == 1' "$TEST_TMP/reconcile-mismatch.json" >/dev/null
mv "$TEST_TMP/original-pack-member" "$first_output"
python3 scripts/reconcile-pack-audits.py --audit-dir "$TEST_TMP/pack-audit-a" | \
  jq -e '.counts.complete == 2' >/dev/null

mkdir "$TEST_TMP/paged-input" "$TEST_TMP/paged-caller"
for index in $(seq -w 1 1024); do
  : > "$TEST_TMP/paged-input/ignored-$index.stub"
done
cp "$ROOT/examples/pack/input-b.txt" "$TEST_TMP/paged-input/z-member.TXT"
(
  cd "$TEST_TMP/paged-caller"
  "$KUJO_BIN" run "$ROOT/redact.kujo" pack "$TEST_TMP/paged-input" --policy "$ROOT/examples/policy.yaml" \
    --out published/ --audit-dir "$TEST_TMP/paged-audit"
) > "$TEST_TMP/paged.json"
jq -e '.processed == 1 and .published == true and .auditComplete == true' "$TEST_TMP/paged.json" >/dev/null
test -f "$TEST_TMP/paged-caller/published/z-member.TXT"
python3 scripts/reconcile-pack-audits.py --audit-dir "$TEST_TMP/paged-audit" | \
  jq -e '.counts.complete == 1 and .counts.needs_review == 0' >/dev/null

if "$KUJO_BIN" run redact.kujo scan examples/synthetic-note.md --policy examples/unsupported-nested-policy.yaml --audit-dir "$TEST_TMP/nested-audit" > "$TEST_TMP/nested.out" 2>&1; then
  echo "unsupported nested example unexpectedly succeeded" >&2
  exit 1
fi
grep -Fq 'unexpected indentation or nested YAML structure' "$TEST_TMP/nested.out"

if printf '%s\n' 'synthetic@example.com' | "$KUJO_BIN" run redact.kujo scan - --policy examples/policy.yaml --audit-dir "$TEST_TMP/stdin-audit" > "$TEST_TMP/stdin.out" 2>&1; then
  echo "stdin example unexpectedly succeeded" >&2
  exit 1
fi
grep -Fq "stdin input ('-') is not supported" "$TEST_TMP/stdin.out"

echo "Synthetic examples and pack smoke tests passed"
