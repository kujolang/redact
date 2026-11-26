#!/usr/bin/env python3
"""Read-only reconciliation of interrupted pack publication audit intents."""

import argparse
import hashlib
import json
import os
import re
from pathlib import Path
import stat

MAX_OUTPUT = 2_097_152
MAX_MANIFEST = 16_384


def file_stamp(info):
    return info.st_dev, info.st_ino, info.st_size, info.st_mtime_ns, info.st_ctime_ns


def bounded_regular(path, limit):
    if path.is_symlink():
        raise ValueError("symbolic links are not reconciliation inputs")
    flags = os.O_RDONLY | getattr(os, "O_BINARY", 0) | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0)
    descriptor = os.open(path, flags)
    try:
        initial = os.fstat(descriptor)
        if not stat.S_ISREG(initial.st_mode) or initial.st_size > limit:
            raise ValueError("expected a bounded regular file")
        remaining = initial.st_size
        chunks = []
        while remaining:
            chunk = os.read(descriptor, min(remaining, 64 * 1024))
            if not chunk:
                raise ValueError("file ended during reconciliation")
            chunks.append(chunk)
            remaining -= len(chunk)
        if (os.read(descriptor, 1) or file_stamp(initial) != file_stamp(os.fstat(descriptor))
                or file_stamp(initial) != file_stamp(path.lstat())):
            raise ValueError("file changed during reconciliation")
        return b"".join(chunks)
    finally:
        os.close(descriptor)


def manifest(path):
    return json.loads(bounded_regular(path, MAX_MANIFEST))


def classify(run):
    intent = manifest(run / "pack-publication.json")
    if (not isinstance(intent, dict)
            or intent.get("schemaVersion") != "redact-pack-publication/v1"
            or intent.get("status") not in ("pending", "published")
            or not isinstance(intent.get("output_path"), str) or not intent["output_path"]
            or not isinstance(intent.get("content_hash"), str)
            or not re.fullmatch(r"[a-f0-9]{64}", intent["content_hash"])
            or type(intent.get("length")) is not int or not 0 <= intent["length"] <= MAX_OUTPUT):
        return "needs_review"
    resolved = intent.get("resolved_output_path")
    if resolved is not None and (not isinstance(resolved, str) or not Path(resolved).is_absolute()):
        return "needs_review"
    target = Path(resolved if resolved is not None else intent["output_path"])
    if target.is_symlink() or not target.is_file():
        return "not_published" if intent.get("status") == "pending" else "needs_review"
    try:
        data = bounded_regular(target, MAX_OUTPUT)
    except (OSError, ValueError):
        return "needs_review"
    digest = hashlib.sha256(data).hexdigest()
    length = len(data.decode("utf-8"))
    if digest != intent["content_hash"] or length != intent["length"]:
        return "needs_review"
    if intent["status"] == "pending":
        # A colliding pre-existing directory can have the same bytes. The
        # pending intent alone cannot prove Redact published this output.
        return "matching_pending"
    try:
        output = manifest(run / "output-manifest.json")
        hashes = manifest(run / "hashes.json")
    except (OSError, ValueError, json.JSONDecodeError):
        return "recoverable_published"
    if (not isinstance(output, dict) or not isinstance(hashes, dict)
            or output.get("output_path") != intent["output_path"] or output.get("length") != length
            or output.get("content_hash") != digest or hashes.get("output") != digest):
        return "needs_review"
    return "complete"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--audit-dir", required=True, type=Path)
    parser.add_argument("--json", action="store_true", help="include run paths (sensitive metadata)")
    args = parser.parse_args()
    runs = args.audit_dir / "runs"
    if args.audit_dir.is_symlink() or runs.is_symlink() or not runs.is_dir():
        parser.error("audit runs directory must exist and not be a symlink")
    results = []
    counts = dict.fromkeys(("complete", "matching_pending", "recoverable_published",
                            "not_published", "needs_review"), 0)
    for run in runs.iterdir():
        intent = run / "pack-publication.json"
        if run.is_symlink() or not run.is_dir() or not (intent.is_symlink() or intent.exists()):
            continue
        try:
            status = classify(run)
        except (OSError, ValueError, KeyError, TypeError):
            status = "needs_review"
        counts[status] += 1
        if args.json:
            results.append({"run": run.name, "status": status})
    if args.json:
        results.sort(key=lambda item: item["run"])
    print(json.dumps({"schemaVersion": "redact-pack-reconciliation/v1", "counts": counts,
                      **({"runs": results} if args.json else {})}, sort_keys=True))
    return 1 if counts["needs_review"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
