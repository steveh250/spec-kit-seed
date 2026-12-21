#!/usr/bin/env bash
# tasks-digest.sh — print a digest of a feature's task list, for readiness.md's
# "Tasks digest:" field. Read-only.
#
# Usage:
#   tasks-digest.sh <path-to-tasks.md>     prints sha256:<64 hex>
#
# The digest changes when a task is added, removed, reworded or reordered, and does NOT
# change when a task is ticked or unticked. So one readiness report stays valid across
# several implement sessions, and goes stale as soon as the task list itself changes.
#
# Algorithm:
#   1. keep every task line, in file order: a line matching
#      ^[[:space:]]*- \[[ xX]\] T[0-9]{3}   (leading indentation is allowed and kept);
#   2. normalise its checkbox to "[ ]";
#   3. strip trailing whitespace (including a CR from CRLF files);
#   4. join with "\n", add a final "\n", and SHA-256 the bytes.
#
# Tasks speckit-converge appends (under "## Phase N: Convergence") are included on
# purpose: appending them changes the digest, so the next implement session needs a fresh
# speckit-readiness for the appended range.
#
# Only a task's own line counts. Text on continuation lines under a task is not part of
# the digest, so keep each task's description on its task line (the speckit-tasks format).
#
# Exits 1 if the file is missing or holds no task lines. POSIX tools only; uses
# sha256sum, or shasum -a 256 where that is what is available.

set -euo pipefail

if [ $# -ne 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    echo "Usage: tasks-digest.sh <path-to-tasks.md>" >&2
    exit 1
fi

tasks_file="$1"
if [ ! -f "$tasks_file" ]; then
    echo "ERROR: tasks file not found: $tasks_file" >&2
    exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
    hasher() { sha256sum; }
elif command -v shasum >/dev/null 2>&1; then
    hasher() { shasum -a 256; }
else
    echo "ERROR: neither sha256sum nor shasum is available" >&2
    exit 1
fi

# Byte-wise processing, so UTF-8 text passes through unchanged.
lines="$(LC_ALL=C awk '
    /^[[:space:]]*- \[[ xX]\] T[0-9][0-9][0-9]/ {
        # Replace only the checkbox character, never an "[x]" later in the text.
        match($0, /^[[:space:]]*- \[/)
        line = substr($0, 1, RLENGTH) " " substr($0, RLENGTH + 2)
        sub(/[[:space:]]+$/, "", line)
        print line
    }
' "$tasks_file")"

if [ -z "$lines" ]; then
    echo "ERROR: no task lines (- [ ] Tnnn ...) found in $tasks_file" >&2
    exit 1
fi

hex="$(printf '%s\n' "$lines" | hasher | awk '{print $1}')"
printf 'sha256:%s\n' "$hex"
