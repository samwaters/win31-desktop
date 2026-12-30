#!/usr/bin/env bash
# Recursively remove macOS ._ files
# Usage: clean-doublefiles.sh [-n] [directory]
#   -n  dry run (list only)
set -euo pipefail

dry_run=false
if [[ "${1:-}" == "-n" ]]; then
    dry_run=true
    shift
fi

dir="${1:-.}"

if [[ ! -d "$dir" ]]; then
    echo "Error: '$dir' is not a directory" >&2
    exit 1
fi

if $dry_run; then
    find "$dir" -type f -name '._*' -print
else
    find "$dir" -type f -name '._*' -print -delete
fi