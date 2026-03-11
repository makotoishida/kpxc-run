#!/usr/bin/env bash
set -euo pipefail

#
# kpxc-run
#
# Usage:
#   kpxc-run <service> <kdbx> <entry> -- <command> [args...]
#
# Example:
#   kpxc-run keepassxc-dev ~/vault/dev.kdbx myapp/dev -- cargo run
#

usage() {
  echo "Usage: kpxc-run <service> <kdbx> <entry> -- <command>" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Error: command not found: $1" >&2
    exit 1
  }
}

[[ $# -ge 4 ]] || usage

SERVICE="$1"
KDBX="$2"
ENTRY="$3"
shift 3

[[ "${1:-}" == "--" ]] || usage
shift

CMD=( "$@" )

require_cmd kpxc

[[ -f "$KDBX" ]] || {
  echo "Error: database not found: $KDBX" >&2
  exit 1
}

NOTES="$(kpxc "$SERVICE" show -q -s -a Notes "$KDBX" "$ENTRY")"

[[ -n "$NOTES" ]] || {
  echo "Error: Notes field is empty" >&2
  exit 1
}

while IFS= read -r line; do

  [[ -z "$line" ]] && continue
  [[ "$line" == \#* ]] && continue

  if [[ "$line" == export\ * ]]; then
    line="${line#export }"
  fi

  if [[ ! "$line" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then
    echo "Invalid line in Notes: $line" >&2
    exit 1
  fi

  key="${line%%=*}"
  value="${line#*=}"

  if [[ "$value" =~ ^\".*\"$ ]]; then
    value="${value:1:${#value}-2}"
  fi

  if [[ "$value" =~ ^\'.*\'$ ]]; then
    value="${value:1:${#value}-2}"
  fi

  export "$key=$value"

done <<< "$NOTES"

exec "${CMD[@]}"

