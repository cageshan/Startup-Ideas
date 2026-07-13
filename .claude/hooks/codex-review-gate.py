#!/usr/bin/env python3
"""Stop hook: block turn-end when a spec/plan was written but not yet codex-peer-reviewed.

Reads the Stop event payload from stdin. Scans the session transcript tail for
Write/Edit/MultiEdit calls touching a watched spec/plan directory. For each such
file, checks for a *valid* `<!-- codex-peer-reviewed: ... sha256=... -->` marker.
If any file lacks a valid marker, emits {"decision":"block","reason":"..."} so
Claude is re-invoked with instructions to run the codex-peer-review skill.

SECURITY / CORRECTNESS NOTES (v2, hardened):

 1. Path matching is segment-boundary aware, not naive substring. `os.path.realpath`
    resolves symlinks and `..` first, so `notdocs/superpowers/specs/` and
    `docs/superpowers/specsX/` no longer match, and a symlink cannot smuggle a file
    out of (or into) a watched dir.

 2. Any path interpolated into the shell snippet inside the block reason is passed
    through shlex.quote(). Filenames are attacker-influenced data (a plan can arrive
    via git, email, a colleague); an unquoted `$(...)` or `"` in a filename would
    otherwise become command injection the moment the agent runs the suggested
    command.

 3. The marker binds to the document CONTENT via a sha256 of the body (everything
    before the marker, trailing whitespace stripped). Editing the document after
    the review invalidates the marker, so a stale "approved" stamp cannot survive a
    silent post-review rewrite.

    HONEST LIMITATION: this is a *staleness* guard, not an *authenticity* guard.
    Anyone who can write the file can also compute the hash and forge a marker.
    Treat this hook as a strong reminder + anti-staleness check, NOT as a security
    boundary that guarantees Codex actually approved anything.

 4. Fail-open on infra errors (bad stdin, missing transcript, unreadable file) —
    a buggy hook must never brick the session. Also respects `stop_hook_active`.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import shlex
import sys

# --- Configuration -----------------------------------------------------------
# Watched directories, as repo-relative paths WITH a trailing slash.
# Must stay identical to the paths referenced in skills/codex-peer-review/SKILL.md.
WATCHED_DIR_SUBSTRS = ("docs/superpowers/specs/", "docs/superpowers/plans/")

WRITE_TOOLS = {"Write", "Edit", "MultiEdit"}
LOOKBACK_MESSAGES = 80        # scan only the tail of the transcript
MAX_DOC_BYTES = 8 * 1024 * 1024  # refuse to hash absurdly large "specs" (fail-open)

# Marker must carry timestamp + rounds + verdict + sha256 together. Requiring all
# four avoids false positives when a document merely *discusses* the marker format
# in prose, and the sha256 is what binds the stamp to the reviewed content.
MARKER_RE = re.compile(
    rb"<!--\s*codex-peer-reviewed:\s*\S+\s+rounds=\d+\s+verdict=\S+\s+"
    rb"sha256=(?P<sha>[0-9a-fA-F]{64})\s*-->",
    re.IGNORECASE,
)


# --- Transcript scanning ------------------------------------------------------
def _iter_tool_uses(transcript_path: str):
    """Yield (tool_name, input_dict) for assistant tool_use blocks in the transcript
    tail. Robust to malformed lines."""
    try:
        with open(transcript_path, "r", encoding="utf-8", errors="replace") as f:
            lines = f.readlines()
    except OSError:
        return

    for raw in lines[-LOOKBACK_MESSAGES:]:
        raw = raw.strip()
        if not raw:
            continue
        try:
            entry = json.loads(raw)
        except (json.JSONDecodeError, ValueError):
            continue
        if not isinstance(entry, dict) or entry.get("type") != "assistant":
            continue
        msg = entry.get("message")
        if not isinstance(msg, dict) or msg.get("role") != "assistant":
            continue
        content = msg.get("content")
        if not isinstance(content, list):
            continue
        for block in content:
            if not isinstance(block, dict):
                continue
            if block.get("type") != "tool_use":
                continue
            tool = block.get("name", "")
            if tool not in WRITE_TOOLS:
                continue
            inp = block.get("input")
            if isinstance(inp, dict):
                yield tool, inp


# --- Path handling ------------------------------------------------------------
def _is_watched(abs_path: str) -> bool:
    """True iff abs_path lies inside a watched directory, matching on full path
    SEGMENTS (not raw substrings) after symlink/`..` resolution.

    Rejects near-misses that a naive `sub in path` check would accept, e.g.
      /repo/notdocs/superpowers/specs/x.md
      /repo/docs/superpowers/specsBACKUP/x.md
    """
    norm = os.path.realpath(abs_path).replace(os.sep, "/")
    for watched in WATCHED_DIR_SUBSTRS:
        needle = "/" + watched.strip("/") + "/"
        if needle in norm:
            return True
    return False


def _collect_spec_plan_paths(transcript_path: str, cwd: str) -> list[str]:
    """Absolute, symlink-resolved paths of watched spec/plan files touched by
    Write/Edit in the transcript tail. De-duped, most-recent-first."""
    ordered: list[str] = []
    seen: set[str] = set()
    for _tool, inp in _iter_tool_uses(transcript_path):
        fp = inp.get("file_path")
        if not isinstance(fp, str) or not fp:
            continue
        abs_fp = fp if os.path.isabs(fp) else os.path.join(cwd, fp)
        try:
            abs_fp = os.path.realpath(abs_fp)
        except OSError:
            continue
        if not _is_watched(abs_fp):
            continue
        if abs_fp in seen:
            continue
        seen.add(abs_fp)
        ordered.append(abs_fp)
    ordered.reverse()  # transcript is chronological -> most recent first
    return ordered


# --- Marker verification ------------------------------------------------------
def body_digest(body: bytes) -> str:
    """Canonical body hash. The SKILL computes this exact value via python3, so the
    two sides cannot drift: sha256 of the body with trailing whitespace stripped."""
    return hashlib.sha256(body.rstrip()).hexdigest()


def _marker_state(path: str) -> str:
    """Return one of:
        'ok'      - valid marker whose sha256 matches the current body
        'missing' - no marker at all
        'stale'   - marker present but the document changed after it was written
        'skip'    - cannot evaluate (unreadable/oversized) -> fail open, don't block
    """
    try:
        if not os.path.isfile(path):
            return "skip"
        if os.path.getsize(path) > MAX_DOC_BYTES:
            return "skip"
        with open(path, "rb") as f:
            data = f.read()
    except OSError:
        return "skip"

    matches = list(MARKER_RE.finditer(data))
    if not matches:
        return "missing"

    last = matches[-1]  # the real marker is the appended one at EOF

    # The marker MUST be the last content in the file. Otherwise text appended
    # *after* it would sit outside the hashed body and slip through unreviewed.
    if data[last.end():].strip():
        return "stale"

    claimed = last.group("sha").decode("ascii").lower()
    actual = body_digest(data[: last.start()])
    return "ok" if claimed == actual else "stale"


# --- Block message ------------------------------------------------------------
def _format_block_reason(missing: list[str], stale: list[str]) -> str:
    parts: list[str] = ["Codex peer review pending.\n"]

    if missing:
        parts.append(
            "These spec/plan files were written this turn and have no valid "
            "codex-peer-review marker:\n"
            + "\n".join(f"  - {p}" for p in missing)
        )
    if stale:
        parts.append(
            "These files carry a marker whose sha256 no longer matches their content "
            "— they were edited AFTER the review, so the approval is stale and does "
            "not apply to the current text:\n"
            + "\n".join(f"  - {p}" for p in stale)
        )

    head = (missing or stale)[0]

    parts.append(
        "Invoke the `codex-peer-review` skill (Skill tool) now and review the file(s) "
        "above before ending the turn. The skill runs an iterative single-thread "
        "dialogue with Codex (round 1 fresh, rounds 2+ via `codex exec ... resume "
        "<session-id> ...`) until Codex returns `## Verdict\\nAPPROVED` — no round cap; "
        "pushbacks require an explicit Codex CONCEDE. It then appends a content-bound "
        "`<!-- codex-peer-reviewed: ... sha256=... -->` marker that this hook verifies."
    )
    parts.append(
        "Do NOT hand-write a marker to get past this gate. The sha256 binds the stamp "
        "to the exact reviewed text; fabricating one defeats the entire purpose of the "
        "review. If a review genuinely completed and only the marker write failed, "
        "re-run the skill's Step 4 (Finalize) for:\n"
        f"  {shlex.quote(head)}"
    )
    return "\n\n".join(parts)


# --- Entrypoint ---------------------------------------------------------------
def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError, OSError):
        return 0  # fail-open
    if not isinstance(payload, dict):
        return 0

    # Loop guard: Claude Code already retried after a previous block -> give up.
    if payload.get("stop_hook_active"):
        return 0

    transcript_path = payload.get("transcript_path")
    if not isinstance(transcript_path, str) or not os.path.isfile(transcript_path):
        return 0

    cwd = payload.get("cwd")
    if not isinstance(cwd, str) or not cwd:
        cwd = os.getcwd()

    touched = _collect_spec_plan_paths(transcript_path, cwd)
    if not touched:
        return 0

    missing: list[str] = []
    stale: list[str] = []
    for p in touched:
        state = _marker_state(p)
        if state == "missing":
            missing.append(p)
        elif state == "stale":
            stale.append(p)
        # 'ok' and 'skip' -> do not block

    if not missing and not stale:
        return 0

    print(json.dumps({
        "decision": "block",
        "reason": _format_block_reason(missing, stale),
    }))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        # Absolute fail-open. Never let a bug here brick the user's session.
        sys.exit(0)
