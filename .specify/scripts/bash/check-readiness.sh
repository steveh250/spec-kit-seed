#!/usr/bin/env bash
# check-readiness.sh — check a feature's readiness report (readiness.md, written by the
# speckit-readiness skill) against its current tasks.md. Read-only: it never writes a file
# and never touches git state.
#
# Usage:
#   check-readiness.sh [FEATURE_DIR]            gate: exit 0 only on READY or PARTIAL
#   check-readiness.sh --status [FEATURE_DIR]   print one state token, always exit 0
#   check-readiness.sh --drift  [FEATURE_DIR]   print design docs changed since the report
#
# FEATURE_DIR is a feature directory (absolute or repo-relative). Without it, the feature
# pinned by SPECIFY_FEATURE_DIRECTORY is used; .specify/feature.json is never followed.
#
# States (--status):
#   missing             no readiness.md
#   invalid             readiness.md lacks a valid "Verdict:" or "Tasks digest:" line
#   stale               "Tasks digest:" does not match tasks-digest.sh on tasks.md
#   not-ready           verdict NOT READY
#   partial:Tnnn        verdict "PARTIAL: ends before Tnnn", Tnnn not yet ticked
#   partial-passed:Tnnn the same, but Tnnn is ticked: re-run speckit-readiness
#   ready               verdict READY
#
# The gate passes (exit 0) on ready and partial:Tnnn. Any other state exits 1 with a
# message naming speckit-readiness. The gate also warns, without failing, when spec.md,
# plan.md, data-model.md, quickstart.md or contracts/ changed after the commit that last
# changed readiness.md. research.md is left out: implement records its SELF-DECIDED
# entries there.
#
# Seed-owned (not an upstream spec-kit script). check-prerequisites.sh stays verbatim.

set -euo pipefail

SCRIPT_DIR="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

usage() {
    sed -n '6,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

MODE=gate
FEATURE_ARG=""
while [ $# -gt 0 ]; do
    case "$1" in
        --status) MODE=status ;;
        --drift) MODE=drift ;;
        -h|--help) usage; exit 0 ;;
        -*) echo "ERROR: unknown option '$1'" >&2; usage >&2; exit 1 ;;
        *) FEATURE_ARG="$1" ;;
    esac
    shift
done

# Resolve the feature directory to an absolute path.
if [ -n "$FEATURE_ARG" ]; then
    want="${FEATURE_ARG%/}"
    if [ -d "$want" ]; then
        FEATURE_DIR="$(CDPATH="" cd "$want" && pwd)"
    elif [ -d "$(get_repo_root)/$want" ]; then
        FEATURE_DIR="$(CDPATH="" cd "$(get_repo_root)/$want" && pwd)"
    else
        echo "ERROR: feature directory not found: $FEATURE_ARG" >&2
        exit 1
    fi
elif [ -n "${SPECIFY_FEATURE_DIRECTORY:-}" ]; then
    paths_output="$(SPECIFY_FEATURE_NO_PERSIST=1 get_feature_paths --no-persist)" || exit 1
    eval "$paths_output"
    FEATURE_DIR="${FEATURE_DIR%/}"
    if [ ! -d "$FEATURE_DIR" ]; then
        echo "ERROR: feature directory not found: $FEATURE_DIR" >&2
        exit 1
    fi
else
    echo "ERROR: name the feature: pass FEATURE_DIR or set SPECIFY_FEATURE_DIRECTORY." >&2
    exit 1
fi

REPORT="$FEATURE_DIR/readiness.md"
TASKS_FILE="$FEATURE_DIR/tasks.md"

# First "<label>:" line in the report, with markdown bullets and bold removed.
report_field() {
    LC_ALL=C awk -v label="$1:" '
        {
            l = $0
            sub(/\r$/, "", l)
            gsub(/\*/, "", l)
            sub(/^[[:space:]]*-?[[:space:]]*/, "", l)
            if (index(l, label) == 1) {
                v = substr(l, length(label) + 1)
                sub(/^[[:space:]]+/, "", v)
                sub(/[[:space:]]+$/, "", v)
                print v
                exit
            }
        }
    ' "$REPORT"
}

readiness_state() {
    [ -f "$REPORT" ] || { echo "missing"; return; }

    local verdict digest actual boundary=""
    verdict="$(report_field "Verdict")"
    digest="$(report_field "Tasks digest")"

    if [[ "$verdict" =~ ^PARTIAL:\ ends\ before\ (T[0-9]{3,})$ ]]; then
        boundary="${BASH_REMATCH[1]}"
    elif [ "$verdict" != "READY" ] && [ "$verdict" != "NOT READY" ]; then
        echo "invalid"; return
    fi
    [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "invalid"; return; }

    actual="$(bash "$SCRIPT_DIR/tasks-digest.sh" "$TASKS_FILE" 2>/dev/null)" || actual=""
    [ "$actual" = "$digest" ] || { echo "stale"; return; }

    case "$verdict" in
        READY) echo "ready" ;;
        "NOT READY") echo "not-ready" ;;
        *)
            if grep -qE "^[[:space:]]*- \[[xX]\] ${boundary}([^0-9]|$)" "$TASKS_FILE"; then
                echo "partial-passed:$boundary"
            else
                echo "partial:$boundary"
            fi
            ;;
    esac
}

# Design docs changed (committed or not) since the commit that last changed readiness.md.
# Prints space-separated names relative to the feature directory; nothing if none, if the
# report is uncommitted, or outside git.
readiness_drift() {
    [ -f "$REPORT" ] || return 0
    local top rel commit
    top="$(git -C "$FEATURE_DIR" rev-parse --show-toplevel 2>/dev/null)" || return 0
    rel="${FEATURE_DIR#"$top"/}"
    commit="$(git -C "$top" log -1 --format=%H -- "$rel/readiness.md" 2>/dev/null)" || return 0
    [ -n "$commit" ] || return 0
    git -C "$top" diff --name-only "$commit" -- \
        "$rel/spec.md" "$rel/plan.md" "$rel/data-model.md" "$rel/quickstart.md" \
        "$rel/contracts" 2>/dev/null \
        | sed "s|^$rel/||" | tr '\n' ' ' | sed 's/ $//' || true
}

case "$MODE" in
    status)
        readiness_state
        exit 0
        ;;
    drift)
        readiness_drift
        echo
        exit 0
        ;;
esac

state="$(readiness_state)"
drift="$(readiness_drift)"
name="${FEATURE_DIR##*/}/readiness.md"

case "$state" in
    ready)
        echo "$name: READY (digest matches tasks.md)"
        rc=0 ;;
    partial:*)
        echo "$name: PARTIAL — implement up to, not including, ${state#partial:}"
        rc=0 ;;
    partial-passed:*)
        echo "ERROR: $name ends before ${state#partial-passed:}, which is now done. Run speckit-readiness again for the rest of the range." >&2
        rc=1 ;;
    missing)
        echo "ERROR: $name not found. Run speckit-readiness before speckit-implement." >&2
        rc=1 ;;
    stale)
        echo "ERROR: $name is stale: tasks.md changed since it was written (digest mismatch). Run speckit-readiness again." >&2
        rc=1 ;;
    not-ready)
        echo "ERROR: $name verdict is NOT READY. Answer its questions, then run speckit-readiness again." >&2
        rc=1 ;;
    *)
        echo "ERROR: $name has no valid 'Verdict:' or 'Tasks digest:' line. Run speckit-readiness again." >&2
        rc=1 ;;
esac

if [ -n "$drift" ]; then
    echo "WARNING: changed since readiness.md was committed: $drift (not blocking; consider re-running speckit-readiness)"
fi
exit "$rc"
